import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';
import '../services/api_client.dart';
import '../utils/formatters.dart';
import '../utils/security.dart';

class LoginResult {
  final bool success;
  final String message;
  final UserRole? role;

  const LoginResult({
    required this.success,
    required this.message,
    this.role,
  });
}

class EstopaStore extends ChangeNotifier {
  // Identitas Admin (kata sandi asli tidak disimpan plaintext di kode client)
  static const String adminUsername = 'admin';
  static const String adminEmail = 'haziqalfareza06@gmail.com';
  static const String adminPhone = '08116001234';
  static const String _adminPasswordHash =
      r'sha256$d83b44988fa9e2488944b38d842e9af8';

  static const String _prefAuthToken = 'estopa_auth_token_v1';
  static const String _prefAuthRole = 'estopa_auth_role_v1';
  static const String _prefAuthTenant = 'estopa_auth_tenant_v1';

  UserRole? _currentUserRole;
  Tenant? _currentTenant;
  Future<void>? _pendingBookingSync;

  final List<Room> _rooms = [];
  final List<Tenant> _tenants = [];
  final List<BookingHold> _bookingHolds = [];
  final List<Invoice> _invoices = [];
  final List<PaymentRecord> _payments = [];
  final List<ExpenseRecord> _expenses = [];
  final List<Complaint> _complaints = [];
  final List<Announcement> _announcements = [];
  final List<AppNotification> _notifications = [];
  final Set<String> _processedWebhookKeys = {};
  final Map<String, String> _pendingPlainPasswords = {};
  final Map<String, Set<String>> _dismissedAnnouncementsByTenant = {};
  final EstopaApiClient apiClient = EstopaApiClient();

  String? pendingPlainPasswordFor({String? holdId, String? email}) {
    if (holdId != null && _pendingPlainPasswords.containsKey(holdId)) {
      return _pendingPlainPasswords[holdId];
    }
    if (email != null) {
      final clean = email.trim().toLowerCase();
      if (_pendingPlainPasswords.containsKey(clean)) {
        return _pendingPlainPasswords[clean];
      }
    }
    return null;
  }

  bool _isBackendConnected = false;
  String? _lastSyncError;
  int _localIdSeq = 0;

  EstopaStore() {
    _seedInitialData();
  }

  bool get isBackendConnected => _isBackendConnected;
  String? get lastSyncError => _lastSyncError;
  String get backendUrl => apiClient.baseUrl;

  Future<bool> syncFromBackend([String? customBaseUrl]) async {
    if (customBaseUrl != null && customBaseUrl.trim().isNotEmpty) {
      apiClient.baseUrl = customBaseUrl.trim();
    }
    try {
      final data = await apiClient.getJson('/bootstrap');
      _applyBootstrapPayload(data);
      _isBackendConnected = true;
      _lastSyncError = null;
      notifyListeners();
      return true;
    } catch (e) {
      _isBackendConnected = false;
      _lastSyncError = e.toString();
      notifyListeners();
      return false;
    }
  }

  void _applyBootstrapPayload(Map<String, dynamic> data) {
    final roomsJson = (data['rooms'] as List?) ?? [];
    if (roomsJson.isEmpty) return;
    final scope = (data['scope'] as String?) ?? 'admin';

    _rooms
      ..clear()
      ..addAll(roomsJson.map((e) {
        final m = e as Map<String, dynamic>;
        return Room(
          id: m['id'] as String,
          number: m['number'] as String,
          floor: m['floor'] as int,
          pricePerMonth: m['pricePerMonth'] as int,
          facilities: (m['facilities'] as List).cast<String>(),
          gender: m['gender'] == 'putri' ? RoomGender.putri : RoomGender.putra,
          photoUrl: m['photoUrl'] as String?,
          status: RoomStatus.values.firstWhere(
            (s) => s.name == m['status'],
            orElse: () => RoomStatus.available,
          ),
          currentTenantId: m['currentTenantId'] as String?,
          holdExpiresAt: m['holdExpiresAt'] != null
              ? DateTime.parse(m['holdExpiresAt'] as String)
              : null,
        );
      }));

    // Untuk scope publik, hanya perbarui daftar kamar (pertahankan hold lokal di perangkat ini)
    if (scope == 'public') {
      _bookingHolds.removeWhere((h) => h.isExpired || h.isPaid);
      return;
    }

    _tenants
      ..clear()
      ..addAll(((data['tenants'] as List?) ?? []).map((e) {
        return _tenantFromMap(e as Map<String, dynamic>);
      }));

    if (_currentTenant != null) {
      final prev = _currentTenant!;
      final refreshedById = _tenants.where((t) => t.id == prev.id);
      if (refreshedById.isNotEmpty) {
        _currentTenant = refreshedById.first;
      } else {
        final refreshedByContact = _tenants.where(
          (t) =>
              t.email.toLowerCase() == prev.email.toLowerCase() ||
              t.phone == prev.phone,
        );
        if (refreshedByContact.isNotEmpty) {
          _currentTenant = refreshedByContact.first;
        }
      }
    }

    if (scope == 'admin') {
      _bookingHolds
        ..clear()
        ..addAll(((data['bookingHolds'] as List?) ?? []).map((e) {
          final m = e as Map<String, dynamic>;
          return BookingHold(
            id: m['id'] as String,
            roomId: m['roomId'] as String,
            roomNumber: m['roomNumber'] as String,
            roomPricePerMonth: m['roomPricePerMonth'] as int,
            months: m['months'] as int,
            fullName: m['fullName'] as String,
            phone: m['phone'] as String,
            email: m['email'] as String,
            originAddress: m['originAddress'] as String,
            parentName: m['parentName'] as String,
            parentPhone: m['parentPhone'] as String,
            password: (m['password'] as String?) ?? '',
            ktpNumber: m['ktpNumber'] as String,
            ktpFileName: m['ktpFileName'] as String,
            ktpImageBase64: m['ktpImageBase64'] as String?,
            ktpConsent: m['ktpConsent'] as bool? ?? true,
            createdAt: DateTime.parse(m['createdAt'] as String),
            expiresAt: DateTime.parse(m['expiresAt'] as String),
            qrPayload: m['qrPayload'] as String,
            isExpired: m['isExpired'] as bool? ?? false,
            isPaid: m['isPaid'] as bool? ?? false,
          );
        }));
    }

    _invoices
      ..clear()
      ..addAll(((data['invoices'] as List?) ?? []).map((e) {
        final m = e as Map<String, dynamic>;
        return Invoice(
          id: m['id'] as String,
          tenantId: m['tenantId'] as String,
          tenantName: m['tenantName'] as String,
          roomNumber: m['roomNumber'] as String,
          roomPricePerMonth: m['roomPricePerMonth'] as int,
          selectedMonths: m['selectedMonths'] as int,
          dueDate: DateTime.parse(m['dueDate'] as String),
          status: InvoiceStatus.values.firstWhere(
            (s) => s.name == m['status'],
            orElse: () => InvoiceStatus.unpaid,
          ),
          lateDays: m['lateDays'] as int? ?? 0,
          activeQrCode: m['activeQrCode'] as String?,
          qrExpiresAt: m['qrExpiresAt'] != null
              ? DateTime.parse(m['qrExpiresAt'] as String)
              : null,
          paidAt: m['paidAt'] != null
              ? DateTime.parse(m['paidAt'] as String)
              : null,
          sentReminders: (m['sentReminders'] as List?)?.cast<String>(),
        );
      }));

    _payments
      ..clear()
      ..addAll(((data['payments'] as List?) ?? []).map((e) {
        final m = e as Map<String, dynamic>;
        return PaymentRecord(
          id: m['id'] as String,
          tenantId: m['tenantId'] as String,
          tenantName: m['tenantName'] as String,
          roomNumber: m['roomNumber'] as String,
          type: m['type'] as String,
          months: m['months'] as int,
          roomCost: m['roomCost'] as int,
          waterCost: m['waterCost'] as int,
          transactionFee: m['transactionFee'] as int,
          lateFee: m['lateFee'] as int? ?? 0,
          totalAmount: m['totalAmount'] as int,
          paidAt: DateTime.parse(m['paidAt'] as String),
          gatewayReference: m['gatewayReference'] as String,
        );
      }));

    _expenses
      ..clear()
      ..addAll(((data['expenses'] as List?) ?? []).map((e) {
        final m = e as Map<String, dynamic>;
        return ExpenseRecord(
          id: m['id'] as String,
          title: m['title'] as String,
          category: m['category'] as String,
          amount: m['amount'] as int,
          date: DateTime.parse(m['date'] as String),
          notes: m['notes'] as String? ?? '',
        );
      }));

    _complaints
      ..clear()
      ..addAll(((data['complaints'] as List?) ?? []).map((e) {
        final m = e as Map<String, dynamic>;
        return Complaint(
          id: m['id'] as String,
          tenantId: m['tenantId'] as String,
          tenantName: m['tenantName'] as String,
          roomNumber: m['roomNumber'] as String,
          category: m['category'] as String,
          description: m['description'] as String,
          attachmentName: m['attachmentName'] as String?,
          attachmentImageBase64: m['attachmentImageBase64'] as String?,
          createdAt: DateTime.parse(m['createdAt'] as String),
          status: ComplaintStatus.values.firstWhere(
            (s) => s.name == m['status'],
            orElse: () => ComplaintStatus.submitted,
          ),
          adminNote: m['adminNote'] as String?,
        );
      }));

    _announcements
      ..clear()
      ..addAll(((data['announcements'] as List?) ?? []).map((e) {
        final m = e as Map<String, dynamic>;
        return Announcement(
          id: m['id'] as String,
          title: m['title'] as String,
          content: m['content'] as String,
          createdAt: DateTime.parse(m['createdAt'] as String),
          readByTenantIds: (m['readByTenantIds'] as List?)?.cast<String>(),
        );
      }));

    _notifications
      ..clear()
      ..addAll(((data['notifications'] as List?) ?? []).map((e) {
        final m = e as Map<String, dynamic>;
        return AppNotification(
          id: m['id'] as String,
          targetAudience: m['targetAudience'] as String,
          channel: m['channel'] as String,
          title: m['title'] as String,
          message: m['message'] as String,
          createdAt: DateTime.parse(m['createdAt'] as String),
          isRead: m['isRead'] as bool? ?? false,
        );
      }));
  }

