import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';

/// Sesi pengguna terverifikasi dari token HMAC-SHA256.
class AuthSession {
  final String akunId;
  final String role; // 'admin' atau 'tenant'
  final String? penghuniId;
  final DateTime issuedAt;
  final DateTime expiresAt;

  const AuthSession({
    required this.akunId,
    required this.role,
    this.penghuniId,
    required this.issuedAt,
    required this.expiresAt,
  });

  bool get isAdmin => role == 'admin';
  bool get isTenant => role == 'tenant' && penghuniId != null;
}

/// Exception HTTP terstruktur agar pesan error aman dan tidak membocorkan detail SQL internal.
class HttpApiError implements Exception {
  final int statusCode;
  final String message;

  const HttpApiError(this.statusCode, this.message);

  @override
  String toString() => message;
}

/// Modul keamanan backend:
/// 1. Token sesi persisten HMAC-SHA256 (berlaku 90 hari, auto-refresh saat aktif).
/// 2. Rate limiter anti brute-force login & anti spam booking/inquiry.
/// 3. Perbandingan signature constant-time anti timing attack.
class EstopaAuthSecurity {
  static const Duration sessionLifetime = Duration(days: 90);

  final List<int> _secretBytes;
  final Map<String, List<DateTime>> _loginFailures = {};
  final Map<String, List<DateTime>> _publicActionHits = {};

  EstopaAuthSecurity._(this._secretBytes);

  factory EstopaAuthSecurity.fromEnv() {
    final envMap = <String, String>{};
    for (final f in [File('backend/.env'), File('.env')]) {
      if (f.existsSync()) {
        for (final line in f.readAsLinesSync()) {
          final trimmed = line.trim();
          if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
          final idx = trimmed.indexOf('=');
          if (idx > 0) {
            envMap[trimmed.substring(0, idx).trim()] =
                trimmed.substring(idx + 1).trim();
          }
        }
        break;
      }
    }

    String readKey(String key) {
      final fromEnv = Platform.environment[key];
      if (fromEnv != null && fromEnv.trim().isNotEmpty) return fromEnv.trim();
      return (envMap[key] ?? '').trim();
    }

    // Gunakan AUTH_SECRET jika ada; jika belum disetel di Render, derivasikan secara deterministik
    // dari secret server (DATABASE_URL + DUITKU_API_KEY + SMTP_PASS) agar sesi persisten tidak putus saat restart.
    final explicitSecret = readKey('AUTH_SECRET');
    final seedMaterial = explicitSecret.isNotEmpty
        ? explicitSecret
        : 'ESTOPA_AUTH_V1::${readKey('DATABASE_URL')}::${readKey('DUITKU_API_KEY')}::${readKey('SMTP_PASS')}::estopa_medan_2026';
    final derivedKey = sha256.convert(utf8.encode(seedMaterial)).bytes;
    return EstopaAuthSecurity._(derivedKey);
  }

  /// Terbitkan token sesi HMAC-SHA256 berlaku 90 hari.
  String issueToken({
    required String akunId,
    required String role,
    String? penghuniId,
  }) {
    final now = DateTime.now().toUtc();
    final exp = now.add(sessionLifetime);
    final payload = <String, dynamic>{
      'sub': akunId,
      'role': role,
      if (penghuniId != null && penghuniId.isNotEmpty) 'pid': penghuniId,
      'iat': now.millisecondsSinceEpoch ~/ 1000,
      'exp': exp.millisecondsSinceEpoch ~/ 1000,
    };
    final payloadB64 = base64Url.encode(utf8.encode(jsonEncode(payload)));
    final sigB64 = _sign(payloadB64);
    return '$payloadB64.$sigB64';
  }

  /// Verifikasi header Authorization: Bearer <token>. Mengembalikan null jika tidak ada / tidak valid.
  AuthSession? verifyRequest(HttpRequest req) {
    final authHeader = req.headers.value(HttpHeaders.authorizationHeader);
    if (authHeader == null) return null;
    final trimmed = authHeader.trim();
    if (!trimmed.toLowerCase().startsWith('bearer ')) return null;
    final token = trimmed.substring(7).trim();
    return verifyToken(token);
  }

