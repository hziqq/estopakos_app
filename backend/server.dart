import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:postgres/postgres.dart';
import 'auth_security.dart';
import 'db.dart';
import 'duitku_service.dart';
import 'email_service.dart';

/// Server Backend REST API PostgreSQL + Webhook Payment Gateway + Cron Scheduler
/// untuk Sistem Informasi Manajemen Estopa Kos (Skema Baru UUID + RBAC Bahasa Indonesia).
void main() async {
  final dbConfig = EstopaDbConfig.fromEnv();
  final emailService = EstopaEmailService.fromEnv();
  final duitkuService = DuitkuService.fromEnv();
  final authSecurity = EstopaAuthSecurity.fromEnv();
  stdout.writeln(
    '[BOOT] Menghubungkan ke PostgreSQL ${dbConfig.host}:${dbConfig.port}/${dbConfig.database} (user: ${dbConfig.username}, ssl: ${dbConfig.useSsl})...',
  );

  late final EstopaDatabase db;
  try {
    db = await EstopaDatabase.connectAndInit(dbConfig);
    stdout.writeln(
      '[DB] Terkoneksi ke PostgreSQL "${db.config.database}" (user: ${db.config.username})!',
    );
  } catch (e) {
    stderr.writeln('[ERROR] Gagal konek ke PostgreSQL: $e');
    stderr.writeln(
      'Pastikan PostgreSQL berjalan dan periksa PG_USER / PG_PASSWORD di backend/.env.',
    );
    exit(1);
  }

  final port = int.tryParse(Platform.environment['PORT'] ?? '8080') ?? 8080;
  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);

  stdout.writeln('===========================================================');
  stdout.writeln(' ESTOPA KOS BACKEND API (POSTGRESQL UUID & RBAC) AKTIF');
  stdout.writeln(' URL Server : http://localhost:$port/api');
  stdout.writeln(' Database   : PostgreSQL (${db.config.database})');
  stdout.writeln(' Email Admin: ${emailService.smtpUser}');
  stdout.writeln(
    ' Email Mode : ${emailService.transportLabel}',
  );
  stdout.writeln(
    ' Duitku PG  : ${duitkuService.isConfigured ? "${duitkuService.environment.toUpperCase()} (${duitkuService.merchantCode}) - SIAP" : "BELUM DIATUR"}',
  );
  stdout.writeln('===========================================================');

  // Cron Scheduler lokal (pada Cloud/Neon SSL, pembersihan dijalankan on-demand di endpoint agar compute bisa scale-to-zero hemat kuota)
  if (!dbConfig.useSsl) {
    Timer.periodic(const Duration(seconds: 30), (_) async {
      try {
        final cleaned = await db.cleanupExpiredBookingHolds();
        if (cleaned > 0) {
          stdout.writeln(
            '[CRON ${DateTime.now().toIso8601String()}] Membersihkan $cleaned pemesanan kedaluwarsa (>20m) & mengembalikan kamar.',
          );
        }
      } catch (e) {
        stderr.writeln('[CRON ERROR] $e');
      }
    });
  }

  await for (final HttpRequest req in server) {
    req.response.headers.contentType = ContentType.json;
    req.response.headers.set('Access-Control-Allow-Origin', '*');
    req.response.headers.set(
      'Access-Control-Allow-Methods',
      'GET, POST, PUT, PATCH, DELETE, OPTIONS',
    );
    req.response.headers.set(
      'Access-Control-Allow-Headers',
      'Content-Type, Accept, Authorization',
    );
    // Security hardening headers (pakai .set agar tidak menumpuk pada defaultResponseHeaders Dart)
    req.response.headers.set('X-Content-Type-Options', 'nosniff');
    req.response.headers.set('X-Frame-Options', 'DENY');
    req.response.headers.set('Referrer-Policy', 'no-referrer');
    req.response.headers.set('Cache-Control', 'no-store');

    if (req.method == 'OPTIONS') {
      req.response.statusCode = HttpStatus.noContent;
      await req.response.close();
      continue;
    }

    final path = req.uri.path;
    final method = req.method;
    final clientIp = authSecurity.clientIp(req);
    final session = authSecurity.verifyRequest(req);

    try {
      if (method == 'GET' && (path == '/' || path == '/api')) {
        req.response.write(
          jsonEncode({
            'service': 'estopa-kos-api',
            'status': 'ok',
            'health': '/api/health',
            'bootstrap': '/api/bootstrap',
          }),
        );
      } else if (method == 'GET' && path == '/api/health') {
        final countRes = await db.conn.execute('SELECT COUNT(*) FROM kamar');
        req.response.write(
          jsonEncode({
            'status': 'ok',
            'database': 'postgresql',
            'db_name': db.config.database,
            'rooms_total': countRes.first.first,
          }),
        );
      } else if (method == 'POST' && path == '/api/auth/login') {
        final body = await _readJson(req, maxBytes: 16 * 1024);
        final res = await _handleAuthLogin(
          db.conn,
          authSecurity,
          clientIp,
          body,
        );
        req.response.write(jsonEncode(res));
      } else if (method == 'GET' && path == '/api/auth/me') {
        final auth = _requireAuth(session);
        final res = await _handleAuthMe(db.conn, authSecurity, auth);
        req.response.write(jsonEncode(res));
      } else if (method == 'POST' && path == '/api/auth/logout') {
        req.response.write(jsonEncode({'ok': true}));
      } else if (method == 'GET' && path == '/api/bootstrap') {
        await db.cleanupExpiredBookingHolds();
        final verifiedSession = session != null
            ? await _verifySessionActiveInDb(db.conn, session)
            : null;
        final data = await _loadBootstrap(db.conn, session: verifiedSession);
        req.response.write(jsonEncode(data));
      } else if (method == 'POST' && path == '/api/bookings') {
        authSecurity.assertPublicRateLimit(clientIp, 'bookings', maxPer10Min: 20);
        await db.cleanupExpiredBookingHolds();
        final body = await _readJson(req, maxBytes: 4 * 1024 * 1024);
        final hold = await _createBookingHold(db.conn, body);
        req.response.write(jsonEncode(hold));
      } else if (method == 'POST' && path == '/api/bookings/expire') {
        final body = await _readJson(req, maxBytes: 16 * 1024);
        await _expireBookingHold(
          db.conn,
          body['holdId'] as String,
          allowForce: session?.isAdmin == true,
        );
        req.response.write(jsonEncode({'status': 'expired_and_cleaned'}));
      } else if (method == 'POST' && path == '/api/bookings/pay') {
        _requireAdmin(session);
        final body = await _readJson(req, maxBytes: 16 * 1024);
        final res = await _completeBookingPayment(
          db.conn,
          emailService,
          body['holdId'] as String,
          plainPassword: body['plainPassword'] as String?,
          skipEmail: body['skipEmail'] == true,
        );
        req.response.write(jsonEncode(res));
      } else if (method == 'GET' && path == '/api/email/config') {
        _requireAdmin(session);
        req.response.write(
          jsonEncode({
            'smtpHost': emailService.smtpHost,
            'smtpPort': emailService.smtpPort,
            'smtpUser': emailService.smtpUser,
            'smtpConfigured': emailService.isSmtpConfigured,
            'transport': emailService.transportLabel,
            'webhookConfigured': emailService.isWebhookConfigured,
            'brevoConfigured': emailService.isBrevoConfigured,
          }),
        );
      } else if (method == 'POST' && path == '/api/email/config') {
        _requireAdmin(session);
        final body = await _readJson(req, maxBytes: 16 * 1024);
        emailService.updateSmtpConfig(
          host: (body['smtpHost'] as String?) ?? 'smtp.gmail.com',
          port: (body['smtpPort'] as int?) ?? 587,
          user: (body['smtpUser'] as String?) ?? 'haziqalfareza06@gmail.com',
          pass: (body['smtpPass'] as String?) ?? '',
        );
        req.response.write(
          jsonEncode({
            'status': 'updated',
            'smtpConfigured': emailService.isSmtpConfigured,
            'transport': emailService.transportLabel,
            'webhookConfigured': emailService.isWebhookConfigured,
            'brevoConfigured': emailService.isBrevoConfigured,
            'smtpUser': emailService.smtpUser,
          }),
        );
      } else if (method == 'POST' && path == '/api/email/welcome') {
        _requireAdmin(session);
        final body = await _readJson(req, maxBytes: 32 * 1024);
        final delivery = await emailService.sendWelcomeBookingEmail(
          fullName: (body['fullName'] as String?) ?? 'Penghuni Estopa Kos',
          email: (body['email'] as String?) ?? '',
          phone: (body['phone'] as String?) ?? '-',
          roomNumber: (body['roomNumber'] as String?) ?? '-',
          months: (body['months'] as int?) ?? 1,
          roomCost: (body['roomCost'] as int?) ?? 0,
          waterCost: (body['waterCost'] as int?) ?? 35000,
          transactionFee: (body['transactionFee'] as int?) ?? 4000,
          totalAmount: (body['totalAmount'] as int?) ?? 0,
          plainPassword: body['plainPassword'] as String?,
        );
        req.response.write(jsonEncode(delivery.toJson()));
      } else if (method == 'POST' && path == '/api/invoices/months') {
        final auth = _requireAuth(session);
        final body = await _readJson(req, maxBytes: 16 * 1024);
        final months = (body['months'] as num?)?.toInt() ?? 0;
        if (!const {1, 3, 6, 12}.contains(months)) {
          throw const HttpApiError(400, 'Durasi sewa harus 1, 3, 6, atau 12 bulan.');
        }
        await _updateInvoiceMonths(
          db.conn,
          body['invoiceId'] as String,
          months,
          roomNumber: body['roomNumber'] as String?,
          ownerPenghuniId: auth.isAdmin ? null : auth.penghuniId,
        );
        req.response.write(jsonEncode({'status': 'updated'}));
      } else if (method == 'POST' && path == '/api/invoices/qr') {
        final auth = _requireAuth(session);
        final body = await _readJson(req, maxBytes: 16 * 1024);
        await _generateInvoiceQr(
          db.conn,
          invoiceId: body['invoiceId'] as String,
          qrCode: body['qrCode'] as String,
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 24)),
          roomNumber: body['roomNumber'] as String?,
          ownerPenghuniId: auth.isAdmin ? null : auth.penghuniId,
        );
        req.response.write(jsonEncode({'status': 'qr_generated'}));
      } else if (method == 'POST' && path == '/api/invoices/simulate-late') {
        final auth = _requireAuth(session);
        final body = await _readJson(req, maxBytes: 16 * 1024);
        await _simulateLateDay(
          db.conn,
          body['invoiceId'] as String,
          roomNumber: body['roomNumber'] as String?,
          ownerPenghuniId: auth.isAdmin ? null : auth.penghuniId,
        );
        req.response.write(jsonEncode({'status': 'overdue_updated'}));
      } else if (method == 'POST' && path == '/api/invoices/pay') {
        _requireAdmin(session);
        final body = await _readJson(req, maxBytes: 16 * 1024);
        await _payInvoice(
          db.conn,
          body['invoiceId'] as String,
          roomNumber: body['roomNumber'] as String?,
        );
        req.response.write(jsonEncode({'status': 'paid'}));
      } else if (method == 'POST' && path == '/api/reminders/trigger') {
        _requireAdmin(session);
        final count = await _triggerReminders(db.conn);
        req.response.write(jsonEncode({'sent': count}));
      } else if (method == 'PUT' && path == '/api/rooms') {
        _requireAdmin(session);
        final body = await _readJson(req, maxBytes: 32 * 1024);
        final roomUuid = EstopaDatabase.ensureUuid(body['id'] as String);
        final price = (body['pricePerMonth'] as num?)?.toInt() ?? 0;
        final floor = (body['floor'] as num?)?.toInt() ?? 1;
        if (price <= 0 || floor < 1 || floor > 4) {
          throw const HttpApiError(400, 'Harga atau lantai kamar tidak valid.');
        }
        await db.conn.execute(
          Sql.named('''
            UPDATE kamar
            SET nomor_kamar = @num, lantai = @floor, harga_per_bulan = @price,
                tipe = @gender, fasilitas = @fac::jsonb
            WHERE id = @id::uuid
          '''),
          parameters: {
            'id': roomUuid,
            'num': body['number'],
            'floor': floor,
            'price': price,
            'gender': body['gender'],
            'fac': jsonEncode(body['facilities']),
          },
        );
        req.response.write(jsonEncode({'status': 'updated'}));
      } else if (method == 'POST' && path == '/api/rooms/vacate') {
        _requireAdmin(session);
        final body = await _readJson(req, maxBytes: 16 * 1024);
        await _vacateRoom(db.conn, body['roomId'] as String);
        req.response.write(jsonEncode({'status': 'vacated'}));
      } else if (method == 'POST' && path == '/api/tenants') {
        _requireAdmin(session);
        final body = await _readJson(req, maxBytes: 4 * 1024 * 1024);
        await _addTenantByAdmin(db.conn, body);
        req.response.write(jsonEncode({'status': 'created'}));
      } else if (method == 'PUT' && path == '/api/tenants') {
        _requireAdmin(session);
        final body = await _readJson(req, maxBytes: 64 * 1024);
        await _updateTenantByAdmin(db.conn, body);
        req.response.write(jsonEncode({'status': 'updated'}));
      } else if (method == 'POST' && path == '/api/tenants/reset-password') {
        _requireAdmin(session);
        final body = await _readJson(req, maxBytes: 16 * 1024);
        await _resetTenantPassword(
          db.conn,
          tenantId: body['tenantId'] as String,
          passwordHash: body['passwordHash'] as String,
        );
        req.response.write(jsonEncode({'status': 'password_reset'}));
      } else if (method == 'POST' && path == '/api/complaints') {
        final auth = _requireAuth(session);
        final body = await _readJson(req, maxBytes: 4 * 1024 * 1024);
        if (!auth.isAdmin) {
          body['tenantId'] = auth.penghuniId;
        }
        await _createComplaint(db.conn, body);
        req.response.write(jsonEncode({'status': 'created'}));
      } else if (method == 'PATCH' && path == '/api/complaints/status') {
        _requireAdmin(session);
        final body = await _readJson(req, maxBytes: 32 * 1024);
        await _updateComplaintStatus(db.conn, body);
        req.response.write(jsonEncode({'status': 'updated'}));
      } else if (method == 'POST' && path == '/api/complaints/delete') {
        final auth = _requireAuth(session);
        final body = await _readJson(req, maxBytes: 16 * 1024);
        final rawId = (body['complaintId'] as String?)?.trim() ?? '';
        if (rawId.isEmpty) {
          throw const HttpApiError(400, 'ID keluhan wajib diisi.');
        }
        await _deleteComplaint(
          db.conn,
          rawId,
          ownerPenghuniId: auth.isAdmin ? null : auth.penghuniId,
        );
        req.response.write(jsonEncode({'status': 'deleted'}));
      } else if (method == 'POST' && path == '/api/announcements') {
        _requireAdmin(session);
        final body = await _readJson(req, maxBytes: 64 * 1024);
        await _createAnnouncement(db.conn, body);
        req.response.write(jsonEncode({'status': 'created'}));
      } else if (method == 'POST' && path == '/api/announcements/delete') {
        final auth = _requireAuth(session);
        final body = await _readJson(req, maxBytes: 16 * 1024);
        final rawId = (body['announcementId'] as String?)?.trim() ?? '';
        if (rawId.isEmpty) {
          throw const HttpApiError(400, 'ID pengumuman wajib diisi.');
        }
        if (auth.isAdmin) {
          await _deleteAnnouncementForAll(db.conn, rawId);
        } else {
          await _dismissAnnouncementForTenant(
            db.conn,
            announcementId: rawId,
            penghuniId: auth.penghuniId!,
          );
        }
        req.response.write(jsonEncode({'status': 'deleted'}));
      } else if (method == 'POST' && path == '/api/announcements/read') {
        final auth = _requireAuth(session);
        final body = await _readJson(req, maxBytes: 16 * 1024);
        final effectiveTenantId =
            auth.isAdmin ? (body['tenantId'] as String) : auth.penghuniId!;
        await db.conn.execute(
          Sql.named('''
            INSERT INTO pengumuman_dibaca (id, pengumuman_id, penghuni_id)
            VALUES (@id::uuid, @aid::uuid, @tid::uuid)
            ON CONFLICT (pengumuman_id, penghuni_id) DO NOTHING
          '''),
          parameters: {
            'id': EstopaDatabase.ensureUuid(
              'READ-${body['announcementId']}-$effectiveTenantId',
            ),
            'aid': EstopaDatabase.ensureUuid(body['announcementId'] as String),
            'tid': EstopaDatabase.ensureUuid(effectiveTenantId),
          },
        );
        req.response.write(jsonEncode({'status': 'marked_read'}));
      } else if (method == 'GET' && path == '/api/payment/duitku/config') {
        req.response.write(
          jsonEncode({
            'configured': duitkuService.isConfigured,
            'environment': duitkuService.environment,
            'merchantCode': duitkuService.merchantCode,
          }),
        );
      } else if (method == 'POST' && path == '/api/payment/duitku/inquiry') {
        authSecurity.assertPublicRateLimit(clientIp, 'duitku', maxPer10Min: 30);
        final body = await _readJson(req, maxBytes: 32 * 1024);
        final res = await _createDuitkuInquiry(
          db.conn,
          duitkuService,
          body,
          session: session,
        );
        req.response.write(jsonEncode(res));
      } else if (method == 'POST' && path == '/api/payment/duitku/status') {
        authSecurity.assertPublicRateLimit(
          clientIp,
          'duitku_status',
          maxPer10Min: 60,
        );
        final body = await _readJson(req, maxBytes: 16 * 1024);
        final res = await _checkAndSettleDuitkuStatus(
          db.conn,
          duitkuService,
          emailService,
          body,
        );
        req.response.write(jsonEncode(res));
      } else if (method == 'POST' && path == '/api/payment/duitku/callback') {
        final body = await _readFormOrJson(req, maxBytes: 64 * 1024);
        final res = await _handleDuitkuCallback(
          db.conn,
          duitkuService,
          emailService,
          body,
        );
        if (res['ok'] != true) {
          req.response.statusCode = HttpStatus.badRequest;
        }
        req.response.write(jsonEncode(res));
      } else if (method == 'POST' &&
          path == '/api/payment/duitku/sandbox-webhook') {
        authSecurity.assertPublicRateLimit(
          clientIp,
          'duitku_sandbox',
          maxPer10Min: 20,
        );
        final body = await _readJson(req, maxBytes: 16 * 1024);
        final res = await _simulateDuitkuSandboxWebhook(
          db.conn,
          duitkuService,
          emailService,
          body,
          session: session,
        );
        req.response.write(jsonEncode(res));
      } else {
        req.response.statusCode = HttpStatus.notFound;
        req.response.write(
          jsonEncode({'error': 'Endpoint tidak ditemukan: $method $path'}),
        );
      }
    } on HttpApiError catch (e) {
      req.response.statusCode = e.statusCode;
      req.response.write(jsonEncode({'error': e.message}));
    } on StateError catch (e) {
      req.response.statusCode = HttpStatus.badRequest;
      req.response.write(jsonEncode({'error': e.message}));
    } on FormatException {
      req.response.statusCode = HttpStatus.badRequest;
      req.response.write(jsonEncode({'error': 'Format payload tidak valid.'}));
    } catch (e) {
      stderr.writeln('[API ERROR] $method $path -> $e');
      req.response.statusCode = HttpStatus.internalServerError;
      req.response.write(
        jsonEncode({'error': 'Terjadi kesalahan pada server. Silakan coba lagi.'}),
      );
    } finally {
      await req.response.close();
    }
  }
}

