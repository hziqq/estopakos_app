import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';

class DuitkuInquiryResult {
  final bool success;
  final String merchantOrderId;
  final String? reference;
  final String? paymentUrl;
  final String? qrString;
  final String? vaNumber;
  final String statusCode;
  final String statusMessage;
  final String? rawError;

  const DuitkuInquiryResult({
    required this.success,
    required this.merchantOrderId,
    this.reference,
    this.paymentUrl,
    this.qrString,
    this.vaNumber,
    required this.statusCode,
    required this.statusMessage,
    this.rawError,
  });

  Map<String, dynamic> toJson() => {
        'success': success,
        'merchantOrderId': merchantOrderId,
        'reference': reference,
        'paymentUrl': paymentUrl,
        'qrString': qrString,
        'vaNumber': vaNumber,
        'statusCode': statusCode,
        'statusMessage': statusMessage,
        'rawError': rawError,
      };
}

class DuitkuStatusResult {
  final bool success;
  final String merchantOrderId;
  final String? reference;
  final String? amount;
  final String statusCode;
  final String statusMessage;
  final bool isPaid;
  final bool isPending;
  final bool isFailedOrExpired;

  const DuitkuStatusResult({
    required this.success,
    required this.merchantOrderId,
    this.reference,
    this.amount,
    required this.statusCode,
    required this.statusMessage,
    required this.isPaid,
    required this.isPending,
    required this.isFailedOrExpired,
  });

  Map<String, dynamic> toJson() => {
        'success': success,
        'merchantOrderId': merchantOrderId,
        'reference': reference,
        'amount': amount,
        'statusCode': statusCode,
        'statusMessage': statusMessage,
        'isPaid': isPaid,
        'isPending': isPending,
        'isFailedOrExpired': isFailedOrExpired,
      };
}

/// Integrasi Payment Gateway Duitku.com (API v2 Inquiry, Check Status & Callback).
class DuitkuService {
  final String environment;
  final String merchantCode;
  final String apiKey;
  final String callbackUrl;
  final String returnUrl;

  DuitkuService({
    required this.environment,
    required this.merchantCode,
    required this.apiKey,
    required this.callbackUrl,
    required this.returnUrl,
  });

  bool get isConfigured =>
      merchantCode.trim().isNotEmpty && apiKey.trim().isNotEmpty;

  bool get isSandbox => environment.toLowerCase() != 'production';

  String get baseUrl => isSandbox
      ? 'https://sandbox.duitku.com/webapi/api/merchant'
      : 'https://passport.duitku.com/webapi/api/merchant';

  factory DuitkuService.fromEnv() {
    final envMap = <String, String>{};
    for (final path in ['backend/.env', '.env']) {
      final f = File(path);
      if (f.existsSync()) {
        for (final line in f.readAsLinesSync()) {
          final trimmed = line.trim();
          if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
          final idx = trimmed.indexOf('=');
          if (idx > 0) {
            final key = trimmed.substring(0, idx).trim();
            final val = trimmed.substring(idx + 1).trim();
            envMap[key] = val;
          }
        }
        break;
      }
    }

    String readKey(String key, String fallback) {
      return Platform.environment[key] ?? envMap[key] ?? fallback;
    }

    return DuitkuService(
      environment: readKey('DUITKU_ENV', 'sandbox'),
      merchantCode: readKey('DUITKU_MERCHANT_CODE', ''),
      apiKey: readKey('DUITKU_API_KEY', ''),
      callbackUrl: readKey('DUITKU_CALLBACK_URL', 'https://example.com/callback'),
      returnUrl: readKey('DUITKU_RETURN_URL', 'https://example.com/return'),
    );
  }

  static String _md5Hex(String raw) {
    return md5.convert(utf8.encode(raw)).toString();
  }

  /// Bangun signature webhook callback Duitku:
  /// MD5(merchantCode + amount + merchantOrderId + apiKey)
  String buildCallbackSignature({
    required String merchantCode,
    required String amount,
    required String merchantOrderId,
  }) {
    return _md5Hex('$merchantCode$amount$merchantOrderId$apiKey');
  }

  /// Verifikasi signature webhook callback Duitku:
  /// MD5(merchantCode + amount + merchantOrderId + apiKey)
  bool verifyCallbackSignature({
    required String merchantCode,
    required String amount,
    required String merchantOrderId,
    required String signature,
  }) {
    if (!isConfigured) return false;
    final expected = buildCallbackSignature(
      merchantCode: merchantCode,
      amount: amount,
      merchantOrderId: merchantOrderId,
    );
    return expected.toLowerCase() == signature.trim().toLowerCase();
  }