  void _syncRemote(Future<void> Function() action) {
    final hasToken =
        apiClient.authToken != null && apiClient.authToken!.trim().isNotEmpty;
    if (!_isBackendConnected && !hasToken) return;
    unawaited(
      action().then((_) => syncFromBackend()).catchError((Object e) {
        _lastSyncError = e.toString();
        return false;
      }),
    );
  }

  UserRole? get currentUserRole => _currentUserRole;
  Tenant? get currentTenant => _currentTenant;

  List<Room> get rooms => List.unmodifiable(_rooms);
  List<Tenant> get tenants => List.unmodifiable(_tenants);
  List<BookingHold> get bookingHolds => List.unmodifiable(_bookingHolds);
  List<Invoice> get invoices => List.unmodifiable(_invoices);
  List<PaymentRecord> get payments => List.unmodifiable(_payments);
  List<ExpenseRecord> get expenses => List.unmodifiable(_expenses);
  List<Complaint> get complaints => List.unmodifiable(_complaints);
  List<Announcement> get announcements => List.unmodifiable(_announcements);

  /// Daftar pengumuman yang terlihat oleh penghuni tertentu (tidak termasuk yang sudah dihapus penghuni tsb).
  List<Announcement> announcementsForTenant(String tenantId) {
    final hidden = _dismissedAnnouncementsByTenant[tenantId];
    if (hidden == null || hidden.isEmpty) {
      return List.unmodifiable(_announcements);
    }
    return List.unmodifiable(
      _announcements.where((a) => !hidden.contains(a.id)),
    );
  }
  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  List<Room> get availableRooms =>
      _rooms.where((r) => r.status == RoomStatus.available).toList();

  int get totalIncome =>
      _payments.fold(0, (sum, item) => sum + item.totalAmount);

  int get totalExpense =>
      _expenses.fold(0, (sum, item) => sum + item.amount);

  int get netBalance => totalIncome - totalExpense;

  List<Invoice> get unpaidOrOverdueInvoices => _invoices
      .where((i) =>
          i.status == InvoiceStatus.unpaid || i.status == InvoiceStatus.overdue)
      .toList();

  void _seedInitialData() {
    // 39 Kamar di 4 Lantai (Nomor 1 s.d. 39):
    // - Lantai 1 (Putri) : Kamar 1–10
    // - Lantai 2 (Putri) : Kamar 11–22
    // - Lantai 3 (Putra) : Kamar 23–34
    // - Lantai 4 (Putra) : Kamar 35–39
    //
    // Tipe & Harga:
    // - Kamar Besar AC (11,17,23,29,35,36,37,38,39) : Rp1.500.000/bln
    // - Kamar Kecil AC (15 kamar acak)                : Rp1.300.000/bln
    // - Kamar Kecil Kipas (15 kamar sisanya)          : Rp900.000/bln
    const largeRoomNumbers = {11, 17, 23, 29, 35, 36, 37, 38, 39};
    const smallAcRoomNumbers = {
      2,
      4,
      5,
      8,
      10,
      13,
      15,
      19,
      21,
      22,
      25,
      27,
      30,
      32,
      34,
    };

    int floorForRoom(int num) {
      if (num <= 10) return 1;
      if (num <= 22) return 2;
      if (num <= 34) return 3;
      return 4;
    }

    for (int num = 1; num <= 39; num++) {
      final roomNumber = '$num';
      final floor = floorForRoom(num);
      final isPutri = floor <= 2;
      final isLarge = largeRoomNumbers.contains(num);
      final isSmallAc = smallAcRoomNumbers.contains(num);

      final int price;
      final List<String> facilities;
      if (isLarge) {
        price = 1500000;
        facilities = [
          'Kamar Besar',
          'AC',
          'Kamar Mandi Dalam',
          'Wi-Fi Cepat',
          'Kasur Springbed',
          'Lemari & Meja Belajar',
        ];
      } else if (isSmallAc) {
        price = 1300000;
        facilities = [
          'Kamar Kecil',
          'AC',
          'Kamar Mandi Dalam',
          'Wi-Fi Cepat',
          'Kasur Springbed',
          'Lemari & Meja Belajar',
        ];
      } else {
        price = 900000;
        facilities = [
          'Kamar Kecil',
          'Kipas Angin',
          'Kamar Mandi Dalam',
          'Wi-Fi',
          'Kasur Busa',
          'Lemari Pakaian',
        ];
      }

      _rooms.add(
        Room(
          id: 'RM-$roomNumber',
          number: roomNumber,
          floor: floor,
          pricePerMonth: price,
          facilities: facilities,
          gender: isPutri ? RoomGender.putri : RoomGender.putra,
          photoUrl: isLarge
              ? 'assets/images/kamar_besar_ac.jpg'
              : 'assets/images/kamar_kecil.jpg',
          status: RoomStatus.available,
        ),
      );
    }
  }

  void _occupyRoom(String roomId, String tenantId) {
    final idx = _rooms.indexWhere((r) => r.id == roomId);
    if (idx != -1) {
      _rooms[idx].status = RoomStatus.occupied;
      _rooms[idx].currentTenantId = tenantId;
      _rooms[idx].holdExpiresAt = null;
    }
  }

  Tenant _tenantFromMap(Map<String, dynamic> m) {
    return Tenant(
      id: m['id'] as String,
      fullName: m['fullName'] as String,
      phone: m['phone'] as String,
      email: m['email'] as String,
      originAddress: m['originAddress'] as String,
      parentName: m['parentName'] as String,
      parentPhone: m['parentPhone'] as String,
      password: (m['password'] as String?) ?? '',
      ktpNumber: m['ktpNumber'] as String,
      ktpFileName: m['ktpFileName'] as String,
      ktpImageBase64: m['ktpImageBase64'] as String?,
      ktpConsentAccepted: m['ktpConsentAccepted'] as bool? ?? true,
      roomId: m['roomId'] as String?,
      roomNumberSnapshot: m['roomNumberSnapshot'] as String,
      isActive: m['isActive'] as bool? ?? true,
      leaseStartDate: DateTime.parse(m['leaseStartDate'] as String),
      leaseEndDate: DateTime.parse(m['leaseEndDate'] as String),
    );
  }

  Map<String, dynamic> _tenantToCacheMap(Tenant t) {
    return {
      'id': t.id,
      'fullName': t.fullName,
      'phone': t.phone,
      'email': t.email,
      'originAddress': t.originAddress,
      'parentName': t.parentName,
      'parentPhone': t.parentPhone,
      'password': '',
      'ktpNumber': t.ktpNumber,
      'ktpFileName': t.ktpFileName,
      'ktpConsentAccepted': t.ktpConsentAccepted,
      'roomId': t.roomId,
      'roomNumberSnapshot': t.roomNumberSnapshot,
      'isActive': t.isActive,
      'leaseStartDate': t.leaseStartDate.toIso8601String(),
      'leaseEndDate': t.leaseEndDate.toIso8601String(),
    };
  }