AuthSession _requireAuth(AuthSession? session) {
  if (session == null) {
    throw const HttpApiError(
      HttpStatus.unauthorized,
      'Sesi tidak valid atau belum login. Silakan masuk terlebih dahulu.',
    );
  }
  return session;
}

AuthSession _requireAdmin(AuthSession? session) {
  final auth = _requireAuth(session);
  if (!auth.isAdmin) {
    throw const HttpApiError(
      HttpStatus.forbidden,
      'Akses ditolak: fitur ini khusus untuk Admin Estopa Kos.',
    );
  }
  return auth;
}

Future<AuthSession?> _verifySessionActiveInDb(
  Pool<void> conn,
  AuthSession session,
) async {
  final res = await conn.execute(
    Sql.named('''
      SELECT a.aktif,
             EXISTS(SELECT 1 FROM peran_akun pa WHERE pa.akun_id = a.id AND pa.peran = 'admin') AS is_admin,
             pg.id AS penghuni_id,
             pg.status AS penghuni_status
      FROM akun a
      LEFT JOIN penghuni pg ON pg.akun_id = a.id
      WHERE a.id = @aid::uuid
      LIMIT 1
    '''),
    parameters: {'aid': session.akunId},
  );
  if (res.isEmpty) return null;
  final m = res.first.toColumnMap();
  final aktif = m['aktif'] as bool? ?? false;
  if (!aktif) return null;
  final isAdmin = m['is_admin'] as bool? ?? false;
  if (session.isAdmin && isAdmin) {
    return session;
  }
  final pgStatus = m['penghuni_status']?.toString();
  final pgId = m['penghuni_id']?.toString();
  if (!session.isAdmin && pgStatus == 'aktif' && pgId != null) {
    return AuthSession(
      akunId: session.akunId,
      role: 'tenant',
      penghuniId: pgId,
      issuedAt: session.issuedAt,
      expiresAt: session.expiresAt,
    );
  }
  return null;
}

Future<Map<String, dynamic>> _handleAuthLogin(
  Pool<void> conn,
  EstopaAuthSecurity security,
  String clientIp,
  Map<String, dynamic> body,
) async {
  final identifier = (body['identifier'] as String?)?.trim() ?? '';
  final password = (body['password'] as String?) ?? '';
  if (identifier.isEmpty || password.isEmpty) {
    throw const HttpApiError(
      HttpStatus.badRequest,
      'Harap masukkan username/email/No. HP beserta kata sandi.',
    );
  }

  security.assertLoginAllowed(clientIp, identifier);
  final cleanId = identifier.toLowerCase();
  final providedHash = EstopaDatabase.hashPassword(password);

  // 1. Cek login Admin (username 'admin', 'admin@estopakos.id', email admin, atau no_hp admin)
  final adminRes = await conn.execute(
    Sql.named('''
      SELECT a.id, a.email, a.no_hp, a.password_hash, a.aktif
      FROM akun a
      JOIN peran_akun pa ON pa.akun_id = a.id AND pa.peran = 'admin'
      WHERE @id IN ('admin', 'admin@estopakos.id')
         OR LOWER(a.email) = @id
         OR a.no_hp = @raw
      LIMIT 1
    '''),
    parameters: {'id': cleanId, 'raw': identifier},
  );
  if (adminRes.isNotEmpty) {
    final row = adminRes.first.toColumnMap();
    final storedHash = row['password_hash']?.toString() ?? '';
    final aktif = row['aktif'] as bool? ?? false;
    if (!aktif) {
      throw const HttpApiError(HttpStatus.forbidden, 'Akun Admin sedang nonaktif.');
    }
    if (storedHash != providedHash) {
      security.recordLoginFailure(clientIp, identifier);
      throw const HttpApiError(
        HttpStatus.unauthorized,
        'Kata sandi Admin salah.',
      );
    }
    security.clearLoginFailures(clientIp, identifier);
    final akunId = row['id'].toString();
    final token = security.issueToken(akunId: akunId, role: 'admin');
    return {
      'success': true,
      'role': 'admin',
      'token': token,
      'message': 'Berhasil masuk sebagai Admin Estopa Kos.',
    };
  }

  // 2. Cek login Penghuni (email atau no_hp)
  final tenantRes = await conn.execute(
    Sql.named('''
      SELECT pg.*, a.id AS akun_id, a.email, a.no_hp, a.password_hash, a.aktif AS akun_aktif,
             k.nomor_kamar AS nomor_kamar_aktif
      FROM penghuni pg
      JOIN akun a ON a.id = pg.akun_id
      LEFT JOIN kamar k ON k.id = pg.kamar_id
      WHERE LOWER(a.email) = @id OR a.no_hp = @raw
      LIMIT 1
    '''),
    parameters: {'id': cleanId, 'raw': identifier},
  );
  if (tenantRes.isEmpty) {
    security.recordLoginFailure(clientIp, identifier);
    throw const HttpApiError(
      HttpStatus.unauthorized,
      'Username, Email, atau Nomor HP tidak ditemukan.',
    );
  }

  final m = tenantRes.first.toColumnMap();
  final isActive =
      (m['status'] == 'aktif') && (m['akun_aktif'] as bool? ?? false);
  if (!isActive) {
    throw const HttpApiError(
      HttpStatus.forbidden,
      'Akun Anda sudah tidak aktif karena masa sewa/kamar telah dikosongkan oleh Admin.',
    );
  }

  final storedHash = m['password_hash']?.toString() ?? '';
  if (storedHash != providedHash && storedHash != password) {
    security.recordLoginFailure(clientIp, identifier);
    throw const HttpApiError(
      HttpStatus.unauthorized,
      'Kata sandi salah. Hubungi Admin Estopa Kos jika memerlukan reset kata sandi.',
    );
  }

  security.clearLoginFailures(clientIp, identifier);
  final akunId = m['akun_id'].toString();
  final penghuniId = m['id'].toString();
  final token = security.issueToken(
    akunId: akunId,
    role: 'tenant',
    penghuniId: penghuniId,
  );
  return {
    'success': true,
    'role': 'tenant',
    'token': token,
    'tenant': _serializeTenantRow(m),
    'message': 'Selamat datang kembali, ${m['nama_lengkap']}!',
  };
}

Future<Map<String, dynamic>> _handleAuthMe(
  Pool<void> conn,
  EstopaAuthSecurity security,
  AuthSession session,
) async {
  final verified = await _verifySessionActiveInDb(conn, session);
  if (verified == null) {
    throw const HttpApiError(
      HttpStatus.unauthorized,
      'Sesi telah berakhir atau akun telah dinonaktifkan.',
    );
  }
  final refreshedToken = security.issueToken(
    akunId: verified.akunId,
    role: verified.role,
    penghuniId: verified.penghuniId,
  );
  if (verified.isAdmin) {
    return {
      'authenticated': true,
      'role': 'admin',
      'token': refreshedToken,
    };
  }
  final tenantRes = await conn.execute(
    Sql.named('''
      SELECT pg.*, a.email, a.no_hp, a.aktif AS akun_aktif,
             k.nomor_kamar AS nomor_kamar_aktif
      FROM penghuni pg
      JOIN akun a ON a.id = pg.akun_id
      LEFT JOIN kamar k ON k.id = pg.kamar_id
      WHERE pg.id = @pid::uuid
      LIMIT 1
    '''),
    parameters: {'pid': verified.penghuniId},
  );
  if (tenantRes.isEmpty) {
    throw const HttpApiError(
      HttpStatus.unauthorized,
      'Data penghuni tidak ditemukan.',
    );
  }
  return {
    'authenticated': true,
    'role': 'tenant',
    'token': refreshedToken,
    'tenant': _serializeTenantRow(tenantRes.first.toColumnMap()),
  };
}

Map<String, dynamic> _serializeTenantRow(Map<String, dynamic> m) {
  final isActive =
      (m['status'] == 'aktif') && (m['akun_aktif'] as bool? ?? true);
  final isArchived = m['status'] == 'nonaktif';
  return {
    'id': m['id'].toString(),
    'fullName': m['nama_lengkap'],
    'phone': isArchived ? '-' : m['no_hp'],
    'email': isArchived ? '-' : m['email'],
    'originAddress': isArchived ? '-' : m['alamat_asal'],
    'parentName': isArchived ? '-' : m['nama_orang_tua'],
    'parentPhone': isArchived ? '-' : m['no_hp_orang_tua'],
    // Jangan pernah mengirim password_hash ke client
    'password': '',
    'ktpNumber': isArchived ? '-' : m['nomor_ktp'],
    'ktpFileName': isArchived ? 'DIHAPUS (Privasi)' : m['url_ktp'],
    'ktpImageBase64': isArchived ? null : m['ktp_data'],
    'ktpConsentAccepted': isArchived ? false : (m['persetujuan_ktp'] ?? true),
    'roomId': m['kamar_id']?.toString(),
    'roomNumberSnapshot':
        m['nomor_kamar_aktif'] ?? m['riwayat_nomor_kamar'] ?? '-',
    'isActive': isActive,
    'leaseStartDate': _iso(m['tanggal_masuk'] ?? m['dibuat_pada']),
    'leaseEndDate': _iso(m['dibayar_sampai'] ?? m['dibuat_pada']),
  };
}

Future<String> _readBodyBounded(HttpRequest req, int maxBytes) async {
  final builder = BytesBuilder(copy: false);
  var total = 0;
  await for (final chunk in req) {
    total += chunk.length;
    if (total > maxBytes) {
      throw const HttpApiError(
        HttpStatus.requestEntityTooLarge,
        'Ukuran data terlalu besar. Mohon kompres foto lalu coba lagi.',
      );
    }
    builder.add(chunk);
  }
  return utf8.decode(builder.takeBytes());
}