  AuthSession? verifyToken(String token) {
    final parts = token.split('.');
    if (parts.length != 2) return null;
    final payloadB64 = parts[0];
    final providedSig = parts[1];
    final expectedSig = _sign(payloadB64);
    if (!_constantTimeEquals(providedSig, expectedSig)) return null;

    try {
      final decoded = jsonDecode(utf8.decode(base64Url.decode(payloadB64)));
      if (decoded is! Map<String, dynamic>) return null;
      final sub = decoded['sub']?.toString() ?? '';
      final role = decoded['role']?.toString() ?? '';
      final pid = decoded['pid']?.toString();
      final iatSec = (decoded['iat'] as num?)?.toInt() ?? 0;
      final expSec = (decoded['exp'] as num?)?.toInt() ?? 0;
      if (sub.isEmpty || (role != 'admin' && role != 'tenant')) return null;

      final nowSec = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
      if (expSec <= nowSec) return null;

      return AuthSession(
        akunId: sub,
        role: role,
        penghuniId: pid,
        issuedAt: DateTime.fromMillisecondsSinceEpoch(iatSec * 1000, isUtc: true),
        expiresAt: DateTime.fromMillisecondsSinceEpoch(expSec * 1000, isUtc: true),
      );
    } catch (_) {
      return null;
    }
  }

  String _sign(String data) {
    final hmac = Hmac(sha256, _secretBytes);
    final digest = hmac.convert(utf8.encode(data));
    return base64Url.encode(digest.bytes);
  }

  bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  String clientIp(HttpRequest req) {
    final forwarded = req.headers.value('x-forwarded-for');
    if (forwarded != null && forwarded.trim().isNotEmpty) {
      return forwarded.split(',').first.trim();
    }
    return req.connectionInfo?.remoteAddress.address ?? 'unknown';
  }

  /// Cek rate limit brute-force login (maks 10 kali gagal per 15 menit per IP + akun).
  void assertLoginAllowed(String ip, String identifier) {
    final key = '$ip::${identifier.trim().toLowerCase()}';
    final cutoff = DateTime.now().subtract(const Duration(minutes: 15));
    final list = _loginFailures[key];
    if (list == null) return;
    list.removeWhere((t) => t.isBefore(cutoff));
    if (list.length >= 10) {
      throw const HttpApiError(
        HttpStatus.tooManyRequests,
        'Terlalu banyak percobaan login gagal. Silakan coba lagi dalam 15 menit.',
      );
    }
  }

  void recordLoginFailure(String ip, String identifier) {
    final key = '$ip::${identifier.trim().toLowerCase()}';
    final cutoff = DateTime.now().subtract(const Duration(minutes: 15));
    final list = _loginFailures.putIfAbsent(key, () => []);
    list.removeWhere((t) => t.isBefore(cutoff));
    list.add(DateTime.now());
  }

  void clearLoginFailures(String ip, String identifier) {
    _loginFailures.remove('$ip::${identifier.trim().toLowerCase()}');
  }

  /// Rate limit endpoint publik sensitif (pemesanan / inquiry Duitku): maks 30 req per 10 menit per IP.
  void assertPublicRateLimit(String ip, String bucket, {int maxPer10Min = 30}) {
    final key = '$bucket::$ip';
    final cutoff = DateTime.now().subtract(const Duration(minutes: 10));
    final list = _publicActionHits.putIfAbsent(key, () => []);
    list.removeWhere((t) => t.isBefore(cutoff));
    if (list.length >= maxPer10Min) {
      throw const HttpApiError(
        HttpStatus.tooManyRequests,
        'Terlalu banyak permintaan dalam waktu singkat. Mohon tunggu sebentar.',
      );
    }
    list.add(DateTime.now());
  }
}