  Future<void> _persistSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final role = _currentUserRole;
      final token = apiClient.authToken;
      if (role == null) {
        await _clearPersistedSession();
        return;
      }
      if (token != null && token.isNotEmpty) {
        await prefs.setString(_prefAuthToken, token);
      }
      await prefs.setString(_prefAuthRole, role.name);
      if (role == UserRole.tenant && _currentTenant != null) {
        await prefs.setString(
          _prefAuthTenant,
          jsonEncode(_tenantToCacheMap(_currentTenant!)),
        );
      } else {
        await prefs.remove(_prefAuthTenant);
      }
    } catch (_) {
      // Abaikan jika SharedPreferences tidak tersedia di lingkungan unit test
    }
  }

  Future<void> _clearPersistedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefAuthToken);
      await prefs.remove(_prefAuthRole);
      await prefs.remove(_prefAuthTenant);
    } catch (_) {}
  }

  /// Pulihkan sesi login persisten (berlaku 90 hari, auto-refresh) saat aplikasi dibuka kembali.
  Future<bool> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_prefAuthToken);
      final roleStr = prefs.getString(_prefAuthRole);
      if (roleStr == null || roleStr.isEmpty) return false;

      if (roleStr == UserRole.admin.name) {
        apiClient.authToken = token;
        _currentUserRole = UserRole.admin;
        _currentTenant = null;
        notifyListeners();
      } else if (roleStr == UserRole.tenant.name) {
        final tenantJson = prefs.getString(_prefAuthTenant);
        if (tenantJson == null || tenantJson.isEmpty) return false;
        final cached = _tenantFromMap(
          jsonDecode(tenantJson) as Map<String, dynamic>,
        );
        apiClient.authToken = token;
        _currentUserRole = UserRole.tenant;
        _currentTenant = cached;
        if (!_tenants.any((t) => t.id == cached.id)) {
          _tenants.add(cached);
        }
        notifyListeners();
      } else {
        return false;
      }

      // Validasi & perpanjang masa aktif token di latar belakang tanpa mengeluarkan user saat sinyal lemah
      if (token != null && token.isNotEmpty) {
        unawaited(_verifyAndRefreshSession());
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _verifyAndRefreshSession() async {
    try {
      final res = await apiClient.getJson('/auth/me');
      final freshToken = res['token'] as String?;
      if (freshToken != null && freshToken.isNotEmpty) {
        apiClient.authToken = freshToken;
      }
      if (res['role'] == 'admin') {
        _currentUserRole = UserRole.admin;
        _currentTenant = null;
      } else if (res['role'] == 'tenant' && res['tenant'] is Map) {
        _currentUserRole = UserRole.tenant;
        _currentTenant = _tenantFromMap(
          Map<String, dynamic>.from(res['tenant'] as Map),
        );
      }
      await _persistSession();
      await syncFromBackend();
    } on EstopaApiException catch (e) {
      // Hanya logout otomatis jika server secara eksplisit menolak token (akun dinonaktifkan/invalid)
      if (e.statusCode == 401 || e.statusCode == 403) {
        await logout();
      }
    } catch (_) {
      // Jaringan offline / server cold start: tetap pertahankan sesi login pengguna
    }
  }

  // ==================== AUTH (RBAC + Sesi Persisten 90 Hari) ====================
  Future<LoginResult> loginAsync(String identifier, String password) async {
    try {
      final res = await apiClient.postJson('/auth/login', {
        'identifier': identifier.trim(),
        'password': password,
      });
      if (res['success'] == true) {
        final token = res['token'] as String?;
        final roleStr = res['role'] as String?;
        apiClient.authToken = token;
        if (roleStr == 'admin') {
          _currentUserRole = UserRole.admin;
          _currentTenant = null;
        } else if (roleStr == 'tenant' && res['tenant'] is Map) {
          final tenant = _tenantFromMap(
            Map<String, dynamic>.from(res['tenant'] as Map),
          );
          _currentUserRole = UserRole.tenant;
          _currentTenant = tenant;
          _tenants.removeWhere((t) => t.id == tenant.id);
          _tenants.insert(0, tenant);
        }
        _isBackendConnected = true;
        _lastSyncError = null;
        await _persistSession();
        notifyListeners();
        await syncFromBackend();
        return LoginResult(
          success: true,
          message: (res['message'] as String?) ?? 'Berhasil masuk.',
          role: _currentUserRole,
        );
      }
      return LoginResult(
        success: false,
        message: (res['error'] as String?) ?? 'Gagal masuk ke sistem.',
      );
    } on EstopaApiException catch (e) {
      // Tolak langsung jika server membalas status auth/rate-limit resmi (401/403/429)
      if (e.statusCode == 401 || e.statusCode == 403 || e.statusCode == 429) {
        return LoginResult(success: false, message: e.message);
      }
      // Jika offline / tidak terjangkau, fallback ke login lokal
      final localRes = login(identifier, password);
      if (localRes.success) {
        await _persistSession();
      }
      return localRes;
    } catch (_) {
      final localRes = login(identifier, password);
      if (localRes.success) {
        await _persistSession();
      }
      return localRes;
    }
  }

  LoginResult login(String identifier, String password) {
    final cleanId = identifier.trim().toLowerCase();

    if ((cleanId == adminUsername.toLowerCase() ||
            cleanId == adminEmail.toLowerCase() ||
            cleanId == 'admin@estopakos.id' ||
            cleanId == adminPhone) &&
        PasswordSecurity.verifyPassword(password, _adminPasswordHash)) {
      _currentUserRole = UserRole.admin;
      _currentTenant = null;
      notifyListeners();
      return const LoginResult(
        success: true,
        message: 'Berhasil masuk sebagai Admin Estopa Kos.',
        role: UserRole.admin,
      );
    }

    for (final tenant in _tenants) {
      final matchEmail = tenant.email.toLowerCase() == cleanId;
      final matchPhone = tenant.phone.trim() == cleanId;
      if (matchEmail || matchPhone) {
        if (!tenant.isActive) {
          return const LoginResult(
            success: false,
            message:
                'Akun Anda sudah tidak aktif karena masa sewa/kamar telah dikosongkan oleh Admin.',
          );
        }
        final isPwdMatch =
            PasswordSecurity.verifyPassword(password, tenant.password) ||
            tenant.password == password;
        if (!isPwdMatch) {
          return const LoginResult(
            success: false,
            message:
                'Kata sandi salah. Hubungi Admin Estopa Kos jika memerlukan reset kata sandi.',
          );
        }
        _currentUserRole = UserRole.tenant;
        _currentTenant = tenant;
        notifyListeners();
        return LoginResult(
          success: true,
          message: 'Selamat datang kembali, ${tenant.fullName}!',
          role: UserRole.tenant,
        );
      }
    }

    return const LoginResult(
      success: false,
      message: 'Email atau Nomor HP tidak ditemukan.',
    );
  }

  Future<void> logout() async {
    if (_isBackendConnected && apiClient.authToken != null) {
      unawaited(
        apiClient.postJson('/auth/logout').catchError((_) => <String, dynamic>{}),
      );
    }
    apiClient.authToken = null;
    _currentUserRole = null;
    _currentTenant = null;
    await _clearPersistedSession();
    if (_isBackendConnected) {
      _tenants.clear();
      _invoices.clear();
      _payments.clear();
      _complaints.clear();
      _notifications.clear();
      _bookingHolds.clear();
    }
    notifyListeners();
    if (_isBackendConnected) {
      unawaited(syncFromBackend());
    }
  }

  // ==================== PEMESANAN KAMAR & QR 20 MENIT (FR-12 s.d. FR-17) ====================
  BookingHold createBookingHold({
    required Room room,
    required int months,
    required String fullName,
    required String phone,
    required String email,
    required String originAddress,
    required String parentName,
    required String parentPhone,
    required String password,
    required String ktpNumber,
    required String ktpFileName,
    String? ktpImageBase64,
    required bool ktpConsent,
  }) {
    // Mitigasi Risiko PRD Bagian 10: Kunci status kamar agar tidak dipesan dua orang bersamaan
    if (room.status != RoomStatus.available) {
      throw StateError(
        'Kamar ${room.number} sedang ditahan atau sudah terisi oleh pemesan lain.',
      );
    }

    final now = DateTime.now();
    final expiresAt =
        now.add(const Duration(minutes: CostConstants.bookingHoldMinutes));

    // Kunci kamar selama 20 menit (FR-14)
    room.status = RoomStatus.held;
    room.holdExpiresAt = expiresAt;

    final holdId = 'BKG-${now.microsecondsSinceEpoch.toString().substring(8)}';
    final total = CostConstants.calculateTotal(
      roomPricePerMonth: room.pricePerMonth,
      months: months,
    );

    final hold = BookingHold(
      id: holdId,
      roomId: room.id,
      roomNumber: room.number,
      roomPricePerMonth: room.pricePerMonth,
      months: months,
      fullName: fullName.trim(),
      phone: phone.trim(),
      email: email.trim(),
      originAddress: originAddress.trim(),
      parentName: parentName.trim(),
      parentPhone: parentPhone.trim(),
      password: PasswordSecurity.hashPassword(password),
      ktpNumber: ktpNumber.trim(),
      ktpFileName: ktpFileName,
      ktpImageBase64: ktpImageBase64,
      ktpConsent: ktpConsent,
      createdAt: now,
      expiresAt: expiresAt,
      qrPayload:
          'QRIS-BOOKING-ESTOPA-$holdId-RM${room.number}-RP$total-EXP20M',
    );

    _pendingPlainPasswords[holdId] = password;
    _pendingPlainPasswords[hold.email.toLowerCase()] = password;
    _bookingHolds.insert(0, hold);
    notifyListeners();
    if (_isBackendConnected) {
      final syncFuture = apiClient.postJson('/bookings', {
        'id': hold.id,
        'roomId': hold.roomId,
        'roomNumber': hold.roomNumber,
        'roomPricePerMonth': hold.roomPricePerMonth,
        'months': hold.months,
        'fullName': hold.fullName,
        'phone': hold.phone,
        'email': hold.email,
        'originAddress': hold.originAddress,
        'parentName': hold.parentName,
        'parentPhone': hold.parentPhone,
        'password': hold.password,
        'ktpNumber': hold.ktpNumber,
        'ktpFileName': hold.ktpFileName,
        'ktpImageBase64': hold.ktpImageBase64,
        'ktpConsent': hold.ktpConsent,
        'createdAt': hold.createdAt.toIso8601String(),
        'expiresAt': hold.expiresAt.toIso8601String(),
        'qrPayload': hold.qrPayload,
      }).then((_) => syncFromBackend()).catchError((Object e) {
        _lastSyncError = e.toString();
        return false;
      });
      _pendingBookingSync = syncFuture;
      unawaited(syncFuture);
    }
    return hold;
  }

  /// Versi async untuk UI pemesanan: menunggu konfirmasi nyata dari server PostgreSQL
  /// agar jika email/HP sudah terdaftar, validasi gagal, atau kamar sedang ditahan,
  /// error aslinya langsung tampil di form (tidak membuka halaman QR kosong/404).
  Future<BookingHold> createBookingHoldAsync({
    required Room room,
    required int months,
    required String fullName,
    required String phone,
    required String email,
    required String originAddress,
    required String parentName,
    required String parentPhone,
    required String password,
    required String ktpNumber,
    required String ktpFileName,
    String? ktpImageBase64,
    required bool ktpConsent,
  }) async {
    if (room.status != RoomStatus.available) {
      throw StateError(
        'Kamar ${room.number} tidak tersedia untuk dipesan (status: ${room.statusLabel}).',
      );
    }
    if (!ktpConsent) {
      throw StateError(
        'Calon penghuni wajib menyetujui penyimpanan dokumen KTP.',
      );
    }
    final now = DateTime.now();
    final expiresAt =
        now.add(const Duration(minutes: CostConstants.bookingHoldMinutes));
    final holdId = 'BKG-${now.microsecondsSinceEpoch.toString().substring(8)}';
    final total = CostConstants.calculateTotal(
      roomPricePerMonth: room.pricePerMonth,
      months: months,
    );
    final hashedPassword = PasswordSecurity.hashPassword(password);
    final qrPayload =
        'QRIS-BOOKING-ESTOPA-$holdId-RM${room.number}-RP$total-EXP20M';

    final payload = {
      'id': holdId,
      'roomId': room.id,
      'roomNumber': room.number,
      'roomPricePerMonth': room.pricePerMonth,
      'months': months,
      'fullName': fullName.trim(),
      'phone': phone.trim(),
      'email': email.trim(),
      'originAddress': originAddress.trim(),
      'parentName': parentName.trim(),
      'parentPhone': parentPhone.trim(),
      'password': hashedPassword,
      'ktpNumber': ktpNumber.trim(),
      'ktpFileName': ktpFileName,
      'ktpImageBase64': ktpImageBase64,
      'ktpConsent': ktpConsent,
      'createdAt': now.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'qrPayload': qrPayload,
    };

    String effectiveHoldId = holdId;
    try {
      final res = await apiClient.postJson('/bookings', payload);
      final serverId = res['id']?.toString().trim();
      if (serverId != null && serverId.isNotEmpty) {
        effectiveHoldId = serverId;
      }
      _isBackendConnected = true;
      _lastSyncError = null;
    } on EstopaApiException catch (e) {
      _lastSyncError = e.message;
      if (e.statusCode != null) {
        // Server merespons langsung dengan pesan penolakan/validasi yang jelas
        throw StateError(e.message);
      }
      throw StateError(
        'Server backend sedang sibuk atau koneksi internet terputus. Coba lagi beberapa detik lagi.',
      );
    } catch (e) {
      _lastSyncError = e.toString();
      throw StateError(
        'Gagal terhubung ke server Estopa Kos. Pastikan koneksi internet aktif lalu coba lagi.',
      );
    }

    room.status = RoomStatus.held;
    room.holdExpiresAt = expiresAt;
    final hold = BookingHold(
      id: effectiveHoldId,
      roomId: room.id,
      roomNumber: room.number,
      roomPricePerMonth: room.pricePerMonth,
      months: months,
      fullName: fullName.trim(),
      phone: phone.trim(),
      email: email.trim(),
      originAddress: originAddress.trim(),
      parentName: parentName.trim(),
      parentPhone: parentPhone.trim(),
      password: hashedPassword,
      ktpNumber: ktpNumber.trim(),
      ktpFileName: ktpFileName,
      ktpImageBase64: ktpImageBase64,
      ktpConsent: ktpConsent,
      createdAt: now,
      expiresAt: expiresAt,
      qrPayload: qrPayload,
    );
    _pendingPlainPasswords[holdId] = password;
    _pendingPlainPasswords[effectiveHoldId] = password;
    _pendingPlainPasswords[hold.email.toLowerCase()] = password;
    _bookingHolds.insert(0, hold);
    notifyListeners();
    final bgSync = syncFromBackend();
    _pendingBookingSync = bgSync;
    unawaited(bgSync);
    return hold;
  }

  /// FR-15 & NFR-04: Jika waktu 20 menit habis, QR hangus, kamar kembali kosong, data sementara & KTP dihapus.
  void expireBookingHold(String holdId, [BookingHold? fallbackHold]) {
    int idx = _bookingHolds.indexWhere((b) => b.id == holdId);
    if (idx == -1 && fallbackHold != null) {
      idx = _bookingHolds.indexWhere(
        (b) =>
            b.roomNumber == fallbackHold.roomNumber &&
            b.email.toLowerCase() == fallbackHold.email.toLowerCase(),
      );
    }
    if (idx == -1 && fallbackHold == null) return;
    final hold = idx != -1 ? _bookingHolds[idx] : fallbackHold!;
    if (hold.isPaid) return;

    hold.isExpired = true;
    final roomIdx = _rooms.indexWhere(
      (r) => r.id == hold.roomId || r.number == hold.roomNumber,
    );
    if (roomIdx != -1 && _rooms[roomIdx].status == RoomStatus.held) {
      _rooms[roomIdx].status = RoomStatus.available;
      _rooms[roomIdx].holdExpiresAt = null;
    }

    // Hapus data sementara & KTP sesuai FR-15 / NFR-04
    _bookingHolds.removeWhere(
      (b) =>
          b.id == holdId ||
          b.id == hold.id ||
          (b.roomNumber == hold.roomNumber &&
              b.email.toLowerCase() == hold.email.toLowerCase()),
    );
    notifyListeners();
    _syncRemote(
      () => apiClient.postJson('/bookings/expire', {'holdId': hold.id}),
    );
  }

  /// FR-16, FR-17, FR-18: Webhook pembayaran pemesanan berhasil -> kamar terisi, akun aktif, email terkirim, notif admin.
  /// Mendukung idempotensi terhadap webhook ganda (Rencana Pengujian Bagian 7).
  Tenant completeBookingPayment(
    String holdId, [
    BookingHold? fallbackHold,
    bool syncRemote = true,
  ]) {
    final fallbackEmailKey = fallbackHold == null
        ? null
        : 'BOOKING:${fallbackHold.roomNumber}:${fallbackHold.email.toLowerCase()}';
    if (_processedWebhookKeys.contains('BOOKING:$holdId') ||
        (fallbackEmailKey != null &&
            _processedWebhookKeys.contains(fallbackEmailKey))) {
      return _tenants.firstWhere(
        (t) =>
            fallbackHold != null &&
            (t.email.toLowerCase() == fallbackHold.email.toLowerCase() ||
                t.roomNumberSnapshot == fallbackHold.roomNumber),
        orElse: () => _tenants.first,
      );
    }

    BookingHold? matchedHold;
    for (final b in _bookingHolds) {
      if (b.id == holdId) {
        matchedHold = b;
        break;
      }
    }
    if (matchedHold == null && fallbackHold != null) {
      for (final b in _bookingHolds) {
        if (b.roomNumber == fallbackHold.roomNumber &&
            b.email.toLowerCase() == fallbackHold.email.toLowerCase()) {
          matchedHold = b;
          break;
        }
      }
    }
    final hold = matchedHold ?? fallbackHold;
    if (hold == null) {
      throw StateError('Data pemesanan ($holdId) tidak ditemukan.');
    }

    _processedWebhookKeys.add('BOOKING:$holdId');
    _processedWebhookKeys.add('BOOKING:${hold.id}');
    _processedWebhookKeys.add(
      'BOOKING:${hold.roomNumber}:${hold.email.toLowerCase()}',
    );
    hold.isPaid = true;

    final now = DateTime.now();
    final room = _rooms.firstWhere(
      (r) => r.id == hold.roomId,
      orElse: () => _rooms.firstWhere((r) => r.number == hold.roomNumber),
    );
    final newTenantId =
        'TNT-${now.microsecondsSinceEpoch.toString().substring(9)}';

    final newTenant = Tenant(
      id: newTenantId,
      fullName: hold.fullName,
      phone: hold.phone,
      email: hold.email,
      originAddress: hold.originAddress,
      parentName: hold.parentName,
      parentPhone: hold.parentPhone,
      password: hold.password,
      ktpNumber: hold.ktpNumber,
      ktpFileName: hold.ktpFileName,
      ktpImageBase64: hold.ktpImageBase64,
      ktpConsentAccepted: hold.ktpConsent,
      roomId: room.id,
      roomNumberSnapshot: room.number,
      isActive: true,
      leaseStartDate: now,
      leaseEndDate: now.add(Duration(days: 30 * hold.months)),
    );

    _tenants.insert(0, newTenant);
    _occupyRoom(room.id, newTenant.id);

    // Catat pembayaran ke riwayat & rekap pemasukan (FR-09, FR-10)
    _payments.insert(
      0,
      PaymentRecord(
        id: 'PAY-${now.microsecondsSinceEpoch.toString().substring(8)}',
        tenantId: newTenant.id,
        tenantName: newTenant.fullName,
        roomNumber: room.number,
        type: 'Pemesanan Awal (${hold.months} Bulan)',
        months: hold.months,
        roomCost: hold.roomSubtotal,
        waterCost: hold.waterSubtotal,
        transactionFee: hold.transactionFee,
        lateFee: 0,
        totalAmount: hold.totalAmount,
        paidAt: now,
        gatewayReference:
            'GW-QRBOOK-${now.microsecondsSinceEpoch.toString().substring(7)}',
      ),
    );

    // Jadwalkan tagihan periode berikutnya otomatis di akhir masa sewa (FR-01)
    _invoices.insert(
      0,
      Invoice(
        id: 'INV-${now.microsecondsSinceEpoch.toString().substring(8)}',
        tenantId: newTenant.id,
        tenantName: newTenant.fullName,
        roomNumber: room.number,
        roomPricePerMonth: room.pricePerMonth,
        selectedMonths: 1,
        dueDate: newTenant.leaseEndDate,
        status: InvoiceStatus.unpaid,
      ),
    );

    // Kirim email konfirmasi info pembayaran & akun ke penghuni baru (FR-16)
    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-EML-${now.microsecondsSinceEpoch}',
        targetAudience: newTenant.id,
        channel: 'SISTEM & EMAIL',
        title: 'Pembayaran Berhasil & Akun Estopa Kos Aktif',
        message:
            'Selamat datang di Estopa Kos! Pembayaran Kamar ${room.number} sebesar ${AppFormatters.currency(hold.totalAmount)} telah lunas. Gunakan email (${newTenant.email}) atau HP (${newTenant.phone}) beserta password Anda untuk login.',
        createdAt: now,
      ),
    );

    // Kirim notifikasi pemesanan baru ke Admin (FR-17)
    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-ADM-${now.microsecondsSinceEpoch}',
        targetAudience: 'ADMIN',
        channel: 'SISTEM & EMAIL',
        title: 'Pemesanan Kamar Baru Lunas (Kamar ${room.number})',
        message:
            '${newTenant.fullName} telah memesan dan melunasi Kamar ${room.number} selama ${hold.months} bulan (${AppFormatters.currency(hold.totalAmount)}). Akun penghuni otomatis aktif.',
        createdAt: now,
      ),
    );

    _bookingHolds.removeWhere(
      (b) =>
          b.id == holdId ||
          b.id == hold.id ||
          (b.roomNumber == hold.roomNumber &&
              b.email.toLowerCase() == hold.email.toLowerCase()),
    );
    final plainPwd = pendingPlainPasswordFor(
      holdId: hold.id,
      email: hold.email,
    );
    notifyListeners();
    if (syncRemote) {
      _syncRemote(
        () => apiClient.postJson('/bookings/pay', {
          'holdId': hold.id,
          'plainPassword': plainPwd,
          'skipEmail': true,
        }),
      );
    }
    return newTenant;
  }

  /// Kirim email konfirmasi otomatis ke email penghuni melalui Backend SMTP (FR-16).
  Future<Map<String, dynamic>?> triggerWelcomeEmail({
    required String fullName,
    required String email,
    required String phone,
    required String roomNumber,
    required int months,
    required int roomCost,
    required int waterCost,
    required int transactionFee,
    required int totalAmount,
    String? plainPassword,
  }) async {
    return apiClient.postJson('/email/welcome', {
      'fullName': fullName,
      'email': email,
      'phone': phone,
      'roomNumber': roomNumber,
      'months': months,
      'roomCost': roomCost,
      'waterCost': waterCost,
      'transactionFee': transactionFee,
      'totalAmount': totalAmount,
      'plainPassword': plainPassword ?? pendingPlainPasswordFor(email: email),
    });
  }

  Future<Map<String, dynamic>?> getSmtpConfig() async {
    return apiClient.getJson('/email/config');
  }

  Future<Map<String, dynamic>?> updateSmtpConfig({
    required String smtpUser,
    required String smtpPass,
    String smtpHost = 'smtp.gmail.com',
    int smtpPort = 587,
  }) async {
    return apiClient.postJson('/email/config', {
      'smtpHost': smtpHost,
      'smtpPort': smtpPort,
      'smtpUser': smtpUser,
      'smtpPass': smtpPass,
    });
  }

  /// Membuat transaksi QRIS nyata ke Duitku Payment Gateway melalui Backend API.
  Future<Map<String, dynamic>?> createDuitkuPayment({
    required String type,
    String? holdId,
    String? invoiceId,
    required String roomNumber,
    required int amount,
    required String productDetails,
    required String email,
    required String phone,
    required String customerName,
    int expiryMinutes = 20,
  }) async {
    try {
      if (type == 'booking' && _pendingBookingSync != null) {
        await _pendingBookingSync;
      }
      return await apiClient.postJson('/payment/duitku/inquiry', {
        'type': type,
        'holdId': holdId,
        'invoiceId': invoiceId,
        'roomNumber': roomNumber,
        'amount': amount,
        'productDetails': productDetails,
        'email': email,
        'phone': phone,
        'customerName': customerName,
        'paymentMethod': 'SP',
        'expiryMinutes': expiryMinutes,
      });
    } on EstopaApiException catch (e) {
      return {
        'success': false,
        'statusCode': e.statusCode != null ? 'HTTP_${e.statusCode}' : 'OFFLINE',
        'statusMessage': e.statusCode != null
            ? e.message
            : 'Server backend tidak terjangkau (${e.message})',
      };
    } catch (e) {
      return {
        'success': false,
        'statusCode': 'OFFLINE',
        'statusMessage': 'Server backend tidak terjangkau ($e)',
      };
    }
  }

  /// Mengecek status pembayaran langsung ke API Duitku.com.
  Future<Map<String, dynamic>?> checkDuitkuPaymentStatus({
    required String merchantOrderId,
    required String type,
    String? holdId,
    String? invoiceId,
    String? roomNumber,
    String? plainPassword,
  }) async {
    try {
      return await apiClient.postJson('/payment/duitku/status', {
        'merchantOrderId': merchantOrderId,
        'type': type,
        'holdId': holdId,
        'invoiceId': invoiceId,
        'roomNumber': roomNumber,
        'plainPassword': plainPassword,
      });
    } catch (e) {
      return {
        'success': false,
        'isPaid': false,
        'statusCode': 'OFFLINE',
        'statusMessage': 'Gagal menghubungi backend ($e)',
      };
    }
  }

  /// Memicu callback webhook lunas ber-signature resmi (khusus mode Duitku Sandbox).
  /// Server otomatis menolak (HTTP 403) jika backend berjalan pada mode Production.
  Future<Map<String, dynamic>?> triggerDuitkuSandboxWebhook({
    required String type,
    String? holdId,
    String? invoiceId,
    String? roomNumber,
    String? plainPassword,
  }) async {
    try {
      if (type == 'booking' && _pendingBookingSync != null) {
        await _pendingBookingSync;
      }
      return await apiClient.postJson('/payment/duitku/sandbox-webhook', {
        'type': type,
        'holdId': holdId,
        'invoiceId': invoiceId,
        'roomNumber': roomNumber,
        'plainPassword': plainPassword,
      });
    } catch (e) {
      return {
        'ok': false,
        'success': false,
        'isPaid': false,
        'statusCode': 'ERROR',
        'statusMessage': 'Gagal memproses webhook sandbox ($e)',
      };
    }
  }

  /// Mengambil informasi environment Duitku (sandbox/production) dari backend.
  Future<Map<String, dynamic>?> getDuitkuConfig() async {
    try {
      return await apiClient.getJson('/payment/duitku/config');
    } catch (_) {
      return null;
    }
  }

  // ==================== TAGIHAN, QR 24 JAM, DENDA & PENGINGAT (FR-01 s.d. FR-08) ====================
  void updateInvoiceMonths(String invoiceId, int months) {
    final inv = _invoices.firstWhere((i) => i.id == invoiceId);
    inv.selectedMonths = months;
    _syncRemote(() => apiClient.postJson('/invoices/months', {
          'invoiceId': invoiceId,
          'roomNumber': inv.roomNumber,
          'months': months,
        }));
    if (inv.activeQrCode != null) {
      generateInvoiceQr(invoiceId);
    } else {
      notifyListeners();
    }
  }

  /// FR-03 & FR-04: Buat QR Tagihan berlaku 24 jam (terpisah dari QR pemesanan) dengan denda terbaru.
  void generateInvoiceQr(String invoiceId) {
    final inv = _invoices.firstWhere((i) => i.id == invoiceId);
    final now = DateTime.now();
    inv.qrExpiresAt =
        now.add(const Duration(hours: CostConstants.invoiceQrValidHours));
    inv.activeQrCode =
        'QRIS-TAGIHAN-ESTOPA-${inv.id}-RM${inv.roomNumber}-M${inv.selectedMonths}-DENDA${inv.lateFeeSubtotal}-TOTAL${inv.totalAmount}-EXP24H';
    notifyListeners();
    _syncRemote(() => apiClient.postJson('/invoices/qr', {
          'invoiceId': invoiceId,
          'roomNumber': inv.roomNumber,
          'qrCode': inv.activeQrCode,
          'expiresAt': inv.qrExpiresAt!.toIso8601String(),
        }));
  }

  /// Simulasi keterlambatan +1 hari untuk demo FR-04 (Denda Rp50.000 / hari)
  void simulateAddLateDay(String invoiceId) {
    final inv = _invoices.firstWhere((i) => i.id == invoiceId);
    if (inv.status == InvoiceStatus.paid) return;
    inv.status = InvoiceStatus.overdue;
    inv.lateDays += 1;
    inv.dueDate = DateTime.now().subtract(Duration(days: inv.lateDays));
    inv.activeQrCode = null;
    inv.qrExpiresAt = null;

    final perDayFine = CostConstants.lateFeePerDay * inv.selectedMonths;
    final periodNote = inv.selectedMonths > 1
        ? ' (${AppFormatters.currency(perDayFine)}/hari untuk durasi ${inv.selectedMonths} bln)'
        : ' (Rp50.000/hari)';
    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-LATE-${DateTime.now().microsecondsSinceEpoch}',
        targetAudience: inv.tenantId,
        channel: 'SISTEM & EMAIL',
        title: 'Status Tagihan Terlambat (${inv.lateDays} Hari)',
        message:
            'Tagihan Kamar ${inv.roomNumber} terlambat ${inv.lateDays} hari. Denda akumulasi: ${AppFormatters.currency(inv.lateFeeSubtotal)}$periodNote. Buat QR baru untuk membayar.',
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    _syncRemote(
      () => apiClient.postJson('/invoices/simulate-late', {
        'invoiceId': invoiceId,
        'roomNumber': inv.roomNumber,
      }),
    );
  }

  /// FR-08: Pembayaran tagihan via webhook gateway berhasil -> status otomatis Lunas & terbitkan tagihan masa sewa berikutnya (FR-01).
  /// Aman terhadap webhook ganda (Idempotent).
  void payInvoice(String invoiceId, {bool syncRemote = true}) {
    if (_processedWebhookKeys.contains('INVOICE:$invoiceId')) return;
    final inv = _invoices.firstWhere((i) => i.id == invoiceId);
    if (inv.status == InvoiceStatus.paid) return;
    _processedWebhookKeys.add('INVOICE:$invoiceId');

    final now = DateTime.now();
    inv.status = InvoiceStatus.paid;
    inv.paidAt = now;

    // Simpan ke riwayat pembayaran (FR-09)
    _payments.insert(
      0,
      PaymentRecord(
        id: 'PAY-${now.microsecondsSinceEpoch.toString().substring(8)}',
        tenantId: inv.tenantId,
        tenantName: inv.tenantName,
        roomNumber: inv.roomNumber,
        type: 'Tagihan Sewa (${inv.selectedMonths} Bulan)',
        months: inv.selectedMonths,
        roomCost: inv.roomSubtotal,
        waterCost: inv.waterSubtotal,
        transactionFee: inv.transactionFee,
        lateFee: inv.lateFeeSubtotal,
        totalAmount: inv.totalAmount,
        paidAt: now,
        gatewayReference:
            'GW-QRINV-${now.microsecondsSinceEpoch.toString().substring(7)}',
      ),
    );

    // Perpanjang masa sewa penghuni & jadwalkan tagihan berikutnya di akhir masa sewa (FR-01)
    final tenantIdx = _tenants.indexWhere((t) => t.id == inv.tenantId);
    DateTime nextDueDate = now.add(Duration(days: 30 * inv.selectedMonths));
    if (tenantIdx != -1) {
      final baseDate = _tenants[tenantIdx].leaseEndDate.isAfter(now)
          ? _tenants[tenantIdx].leaseEndDate
          : now;
      nextDueDate = baseDate.add(Duration(days: 30 * inv.selectedMonths));
      _tenants[tenantIdx].leaseEndDate = nextDueDate;
    }

    _invoices.insert(
      0,
      Invoice(
        id: 'INV-NEXT-${now.microsecondsSinceEpoch.toString().substring(9)}',
        tenantId: inv.tenantId,
        tenantName: inv.tenantName,
        roomNumber: inv.roomNumber,
        roomPricePerMonth: inv.roomPricePerMonth,
        selectedMonths: 1,
        dueDate: nextDueDate,
        status: InvoiceStatus.unpaid,
      ),
    );

    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-PAID-${now.microsecondsSinceEpoch}',
        targetAudience: inv.tenantId,
        channel: 'SISTEM & EMAIL',
        title: 'Pembayaran Tagihan Lunas',
        message:
            'Terima kasih! Pembayaran tagihan Kamar ${inv.roomNumber} (${inv.selectedMonths} bulan) sebesar ${AppFormatters.currency(inv.totalAmount)} telah diterima. Tagihan berikutnya jatuh tempo pada ${AppFormatters.date(nextDueDate)}.',
        createdAt: now,
      ),
    );

    notifyListeners();
    if (syncRemote) {
      _syncRemote(
        () => apiClient.postJson('/invoices/pay', {
          'invoiceId': invoiceId,
          'roomNumber': inv.roomNumber,
        }),
      );
    }
  }

  /// FR-05: Pengingat H-3, H-2, H-1, saat jatuh tempo, dan saat terlambat lewat notifikasi sistem & email.
  int triggerScheduledReminders() {
    int count = 0;
    final now = DateTime.now();
    for (final inv in unpaidOrOverdueInvoices) {
      final diffDays = inv.dueDate.difference(now).inDays;
      String tag;
      if (inv.status == InvoiceStatus.overdue || diffDays < 0) {
        tag = 'Terlambat (${inv.lateDays} hari)';
      } else if (diffDays == 0) {
        tag = 'Hari Jatuh Tempo (H-0)';
      } else if (diffDays == 1) {
        tag = 'H-1';
      } else if (diffDays == 2) {
        tag = 'H-2';
      } else {
        tag = 'H-3';
      }

      if (!inv.sentReminders.contains(tag)) {
        inv.sentReminders.add(tag);
      }

      _notifications.insert(
        0,
        AppNotification(
          id: 'NTF-REM-${now.microsecondsSinceEpoch}-$count',
          targetAudience: inv.tenantId,
          channel: 'SISTEM & EMAIL',
          title: 'Pengingat Tagihan [$tag] - Kamar ${inv.roomNumber}',
          message:
              'Halo ${inv.tenantName}, pengingat pembayaran sewa Kamar ${inv.roomNumber} dengan total sementara ${AppFormatters.currency(inv.totalAmount)}. Mohon bayar tepat waktu melalui QRIS aplikasi.',
          createdAt: now,
        ),
      );
      count++;
    }
    notifyListeners();
    _syncRemote(() => apiClient.postJson('/reminders/trigger', {}));
    return count;
  }

  // ==================== KEUANGAN: PENGELUARAN (FR-11) ====================
  void addExpense({
    required String title,
    required String category,
    required int amount,
    required String notes,
  }) {
    final exp = ExpenseRecord(
      id: 'EXP-${DateTime.now().microsecondsSinceEpoch.toString().substring(8)}',
      title: title.trim(),
      category: category,
      amount: amount,
      date: DateTime.now(),
      notes: notes.trim(),
    );
    _expenses.insert(0, exp);
    notifyListeners();
    _syncRemote(() => apiClient.postJson('/expenses', {
          'id': exp.id,
          'title': exp.title,
          'category': exp.category,
          'amount': exp.amount,
          'date': exp.date.toIso8601String(),
          'notes': exp.notes,
        }));
  }

  // ==================== KELOLA KAMAR & PENGHUNI (FR-18 s.d. FR-22) ====================
  void updateRoom({
    required String roomId,
    required String number,
    required int floor,
    required int pricePerMonth,
    required RoomGender gender,
    required List<String> facilities,
  }) {
    final room = _rooms.firstWhere((r) => r.id == roomId);
    room.number = number.trim();
    room.floor = floor;
    room.pricePerMonth = pricePerMonth;
    room.gender = gender;
    room.facilities = facilities;
    notifyListeners();
    _syncRemote(() => apiClient.putJson('/rooms', {
          'id': room.id,
          'number': room.number,
          'floor': room.floor,
          'pricePerMonth': room.pricePerMonth,
          'gender': room.gender.name,
          'facilities': room.facilities,
        }));
  }

  /// FR-19: Admin menambah penghuni secara manual (mis. untuk penghuni lama sebelum aplikasi ada)
  void addTenantByAdmin({
    required String fullName,
    required String phone,
    required String email,
    required String originAddress,
    required String parentName,
    required String parentPhone,
    required String password,
    required String ktpNumber,
    required String roomId,
    required int monthsPaid,
  }) {
    final now = DateTime.now();
    final seq = ++_localIdSeq;
    final room = _rooms.firstWhere((r) => r.id == roomId);
    final tenantId =
        'TNT-${now.microsecondsSinceEpoch.toString().substring(9)}-$seq';

    final tenant = Tenant(
      id: tenantId,
      fullName: fullName.trim(),
      phone: phone.trim(),
      email: email.trim(),
      originAddress: originAddress.trim(),
      parentName: parentName.trim(),
      parentPhone: parentPhone.trim(),
      password: PasswordSecurity.hashPassword(password),
      ktpNumber: ktpNumber.trim(),
      ktpFileName:
          'ktp_${fullName.trim().toLowerCase().replaceAll(" ", "_")}.jpg',
      ktpConsentAccepted: true,
      roomId: room.id,
      roomNumberSnapshot: room.number,
      isActive: true,
      leaseStartDate: now,
      leaseEndDate: now.add(Duration(days: 30 * monthsPaid)),
    );

    _tenants.insert(0, tenant);
    _occupyRoom(room.id, tenant.id);

    // Buat jadwal tagihan berikutnya
    _invoices.insert(
      0,
      Invoice(
        id: 'INV-${now.microsecondsSinceEpoch.toString().substring(8)}-$seq',
        tenantId: tenant.id,
        tenantName: tenant.fullName,
        roomNumber: room.number,
        roomPricePerMonth: room.pricePerMonth,
        selectedMonths: 1,
        dueDate: tenant.leaseEndDate,
        status: InvoiceStatus.unpaid,
      ),
    );

    notifyListeners();
    _syncRemote(() => apiClient.postJson('/tenants', {
          'id': tenant.id,
          'fullName': tenant.fullName,
          'phone': tenant.phone,
          'email': tenant.email,
          'originAddress': tenant.originAddress,
          'parentName': tenant.parentName,
          'parentPhone': tenant.parentPhone,
          'passwordHash': tenant.password,
          'ktpNumber': tenant.ktpNumber,
          'ktpFileName': tenant.ktpFileName,
          'roomId': roomId,
          'monthsPaid': monthsPaid,
        }));
  }

  /// FR-19: Admin mengubah data penghuni (penghuni tidak bisa mengubah sendiri)
  void updateTenantByAdmin({
    required String tenantId,
    required String fullName,
    required String phone,
    required String email,
    required String originAddress,
    required String parentName,
    required String parentPhone,
    required String ktpNumber,
  }) {
    final tenant = _tenants.firstWhere((t) => t.id == tenantId);
    tenant.fullName = fullName.trim();
    tenant.phone = phone.trim();
    tenant.email = email.trim();
    tenant.originAddress = originAddress.trim();
    tenant.parentName = parentName.trim();
    tenant.parentPhone = parentPhone.trim();
    tenant.ktpNumber = ktpNumber.trim();
    notifyListeners();
    _syncRemote(() => apiClient.putJson('/tenants', {
          'id': tenant.id,
          'fullName': tenant.fullName,
          'phone': tenant.phone,
          'email': tenant.email,
          'originAddress': tenant.originAddress,
          'parentName': tenant.parentName,
          'parentPhone': tenant.parentPhone,
          'ktpNumber': tenant.ktpNumber,
        }));
  }

  /// FR-22: Admin mereset kata sandi penghuni (disimpan ter-hash NFR-02)
  void resetTenantPassword(String tenantId, String newPassword) {
    final tenant = _tenants.firstWhere((t) => t.id == tenantId);
    tenant.password = PasswordSecurity.hashPassword(newPassword);
    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-PWD-${DateTime.now().microsecondsSinceEpoch}',
        targetAudience: tenant.id,
        channel: 'SISTEM & EMAIL',
        title: 'Kata Sandi Direset oleh Admin',
        message:
            'Kata sandi akun Estopa Kos Anda telah direset oleh Admin sesuai permintaan.',
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
    _syncRemote(() => apiClient.postJson('/tenants/reset-password', {
          'tenantId': tenantId,
          'passwordHash': tenant.password,
        }));
  }

  /// FR-21 & NFR-07: Saat admin mengosongkan kamar, akun penghuni sebelumnya nonaktif & tidak bisa login,
  /// namun riwayat pembayaran dan keluhan tetap tersimpan.
  void vacateRoom(String roomId) {
    final room = _rooms.firstWhere((r) => r.id == roomId);
    final oldTenantId = room.currentTenantId;

    room.status = RoomStatus.available;
    room.currentTenantId = null;
    room.holdExpiresAt = null;

    if (oldTenantId != null) {
      final tenantIdx = _tenants.indexWhere((t) => t.id == oldTenantId);
      if (tenantIdx != -1) {
        final t = _tenants[tenantIdx];
        t.isActive = false;
        t.roomId = null;
        t.roomNumberSnapshot = '${room.number} (Sudah Keluar)';
        // Hapus foto KTP & seluruh data sensitif (privasi UU PDP); pertahankan nama & info kamar sebelumnya
        t.phone = '-';
        t.email = '-';
        t.originAddress = '-';
        t.parentName = '-';
        t.parentPhone = '-';
        t.password = 'REVOKED';
        t.ktpNumber = '-';
        t.ktpFileName = 'DIHAPUS (Privasi)';
        t.ktpImageBase64 = null;
        t.ktpConsentAccepted = false;
      }
      _invoices.removeWhere(
        (inv) =>
            inv.tenantId == oldTenantId && inv.status != InvoiceStatus.paid,
      );
    }
    // Bersihkan kunci idempotensi lama kamar ini agar mantan penghuni bisa memesan kamar yang sama lagi
    _processedWebhookKeys.removeWhere(
      (k) => k.startsWith('BOOKING:${room.number}:'),
    );

    notifyListeners();
    _syncRemote(() => apiClient.postJson('/rooms/vacate', {'roomId': roomId}));
  }

  // ==================== LAPORAN KELUHAN (FR-23 s.d. FR-25) ====================
  void createComplaint({
    required Tenant tenant,
    required String category,
    required String description,
    String? attachmentName,
    String? attachmentImageBase64,
  }) {
    final now = DateTime.now();
    final cmp = Complaint(
      id: 'CMP-${now.microsecondsSinceEpoch.toString().substring(8)}-${++_localIdSeq}',
      tenantId: tenant.id,
      tenantName: tenant.fullName,
      roomNumber: tenant.roomNumberSnapshot,
      category: category,
      description: description.trim(),
      attachmentName: attachmentName,
      attachmentImageBase64: attachmentImageBase64,
      createdAt: now,
      status: ComplaintStatus.submitted,
    );
    _complaints.insert(0, cmp);

    // Notifikasi ke Admin (FR-24)
    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-CMP-${now.microsecondsSinceEpoch}',
        targetAudience: 'ADMIN',
        channel: 'SISTEM',
        title: 'Keluhan Baru Kamar ${tenant.roomNumberSnapshot} ($category)',
        message: '${tenant.fullName}: "${description.trim()}"',
        createdAt: now,
      ),
    );
    notifyListeners();
    _syncRemote(() => apiClient.postJson('/complaints', {
          'id': cmp.id,
          'tenantId': cmp.tenantId,
          'tenantName': cmp.tenantName,
          'roomNumber': cmp.roomNumber,
          'category': cmp.category,
          'description': cmp.description,
          'attachmentName': cmp.attachmentName,
          'attachmentImageBase64': cmp.attachmentImageBase64,
          'createdAt': cmp.createdAt.toIso8601String(),
        }));
  }

  Future<bool> updateComplaintStatus({
    required String complaintId,
    required ComplaintStatus newStatus,
    String? adminNote,
  }) async {
    final cmp = _complaints.firstWhere((c) => c.id == complaintId);
    cmp.status = newStatus;
    if (adminNote != null && adminNote.trim().isNotEmpty) {
      cmp.adminNote = adminNote.trim();
    }

    final notifMessage =
        'Keluhan "${cmp.category}" Anda kini berstatus ${cmp.statusLabel}.${cmp.adminNote != null ? " Catatan Admin: ${cmp.adminNote}" : ""}';

    // Penghuni menerima notifikasi saat status keluhan berubah
    _notifications.insert(
      0,
      AppNotification(
        id: 'NTF-CMPUPD-${DateTime.now().microsecondsSinceEpoch}',
        targetAudience: cmp.tenantId,
        channel: 'SISTEM & EMAIL',
        title: 'Status Keluhan Diperbarui: ${cmp.statusLabel}',
        message: notifMessage,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();

    final hasToken =
        apiClient.authToken != null && apiClient.authToken!.trim().isNotEmpty;
    if (!_isBackendConnected && !hasToken) return true;
    try {
      await apiClient.patchJson('/complaints/status', {
        'complaintId': cmp.id,
        'tenantId': cmp.tenantId,
        'category': cmp.category,
        'status': cmp.status.name,
        'statusLabel': cmp.statusLabel,
        'adminNote': cmp.adminNote,
        'message': notifMessage,
      });
      await syncFromBackend();
      return true;
    } catch (e) {
      _lastSyncError = e.toString();
      notifyListeners();
      return false;
    }
  }

  /// Hapus keluhan (penghuni hanya boleh menghapus keluhannya sendiri; admin bisa hapus semua).
  Future<bool> deleteComplaint(String complaintId) async {
    final idx = _complaints.indexWhere((c) => c.id == complaintId);
    if (idx == -1) return false;
    final target = _complaints[idx];
    if (_currentUserRole == UserRole.tenant &&
        _currentTenant != null &&
        target.tenantId != _currentTenant!.id) {
      return false;
    }

    _complaints.removeAt(idx);
    notifyListeners();

    final hasToken =
        apiClient.authToken != null && apiClient.authToken!.trim().isNotEmpty;
    if (!_isBackendConnected && !hasToken) return true;
    try {
      await apiClient.postJson('/complaints/delete', {
        'complaintId': complaintId,
      });
      await syncFromBackend();
      return true;
    } catch (e) {
      // Kembalikan item jika gagal terhapus di server
      _complaints.insert(idx.clamp(0, _complaints.length), target);
      _lastSyncError = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ==================== PENGUMUMAN (FR-26 s.d. FR-28) ====================
  void createAnnouncement({
    required String title,
    required String content,
  }) {
    final now = DateTime.now();
    final ann = Announcement(
      id: 'ANN-${now.microsecondsSinceEpoch.toString().substring(8)}-${++_localIdSeq}',
      title: title.trim(),
      content: content.trim(),
      createdAt: now,
    );
    _announcements.insert(0, ann);

    // FR-27: Kirim notifikasi ke seluruh penghuni aktif
    for (final t in _tenants.where((t) => t.isActive)) {
      _notifications.insert(
        0,
        AppNotification(
          id: 'NTF-ANN-${now.microsecondsSinceEpoch}-${t.id}',
          targetAudience: t.id,
          channel: 'SISTEM & EMAIL',
          title: 'Pengumuman Baru: ${ann.title}',
          message: ann.content,
          createdAt: now,
        ),
      );
    }
    notifyListeners();
    _syncRemote(() => apiClient.postJson('/announcements', {
          'id': ann.id,
          'title': ann.title,
          'content': ann.content,
          'createdAt': ann.createdAt.toIso8601String(),
        }));
  }

  /// FR-28: Penghuni membaca pengumuman dan status "Sudah dibaca" tercatat
  void markAnnouncementRead(String announcementId, String tenantId) {
    final ann = _announcements.firstWhere((a) => a.id == announcementId);
    if (!ann.readByTenantIds.contains(tenantId)) {
      ann.readByTenantIds.add(tenantId);
      notifyListeners();
      _syncRemote(() => apiClient.postJson('/announcements/read', {
            'announcementId': announcementId,
            'tenantId': tenantId,
          }));
    }
  }

  /// Hapus pengumuman:
  /// - Jika [forTenantId] diisi (sisi Penghuni), hanya dihapus/disembunyikan untuk akun penghuni tersebut.
  /// - Jika Admin ([forTenantId] null & role admin), dihapus permanen untuk semua penghuni.
  Future<bool> deleteAnnouncement(
    String announcementId, {
    String? forTenantId,
  }) async {
    final effectiveTenantId = forTenantId ??
        (_currentUserRole == UserRole.tenant ? _currentTenant?.id : null);
    final hasToken =
        apiClient.authToken != null && apiClient.authToken!.trim().isNotEmpty;

    if (effectiveTenantId != null) {
      final set = _dismissedAnnouncementsByTenant.putIfAbsent(
        effectiveTenantId,
        () => <String>{},
      );
      final added = set.add(announcementId);
      notifyListeners();
      if (!_isBackendConnected && !hasToken) return true;
      try {
        await apiClient.postJson('/announcements/delete', {
          'announcementId': announcementId,
        });
        await syncFromBackend();
        return true;
      } catch (e) {
        if (added) set.remove(announcementId);
        _lastSyncError = e.toString();
        notifyListeners();
        return false;
      }
    }

    final idx = _announcements.indexWhere((a) => a.id == announcementId);
    if (idx == -1) return false;
    final removed = _announcements.removeAt(idx);
    notifyListeners();
    if (!_isBackendConnected && !hasToken) return true;
    try {
      await apiClient.postJson('/announcements/delete', {
        'announcementId': announcementId,
      });
      await syncFromBackend();
      return true;
    } catch (e) {
      _announcements.insert(idx.clamp(0, _announcements.length), removed);
      _lastSyncError = e.toString();
      notifyListeners();
      return false;
    }
  }
}