Future<Map<String, dynamic>> _readJson(
  HttpRequest req, {
  int maxBytes = 64 * 1024,
}) async {
  final raw = await _readBodyBounded(req, maxBytes);
  if (raw.trim().isEmpty) return {};
  final decoded = jsonDecode(raw);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('JSON object expected');
  }
  return decoded;
}

String _iso(Object? dt) {
  if (dt is DateTime) return dt.toLocal().toIso8601String();
  return DateTime.now().toIso8601String();
}

DateTime _dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);

List<String> _decodeStringList(Object? raw) {
  if (raw == null) return [];
  if (raw is List) return raw.map((e) => e.toString()).toList();
  if (raw is String && raw.trim().isNotEmpty) {
    final decoded = jsonDecode(raw);
    if (decoded is List) return decoded.map((e) => e.toString()).toList();
  }
  return [];
}

Future<Map<String, dynamic>> _loadBootstrap(
  Pool<void> conn, {
  AuthSession? session,
}) async {
  final isAdmin = session?.isAdmin == true;
  final isTenant = session?.isTenant == true;
  final tenantUuid = isTenant ? session!.penghuniId! : null;

  final roomsRes = await conn.execute('''
    SELECT k.*, pg.id AS active_penghuni_id
    FROM kamar k
    LEFT JOIN penghuni pg
      ON pg.kamar_id = k.id AND pg.status = 'aktif'
    ORDER BY k.lantai ASC,
      (NULLIF(regexp_replace(k.nomor_kamar, '[^0-9]', '', 'g'), ''))::int ASC NULLS LAST,
      k.nomor_kamar ASC
  ''');

  final roomsList = roomsRes.map((r) {
    final m = r.toColumnMap();
    final dbStatus = m['status'] as String;
    final appStatus = dbStatus == 'terisi'
        ? 'occupied'
        : (dbStatus == 'ditahan' ? 'held' : 'available');
    final activePid = m['active_penghuni_id']?.toString();
    return {
      'id': m['id'].toString(),
      'number': m['nomor_kamar'],
      'floor': m['lantai'],
      'pricePerMonth': m['harga_per_bulan'],
      'facilities': _decodeStringList(m['fasilitas']),
      'gender': m['tipe'],
      'photoUrl': m['url_foto'],
      'status': appStatus,
      // Jangan membocorkan ID penghuni ke pengguna publik yang belum login
      'currentTenantId': isAdmin
          ? activePid
          : (isTenant && activePid == tenantUuid ? activePid : null),
      'holdExpiresAt':
          m['ditahan_sampai'] != null ? _iso(m['ditahan_sampai']) : null,
    };
  }).toList();

  // Pengguna publik (belum login): hanya kembalikan daftar kamar (0 data pribadi / KTP / tagihan)
  if (!isAdmin && !isTenant) {
    return {
      'scope': 'public',
      'rooms': roomsList,
      'tenants': const [],
      'bookingHolds': const [],
      'invoices': const [],
      'payments': const [],
      'complaints': const [],
      'announcements': const [],
      'notifications': const [],
    };
  }

  final tenantsRes = isAdmin
      ? await conn.execute('''
          SELECT pg.*, a.email, a.no_hp, a.aktif AS akun_aktif,
                 k.nomor_kamar AS nomor_kamar_aktif
          FROM penghuni pg
          JOIN akun a ON a.id = pg.akun_id
          LEFT JOIN kamar k ON k.id = pg.kamar_id
          WHERE pg.status IN ('aktif', 'nonaktif')
          ORDER BY (pg.status = 'aktif') DESC, pg.dibuat_pada ASC
        ''')
      : await conn.execute(
          Sql.named('''
            SELECT pg.*, a.email, a.no_hp, a.aktif AS akun_aktif,
                   k.nomor_kamar AS nomor_kamar_aktif
            FROM penghuni pg
            JOIN akun a ON a.id = pg.akun_id
            LEFT JOIN kamar k ON k.id = pg.kamar_id
            WHERE pg.id = @pid::uuid
          '''),
          parameters: {'pid': tenantUuid},
        );

  final holdsRes = isAdmin
      ? await conn.execute('''
          SELECT pm.*, k.nomor_kamar, k.harga_per_bulan,
                 pg.nama_lengkap, pg.alamat_asal, pg.nama_orang_tua, pg.no_hp_orang_tua,
                 pg.nomor_ktp, pg.url_ktp, pg.ktp_data, pg.persetujuan_ktp,
                 a.email, a.no_hp,
                 pb.qr_code_url
          FROM pemesanan pm
          JOIN kamar k ON k.id = pm.kamar_id
          JOIN penghuni pg ON pg.id = pm.penghuni_id
          JOIN akun a ON a.id = pg.akun_id
          LEFT JOIN pembayaran pb ON pb.pemesanan_id = pm.id AND pb.status = 'menunggu'
          WHERE pm.status = 'menunggu'
          ORDER BY pm.dibuat_pada DESC
        ''')
      : null;

  final invoicesRes = isAdmin
      ? await conn.execute('''
          SELECT t.*, pb.qr_code_url AS active_qr_code
          FROM tagihan t
          LEFT JOIN pembayaran pb ON pb.tagihan_id = t.id AND pb.status = 'menunggu'
          ORDER BY t.jatuh_tempo ASC
        ''')
      : await conn.execute(
          Sql.named('''
            SELECT t.*, pb.qr_code_url AS active_qr_code
            FROM tagihan t
            LEFT JOIN pembayaran pb ON pb.tagihan_id = t.id AND pb.status = 'menunggu'
            WHERE t.penghuni_id = @pid::uuid
            ORDER BY t.jatuh_tempo ASC
          '''),
          parameters: {'pid': tenantUuid},
        );

  final paymentsRes = isAdmin
      ? await conn.execute('''
          SELECT pb.*,
                 t.periode_bulan AS t_bulan, t.biaya_kamar AS t_kamar, t.biaya_air AS t_air,
                 t.biaya_admin AS t_admin, t.denda AS t_denda,
                 pm.durasi_bulan AS pm_bulan
          FROM pembayaran pb
          LEFT JOIN tagihan t ON t.id = pb.tagihan_id
          LEFT JOIN pemesanan pm ON pm.id = pb.pemesanan_id
          WHERE pb.status = 'berhasil'
          ORDER BY COALESCE(pb.dibayar_pada, pb.dibuat_pada) DESC
        ''')
      : await conn.execute(
          Sql.named('''
            SELECT pb.*,
                   t.periode_bulan AS t_bulan, t.biaya_kamar AS t_kamar, t.biaya_air AS t_air,
                   t.biaya_admin AS t_admin, t.denda AS t_denda,
                   pm.durasi_bulan AS pm_bulan
            FROM pembayaran pb
            LEFT JOIN tagihan t ON t.id = pb.tagihan_id
            LEFT JOIN pemesanan pm ON pm.id = pb.pemesanan_id
            WHERE pb.status = 'berhasil' AND pb.penghuni_id = @pid::uuid
            ORDER BY COALESCE(pb.dibayar_pada, pb.dibuat_pada) DESC
          '''),
          parameters: {'pid': tenantUuid},
        );

  final complaintsRes = isAdmin
      ? await conn.execute('''
          SELECT kl.*, pg.nama_lengkap, COALESCE(k.nomor_kamar, pg.riwayat_nomor_kamar, '-') AS nomor_kamar
          FROM keluhan kl
          JOIN penghuni pg ON pg.id = kl.penghuni_id
          LEFT JOIN kamar k ON k.id = kl.kamar_id
          ORDER BY kl.dibuat_pada DESC
        ''')
      : await conn.execute(
          Sql.named('''
            SELECT kl.*, pg.nama_lengkap, COALESCE(k.nomor_kamar, pg.riwayat_nomor_kamar, '-') AS nomor_kamar
            FROM keluhan kl
            JOIN penghuni pg ON pg.id = kl.penghuni_id
            LEFT JOIN kamar k ON k.id = kl.kamar_id
            WHERE kl.penghuni_id = @pid::uuid
            ORDER BY kl.dibuat_pada DESC
          '''),
          parameters: {'pid': tenantUuid},
        );

  final annRes = isAdmin
      ? await conn.execute(
          'SELECT * FROM pengumuman ORDER BY dibuat_pada DESC',
        )
      : await conn.execute(
          Sql.named('''
            SELECT p.*
            FROM pengumuman p
            WHERE NOT EXISTS (
              SELECT 1 FROM pengumuman_dihapus pd
              WHERE pd.pengumuman_id = p.id AND pd.penghuni_id = @pid::uuid
            )
            ORDER BY p.dibuat_pada DESC
          '''),
          parameters: {'pid': tenantUuid},
        );
  final readsRes = isAdmin
      ? await conn.execute(
          'SELECT pengumuman_id, penghuni_id FROM pengumuman_dibaca',
        )
      : await conn.execute(
          Sql.named(
            'SELECT pengumuman_id, penghuni_id FROM pengumuman_dibaca WHERE penghuni_id = @pid::uuid',
          ),
          parameters: {'pid': tenantUuid},
        );
  final notifRes = isAdmin
      ? await conn.execute('''
          SELECT n.*, pg.id AS penghuni_id
          FROM notifikasi n
          LEFT JOIN penghuni pg ON pg.akun_id = n.akun_id
          ORDER BY n.dibuat_pada DESC
          LIMIT 100
        ''')
      : await conn.execute(
          Sql.named('''
            SELECT n.*, pg.id AS penghuni_id
            FROM notifikasi n
            LEFT JOIN penghuni pg ON pg.akun_id = n.akun_id
            WHERE n.akun_id = @aid::uuid
            ORDER BY n.dibuat_pada DESC
            LIMIT 50
          '''),
          parameters: {'aid': session!.akunId},
        );

  final readsByAnn = <String, List<String>>{};
  for (final r in readsRes) {
    final aid = r[0].toString();
    final tid = r[1].toString();
    readsByAnn.putIfAbsent(aid, () => []).add(tid);
  }

  return {
    'scope': isAdmin ? 'admin' : 'tenant',
    'rooms': roomsList,
    'tenants': tenantsRes.map((r) => _serializeTenantRow(r.toColumnMap())).toList(),
    'bookingHolds': (holdsRes ?? const []).map((r) {
      final m = r.toColumnMap();
      return {
        'id': m['id'].toString(),
        'roomId': m['kamar_id'].toString(),
        'roomNumber': m['nomor_kamar'],
        'roomPricePerMonth': m['harga_per_bulan'],
        'months': m['durasi_bulan'],
        'fullName': m['nama_lengkap'],
        'phone': m['no_hp'],
        'email': m['email'],
        'originAddress': m['alamat_asal'],
        'parentName': m['nama_orang_tua'],
        'parentPhone': m['no_hp_orang_tua'],
        'password': '',
        'ktpNumber': m['nomor_ktp'],
        'ktpFileName': m['url_ktp'],
        'ktpImageBase64': m['ktp_data'],
        'ktpConsent': m['persetujuan_ktp'] ?? true,
        'createdAt': _iso(m['dibuat_pada']),
        'expiresAt': _iso(m['kedaluwarsa_pada']),
        'qrPayload': m['qr_code_url'] ?? 'QRIS-BOOKING-ESTOPA',
        'isExpired': m['status'] == 'kedaluwarsa',
        'isPaid': m['status'] == 'dibayar',
      };
    }).toList(),
    'invoices': invoicesRes.map((r) {
      final m = r.toColumnMap();
      final dbSt = m['status'] as String;
      final appSt = dbSt == 'lunas'
          ? 'paid'
          : (dbSt == 'terlambat' ? 'overdue' : 'unpaid');
      final months = (m['periode_bulan'] as int?) ?? 1;
      final biayaKamar = (m['biaya_kamar'] as int?) ?? 0;
      final pricePerMonth = months > 0 ? (biayaKamar ~/ months) : biayaKamar;
      return {
        'id': m['id'].toString(),
        'tenantId': m['penghuni_id'].toString(),
        'tenantName': m['nama_penghuni_snapshot'],
        'roomNumber': m['nomor_kamar_snapshot'],
        'roomPricePerMonth': pricePerMonth,
        'selectedMonths': months,
        'dueDate': _iso(m['jatuh_tempo']),
        'status': appSt,
        'lateDays': m['jumlah_hari_terlambat'] ?? 0,
        'activeQrCode': m['active_qr_code'],
        'qrExpiresAt': m['qr_kedaluwarsa_pada'] != null
            ? _iso(m['qr_kedaluwarsa_pada'])
            : null,
        'paidAt': m['dibayar_pada'] != null ? _iso(m['dibayar_pada']) : null,
        'sentReminders': _decodeStringList(m['pengingat_terkirim']),
      };
    }).toList(),
    'payments': paymentsRes.map((r) {
      final m = r.toColumnMap();
      final jenis = m['jenis_pembayaran'] as String;
      final months =
          (m['t_bulan'] as int?) ?? (m['pm_bulan'] as int?) ?? 1;
      final total = m['jumlah'] as int;
      final txFee = (m['t_admin'] as int?) ?? 4000;
      final waterCost = (m['t_air'] as int?) ?? (35000 * months);
      final lateFee = (m['t_denda'] as int?) ?? 0;
      final roomCost =
          (m['t_kamar'] as int?) ?? (total - waterCost - txFee - lateFee);
      final typeLabel = jenis == 'pemesanan_awal'
          ? 'Pemesanan Awal ($months Bulan)'
          : 'Tagihan Sewa ($months Bulan)';
      return {
        'id': m['id'].toString(),
        'tenantId': (m['penghuni_id'] ?? '').toString(),
        'tenantName': m['nama_penghuni_snapshot'],
        'roomNumber': m['nomor_kamar_snapshot'],
        'type': typeLabel,
        'months': months,
        'roomCost': roomCost,
        'waterCost': waterCost,
        'transactionFee': txFee,
        'lateFee': lateFee,
        'totalAmount': total,
        'paidAt': _iso(m['dibayar_pada'] ?? m['dibuat_pada']),
        'gatewayReference': m['id_order_gateway'],
      };
    }).toList(),
    'complaints': complaintsRes.map((r) {
      final m = r.toColumnMap();
      final dbSt = m['status'] as String;
      final appSt = dbSt == 'selesai'
          ? 'resolved'
          : (dbSt == 'diproses' ? 'inProgress' : 'submitted');
      return {
        'id': m['id'].toString(),
        'tenantId': m['penghuni_id'].toString(),
        'tenantName': m['nama_lengkap'],
        'roomNumber': m['nomor_kamar'],
        'category': m['kategori'],
        'description': m['deskripsi'],
        'attachmentName': m['url_foto'],
        'attachmentImageBase64': m['foto_data'],
        'createdAt': _iso(m['dibuat_pada']),
        'status': appSt,
        'adminNote': m['catatan_admin'],
      };
    }).toList(),
    'announcements': annRes.map((r) {
      final m = r.toColumnMap();
      final id = m['id'].toString();
      return {
        'id': id,
        'title': m['judul'],
        'content': m['isi'],
        'createdAt': _iso(m['dibuat_pada']),
        'readByTenantIds': readsByAnn[id] ?? [],
      };
    }).toList(),
    'notifications': notifRes.map((r) {
      final m = r.toColumnMap();
      final akunId = m['akun_id'].toString();
      final targetAudience = akunId == EstopaDatabase.adminAkunUuid
          ? 'ADMIN'
          : (m['penghuni_id']?.toString() ?? 'ALL_TENANTS');
      final kirimEmail = m['kirim_email'] as bool? ?? false;
      return {
        'id': m['id'].toString(),
        'targetAudience': targetAudience,
        'channel': kirimEmail ? 'SISTEM & EMAIL' : 'SISTEM',
        'title': m['judul'],
        'message': m['isi'],
        'createdAt': _iso(m['dibuat_pada']),
        'isRead': m['sudah_dibaca'] ?? false,
      };
    }).toList(),
  };
}