  /// Request transaksi QRIS (default paymentMethod = 'SP', fallback 'NQ' jika dibutuhkan) ke Duitku v2/inquiry.
  Future<DuitkuInquiryResult> createTransaction({
    required String merchantOrderId,
    required int paymentAmount,
    required String productDetails,
    required String email,
    required String phoneNumber,
    required String customerName,
    String paymentMethod = 'SP',
    int expiryPeriodMinutes = 20,
  }) async {
    if (!isConfigured) {
      return DuitkuInquiryResult(
        success: false,
        merchantOrderId: merchantOrderId,
        statusCode: 'NOT_CONFIGURED',
        statusMessage: 'DUITKU_MERCHANT_CODE / DUITKU_API_KEY belum diatur di backend/.env',
      );
    }

    final signature =
        _md5Hex('$merchantCode$merchantOrderId$paymentAmount$apiKey');

    final payload = <String, dynamic>{
      'merchantCode': merchantCode,
      'paymentAmount': paymentAmount,
      'paymentMethod': paymentMethod,
      'merchantOrderId': merchantOrderId,
      'productDetails': productDetails,
      'merchantUserInfo': customerName,
      'customerVaName': customerName,
      'email': email,
      'phoneNumber': phoneNumber,
      'callbackUrl': callbackUrl,
      'returnUrl': returnUrl,
      'expiryPeriod': expiryPeriodMinutes,
      'signature': signature,
    };

    try {
      final resp = await _postJson('$baseUrl/v2/inquiry', payload);
      final statusCode = (resp['statusCode'] ?? '').toString();
      final statusMessage = (resp['statusMessage'] ?? resp['Message'] ?? '').toString();
      final ok = statusCode == '00' &&
          ((resp['paymentUrl'] as String?)?.isNotEmpty == true ||
              (resp['qrString'] as String?)?.isNotEmpty == true);

      return DuitkuInquiryResult(
        success: ok,
        merchantOrderId: merchantOrderId,
        reference: resp['reference']?.toString(),
        paymentUrl: resp['paymentUrl']?.toString(),
        qrString: resp['qrString']?.toString(),
        vaNumber: resp['vaNumber']?.toString(),
        statusCode: statusCode.isEmpty ? 'ERR' : statusCode,
        statusMessage: statusMessage.isEmpty ? 'Unknown response' : statusMessage,
        rawError: ok ? null : jsonEncode(resp),
      );
    } catch (e) {
      return DuitkuInquiryResult(
        success: false,
        merchantOrderId: merchantOrderId,
        statusCode: 'EXCEPTION',
        statusMessage: 'Gagal menghubungi server Duitku: $e',
        rawError: e.toString(),
      );
    }
  }

  /// Cek status transaksi langsung ke Duitku API transactionStatus.
  /// statusCode: '00' = Lunas, '01' = Menunggu, '02' = Dibatalkan/Kedaluwarsa.
  Future<DuitkuStatusResult> checkTransactionStatus({
    required String merchantOrderId,
  }) async {
    if (!isConfigured) {
      return DuitkuStatusResult(
        success: false,
        merchantOrderId: merchantOrderId,
        statusCode: 'NOT_CONFIGURED',
        statusMessage: 'Duitku belum dikonfigurasi di backend/.env',
        isPaid: false,
        isPending: false,
        isFailedOrExpired: false,
      );
    }

    final signature = _md5Hex('$merchantCode$merchantOrderId$apiKey');
    final payload = {
      'merchantCode': merchantCode,
      'merchantOrderId': merchantOrderId,
      'signature': signature,
    };

    try {
      final resp = await _postJson('$baseUrl/transactionStatus', payload);
      final statusCode = (resp['statusCode'] ?? '').toString();
      final statusMessage =
          (resp['statusMessage'] ?? resp['Message'] ?? '').toString();
      return DuitkuStatusResult(
        success: statusCode.isNotEmpty,
        merchantOrderId: merchantOrderId,
        reference: resp['reference']?.toString(),
        amount: resp['amount']?.toString(),
        statusCode: statusCode,
        statusMessage: statusMessage,
        isPaid: statusCode == '00',
        isPending: statusCode == '01',
        isFailedOrExpired: statusCode == '02',
      );
    } catch (e) {
      return DuitkuStatusResult(
        success: false,
        merchantOrderId: merchantOrderId,
        statusCode: 'EXCEPTION',
        statusMessage: 'Gagal cek status Duitku: $e',
        isPaid: false,
        isPending: false,
        isFailedOrExpired: false,
      );
    }
  }

  Future<Map<String, dynamic>> _postJson(
    String url,
    Map<String, dynamic> body,
  ) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.postUrl(Uri.parse(url));
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      req.add(utf8.encode(jsonEncode(body)));
      final res = await req.close().timeout(const Duration(seconds: 15));
      final raw = await res.transform(utf8.decoder).join();
      if (raw.trim().isEmpty) {
        return {'statusCode': 'HTTP_${res.statusCode}', 'statusMessage': 'Empty body'};
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return {'statusCode': 'HTTP_${res.statusCode}', 'statusMessage': raw};
    } finally {
      client.close();
    }
  }
}