final RegExp _digitsOnlyRegex = RegExp(r'^[0-9]+$');
final RegExp _allSameDigitRegex = RegExp(r'^(\d)\1+$');
final RegExp _validEmailRegex = RegExp(
  r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)*\.(?:com|co\.id|ac\.id|id|net|org)$',
  caseSensitive: false,
);

String _assertValidPhone(
  dynamic raw, {
  String label = 'Nomor HP',
  bool required = true,
}) {
  final value = (raw ?? '').toString().trim();
  if (value.isEmpty) {
    if (required) {
      throw HttpApiError(400, '$label wajib diisi.');
    }
    return '';
  }
  if (!_digitsOnlyRegex.hasMatch(value)) {
    throw HttpApiError(400, '$label hanya boleh berisi angka.');
  }
  if (value.length < 11 || value.length > 13) {
    throw HttpApiError(400, '$label harus terdiri dari 11 sampai 13 digit angka.');
  }
  if (_allSameDigitRegex.hasMatch(value)) {
    throw HttpApiError(400, '$label tidak valid (jangan isi angka yang sama semua).');
  }
  return value;
}

String _assertValidEmail(dynamic raw, {bool required = true}) {
  final value = (raw ?? '').toString().trim();
  if (value.isEmpty) {
    if (required) {
      throw const HttpApiError(400, 'Email wajib diisi.');
    }
    return '';
  }
  if (value.contains(' ') || !_validEmailRegex.hasMatch(value)) {
    throw const HttpApiError(
      400,
      'Format email tidak valid (wajib ada @ dan domain seperti .com, .co.id, .ac.id, .id, .net, .org).',
    );
  }
  return value;
}

String _assertValidNik(dynamic raw, {bool required = true}) {
  final value = (raw ?? '').toString().trim();
  if (value.isEmpty) {
    if (required) {
      throw const HttpApiError(400, 'NIK KTP wajib diisi.');
    }
    return '';
  }
  if (!_digitsOnlyRegex.hasMatch(value)) {
    throw const HttpApiError(400, 'NIK KTP hanya boleh berisi angka.');
  }
  if (value.length != 16) {
    throw const HttpApiError(400, 'NIK KTP harus tepat 16 digit angka.');
  }
  if (_allSameDigitRegex.hasMatch(value)) {
    throw const HttpApiError(400, 'NIK KTP tidak valid (jangan isi angka yang sama semua).');
  }
  return value;
}

Future<Map<String, dynamic>> _createBookingHold(
  Pool<void> conn,
  Map<String, dynamic> body,
) async {
  final validPhone = _assertValidPhone(body['phone'], label: 'Nomor HP');
  final validParentPhone = _assertValidPhone(
    body['parentPhone'],
    label: 'No. HP Orang Tua',
  );
  final validEmail = _assertValidEmail(body['email']);
  final validNik = _assertValidNik(body['ktpNumber']);
  final cleanName = (body['fullName'] ?? '').toString().trim();
  if (cleanName.isEmpty) {
    throw const HttpApiError(400, 'Nama lengkap wajib diisi.');
  }

  return conn.runTx((s) async {
    final rawRoomId = body['roomId'] as String;
    final roomUuid = EstopaDatabase.ensureUuid(rawRoomId);
    final roomNumber = (body['roomNumber'] as String?) ?? '';

    final roomCheck = await s.execute(
      Sql.named('''
        SELECT id, status, nomor_kamar, harga_per_bulan
        FROM kamar
        WHERE id = @id::uuid OR nomor_kamar = @num::text
        FOR UPDATE
      '''),
      parameters: {'id': roomUuid, 'num': roomNumber},
    );
    if (roomCheck.isEmpty) {
      throw StateError('Kamar tidak ditemukan.');
    }
    final actualKamarId = roomCheck.first[0].toString();
    final status = roomCheck.first[1] as String;
    final actualRoomNumber = roomCheck.first[2] as String;
    final price = roomCheck.first[3] as int;

    if (status != 'tersedia') {
      throw StateError(
        'Kamar sedang ditahan atau sudah terisi oleh pemesan lain.',
      );
    }

    // Bersihkan sisa akun & pemesanan belum dibayar jika email/no_hp sama
    final staleAkun = await s.execute(
      Sql.named('''
        SELECT a.id, pg.kamar_id
        FROM akun a
        LEFT JOIN penghuni pg ON pg.akun_id = a.id
        WHERE (LOWER(a.email) = LOWER(@email::text) OR a.no_hp = @phone::text)
          AND (a.aktif = FALSE AND (pg.id IS NULL OR pg.status = 'menunggu_pembayaran'))
      '''),
      parameters: {'email': validEmail, 'phone': validPhone},
    );
    for (final row in staleAkun) {
      final staleAkunId = row[0].toString();
      final staleKamarId = row[1]?.toString();
      if (staleKamarId != null) {
        await s.execute(
          Sql.named('''
            UPDATE kamar
            SET status = 'tersedia', ditahan_sampai = NULL
            WHERE id = @kid::uuid AND status = 'ditahan'
          '''),
          parameters: {'kid': staleKamarId},
        );
      }
      await s.execute(
        Sql.named('DELETE FROM akun WHERE id = @aid::uuid'),
        parameters: {'aid': staleAkunId},
      );
    }

    final existingAkun = await s.execute(
      Sql.named('''
        SELECT 1 FROM akun
        WHERE LOWER(email) = LOWER(@email::text) OR no_hp = @phone::text
        LIMIT 1
      '''),
      parameters: {'email': validEmail, 'phone': validPhone},
    );
    if (existingAkun.isNotEmpty) {
      throw StateError(
        'Email atau No. HP sudah terdaftar pada akun lain. Silakan gunakan email dan No. HP berbeda.',
      );
    }

    // Selalu hitung batas waktu tahan 20 menit di sisi server (anti manipulasi timestamp)
    final expiresAt = DateTime.now().toUtc().add(const Duration(minutes: 20));
    final months = (body['months'] as num?)?.toInt() ?? 1;
    if (!const {1, 3, 6, 12}.contains(months)) {
      throw const HttpApiError(400, 'Durasi sewa harus 1, 3, 6, atau 12 bulan.');
    }
    final rawPassword = (body['password'] as String?)?.trim() ?? '';
    if (rawPassword.isEmpty) {
      throw const HttpApiError(400, 'Kata sandi akun wajib diisi.');
    }
    final storedPasswordHash = rawPassword.startsWith('sha256\$')
        ? rawPassword
        : EstopaDatabase.hashPassword(rawPassword);
    final total = price == 1 ? 1 : (price * months) + (35000 * months) + 4000;
    final holdUuid = EstopaDatabase.ensureUuid(body['id'] as String);
    final akunUuid = EstopaDatabase.ensureUuid('AKUN-HOLD-${body['id']}');
    final penghuniUuid = EstopaDatabase.ensureUuid('PG-HOLD-${body['id']}');
    final payUuid = EstopaDatabase.ensureUuid('PAY-HOLD-${body['id']}');

    await s.execute(
      Sql.named('''
        UPDATE kamar
        SET status = 'ditahan', ditahan_sampai = @exp
        WHERE id = @kid::uuid
      '''),
      parameters: {'kid': actualKamarId, 'exp': expiresAt},
    );

    await s.execute(
      Sql.named('''
        INSERT INTO akun (id, email, no_hp, password_hash, aktif)
        VALUES (@id::uuid, @email::text, @phone::text, @pwd::text, FALSE)
      '''),
      parameters: {
        'id': akunUuid,
        'email': validEmail,
        'phone': validPhone,
        'pwd': storedPasswordHash,
      },
    );

    await s.execute(
      Sql.named('''
        INSERT INTO peran_akun (id, akun_id, peran)
        VALUES (@id::uuid, @aid::uuid, 'penghuni')
        ON CONFLICT (akun_id, peran) DO NOTHING
      '''),
      parameters: {
        'id': EstopaDatabase.ensureUuid('ROLE-HOLD-${body['id']}'),
        'aid': akunUuid,
      },
    );

    await s.execute(
      Sql.named('''
        INSERT INTO penghuni (
          id, akun_id, kamar_id, riwayat_nomor_kamar, nama_lengkap, alamat_asal,
          nama_orang_tua, no_hp_orang_tua, nomor_ktp, url_ktp, ktp_data, persetujuan_ktp,
          periode_bayar_bulan, status
        ) VALUES (
          @id::uuid, @aid::uuid, @kid::uuid, @rnum::text, @name::text, @addr::text,
          @pname::text, @pphone::text, @ktp::text, @ktpFile::text, @ktpData::text, @consent::boolean,
          @months, 'menunggu_pembayaran'
        )
      '''),
      parameters: {
        'id': penghuniUuid,
        'aid': akunUuid,
        'kid': actualKamarId,
        'rnum': actualRoomNumber,
        'name': cleanName,
        'addr': (body['originAddress'] ?? '').toString().trim(),
        'pname': (body['parentName'] ?? '').toString().trim(),
        'pphone': validParentPhone,
        'ktp': validNik,
        'ktpFile': (body['ktpFileName'] ?? 'ktp.jpg').toString().trim(),
        'ktpData': body['ktpImageBase64'] as String?,
        'consent': body['ktpConsent'] ?? true,
        'months': months,
      },
    );

    await s.execute(
      Sql.named('''
        INSERT INTO pemesanan (
          id, kamar_id, penghuni_id, durasi_bulan, jumlah, status, kedaluwarsa_pada
        ) VALUES (
          @id::uuid, @kid::uuid, @pid::uuid, @months, @total, 'menunggu', @exp
        )
      '''),
      parameters: {
        'id': holdUuid,
        'kid': actualKamarId,
        'pid': penghuniUuid,
        'months': months,
        'total': total,
        'exp': expiresAt,
      },
    );

    await s.execute(
      Sql.named('''
        INSERT INTO pembayaran (
          id, pemesanan_id, tagihan_id, penghuni_id,
          nama_penghuni_snapshot, nomor_kamar_snapshot,
          jenis_pembayaran, jumlah, id_order_gateway, qr_code_url, status
        ) VALUES (
          @id::uuid, @pmid::uuid, NULL, @pid::uuid,
          @name, @rnum, 'pemesanan_awal', @total, @ord, @qr, 'menunggu'
        )
      '''),
      parameters: {
        'id': payUuid,
        'pmid': holdUuid,
        'pid': penghuniUuid,
        'name': body['fullName'],
        'rnum': actualRoomNumber,
        'total': total,
        'ord': 'ORD-BOOK-${DateTime.now().microsecondsSinceEpoch}',
        'qr': body['qrPayload'] ?? 'QRIS-BOOKING-ESTOPA',
      },
    );

    return {'status': 'held', 'id': holdUuid};
  });
}

Future<void> _expireBookingHold(
  Pool<void> conn,
  String rawHoldId, {
  bool allowForce = false,
}) async {
  await conn.runTx((s) async {
    final holdUuid = EstopaDatabase.ensureUuid(rawHoldId);
    final res = await s.execute(
      Sql.named('''
        SELECT pm.id, pm.kamar_id, pm.status, pg.akun_id, pm.kedaluwarsa_pada
        FROM pemesanan pm
        JOIN penghuni pg ON pg.id = pm.penghuni_id
        WHERE pm.id = @id::uuid
        FOR UPDATE
      '''),
      parameters: {'id': holdUuid},
    );
    if (res.isEmpty) return;
    final kamarId = res.first[1].toString();
    final status = res.first[2] as String;
    final akunId = res.first[3].toString();
    final expiresAt = res.first[4] as DateTime;
    if (status == 'dibayar') return;
    if (!allowForce && expiresAt.isAfter(DateTime.now().toUtc())) {
      throw const HttpApiError(
        HttpStatus.forbidden,
        'Pemesanan masih dalam masa tahan 20 menit.',
      );
    }

    await s.execute(
      Sql.named('''
        UPDATE kamar
        SET status = 'tersedia', ditahan_sampai = NULL
        WHERE id = @kid::uuid AND status = 'ditahan'
      '''),
      parameters: {'kid': kamarId},
    );
    await s.execute(
      Sql.named('DELETE FROM pemesanan WHERE id = @id::uuid'),
      parameters: {'id': holdUuid},
    );
    await s.execute(
      Sql.named('DELETE FROM akun WHERE id = @aid::uuid'),
      parameters: {'aid': akunId},
    );
  });
}

Future<Map<String, dynamic>> _completeBookingPayment(
  Pool<void> conn,
  EstopaEmailService emailService,
  String rawHoldId, {
  String? plainPassword,
  bool skipEmail = false,
}) async {
  final holdUuid = EstopaDatabase.ensureUuid(rawHoldId);
  Map<String, dynamic>? emailPayload;

  final txResult = await conn.runTx((s) async {
    final webhookKey = 'BOOKING:$holdUuid';
    final dup = await s.execute(
      Sql.named(
        'INSERT INTO webhook_terproses (kunci_webhook) VALUES (@k) ON CONFLICT DO NOTHING RETURNING kunci_webhook',
      ),
      parameters: {'k': webhookKey},
    );
    if (dup.isEmpty) {
      return {'status': 'ignored_duplicate'};
    }

    final holdRes = await s.execute(
      Sql.named('''
        SELECT pm.*, k.nomor_kamar, k.harga_per_bulan,
               pg.id AS penghuni_id, pg.akun_id, pg.nama_lengkap,
               a.email, a.no_hp
        FROM pemesanan pm
        JOIN kamar k ON k.id = pm.kamar_id
        JOIN penghuni pg ON pg.id = pm.penghuni_id
        JOIN akun a ON a.id = pg.akun_id
        WHERE pm.id = @id::uuid
        FOR UPDATE
      '''),
      parameters: {'id': holdUuid},
    );
    if (holdRes.isEmpty) {
      throw StateError('Pemesanan tidak ditemukan atau sudah kedaluwarsa.');
    }
    final h = holdRes.first.toColumnMap();
    final now = DateTime.now().toUtc();
    final today = _dateOnly(now);
    final months = h['durasi_bulan'] as int;
    final price = h['harga_per_bulan'] as int;
    final isTestRp1 = price == 1;
    final roomCost = isTestRp1 ? 1 : price * months;
    final waterCost = isTestRp1 ? 0 : 35000 * months;
    final txFee = isTestRp1 ? 0 : 4000;
    final total = roomCost + waterCost + txFee;
    final leaseEnd = _dateOnly(now.add(Duration(days: 30 * months)));
    final nextEnd = _dateOnly(leaseEnd.add(const Duration(days: 30)));
    final penghuniId = h['penghuni_id'].toString();
    final akunId = h['akun_id'].toString();
    final kamarId = h['kamar_id'].toString();
    final roomNumber = h['nomor_kamar'] as String;
    final fullName = h['nama_lengkap'] as String;

    emailPayload = {
      'fullName': fullName,
      'email': h['email'] as String,
      'phone': h['no_hp'] as String,
      'roomNumber': roomNumber,
      'months': months,
      'roomCost': roomCost,
      'waterCost': waterCost,
      'transactionFee': txFee,
      'totalAmount': total,
    };

    await s.execute(
      Sql.named('UPDATE akun SET aktif = TRUE WHERE id = @aid::uuid'),
      parameters: {'aid': akunId},
    );

    await s.execute(
      Sql.named('''
        UPDATE penghuni
        SET status = 'aktif', tanggal_masuk = @masuk, dibayar_sampai = @sampai,
            periode_bayar_bulan = @months
        WHERE id = @pid::uuid
      '''),
      parameters: {
        'pid': penghuniId,
        'masuk': today,
        'sampai': leaseEnd,
        'months': months,
      },
    );

    await s.execute(
      Sql.named('''
        UPDATE kamar
        SET status = 'terisi', ditahan_sampai = NULL
        WHERE id = @kid::uuid
      '''),
      parameters: {'kid': kamarId},
    );

    await s.execute(
      Sql.named('''
        UPDATE pemesanan
        SET status = 'dibayar', dibayar_pada = @now
        WHERE id = @pmid::uuid
      '''),
      parameters: {'pmid': holdUuid, 'now': now},
    );

    await s.execute(
      Sql.named('''
        UPDATE pembayaran
        SET status = 'berhasil', dibayar_pada = @now
        WHERE pemesanan_id = @pmid::uuid
      '''),
      parameters: {'pmid': holdUuid, 'now': now},
    );

    // Jadwalkan tagihan periode berikutnya di akhir masa sewa
    await s.execute(
      Sql.named('''
        INSERT INTO tagihan (
          id, penghuni_id, nama_penghuni_snapshot, nomor_kamar_snapshot,
          periode_bulan, periode_mulai, periode_selesai, jatuh_tempo,
          biaya_kamar, biaya_air, biaya_admin, denda, jumlah_hari_terlambat,
          total_tagihan, status
        ) VALUES (
          @id::uuid, @pid::uuid, @name, @rnum,
          1, @mulai, @selesai, @tempo,
          @bKamar, @bAir, @bAdmin, 0, 0,
          @totalTagihan, 'belum_dibayar'
        )
        ON CONFLICT (penghuni_id, periode_mulai) DO NOTHING
      '''),
      parameters: {
        'id': EstopaDatabase.ensureUuid(
          'INV-${now.microsecondsSinceEpoch}',
        ),
        'pid': penghuniId,
        'name': fullName,
        'rnum': roomNumber,
        'mulai': leaseEnd,
        'selesai': nextEnd,
        'tempo': leaseEnd,
        'bKamar': price,
        'bAir': isTestRp1 ? 0 : 35000,
        'bAdmin': isTestRp1 ? 0 : 4000,
        'totalTagihan': isTestRp1 ? 1 : price + 35000 + 4000,
      },
    );

    await s.execute(
      Sql.named('''
        INSERT INTO notifikasi (id, akun_id, judul, isi, tipe, kirim_email)
        VALUES
          (@n1::uuid, @aid::uuid, 'Pembayaran Berhasil & Akun Estopa Kos Aktif', @m1, 'pembayaran', TRUE),
          (@n2::uuid, @adm::uuid, @t2, @m2, 'pembayaran', TRUE)
      '''),
      parameters: {
        'n1': EstopaDatabase.ensureUuid('NTF-EML-${now.microsecondsSinceEpoch}'),
        'aid': akunId,
        'm1':
            'Selamat datang di Estopa Kos! Pembayaran Kamar $roomNumber telah lunas. Akun Anda aktif.',
        'n2': EstopaDatabase.ensureUuid('NTF-ADM-${now.microsecondsSinceEpoch}'),
        'adm': EstopaDatabase.adminAkunUuid,
        't2': 'Dana Masuk Pemesanan Kamar Baru (Kamar $roomNumber)',
        'm2':
            '$fullName telah memesan dan melunasi Kamar $roomNumber ($months bulan).',
      },
    );

    return {'status': 'paid', 'tenantId': penghuniId};
  });

  if (!skipEmail && emailPayload != null) {
    final delivery = await emailService.sendWelcomeBookingEmail(
      fullName: emailPayload!['fullName'] as String,
      email: emailPayload!['email'] as String,
      phone: emailPayload!['phone'] as String,
      roomNumber: emailPayload!['roomNumber'] as String,
      months: emailPayload!['months'] as int,
      roomCost: emailPayload!['roomCost'] as int,
      waterCost: emailPayload!['waterCost'] as int,
      transactionFee: emailPayload!['transactionFee'] as int,
      totalAmount: emailPayload!['totalAmount'] as int,
      plainPassword: plainPassword,
    );
    return {
      ...txResult,
      'emailDelivery': delivery.toJson(),
    };
  }
  return txResult;
}

Future<Map<String, dynamic>?> _findOpenInvoiceForAction(
  TxSession s,
  String rawInvoiceId, {
  String? roomNumber,
  String? ownerPenghuniId,
}) async {
  final invUuid = EstopaDatabase.ensureUuid(rawInvoiceId);
  final byId = await s.execute(
    Sql.named('''
      SELECT t.*, pg.akun_id
      FROM tagihan t
      JOIN penghuni pg ON pg.id = t.penghuni_id
      WHERE t.id = @id::uuid
      FOR UPDATE OF t
    '''),
    parameters: {'id': invUuid},
  );
  if (byId.isNotEmpty) {
    final row = byId.first.toColumnMap();
    if (ownerPenghuniId != null &&
        row['penghuni_id'].toString() != ownerPenghuniId) {
      throw const HttpApiError(
        HttpStatus.forbidden,
        'Akses ditolak: tagihan ini bukan milik akun Anda.',
      );
    }
    return row;
  }
  if (roomNumber != null && roomNumber.trim().isNotEmpty) {
    final byRoom = await s.execute(
      Sql.named('''
        SELECT t.*, pg.akun_id
        FROM tagihan t
        JOIN penghuni pg ON pg.id = t.penghuni_id
        WHERE t.nomor_kamar_snapshot = @rnum
          AND t.status <> 'lunas'
        ORDER BY t.dibuat_pada DESC
        LIMIT 1
        FOR UPDATE OF t
      '''),
      parameters: {'rnum': roomNumber.trim()},
    );
    if (byRoom.isNotEmpty) {
      final row = byRoom.first.toColumnMap();
      if (ownerPenghuniId != null &&
          row['penghuni_id'].toString() != ownerPenghuniId) {
        throw const HttpApiError(
          HttpStatus.forbidden,
          'Akses ditolak: tagihan kamar ini bukan milik akun Anda.',
        );
      }
      return row;
    }
  }
  return null;
}

Future<void> _updateInvoiceMonths(
  Pool<void> conn,
  String rawInvoiceId,
  int months, {
  String? roomNumber,
  String? ownerPenghuniId,
}) async {
  await conn.runTx((s) async {
    final m = await _findOpenInvoiceForAction(
      s,
      rawInvoiceId,
      roomNumber: roomNumber,
      ownerPenghuniId: ownerPenghuniId,
    );
    if (m == null) return;
    final invUuid = m['id'].toString();
    final oldMonths = (m['periode_bulan'] as int?) ?? 1;
    final oldRoomCost = (m['biaya_kamar'] as int?) ?? 0;
    final isTestRp1 = oldRoomCost == 1 && ((m['biaya_air'] as int?) ?? 0) == 0;
    final pricePerMonth = isTestRp1
        ? 1
        : (oldMonths > 0 ? (oldRoomCost ~/ oldMonths) : oldRoomCost);
    final newRoomCost = isTestRp1 ? 1 : pricePerMonth * months;
    final newWater = isTestRp1 ? 0 : 35000 * months;
    final adminFee = isTestRp1 ? 0 : ((m['biaya_admin'] as int?) ?? 4000);
    final lateDays = (m['jumlah_hari_terlambat'] as int?) ?? 0;
    final isOverdue = m['status'] == 'terlambat';
    // Denda dikali durasi periode yang dipilih (1 / 3 / 6 / 12 bulan)
    final newDenda = (isOverdue && lateDays > 0)
        ? (lateDays * 50000 * months)
        : 0;
    final newTotal = newRoomCost + newWater + adminFee + newDenda;
    final mulai = m['periode_mulai'] as DateTime;
    final selesai = _dateOnly(mulai.add(Duration(days: 30 * months)));

    await s.execute(
      Sql.named('''
        UPDATE tagihan
        SET periode_bulan = @m, periode_selesai = @selesai,
            biaya_kamar = @bk, biaya_air = @ba, denda = @denda,
            total_tagihan = @tot
        WHERE id = @id::uuid
      '''),
      parameters: {
        'id': invUuid,
        'm': months,
        'selesai': selesai,
        'bk': newRoomCost,
        'ba': newWater,
        'denda': newDenda,
        'tot': newTotal,
      },
    );
  });
}

Future<void> _generateInvoiceQr(
  Pool<void> conn, {
  required String invoiceId,
  required String qrCode,
  required DateTime expiresAt,
  String? roomNumber,
  String? ownerPenghuniId,
}) async {
  await conn.runTx((s) async {
    final inv = await _findOpenInvoiceForAction(
      s,
      invoiceId,
      roomNumber: roomNumber,
      ownerPenghuniId: ownerPenghuniId,
    );
    if (inv == null) return;
    final invUuid = inv['id'].toString();

    await s.execute(
      Sql.named(
        'UPDATE tagihan SET qr_kedaluwarsa_pada = @exp WHERE id = @id::uuid',
      ),
      parameters: {'id': invUuid, 'exp': expiresAt},
    );

    await s.execute(
      Sql.named('''
        DELETE FROM pembayaran
        WHERE tagihan_id = @id::uuid AND status = 'menunggu'
      '''),
      parameters: {'id': invUuid},
    );

    await s.execute(
      Sql.named('''
        INSERT INTO pembayaran (
          id, pemesanan_id, tagihan_id, penghuni_id,
          nama_penghuni_snapshot, nomor_kamar_snapshot,
          jenis_pembayaran, jumlah, id_order_gateway, qr_code_url, status
        ) VALUES (
          @id::uuid, NULL, @tid::uuid, @pid::uuid,
          @name, @rnum, 'tagihan_rutin', @tot, @ord, @qr, 'menunggu'
        )
      '''),
      parameters: {
        'id': EstopaDatabase.ensureUuid(
          'PAY-WAIT-${DateTime.now().microsecondsSinceEpoch}',
        ),
        'tid': invUuid,
        'pid': inv['penghuni_id'].toString(),
        'name': inv['nama_penghuni_snapshot'],
        'rnum': inv['nomor_kamar_snapshot'],
        'tot': inv['total_tagihan'],
        'ord': 'ORD-INV-${DateTime.now().microsecondsSinceEpoch}',
        'qr': qrCode,
      },
    );
  });
}

Future<void> _simulateLateDay(
  Pool<void> conn,
  String rawInvoiceId, {
  String? roomNumber,
  String? ownerPenghuniId,
}) async {
  await conn.runTx((s) async {
    final inv = await _findOpenInvoiceForAction(
      s,
      rawInvoiceId,
      roomNumber: roomNumber,
      ownerPenghuniId: ownerPenghuniId,
    );
    if (inv == null) return;
    final invUuid = inv['id'].toString();
    if (inv['status'] == 'lunas') return;

    final periodeBulan = ((inv['periode_bulan'] as int?) ?? 1).clamp(1, 12);
    final newLateDays = ((inv['jumlah_hari_terlambat'] as int?) ?? 0) + 1;
    // Denda dikali durasi periode tagihan (1 / 3 / 6 / 12 bulan)
    final newDenda = newLateDays * 50000 * periodeBulan;
    final dailyFine = 50000 * periodeBulan;
    final biayaKamar = inv['biaya_kamar'] as int;
    final biayaAir = inv['biaya_air'] as int;
    final biayaAdmin = inv['biaya_admin'] as int;
    final newTotal = biayaKamar + biayaAir + biayaAdmin + newDenda;
    final newDue =
        _dateOnly(DateTime.now().toUtc().subtract(Duration(days: newLateDays)));

    await s.execute(
      Sql.named('''
        UPDATE tagihan
        SET status = 'terlambat', jumlah_hari_terlambat = @ld,
            denda = @denda, total_tagihan = @tot,
            jatuh_tempo = @due, qr_kedaluwarsa_pada = NULL
        WHERE id = @id::uuid
      '''),
      parameters: {
        'id': invUuid,
        'ld': newLateDays,
        'denda': newDenda,
        'tot': newTotal,
        'due': newDue,
      },
    );

    await s.execute(
      Sql.named('''
        DELETE FROM pembayaran
        WHERE tagihan_id = @id::uuid AND status = 'menunggu'
      '''),
      parameters: {'id': invUuid},
    );

    await s.execute(
      Sql.named('''
        INSERT INTO notifikasi (id, akun_id, judul, isi, tipe, kirim_email)
        VALUES (@id::uuid, @aid::uuid, @title::text, @msg::text, 'tagihan', TRUE)
      '''),
      parameters: {
        'id': EstopaDatabase.ensureUuid(
          'NTF-LATE-${DateTime.now().microsecondsSinceEpoch}',
        ),
        'aid': inv['akun_id'].toString(),
        'title':
            'Peringatan Keterlambatan Hari ke-$newLateDays (+Rp$dailyFine/hari)',
        'msg':
            'Tagihan Kamar ${inv['nomor_kamar_snapshot']} ($periodeBulan bln) terlambat $newLateDays hari. Denda Rp$newDenda.',
      },
    );
  });
}

Future<void> _payInvoice(
  Pool<void> conn,
  String rawInvoiceId, {
  String? roomNumber,
}) async {
  await conn.runTx((s) async {
    final inv = await _findOpenInvoiceForAction(
      s,
      rawInvoiceId,
      roomNumber: roomNumber,
    );
    if (inv == null) return;
    final invUuid = inv['id'].toString();
    final webhookKey = 'INVOICE:$invUuid';
    final dup = await s.execute(
      Sql.named(
        'INSERT INTO webhook_terproses (kunci_webhook) VALUES (@k) ON CONFLICT DO NOTHING RETURNING kunci_webhook',
      ),
      parameters: {'k': webhookKey},
    );
    if (dup.isEmpty) return;
    if (inv['status'] == 'lunas') return;

    final now = DateTime.now().toUtc();
    final months = inv['periode_bulan'] as int;
    final biayaKamar = inv['biaya_kamar'] as int;
    final pricePerMonth = months > 0 ? (biayaKamar ~/ months) : biayaKamar;
    final total = inv['total_tagihan'] as int;
    final penghuniId = inv['penghuni_id'].toString();

    await s.execute(
      Sql.named('''
        UPDATE tagihan
        SET status = 'lunas', dibayar_pada = @now, qr_kedaluwarsa_pada = NULL
        WHERE id = @id::uuid
      '''),
      parameters: {'id': invUuid, 'now': now},
    );

    final existingWait = await s.execute(
      Sql.named('''
        UPDATE pembayaran
        SET status = 'berhasil', jumlah = @tot, dibayar_pada = @now
        WHERE tagihan_id = @id::uuid AND status = 'menunggu'
        RETURNING id
      '''),
      parameters: {'id': invUuid, 'tot': total, 'now': now},
    );

    if (existingWait.isEmpty) {
      await s.execute(
        Sql.named('''
          INSERT INTO pembayaran (
            id, pemesanan_id, tagihan_id, penghuni_id,
            nama_penghuni_snapshot, nomor_kamar_snapshot,
            jenis_pembayaran, jumlah, id_order_gateway, qr_code_url, status, dibayar_pada
          ) VALUES (
            @id::uuid, NULL, @tid::uuid, @pid::uuid,
            @name, @rnum, 'tagihan_rutin', @tot, @ord, 'QRIS-INV-PAID', 'berhasil', @now
          )
        '''),
        parameters: {
          'id': EstopaDatabase.ensureUuid(
            'PAY-${now.microsecondsSinceEpoch}',
          ),
          'tid': invUuid,
          'pid': penghuniId,
          'name': inv['nama_penghuni_snapshot'],
          'rnum': inv['nomor_kamar_snapshot'],
          'tot': total,
          'ord': 'GW-QRIS-${now.microsecondsSinceEpoch.toString().substring(7)}',
          'now': now,
        },
      );
    }

    final oldSelesai = inv['periode_selesai'] as DateTime;
    final nextMulai = _dateOnly(oldSelesai);
    final nextSelesai = _dateOnly(nextMulai.add(const Duration(days: 30)));

    await s.execute(
      Sql.named('''
        UPDATE penghuni SET dibayar_sampai = @next WHERE id = @pid::uuid
      '''),
      parameters: {'next': nextMulai, 'pid': penghuniId},
    );

    await s.execute(
      Sql.named('''
        INSERT INTO tagihan (
          id, penghuni_id, nama_penghuni_snapshot, nomor_kamar_snapshot,
          periode_bulan, periode_mulai, periode_selesai, jatuh_tempo,
          biaya_kamar, biaya_air, biaya_admin, denda, jumlah_hari_terlambat,
          total_tagihan, status
        ) VALUES (
          @id::uuid, @pid::uuid, @name, @rnum,
          1, @mulai, @selesai, @tempo,
          @bk, 35000, 4000, 0, 0,
          @tot, 'belum_dibayar'
        )
        ON CONFLICT (penghuni_id, periode_mulai) DO NOTHING
      '''),
      parameters: {
        'id': EstopaDatabase.ensureUuid(
          'INV-NEXT-${now.microsecondsSinceEpoch}',
        ),
        'pid': penghuniId,
        'name': inv['nama_penghuni_snapshot'],
        'rnum': inv['nomor_kamar_snapshot'],
        'mulai': nextMulai,
        'selesai': nextSelesai,
        'tempo': nextMulai,
        'bk': pricePerMonth,
        'tot': pricePerMonth + 35000 + 4000,
      },
    );
  });
}

Future<int> _triggerReminders(Pool<void> conn) async {
  int sent = 0;
  final res = await conn.execute('''
    SELECT t.*, pg.akun_id
    FROM tagihan t
    JOIN penghuni pg ON pg.id = t.penghuni_id
    WHERE t.status IN ('belum_dibayar', 'terlambat')
  ''');
  for (final r in res) {
    final inv = r.toColumnMap();
    final reminders = _decodeStringList(inv['pengingat_terkirim']);
    final label = inv['status'] == 'terlambat'
        ? 'Denda Hari ke-${inv['jumlah_hari_terlambat']}'
        : 'Pengingat H-1';
    if (!reminders.contains(label)) {
      reminders.add(label);
      sent++;
      await conn.execute(
        Sql.named(
          'UPDATE tagihan SET pengingat_terkirim = @rem::jsonb WHERE id = @id::uuid',
        ),
        parameters: {
          'id': inv['id'].toString(),
          'rem': jsonEncode(reminders),
        },
      );
      await conn.execute(
        Sql.named('''
          INSERT INTO notifikasi (id, akun_id, judul, isi, tipe, kirim_email)
          VALUES (@id::uuid, @aid::uuid, @title, @msg, 'tagihan', TRUE)
        '''),
        parameters: {
          'id': EstopaDatabase.ensureUuid(
            'NTF-REM-${DateTime.now().microsecondsSinceEpoch}-$sent',
          ),
          'aid': inv['akun_id'].toString(),
          'title': 'Pengingat Tagihan Otomatis ($label)',
          'msg':
              'Halo ${inv['nama_penghuni_snapshot']}, mohon segera menyelesaikan tagihan Kamar ${inv['nomor_kamar_snapshot']}.',
        },
      );
    }
  }
  return sent;
}

Future<void> _vacateRoom(Pool<void> conn, String rawRoomId) async {
  final roomUuid = EstopaDatabase.ensureUuid(rawRoomId);
  await conn.runTx((s) async {
    final res = await s.execute(
      Sql.named('''
        SELECT k.id, k.nomor_kamar, pg.id AS penghuni_id, pg.akun_id
        FROM kamar k
        LEFT JOIN penghuni pg ON pg.kamar_id = k.id AND pg.status = 'aktif'
        WHERE k.id = @id::uuid
        FOR UPDATE OF k
      '''),
      parameters: {'id': roomUuid},
    );
    if (res.isEmpty) return;
    final kamarId = res.first[0].toString();
    final roomNum = res.first[1] as String;
    final penghuniId = res.first[2]?.toString();
    final akunId = res.first[3]?.toString();
    final today = _dateOnly(DateTime.now().toUtc());

    if (penghuniId != null && akunId != null) {
      // Bebaskan email & no_hp asli agar bisa dipakai mendaftar lagi tanpa melanggar PK UUID / FK riwayat
      final shortUid = akunId.replaceAll('-', '').substring(0, 12);
      final anonEmail = 'nonaktif-$shortUid@arsip.local';
      final anonPhone = 'NONAKTIF-$shortUid';

      await s.execute(
        Sql.named('''
          UPDATE akun
          SET aktif = FALSE,
              email = @anonEmail::text,
              no_hp = @anonPhone::text,
              password_hash = 'REVOKED'
          WHERE id = @aid::uuid
        '''),
        parameters: {
          'aid': akunId,
          'anonEmail': anonEmail,
          'anonPhone': anonPhone,
        },
      );
      // Hapus foto KTP & seluruh data pribadi sensitif; pertahankan nama & info kamar sebelumnya saja
      await s.execute(
        Sql.named('''
          UPDATE penghuni
          SET status = 'nonaktif',
              kamar_id = NULL,
              riwayat_nomor_kamar = @snap::text,
              tanggal_keluar = @keluar,
              alamat_asal = '-',
              nama_orang_tua = '-',
              no_hp_orang_tua = '-',
              nomor_ktp = '-',
              url_ktp = 'DIHAPUS (Privasi)',
              ktp_data = NULL,
              persetujuan_ktp = FALSE
          WHERE id = @pid::uuid
        '''),
        parameters: {
          'pid': penghuniId,
          'snap': '$roomNum (Sudah Keluar)',
          'keluar': today,
        },
      );
      await s.execute(
        Sql.named('''
          DELETE FROM tagihan
          WHERE penghuni_id = @pid::uuid AND status <> 'lunas'
        '''),
        parameters: {'pid': penghuniId},
      );
    }

    await s.execute(
      Sql.named('''
        UPDATE kamar
        SET status = 'tersedia', ditahan_sampai = NULL
        WHERE id = @kid::uuid
      '''),
      parameters: {'kid': kamarId},
    );
  });
}

Future<void> _addTenantByAdmin(
  Pool<void> conn,
  Map<String, dynamic> body,
) async {
  final validPhone = _assertValidPhone(body['phone'], label: 'Nomor HP');
  final validParentPhone = _assertValidPhone(
    body['parentPhone'],
    label: 'HP Orang Tua',
    required: false,
  );
  final validEmail = _assertValidEmail(body['email']);
  final validNik = _assertValidNik(body['ktpNumber']);
  await conn.runTx((s) async {
    final now = DateTime.now().toUtc();
    final today = _dateOnly(now);
    final leaseEnd = _dateOnly(DateTime.parse(body['leaseEndDate'] as String));
    final nextEnd = _dateOnly(leaseEnd.add(const Duration(days: 30)));
    final penghuniUuid = EstopaDatabase.ensureUuid(body['id'] as String);
    final akunUuid = EstopaDatabase.ensureUuid('AKUN-${body['id']}');
    final roomUuid = EstopaDatabase.ensureUuid(body['roomId'] as String);
    final months = (body['months'] as int?) ?? 1;
    final price = (body['roomPricePerMonth'] as int?) ?? 950000;

    await s.execute(
      Sql.named('''
        INSERT INTO akun (id, email, no_hp, password_hash, aktif)
        VALUES (@id::uuid, @email::text, @phone::text, @pwd::text, TRUE)
      '''),
      parameters: {
        'id': akunUuid,
        'email': validEmail,
        'phone': validPhone,
        'pwd': body['passwordHash'],
      },
    );

    await s.execute(
      Sql.named('''
        INSERT INTO peran_akun (id, akun_id, peran)
        VALUES (@id::uuid, @aid::uuid, 'penghuni')
        ON CONFLICT (akun_id, peran) DO NOTHING
      '''),
      parameters: {
        'id': EstopaDatabase.ensureUuid('ROLE-${body['id']}'),
        'aid': akunUuid,
      },
    );

    await s.execute(
      Sql.named('''
        INSERT INTO penghuni (
          id, akun_id, kamar_id, riwayat_nomor_kamar, nama_lengkap, alamat_asal,
          nama_orang_tua, no_hp_orang_tua, nomor_ktp, url_ktp, ktp_data, persetujuan_ktp,
          tanggal_masuk, periode_bayar_bulan, dibayar_sampai, status
        ) VALUES (
          @id::uuid, @aid::uuid, @kid::uuid, @rnum::text, @name::text, @addr::text,
          @pname::text, @pphone::text, @ktp::text, @ktpFile::text, @ktpData::text, TRUE,
          @masuk, @months, @sampai, 'aktif'
        )
      '''),
      parameters: {
        'id': penghuniUuid,
        'aid': akunUuid,
        'kid': roomUuid,
        'rnum': (body['roomNumber'] ?? '').toString(),
        'name': (body['fullName'] ?? '').toString().trim(),
        'addr': (body['originAddress'] ?? '').toString().trim(),
        'pname': (body['parentName'] ?? '').toString().trim(),
        'pphone': validParentPhone,
        'ktp': validNik,
        'ktpFile': (body['ktpFileName'] ?? 'ktp_admin.jpg').toString(),
        'ktpData': body['ktpImageBase64'] as String?,
        'masuk': today,
        'months': months,
        'sampai': leaseEnd,
      },
    );

    await s.execute(
      Sql.named('''
        UPDATE kamar
        SET status = 'terisi', ditahan_sampai = NULL
        WHERE id = @kid::uuid
      '''),
      parameters: {'kid': roomUuid},
    );

    await s.execute(
      Sql.named('''
        INSERT INTO tagihan (
          id, penghuni_id, nama_penghuni_snapshot, nomor_kamar_snapshot,
          periode_bulan, periode_mulai, periode_selesai, jatuh_tempo,
          biaya_kamar, biaya_air, biaya_admin, denda, jumlah_hari_terlambat,
          total_tagihan, status
        ) VALUES (
          @id::uuid, @pid::uuid, @name, @rnum,
          @months, @mulai, @selesai, @tempo,
          @bk, @ba, 4000, 0, 0,
          @tot, 'belum_dibayar'
        )
        ON CONFLICT (penghuni_id, periode_mulai) DO NOTHING
      '''),
      parameters: {
        'id': EstopaDatabase.ensureUuid(
          'INV-ADM-${now.microsecondsSinceEpoch}',
        ),
        'pid': penghuniUuid,
        'name': body['fullName'],
        'rnum': body['roomNumber'],
        'months': months,
        'mulai': leaseEnd,
        'selesai': nextEnd,
        'tempo': leaseEnd,
        'bk': price * months,
        'ba': 35000 * months,
        'tot': (price * months) + (35000 * months) + 4000,
      },
    );
  });
}

Future<void> _updateTenantByAdmin(
  Pool<void> conn,
  Map<String, dynamic> body,
) async {
  final validPhone = _assertValidPhone(body['phone'], label: 'Nomor HP');
  final validParentPhone = _assertValidPhone(
    body['parentPhone'],
    label: 'HP Orang Tua',
    required: false,
  );
  final validEmail = _assertValidEmail(body['email']);
  final validNik = _assertValidNik(body['ktpNumber']);
  final penghuniUuid = EstopaDatabase.ensureUuid(body['id'] as String);
  await conn.runTx((s) async {
    final res = await s.execute(
      Sql.named('SELECT akun_id, status FROM penghuni WHERE id = @id::uuid'),
      parameters: {'id': penghuniUuid},
    );
    if (res.isEmpty) return;
    if (res.first[1]?.toString() == 'nonaktif') {
      throw const HttpApiError(
        400,
        'Data penghuni nonaktif bersifat arsip privasi dan tidak dapat diubah.',
      );
    }
    final akunId = res.first[0].toString();

    await s.execute(
      Sql.named('''
        UPDATE akun
        SET email = @email::text, no_hp = @phone::text
        WHERE id = @aid::uuid
      '''),
      parameters: {
        'aid': akunId,
        'email': validEmail,
        'phone': validPhone,
      },
    );

    await s.execute(
      Sql.named('''
        UPDATE penghuni
        SET nama_lengkap = @name::text, alamat_asal = @addr::text,
            nama_orang_tua = @pname::text, no_hp_orang_tua = @pphone::text,
            nomor_ktp = @ktp::text
        WHERE id = @pid::uuid
      '''),
      parameters: {
        'pid': penghuniUuid,
        'name': (body['fullName'] ?? '').toString().trim(),
        'addr': (body['originAddress'] ?? '').toString().trim(),
        'pname': (body['parentName'] ?? '').toString().trim(),
        'pphone': validParentPhone,
        'ktp': validNik,
      },
    );
  });
}

Future<void> _resetTenantPassword(
  Pool<void> conn, {
  required String tenantId,
  required String passwordHash,
}) async {
  final penghuniUuid = EstopaDatabase.ensureUuid(tenantId);
  await conn.runTx((s) async {
    final res = await s.execute(
      Sql.named('''
        SELECT a.id, a.email
        FROM penghuni pg
        JOIN akun a ON a.id = pg.akun_id
        WHERE pg.id = @pid::uuid
      '''),
      parameters: {'pid': penghuniUuid},
    );
    if (res.isEmpty) return;
    final akunId = res.first[0].toString();
    final email = res.first[1] as String;

    await s.execute(
      Sql.named(
        'UPDATE akun SET password_hash = @pwd WHERE id = @aid::uuid',
      ),
      parameters: {'aid': akunId, 'pwd': passwordHash},
    );

    await s.execute(
      Sql.named('''
        INSERT INTO riwayat_reset_sandi (id, akun_id, email_akun_snapshot, direset_oleh)
        VALUES (@id::uuid, @aid::uuid, @email, @adm::uuid)
      '''),
      parameters: {
        'id': EstopaDatabase.ensureUuid(
          'RST-${DateTime.now().microsecondsSinceEpoch}',
        ),
        'aid': akunId,
        'email': email,
        'adm': EstopaDatabase.adminAkunUuid,
      },
    );

    await s.execute(
      Sql.named('''
        INSERT INTO notifikasi (id, akun_id, judul, isi, tipe, kirim_email)
        VALUES (@id::uuid, @aid::uuid, 'Kata Sandi Direset oleh Admin',
          'Kata sandi akun Estopa Kos Anda telah direset oleh Admin sesuai permintaan.',
          'sistem', TRUE)
      '''),
      parameters: {
        'id': EstopaDatabase.ensureUuid(
          'NTF-PWD-${DateTime.now().microsecondsSinceEpoch}',
        ),
        'aid': akunId,
      },
    );
  });
}

Future<void> _createComplaint(
  Pool<void> conn,
  Map<String, dynamic> body,
) async {
  final penghuniUuid = EstopaDatabase.ensureUuid(body['tenantId'] as String);
  await conn.runTx((s) async {
    final pgRes = await s.execute(
      Sql.named('SELECT kamar_id FROM penghuni WHERE id = @pid::uuid'),
      parameters: {'pid': penghuniUuid},
    );
    final kamarId = pgRes.isNotEmpty ? pgRes.first[0]?.toString() : null;

    await s.execute(
      Sql.named('''
        INSERT INTO keluhan (
          id, penghuni_id, kamar_id, kategori, deskripsi, url_foto, foto_data, status, dibuat_pada
        ) VALUES (
          @id::uuid, @pid::uuid, @kid::uuid, @cat::text, @desc::text, @att::text, @fotoData::text, 'diajukan', @dt
        )
      '''),
      parameters: {
        'id': EstopaDatabase.ensureUuid(body['id'] as String),
        'pid': penghuniUuid,
        'kid': kamarId,
        'cat': body['category']?.toString() ?? 'Lainnya',
        'desc': body['description']?.toString() ?? '',
        'att': body['attachmentName']?.toString(),
        'fotoData': body['attachmentImageBase64']?.toString(),
        'dt': DateTime.parse(body['createdAt'] as String).toUtc(),
      },
    );

    await s.execute(
      Sql.named('''
        INSERT INTO notifikasi (id, akun_id, judul, isi, tipe, kirim_email)
        VALUES (@id::uuid, @adm::uuid, @title, @msg, 'keluhan', TRUE)
      '''),
      parameters: {
        'id': EstopaDatabase.ensureUuid(
          'NTF-CMP-${DateTime.now().microsecondsSinceEpoch}',
        ),
        'adm': EstopaDatabase.adminAkunUuid,
        'title':
            'Keluhan Baru Kamar ${body['roomNumber']} (${body['category']})',
        'msg': '${body['tenantName']}: ${body['description']}',
      },
    );
  });
}

Future<void> _updateComplaintStatus(
  Pool<void> conn,
  Map<String, dynamic> body,
) async {
  final cmpUuid = EstopaDatabase.ensureUuid(body['complaintId'] as String);
  final appSt = (body['status'] as String?) ?? 'submitted';
  final dbSt = appSt == 'resolved'
      ? 'selesai'
      : (appSt == 'inProgress' ? 'diproses' : 'diajukan');
  final statusLabel = appSt == 'resolved'
      ? 'Selesai'
      : (appSt == 'inProgress' ? 'Diproses' : 'Masuk');
  final rawNote = body['adminNote']?.toString().trim();
  final cleanNote = (rawNote != null && rawNote.isNotEmpty) ? rawNote : null;
  final isDone = dbSt == 'selesai';

  await conn.runTx((s) async {
    await s.execute(
      Sql.named('''
        UPDATE keluhan
        SET status = @st::text,
            catatan_admin = COALESCE(@note::text, catatan_admin),
            diselesaikan_pada = CASE WHEN @isDone::boolean THEN NOW() ELSE diselesaikan_pada END
        WHERE id = @id::uuid
      '''),
      parameters: {
        'id': cmpUuid,
        'st': dbSt,
        'note': cleanNote,
        'isDone': isDone,
      },
    );

    if (body['tenantId'] != null) {
      final penghuniUuid =
          EstopaDatabase.ensureUuid(body['tenantId'] as String);
      final akRes = await s.execute(
        Sql.named('SELECT akun_id FROM penghuni WHERE id = @pid::uuid'),
        parameters: {'pid': penghuniUuid},
      );
      if (akRes.isNotEmpty) {
        final category = (body['category'] ?? '').toString();
        final defaultMsg =
            'Keluhan "$category" Anda kini berstatus $statusLabel.${cleanNote != null ? " Catatan Admin: $cleanNote" : ""}';
        final msgText = (body['message']?.toString().trim().isNotEmpty == true)
            ? body['message'].toString().trim()
            : defaultMsg;
        await s.execute(
          Sql.named('''
            INSERT INTO notifikasi (id, akun_id, judul, isi, tipe, kirim_email)
            VALUES (@id::uuid, @aid::uuid, @title::text, @msg::text, 'keluhan', TRUE)
          '''),
          parameters: {
            'id': EstopaDatabase.ensureUuid(
              'NTF-CMPU-${DateTime.now().microsecondsSinceEpoch}',
            ),
            'aid': akRes.first[0].toString(),
            'title': 'Status Keluhan: $statusLabel ($category)',
            'msg': msgText,
          },
        );
      }
    }
  });
}

Future<void> _createAnnouncement(
  Pool<void> conn,
  Map<String, dynamic> body,
) async {
  final createdAt = DateTime.parse(body['createdAt'] as String).toUtc();
  await conn.runTx((s) async {
    await s.execute(
      Sql.named('''
        INSERT INTO pengumuman (id, judul, isi, tanggal_pengumuman, dibuat_oleh, dibuat_pada)
        VALUES (@id::uuid, @title, @content, @tgl, @adm::uuid, @dt)
      '''),
      parameters: {
        'id': EstopaDatabase.ensureUuid(body['id'] as String),
        'title': body['title'],
        'content': body['content'],
        'tgl': _dateOnly(createdAt),
        'adm': EstopaDatabase.adminAkunUuid,
        'dt': createdAt,
      },
    );

    final activeAkuns = await s.execute('''
      SELECT a.id FROM akun a
      JOIN penghuni pg ON pg.akun_id = a.id
      WHERE pg.status = 'aktif'
    ''');
    for (var i = 0; i < activeAkuns.length; i++) {
      await s.execute(
        Sql.named('''
          INSERT INTO notifikasi (id, akun_id, judul, isi, tipe, kirim_email)
          VALUES (@id::uuid, @aid::uuid, @title, @msg, 'pengumuman', TRUE)
        '''),
        parameters: {
          'id': EstopaDatabase.ensureUuid(
            'NTF-ANN-${DateTime.now().microsecondsSinceEpoch}-$i',
          ),
          'aid': activeAkuns[i][0].toString(),
          'title': 'Pengumuman Baru: ${body['title']}',
          'msg': body['content'],
        },
      );
    }
  });
}

Future<void> _deleteComplaint(
  Pool<void> conn,
  String rawComplaintId, {
  String? ownerPenghuniId,
}) async {
  final cmpUuid = EstopaDatabase.ensureUuid(rawComplaintId);
  final res = ownerPenghuniId == null
      ? await conn.execute(
          Sql.named('DELETE FROM keluhan WHERE id = @id::uuid RETURNING id'),
          parameters: {'id': cmpUuid},
        )
      : await conn.execute(
          Sql.named('''
            DELETE FROM keluhan
            WHERE id = @id::uuid AND penghuni_id = @pid::uuid
            RETURNING id
          '''),
          parameters: {
            'id': cmpUuid,
            'pid': EstopaDatabase.ensureUuid(ownerPenghuniId),
          },
        );
  if (res.isEmpty) {
    throw const HttpApiError(
      HttpStatus.notFound,
      'Keluhan tidak ditemukan atau bukan milik akun Anda.',
    );
  }
}

Future<void> _deleteAnnouncementForAll(
  Pool<void> conn,
  String rawAnnouncementId,
) async {
  final annUuid = EstopaDatabase.ensureUuid(rawAnnouncementId);
  final res = await conn.execute(
    Sql.named('DELETE FROM pengumuman WHERE id = @id::uuid RETURNING id'),
    parameters: {'id': annUuid},
  );
  if (res.isEmpty) {
    throw const HttpApiError(
      HttpStatus.notFound,
      'Pengumuman tidak ditemukan.',
    );
  }
}

Future<void> _dismissAnnouncementForTenant(
  Pool<void> conn, {
  required String announcementId,
  required String penghuniId,
}) async {
  final annUuid = EstopaDatabase.ensureUuid(announcementId);
  final tenantUuid = EstopaDatabase.ensureUuid(penghuniId);
  final exists = await conn.execute(
    Sql.named('SELECT 1 FROM pengumuman WHERE id = @id::uuid LIMIT 1'),
    parameters: {'id': annUuid},
  );
  if (exists.isEmpty) {
    throw const HttpApiError(
      HttpStatus.notFound,
      'Pengumuman tidak ditemukan.',
    );
  }
  await conn.execute(
    Sql.named('''
      INSERT INTO pengumuman_dihapus (id, pengumuman_id, penghuni_id)
      VALUES (@id::uuid, @aid::uuid, @tid::uuid)
      ON CONFLICT (pengumuman_id, penghuni_id) DO NOTHING
    '''),
    parameters: {
      'id': EstopaDatabase.ensureUuid('DISM-$annUuid-$tenantUuid'),
      'aid': annUuid,
      'tid': tenantUuid,
    },
  );
}

Future<Map<String, dynamic>> _readFormOrJson(
  HttpRequest req, {
  int maxBytes = 64 * 1024,
}) async {
  final raw = await _readBodyBounded(req, maxBytes);
  if (raw.trim().isEmpty) return {};
  final contentType = req.headers.contentType?.mimeType ?? '';
  if (contentType.contains('application/x-www-form-urlencoded') ||
      !raw.trimLeft().startsWith('{')) {
    return Map<String, dynamic>.from(Uri.splitQueryString(raw));
  }
  final decoded = jsonDecode(raw);
  return decoded is Map<String, dynamic> ? decoded : {};
}

Future<Map<String, dynamic>> _createDuitkuInquiry(
  Pool<void> conn,
  DuitkuService duitku,
  Map<String, dynamic> body, {
  AuthSession? session,
}) async {
  final type = (body['type'] as String?) ?? 'booking';
  final holdId = body['holdId'] as String?;
  final invoiceId = body['invoiceId'] as String?;
  final roomNumber = (body['roomNumber'] as String?) ?? '-';
  final productDetails =
      (body['productDetails'] as String?) ?? 'Pembayaran Estopa Kos Kamar $roomNumber';
  final email = (body['email'] as String?) ?? 'penghuni@estopakos.id';
  final phone = (body['phone'] as String?) ?? '081200000000';
  final customerName = (body['customerName'] as String?) ?? 'Penghuni Estopa Kos';
  final preferredMethod = (body['paymentMethod'] as String?) ?? 'SP';
  final expiryMinutes = type == 'booking' ? 20 : 1440;

  // Keamanan: selalu ambil nominal resmi dari database (anti manipulasi harga dari client)
  int amount = 0;
  if (type == 'booking') {
    if (holdId == null || holdId.trim().isEmpty) {
      throw const HttpApiError(400, 'ID pemesanan tidak valid.');
    }
    final holdUuid = EstopaDatabase.ensureUuid(holdId);
    final holdRes = await conn.execute(
      Sql.named(
        "SELECT jumlah FROM pemesanan WHERE id = @id::uuid AND status = 'menunggu' LIMIT 1",
      ),
      parameters: {'id': holdUuid},
    );
    if (holdRes.isEmpty) {
      throw const HttpApiError(
        404,
        'Data pemesanan tidak ditemukan atau sudah kedaluwarsa.',
      );
    }
    amount = (holdRes.first[0] as num).toInt();
  } else if (type == 'invoice') {
    final auth = _requireAuth(session);
    if (invoiceId == null || invoiceId.trim().isEmpty) {
      throw const HttpApiError(400, 'ID tagihan tidak valid.');
    }
    await conn.runTx((s) async {
      final inv = await _findOpenInvoiceForAction(
        s,
        invoiceId,
        roomNumber: roomNumber,
        ownerPenghuniId: auth.isAdmin ? null : auth.penghuniId,
      );
      if (inv == null || inv['status'] == 'lunas') {
        throw const HttpApiError(
          404,
          'Tagihan tidak ditemukan atau sudah lunas.',
        );
      }
      amount = (inv['total_tagihan'] as num).toInt();
    });
  } else {
    throw const HttpApiError(400, 'Jenis transaksi tidak didukung.');
  }

  if (amount <= 0) {
    return {
      'success': false,
      'statusCode': 'INVALID_AMOUNT',
      'statusMessage': 'Nominal pembayaran harus lebih dari 0.',
    };
  }

  final prefix = type == 'booking' ? 'ESB' : 'ESI';
  final merchantOrderId = '$prefix-${DateTime.now().millisecondsSinceEpoch}';

  var result = await duitku.createTransaction(
    merchantOrderId: merchantOrderId,
    paymentAmount: amount,
    productDetails: productDetails,
    email: email,
    phoneNumber: phone,
    customerName: customerName,
    paymentMethod: preferredMethod,
    expiryPeriodMinutes: expiryMinutes,
  );

  // Jika metode QRIS pertama belum aktif di Sandbox, coba kanal QRIS alternatif (NQ -> SP)
  if (!result.success && (preferredMethod == 'SP' || preferredMethod == 'NQ')) {
    final fallbackMethod = preferredMethod == 'SP' ? 'NQ' : 'SP';
    final retryOrderId = '$prefix-${DateTime.now().millisecondsSinceEpoch + 1}';
    final retryRes = await duitku.createTransaction(
      merchantOrderId: retryOrderId,
      paymentAmount: amount,
      productDetails: productDetails,
      email: email,
      phoneNumber: phone,
      customerName: customerName,
      paymentMethod: fallbackMethod,
      expiryPeriodMinutes: expiryMinutes,
    );
    if (retryRes.success) {
      result = retryRes;
    }
  }

  if (result.success) {
    final storedQr = (result.qrString != null && result.qrString!.isNotEmpty)
        ? result.qrString!
        : (result.paymentUrl ?? 'DUITKU-${result.merchantOrderId}');
    try {
      if (type == 'booking' && holdId != null && holdId.isNotEmpty) {
        final holdUuid = EstopaDatabase.ensureUuid(holdId);
        await conn.execute(
          Sql.named('''
            UPDATE pembayaran
            SET id_order_gateway = @ord, qr_code_url = @qr
            WHERE pemesanan_id = @pmid::uuid AND status = 'menunggu'
          '''),
          parameters: {
            'ord': result.merchantOrderId,
            'qr': storedQr,
            'pmid': holdUuid,
          },
        );
      } else if (type == 'invoice' && invoiceId != null && invoiceId.isNotEmpty) {
        await conn.runTx((s) async {
          final inv = await _findOpenInvoiceForAction(
            s,
            invoiceId,
            roomNumber: roomNumber,
          );
          if (inv != null) {
            final invUuid = inv['id'].toString();
            await s.execute(
              Sql.named('''
                UPDATE pembayaran
                SET id_order_gateway = @ord, qr_code_url = @qr
                WHERE tagihan_id = @tid::uuid AND status = 'menunggu'
              '''),
              parameters: {
                'ord': result.merchantOrderId,
                'qr': storedQr,
                'tid': invUuid,
              },
            );
          }
        });
      }
    } catch (e) {
      stderr.writeln('[DUITKU DB UPDATE WARN] $e');
    }
  }

  return {
    ...result.toJson(),
    'environment': duitku.environment,
    'merchantCode': duitku.merchantCode,
  };
}

Future<Map<String, dynamic>> _checkAndSettleDuitkuStatus(
  Pool<void> conn,
  DuitkuService duitku,
  EstopaEmailService emailService,
  Map<String, dynamic> body,
) async {
  final merchantOrderId = (body['merchantOrderId'] as String?)?.trim() ?? '';
  if (merchantOrderId.isEmpty) {
    return {
      'success': false,
      'statusCode': 'MISSING_ORDER_ID',
      'statusMessage': 'merchantOrderId wajib diisi.',
      'isPaid': false,
      'settled': false,
    };
  }

  final status = await duitku.checkTransactionStatus(
    merchantOrderId: merchantOrderId,
  );
  bool settled = false;
  Map<String, dynamic>? emailDelivery;

  if (status.isPaid) {
    final type = (body['type'] as String?) ?? '';
    final holdId = body['holdId'] as String?;
    final invoiceId = body['invoiceId'] as String?;
    final roomNumber = body['roomNumber'] as String?;
    final plainPassword = body['plainPassword'] as String?;

    if (type == 'booking' && holdId != null && holdId.isNotEmpty) {
      final paidRes = await _completeBookingPayment(
        conn,
        emailService,
        holdId,
        plainPassword: plainPassword,
      );
      emailDelivery = paidRes['emailDelivery'] as Map<String, dynamic>?;
      settled = true;
    } else if (type == 'invoice' && invoiceId != null && invoiceId.isNotEmpty) {
      await _payInvoice(conn, invoiceId, roomNumber: roomNumber);
      settled = true;
    } else {
      final settleRes = await _settleByGatewayOrderId(
        conn,
        emailService,
        merchantOrderId,
        plainPassword: plainPassword,
      );
      settled = settleRes['settled'] == true;
      emailDelivery = settleRes['emailDelivery'] as Map<String, dynamic>?;
    }
  }

  return {
    ...status.toJson(),
    'settled': settled,
    if (emailDelivery != null) 'emailDelivery': emailDelivery,
  };
}

Future<Map<String, dynamic>> _settleByGatewayOrderId(
  Pool<void> conn,
  EstopaEmailService emailService,
  String merchantOrderId, {
  String? plainPassword,
}) async {
  final res = await conn.execute(
    Sql.named('''
      SELECT pemesanan_id, tagihan_id, nomor_kamar_snapshot
      FROM pembayaran
      WHERE id_order_gateway = @ord::text
      LIMIT 1
    '''),
    parameters: {'ord': merchantOrderId},
  );
  if (res.isEmpty) return {'settled': false};
  final row = res.first.toColumnMap();
  final pmid = row['pemesanan_id']?.toString();
  final tid = row['tagihan_id']?.toString();
  final rnum = row['nomor_kamar_snapshot']?.toString();

  if (pmid != null && pmid.isNotEmpty) {
    final paidRes = await _completeBookingPayment(
      conn,
      emailService,
      pmid,
      plainPassword: plainPassword,
    );
    return {
      'settled': true,
      if (paidRes['emailDelivery'] != null)
        'emailDelivery': paidRes['emailDelivery'],
    };
  }
  if (tid != null && tid.isNotEmpty) {
    await _payInvoice(conn, tid, roomNumber: rnum);
    return {'settled': true};
  }
  return {'settled': false};
}

Future<Map<String, dynamic>> _handleDuitkuCallback(
  Pool<void> conn,
  DuitkuService duitku,
  EstopaEmailService emailService,
  Map<String, dynamic> body, {
  String? plainPassword,
}) async {
  final merchantCode = (body['merchantCode'] ?? '').toString();
  final amount = (body['amount'] ?? '').toString();
  final merchantOrderId = (body['merchantOrderId'] ?? '').toString();
  final resultCode = (body['resultCode'] ?? '').toString();
  final signature = (body['signature'] ?? '').toString();

  if (merchantOrderId.isEmpty || signature.isEmpty) {
    return {'ok': false, 'error': 'Payload callback Duitku tidak lengkap.'};
  }

  final validSig = duitku.verifyCallbackSignature(
    merchantCode: merchantCode,
    amount: amount,
    merchantOrderId: merchantOrderId,
    signature: signature,
  );
  if (!validSig) {
    stderr.writeln(
      '[DUITKU CALLBACK] Signature tidak valid untuk order $merchantOrderId',
    );
    return {'ok': false, 'error': 'Invalid Duitku signature'};
  }

  stdout.writeln(
    '[DUITKU CALLBACK] Order=$merchantOrderId ResultCode=$resultCode Amount=$amount',
  );

  bool settled = false;
  Map<String, dynamic>? emailDelivery;
  if (resultCode == '00') {
    final settleRes = await _settleByGatewayOrderId(
      conn,
      emailService,
      merchantOrderId,
      plainPassword: plainPassword,
    );
    settled = settleRes['settled'] == true;
    emailDelivery = settleRes['emailDelivery'] as Map<String, dynamic>?;
  }

  return {
    'ok': true,
    'merchantOrderId': merchantOrderId,
    'resultCode': resultCode,
    'settled': settled,
    if (emailDelivery != null) 'emailDelivery': emailDelivery,
  };
}

/// Simulasi callback webhook Duitku (KHUSUS mode DUITKU_ENV=sandbox).
/// Secara otomatis mati total (HTTP 403) begitu server beralih ke DUITKU_ENV=production.
Future<Map<String, dynamic>> _simulateDuitkuSandboxWebhook(
  Pool<void> conn,
  DuitkuService duitku,
  EstopaEmailService emailService,
  Map<String, dynamic> body, {
  AuthSession? session,
}) async {
  if (!duitku.isSandbox) {
    throw const HttpApiError(
      HttpStatus.forbidden,
      'Simulasi webhook hanya tersedia pada mode Duitku Sandbox.',
    );
  }
  if (!duitku.isConfigured) {
    throw const HttpApiError(
      HttpStatus.serviceUnavailable,
      'Konfigurasi Duitku Sandbox belum aktif di server.',
    );
  }

  final type = (body['type'] as String?)?.trim() ?? 'booking';
  final plainPassword = body['plainPassword'] as String?;

  String orderId = '';
  int amount = 0;

  if (type == 'booking') {
    final holdId = (body['holdId'] as String?)?.trim() ?? '';
    if (holdId.isEmpty) {
      throw const HttpApiError(400, 'ID pemesanan wajib diisi.');
    }
    final holdUuid = EstopaDatabase.ensureUuid(holdId);
    final res = await conn.execute(
      Sql.named('''
        SELECT pm.jumlah, pm.status AS pm_status, pb.id_order_gateway
        FROM pemesanan pm
        LEFT JOIN pembayaran pb ON pb.pemesanan_id = pm.id
        WHERE pm.id = @id::uuid
        ORDER BY pb.dibuat_pada DESC NULLS LAST
        LIMIT 1
      '''),
      parameters: {'id': holdUuid},
    );
    if (res.isEmpty) {
      throw const HttpApiError(
        404,
        'Data pemesanan tidak ditemukan atau sudah kedaluwarsa.',
      );
    }
    final row = res.first.toColumnMap();
    final pmStatus = (row['pm_status'] ?? '').toString();
    if (pmStatus == 'kedaluwarsa') {
      throw const HttpApiError(
        400,
        'Waktu tahan pemesanan (20 menit) telah habis.',
      );
    }
    amount = (row['jumlah'] as num).toInt();
    orderId = (row['id_order_gateway'] ?? '').toString().trim();

    if (orderId.isEmpty) {
      // Fallback jika baris pembayaran belum memiliki order ID gateway
      final paidRes = await _completeBookingPayment(
        conn,
        emailService,
        holdId,
        plainPassword: plainPassword,
      );
      return {
        'ok': true,
        'success': true,
        'isPaid': true,
        'settled': true,
        'mode': 'sandbox_webhook',
        'statusCode': '00',
        'statusMessage': 'Webhook simulasi Duitku Sandbox berhasil diproses.',
        if (paidRes['emailDelivery'] != null)
          'emailDelivery': paidRes['emailDelivery'],
      };
    }
  } else if (type == 'invoice') {
    final auth = _requireAuth(session);
    final invoiceId = (body['invoiceId'] as String?)?.trim() ?? '';
    final roomNumber = body['roomNumber'] as String?;
    if (invoiceId.isEmpty) {
      throw const HttpApiError(400, 'ID tagihan wajib diisi.');
    }
    String? invUuid;
    await conn.runTx((s) async {
      final inv = await _findOpenInvoiceForAction(
        s,
        invoiceId,
        roomNumber: roomNumber,
        ownerPenghuniId: auth.isAdmin ? null : auth.penghuniId,
      );
      if (inv == null) {
        throw const HttpApiError(404, 'Tagihan tidak ditemukan.');
      }
      if (inv['status'] == 'lunas') {
        throw const HttpApiError(400, 'Tagihan ini sudah berstatus lunas.');
      }
      invUuid = inv['id'].toString();
      amount = (inv['total_tagihan'] as num).toInt();
      final pbRes = await s.execute(
        Sql.named('''
          SELECT id_order_gateway
          FROM pembayaran
          WHERE tagihan_id = @tid::uuid AND status = 'menunggu'
          ORDER BY dibuat_pada DESC
          LIMIT 1
        '''),
        parameters: {'tid': invUuid},
      );
      if (pbRes.isNotEmpty) {
        orderId = (pbRes.first[0] ?? '').toString().trim();
      }
    });

    if (orderId.isEmpty && invUuid != null) {
      await _payInvoice(conn, invUuid!, roomNumber: roomNumber);
      return {
        'ok': true,
        'success': true,
        'isPaid': true,
        'settled': true,
        'mode': 'sandbox_webhook',
        'statusCode': '00',
        'statusMessage': 'Webhook simulasi tagihan Duitku Sandbox berhasil.',
      };
    }
  } else {
    throw const HttpApiError(400, 'Jenis transaksi tidak didukung.');
  }

  final signature = duitku.buildCallbackSignature(
    merchantCode: duitku.merchantCode,
    amount: '$amount',
    merchantOrderId: orderId,
  );
  stdout.writeln(
    '[DUITKU SANDBOX WEBHOOK] Memicu callback tersignature untuk $type order=$orderId amount=$amount',
  );
  final cbRes = await _handleDuitkuCallback(
    conn,
    duitku,
    emailService,
    {
      'merchantCode': duitku.merchantCode,
      'amount': '$amount',
      'merchantOrderId': orderId,
      'resultCode': '00',
      'signature': signature,
    },
    plainPassword: plainPassword,
  );

  return {
    ...cbRes,
    'success': cbRes['ok'] == true,
    'isPaid': cbRes['ok'] == true && cbRes['settled'] == true,
    'mode': 'sandbox_webhook',
    'statusCode': cbRes['ok'] == true ? '00' : 'ERR',
    'statusMessage': cbRes['ok'] == true
        ? 'Webhook Duitku Sandbox berhasil diverifikasi & pembayaran lunas.'
        : (cbRes['error'] ?? 'Gagal memproses webhook sandbox.'),
  };
}
