import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cntohaplikasi/main.dart';
import 'package:cntohaplikasi/models/models.dart';
import 'package:cntohaplikasi/screens/admin_dashboard_screen.dart';
import 'package:cntohaplikasi/screens/booking_flow_screen.dart';
import 'package:cntohaplikasi/screens/login_screen.dart';
import 'package:cntohaplikasi/screens/tenant_dashboard_screen.dart';
import 'package:cntohaplikasi/state/estopa_store.dart';
import 'package:cntohaplikasi/utils/security.dart';
import 'package:cntohaplikasi/utils/validators.dart';

void main() {
  group('Estopa Kos PRD Unit & Edge-Case Tests (B-20)', () {
    test('FR-02 & FR-04: Rumus total tagihan & denda keterlambatan akurat', () {
      // Total = harga kamar x bulan + Rp35.000 x bulan + Rp4.000 per transaksi
      final normalTotal = CostConstants.calculateTotal(
        roomPricePerMonth: 1250000,
        months: 3,
      );
      expect(normalTotal, (1250000 * 3) + (35000 * 3) + 4000);

      // Dengan denda keterlambatan 3 hari (3 x Rp50.000 = Rp150.000)
      final overdueTotal = CostConstants.calculateTotal(
        roomPricePerMonth: 1250000,
        months: 1,
        lateDays: 3,
      );
      expect(overdueTotal, 1250000 + 35000 + 4000 + (50000 * 3));
    });

    test('NFR-02: Password disimpan dalam bentuk ter-hash dan terverifikasi', () {
      final hash = PasswordSecurity.hashPassword('rahasia123');
      expect(hash, isNot('rahasia123'));
      expect(hash.startsWith('sha256\$'), isTrue);
      expect(PasswordSecurity.verifyPassword('rahasia123', hash), isTrue);
      expect(PasswordSecurity.verifyPassword('salah', hash), isFalse);
    });

    test('FR-12 s.d. FR-16 + Uji Kasus Batas: Tahan 20m, Pemesanan Ganda, Webhook Ganda', () {
      final store = EstopaStore();
      expect(store.rooms.length, 39);
      expect(store.rooms.where((r) => r.number == 'UJI-1'), isEmpty);

      final targetRoom = store.availableRooms.first;
      final hold = store.createBookingHold(
        room: targetRoom,
        months: 1,
        fullName: 'Budi Pratama',
        phone: '081234567890',
        email: 'budi@polmed.ac.id',
        originAddress: 'Medan',
        parentName: 'Ayah Budi',
        parentPhone: '081299998888',
        password: 'password123',
        ktpNumber: '1271010101010001',
        ktpFileName: 'ktp_budi.jpg',
        ktpConsent: true,
      );

      // Kamar ditahan (held)
      expect(targetRoom.status, RoomStatus.held);

      // Kasus Batas 1: Pemesanan ganda pada kamar yang sedang ditahan harus ditolak
      expect(
        () => store.createBookingHold(
          room: targetRoom,
          months: 1,
          fullName: 'Pemesan Kedua',
          phone: '081200000000',
          email: 'kedua@polmed.ac.id',
          originAddress: 'Medan',
          parentName: 'Ortu',
          parentPhone: '081211111111',
          password: 'password123',
          ktpNumber: '1271000000000000',
          ktpFileName: 'ktp2.jpg',
          ktpConsent: true,
        ),
        throwsStateError,
      );

      // Kasus Batas 2: Jika kedaluwarsa (FR-15): kamar kembali kosong & data sementara dihapus
      store.expireBookingHold(hold.id);
      expect(targetRoom.status, RoomStatus.available);
      expect(store.bookingHolds.where((h) => h.id == hold.id), isEmpty);

      // Buat pemesanan baru lalu selesaikan pembayaran (FR-16)
      final hold2 = store.createBookingHold(
        room: targetRoom,
        months: 3,
        fullName: 'Siti Rahma',
        phone: '081234560000',
        email: 'siti@polmed.ac.id',
        originAddress: 'Binjai',
        parentName: 'Ayah Siti',
        parentPhone: '081277776666',
        password: 'sitiPassword',
        ktpNumber: '1271020202020002',
        ktpFileName: 'ktp_siti.jpg',
        ktpConsent: true,
      );
      final paymentsCountBefore = store.payments.length;
      final newTenant = store.completeBookingPayment(hold2.id);

      // Kasus Batas 3: Webhook ganda tidak boleh mencatat pembayaran dua kali
      store.completeBookingPayment(hold2.id);
      expect(store.payments.length, paymentsCountBefore + 1);

      expect(targetRoom.status, RoomStatus.occupied);
      expect(newTenant.isActive, isTrue);

      // Akun otomatis bisa login dengan email maupun nomor HP (FR-29)
      final loginRes = store.login('siti@polmed.ac.id', 'sitiPassword');
      expect(loginRes.success, isTrue);
      expect(loginRes.role, UserRole.tenant);
    });

    test('Aplikasi baru mulai kosong tanpa penghuni dummy dan semua kamar kosong', () {
      final store = EstopaStore();
      expect(store.tenants, isEmpty);
      expect(store.bookingHolds, isEmpty);
      expect(store.invoices, isEmpty);
      expect(store.payments, isEmpty);
      expect(store.complaints, isEmpty);
      expect(store.announcements, isEmpty);
      expect(store.rooms.length, 39);
      expect(store.availableRooms.length, 39);
    });

    test('FR-21 & NFR-07: Kosongkan kamar menonaktifkan akun tapi menjaga riwayat', () {
      final store = EstopaStore();
      final room2 = store.rooms.firstWhere((r) => r.id == 'RM-2');
      final hold = store.createBookingHold(
        room: room2,
        months: 1,
        fullName: 'Nadia Salsabila',
        phone: '081260001111',
        email: 'nadia@gmail.com',
        originAddress: 'Medan',
        parentName: 'H. Ahmad',
        parentPhone: '081361112222',
        password: 'password123',
        ktpNumber: '1209015504040001',
        ktpFileName: 'ktp_nadia.jpg',
        ktpConsent: true,
      );
      store.completeBookingPayment(hold.id, hold);
      final paymentsBefore = store.payments.length;
      expect(paymentsBefore, 1);

      // Kosongkan Kamar 2 milik Nadia
      store.vacateRoom('RM-2');

      final archived = store.tenants.firstWhere((t) => !t.isActive);
      // Nama & info kamar sebelumnya tetap ada, namun foto KTP & semua data pribadi dihapus
      expect(archived.fullName, 'Nadia Salsabila');
      expect(archived.roomNumberSnapshot, contains('2 (Sudah Keluar)'));
      expect(archived.ktpImageBase64, isNull);
      expect(archived.ktpNumber, '-');
      expect(archived.email, '-');
      expect(archived.phone, '-');
      expect(archived.originAddress, '-');
      expect(archived.parentName, '-');
      expect(archived.parentPhone, '-');

      final loginAttempt = store.login(
        'nadia@gmail.com',
        'password123',
      );
      expect(loginAttempt.success, isFalse);
      // Riwayat pembayaran tetap utuh (NFR-07)
      expect(store.payments.length, paymentsBefore);

      // Email & No. HP lama kini bisa dipakai mendaftar kamar baru lagi
      final rebook = store.createBookingHold(
        room: room2,
        months: 1,
        fullName: 'Nadia Salsabila',
        phone: '081260001111',
        email: 'nadia@gmail.com',
        originAddress: 'Medan Baru',
        parentName: 'H. Ahmad',
        parentPhone: '081361112222',
        password: 'passwordBaru123',
        ktpNumber: '1209015504040001',
        ktpFileName: 'ktp_nadia_baru.jpg',
        ktpConsent: true,
      );
      final reactivated = store.completeBookingPayment(rebook.id, rebook);
      expect(reactivated.isActive, isTrue);
      expect(store.login('nadia@gmail.com', 'passwordBaru123').success, isTrue);
    });

    test('FR-23 s.d. FR-28: Alur keluhan dan status baca pengumuman berjalan', () {
      final store = EstopaStore();
      store.addTenantByAdmin(
        fullName: 'Penghuni Uji',
        phone: '081260009999',
        email: 'uji@gmail.com',
        originAddress: 'Medan',
        parentName: 'Ortu Uji',
        parentPhone: '081360009999',
        password: 'password123',
        ktpNumber: '1271010101010099',
        roomId: 'RM-2',
        monthsPaid: 1,
      );
      final tenant = store.tenants.firstWhere((t) => t.isActive);

      store.createComplaint(
        tenant: tenant,
        category: 'Listrik / Lampu',
        description: 'Saklar lampu kamar agak longgar',
      );
      final latestComplaint = store.complaints.first;
      expect(latestComplaint.status, ComplaintStatus.submitted);

      store.updateComplaintStatus(
        complaintId: latestComplaint.id,
        newStatus: ComplaintStatus.resolved,
        adminNote: 'Sudah diganti saklar baru oleh penjaga kos.',
      );
      expect(latestComplaint.status, ComplaintStatus.resolved);

      store.createAnnouncement(
        title: 'Uji Pengumuman',
        content: 'Isi pengumuman uji',
      );
      final latestAnn = store.announcements.first;
      expect(latestAnn.readByTenantIds.contains(tenant.id), isFalse);

      store.markAnnouncementRead(latestAnn.id, tenant.id);
      expect(latestAnn.readByTenantIds.contains(tenant.id), isTrue);
    });

    test(
      'FR-16: completeBookingPayment tetap berhasil dengan fallbackHold jika id hold berubah setelah sinkronisasi',
      () {
        final store = EstopaStore();
        final room = store.rooms.firstWhere(
          (r) => r.status == RoomStatus.available,
        );
        final hold = store.createBookingHold(
          room: room,
          months: 2,
          fullName: 'Dewi Anggraini',
          phone: '081299001122',
          email: 'dewi.anggraini@gmail.com',
          originAddress: 'Medan',
          parentName: 'Ibu Dewi',
          parentPhone: '081399001133',
          password: 'passwordDewi',
          ktpNumber: '1276014506050099',
          ktpFileName: 'ktp_dewi.jpg',
          ktpConsent: true,
        );

        // Simulasikan skenario saat sync backend / state menghilangkan id 'BKG-...'
        // dari _bookingHolds sementara layar QR masih memegang objek hold awal.
        store.expireBookingHold(hold.id);
        expect(store.bookingHolds.where((b) => b.id == hold.id), isEmpty);
        final paymentsBefore = store.payments.length;

        final tenant = store.completeBookingPayment(hold.id, hold);
        final duplicateTenant = store.completeBookingPayment(hold.id, hold);

        expect(tenant.email, 'dewi.anggraini@gmail.com');
        expect(duplicateTenant.id, tenant.id);
        expect(store.payments.length, paymentsBefore + 1);
        expect(room.status, RoomStatus.occupied);
      },
    );
  });

  testWidgets(
    'Beranda Estopa Kos: header & banner tetap diam saat daftar kamar di-scroll, tanpa Pesan Tanpa Login',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const EstopaKosApp());
      expect(find.text('Estopa Kos'), findsOneWidget);
      expect(find.textContaining('Kamar Kosong'), findsWidgets);
      expect(find.text('Pesan Tanpa Login'), findsNothing);
      expect(
        find.text('Cek Kamar Kosong & Pesan Langsung via QRIS'),
        findsOneWidget,
      );

      // Scroll daftar kamar ke bawah -> header & banner tetap diam di atas
      await tester.drag(find.byType(ListView).first, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(find.text('Estopa Kos'), findsOneWidget);
      expect(
        find.text('Cek Kamar Kosong & Pesan Langsung via QRIS'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Keluhan penghuni menyediakan Kamera & Galeri dan foto keluhan tampil di Admin',
    (WidgetTester tester) async {
      const samplePngBase64 =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

      final store = EstopaStore();
      store.addTenantByAdmin(
        fullName: 'Andi Pelapor',
        phone: '081255443322',
        email: 'andi@gmail.com',
        originAddress: 'Medan',
        parentName: 'Ayah Andi',
        parentPhone: '081355443322',
        password: 'password123',
        ktpNumber: '1271010101010077',
        roomId: 'RM-1',
        monthsPaid: 1,
      );
      final tenant = store.tenants.first;
      store.login(tenant.email, 'password123');

      await tester.pumpWidget(
        MaterialApp(home: TenantDashboardScreen(store: store)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Keluhan').last);
      await tester.pumpAndSettle();
      expect(find.text('Buka Kamera'), findsOneWidget);
      expect(find.text('Dari Galeri'), findsOneWidget);

      // Kirim keluhan dengan bukti foto base64
      store.createComplaint(
        tenant: tenant,
        category: 'Air / Kamar Mandi',
        description: 'Kran bocor deras',
        attachmentName: 'bukti_kran.png',
        attachmentImageBase64: samplePngBase64,
      );

      // Buka Dashboard Admin Tab Keluhan -> pastikan foto keluhan tampil ke Admin
      await tester.pumpWidget(
        MaterialApp(home: AdminDashboardScreen(store: store)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluhan').last);
      await tester.pumpAndSettle();

      expect(find.text('Kran bocor deras'), findsOneWidget);
      expect(find.text('Lihat Foto'), findsOneWidget);
    },
  );

  test('Sesi login tersimpan persisten di SharedPreferences dan pulih saat buka ulang', () async {
    SharedPreferences.setMockInitialValues({});
    final store1 = EstopaStore()
      ..apiClient.setBaseUrl('http://127.0.0.1:59999/api');
    final res = await store1.loginAsync('admin', 'admin123');
    expect(res.success, isTrue);

    // Simulasikan aplikasi ditutup dan dibuka kembali dengan instance EstopaStore baru
    final store2 = EstopaStore()
      ..apiClient.setBaseUrl('http://127.0.0.1:59999/api');
    final restored = await store2.restoreSession();
    expect(restored, isTrue);
    expect(store2.currentUserRole, UserRole.admin);

    // Setelah logout, sesi tidak lagi terpulihkan
    await store2.logout();
    final store3 = EstopaStore()
      ..apiClient.setBaseUrl('http://127.0.0.1:59999/api');
    final restoredAfterLogout = await store3.restoreSession();
    expect(restoredAfterLogout, isFalse);
  });

  testWidgets(
    'Dashboard Penghuni: konfirmasi +1 Hr Telat dan Buat QR tetap menampilkan tagihan',
    (WidgetTester tester) async {
      final store = EstopaStore();
      final room = store.rooms.firstWhere(
        (r) => r.status == RoomStatus.available,
      );
      final hold = store.createBookingHold(
        room: room,
        months: 1,
        fullName: 'Rina Marlina',
        phone: '081288990011',
        email: 'rina.marlina@gmail.com',
        originAddress: 'Medan',
        parentName: 'Ibu Rina',
        parentPhone: '081388990022',
        password: 'SandiRina123',
        ktpNumber: '1276014506050088',
        ktpFileName: 'ktp_rina.jpg',
        ktpConsent: true,
      );
      expect(
        store.pendingPlainPasswordFor(holdId: hold.id, email: hold.email),
        'SandiRina123',
      );
      final tenant = store.completeBookingPayment(hold.id, hold);
      store.login(tenant.email, 'SandiRina123');

      await tester.pumpWidget(
        MaterialApp(home: TenantDashboardScreen(store: store)),
      );
      await tester.pumpAndSettle();

      // Awalnya ada tagihan & riwayat pembayaran awal
      expect(find.text('Belum ada tagihan.'), findsNothing);
      expect(find.text('Belum ada riwayat pembayaran.'), findsNothing);

      // Tekan +1 Hr Telat -> dialog konfirmasi muncul
      await tester.tap(find.text('+1 Hr Telat'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Apakah anda ingin menambahkan 1 hari denda?'),
        findsOneWidget,
      );

      // Pilih Batal -> denda tidak bertambah
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      final myInv = store.invoices.firstWhere((i) => i.tenantId == tenant.id);
      expect(myInv.lateDays, 0);

      // Tekan +1 Hr Telat lagi lalu Ya, Tambahkan
      await tester.tap(find.text('+1 Hr Telat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, Tambahkan'));
      await tester.pumpAndSettle();
      expect(myInv.lateDays, 1);

      // Tekan Buat QR Tagihan -> tagihan & riwayat tetap tampil dan QR muncul (tanpa tombol simulasi sandbox)
      await tester.tap(find.text('Buat QR Tagihan (Berlaku 24 Jam)'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada tagihan.'), findsNothing);
      expect(find.text('Belum ada riwayat pembayaran.'), findsNothing);
      expect(find.text('Simulasi Bayar Lunas (Webhook)'), findsNothing);
      expect(find.text('DUITKU QRIS'), findsOneWidget);
    },
  );

  testWidgets(
    'Admin melihat foto kamar, data calon penghuni masuk, dan foto KTP penghuni',
    (WidgetTester tester) async {
      const samplePngBase64 =
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

      final store = EstopaStore();
      final smallRoom = store.rooms.firstWhere((r) => r.number == '1');
      final largeRoom = store.rooms.firstWhere((r) => r.number == '11');
      expect(smallRoom.effectivePhotoAsset, 'assets/images/kamar_kecil.jpg');
      expect(largeRoom.effectivePhotoAsset, 'assets/images/kamar_besar_ac.jpg');

      // Buat pemesanan calon penghuni dengan foto KTP base64
      final hold = store.createBookingHold(
        room: smallRoom,
        months: 2,
        fullName: 'Citra Kirana',
        phone: '081255667788',
        email: 'citra.kirana@gmail.com',
        originAddress: 'Jl. Gatot Subroto No. 9, Medan',
        parentName: 'Bapak Agus',
        parentPhone: '081355667799',
        password: 'PasswordCitra123',
        ktpNumber: '1276014506050123',
        ktpFileName: 'ktp_citra.png',
        ktpImageBase64: samplePngBase64,
        ktpConsent: true,
      );
      expect(hold.ktpImageBase64, samplePngBase64);

      // Pump AdminDashboardScreen lalu buka tab Penghuni & Kamar
      await tester.pumpWidget(
        MaterialApp(home: AdminDashboardScreen(store: store)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Penghuni').last);
      await tester.pumpAndSettle();

      // Pastikan nomor kamar 1 digit ('2') tidak memicu RangeError dan calon penghuni tampil
      expect(find.text('Calon Penghuni Masuk (1)'), findsOneWidget);
      expect(find.text('Citra Kirana'), findsOneWidget);

      // Buka detail calon penghuni & pastikan seluruh data + foto KTP tampil
      await tester.tap(find.text('Citra Kirana'));
      await tester.pumpAndSettle();
      expect(find.text('Data Calon Penghuni: Citra Kirana'), findsOneWidget);
      expect(find.text('Jl. Gatot Subroto No. 9, Medan'), findsOneWidget);
      expect(find.text('Bapak Agus'), findsOneWidget);
      expect(find.text('Perbesar KTP'), findsOneWidget);
      expect(base64Decode(samplePngBase64), isNotEmpty);

      await tester.tap(find.text('Tutup'));
      await tester.pumpAndSettle();

      // Selesaikan pembayaran calon penghuni -> pindah ke penghuni aktif dengan ktpImageBase64 tetap ada
      final paidTenant = store.completeBookingPayment(hold.id, hold);
      expect(paidTenant.ktpImageBase64, samplePngBase64);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Citra Kirana'));
      await tester.pumpAndSettle();
      expect(find.text('Data Penghuni & KTP: Citra Kirana'), findsOneWidget);
      expect(find.text('Perbesar KTP'), findsOneWidget);
    },
  );

  testWidgets(
    'Login Admin pakai username & password, tanpa tombol pintasan demo',
    (WidgetTester tester) async {
      final store = EstopaStore();

      // Login admin gagal jika password salah
      expect(store.login('admin', 'salah').success, isFalse);
      // Login admin berhasil dengan username 'admin' + password valid
      final ok = store.login('admin', 'admin123');
      expect(ok.success, isTrue);
      expect(ok.role, UserRole.admin);
      store.logout();

      await tester.pumpWidget(
        MaterialApp(
          home: LoginScreen(store: store),
        ),
      );
      await tester.pumpAndSettle();

      // Tidak ada lagi tombol pintasan akun demo / 1-tap Masuk Admin
      expect(find.text('Pintasan Akun Demo'), findsNothing);
      expect(find.text('Masuk Admin'), findsNothing);
      expect(find.text('Username, Email, atau Nomor HP'), findsOneWidget);
    },
  );

  testWidgets(
    'Formulir pemesanan tidak memiliki tombol Isi Data Uji',
    (WidgetTester tester) async {
      final store = EstopaStore();
      final room = store.rooms.firstWhere((r) => r.number == '1');
      await tester.pumpWidget(
        MaterialApp(
          home: RoomDetailAndBookingScreen(store: store, room: room),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Formulir Pemesanan Online'), findsOneWidget);
      expect(find.text('Isi Data Uji'), findsNothing);
    },
  );

  testWidgets(
    'Admin filter penghuni Aktif/Nonaktif, nonaktif di bawah, dan edit data penghuni',
    (WidgetTester tester) async {
      final store = EstopaStore();
      store.addTenantByAdmin(
        fullName: 'Penghuni Pertama',
        phone: '081211110001',
        email: 'pertama@gmail.com',
        originAddress: 'Medan',
        parentName: 'Ayah Pertama',
        parentPhone: '081311110001',
        password: 'password123',
        ktpNumber: '1271010101010001',
        roomId: 'RM-1',
        monthsPaid: 1,
      );
      store.addTenantByAdmin(
        fullName: 'Penghuni Kedua',
        phone: '081211110002',
        email: 'kedua@gmail.com',
        originAddress: 'Binjai',
        parentName: 'Ayah Kedua',
        parentPhone: '081311110002',
        password: 'password123',
        ktpNumber: '1271010101010002',
        roomId: 'RM-2',
        monthsPaid: 1,
      );
      final targetTenant = store.tenants.firstWhere(
        (t) => t.fullName == 'Penghuni Pertama',
      );
      final secondActive = store.tenants.firstWhere(
        (t) => t.fullName == 'Penghuni Kedua',
      );

      // Nonaktifkan penghuni pertama
      store.vacateRoom(targetTenant.roomId!);
      expect(targetTenant.isActive, isFalse);

      await tester.pumpWidget(
        MaterialApp(home: AdminDashboardScreen(store: store)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Penghuni').last);
      await tester.pumpAndSettle();

      final expectedActive = store.tenants.where((t) => t.isActive).length;
      final expectedInactive = store.tenants.where((t) => !t.isActive).length;

      // Filter pill Aktif dan Nonaktif tampil
      expect(find.text('Aktif ($expectedActive)'), findsOneWidget);
      expect(find.text('Nonaktif ($expectedInactive)'), findsOneWidget);

      // Pada tampilan Semua, penghuni nonaktif harus berada di bawah penghuni aktif
      final activeY = tester.getTopLeft(find.text(secondActive.fullName)).dy;
      final inactiveY = tester.getTopLeft(find.text(targetTenant.fullName)).dy;
      expect(inactiveY, greaterThan(activeY));

      // Filter ke Nonaktif: hanya penghuni nonaktif yang tampil
      await tester.tap(find.text('Nonaktif ($expectedInactive)'));
      await tester.pumpAndSettle();
      expect(find.text(targetTenant.fullName), findsOneWidget);
      expect(find.text(secondActive.fullName), findsNothing);

      // Filter ke Aktif: penghuni nonaktif hilang, penghuni aktif tampil
      await tester.tap(find.text('Aktif ($expectedActive)'));
      await tester.pumpAndSettle();
      expect(find.text(targetTenant.fullName), findsNothing);
      expect(find.text(secondActive.fullName), findsOneWidget);

      // Edit data penghuni lewat tombol Edit
      await tester.tap(find.text('Edit').first);
      await tester.pumpAndSettle();
      expect(find.text('Edit Data Penghuni'), findsOneWidget);

      final nameField = find.widgetWithText(TextField, 'Nama Lengkap');
      await tester.enterText(nameField, 'Nama Baru Teruji');
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(secondActive.fullName, 'Nama Baru Teruji');
      expect(find.text('Nama Baru Teruji'), findsOneWidget);
    },
  );

  test('Revisi Denda: denda terlambat ikut dikali durasi sewa (1/3/6/12 bln)', () {
    expect(CostConstants.calculateLateFee(lateDays: 2, months: 1), 100000);
    expect(CostConstants.calculateLateFee(lateDays: 2, months: 3), 300000);
    expect(CostConstants.calculateLateFee(lateDays: 2, months: 6), 600000);
    expect(CostConstants.calculateLateFee(lateDays: 2, months: 12), 1200000);

    final totalYearlyLate = CostConstants.calculateTotal(
      roomPricePerMonth: 900000,
      months: 12,
      lateDays: 1,
    );
    expect(totalYearlyLate, (900000 * 12) + (35000 * 12) + 4000 + (50000 * 12));

    final store = EstopaStore();
    final room = store.availableRooms.first;
    store.addTenantByAdmin(
      fullName: 'Penghuni Denda',
      phone: '081234561111',
      email: 'denda@gmail.com',
      originAddress: 'Medan',
      parentName: 'Ortu',
      parentPhone: '081334561111',
      password: 'password123',
      ktpNumber: '1271010101011234',
      roomId: room.id,
      monthsPaid: 1,
    );
    final t = store.tenants.firstWhere((x) => x.email == 'denda@gmail.com');
    final inv = store.invoices.firstWhere((i) => i.tenantId == t.id);
    store.simulateAddLateDay(inv.id);
    expect(inv.lateFeeSubtotal, 50000);
    store.updateInvoiceMonths(inv.id, 12);
    expect(inv.lateFeeSubtotal, 600000);
  });

  test('Revisi Validasi: No. HP 11-13 digit, Email @ + domain valid, NIK tepat 16 digit', () {
    // Nomor HP
    expect(EstopaValidators.validatePhone('08123'), isNotNull);
    expect(EstopaValidators.validatePhone('08123456789012'), isNotNull);
    expect(EstopaValidators.validatePhone('0812abc67890'), isNotNull);
    expect(EstopaValidators.validatePhone('000000000000'), isNotNull);
    expect(EstopaValidators.validatePhone('08123456789'), isNull);
    expect(EstopaValidators.validatePhone('081234567890'), isNull);
    expect(EstopaValidators.validatePhone('0812345678901'), isNull);

    // Email
    expect(EstopaValidators.validateEmail('asal'), isNotNull);
    expect(EstopaValidators.validateEmail('asal@'), isNotNull);
    expect(EstopaValidators.validateEmail('asal@gmail'), isNotNull);
    expect(EstopaValidators.validateEmail('asal@gmail.xyz'), isNotNull);
    expect(EstopaValidators.validateEmail('nama@gmail.com'), isNull);
    expect(EstopaValidators.validateEmail('mhs@polmed.ac.id'), isNull);
    expect(EstopaValidators.validateEmail('cs@estopakos.co.id'), isNull);
    expect(EstopaValidators.validateEmail('info@estopakos.id'), isNull);

    // NIK KTP
    expect(EstopaValidators.validateNik('12345678'), isNotNull);
    expect(EstopaValidators.validateNik('127101010101000'), isNotNull);
    expect(EstopaValidators.validateNik('12710101010100012'), isNotNull);
    expect(EstopaValidators.validateNik('1111111111111111'), isNotNull);
    expect(EstopaValidators.validateNik('1271010101010001'), isNull);
  });

  test('Revisi Hapus: Admin hapus pengumuman global, Penghuni hapus pengumuman sendiri & keluhan sendiri', () async {
    final store = EstopaStore();
    store.addTenantByAdmin(
      fullName: 'Penghuni Satu',
      phone: '081211112222',
      email: 'satu@gmail.com',
      originAddress: 'Medan',
      parentName: 'Ortu 1',
      parentPhone: '081311112222',
      password: 'password123',
      ktpNumber: '1271010101012221',
      roomId: store.availableRooms[0].id,
      monthsPaid: 1,
    );
    store.addTenantByAdmin(
      fullName: 'Penghuni Dua',
      phone: '081211113333',
      email: 'dua@gmail.com',
      originAddress: 'Medan',
      parentName: 'Ortu 2',
      parentPhone: '081311113333',
      password: 'password123',
      ktpNumber: '1271010101013332',
      roomId: store.availableRooms[0].id,
      monthsPaid: 1,
    );
    final t1 = store.tenants.firstWhere((x) => x.email == 'satu@gmail.com');
    final t2 = store.tenants.firstWhere((x) => x.email == 'dua@gmail.com');

    store.createAnnouncement(title: 'Info Air', content: 'Pompa dicek');
    final ann = store.announcements.first;

    // Penghuni 1 hapus pengumuman -> hilang untuk Penghuni 1, masih ada untuk Penghuni 2 & Admin
    final dismissed = await store.deleteAnnouncement(ann.id, forTenantId: t1.id);
    expect(dismissed, isTrue);
    expect(store.announcementsForTenant(t1.id).where((a) => a.id == ann.id), isEmpty);
    expect(store.announcementsForTenant(t2.id).where((a) => a.id == ann.id), isNotEmpty);
    expect(store.announcements.where((a) => a.id == ann.id), isNotEmpty);

    // Admin hapus pengumuman -> hilang untuk semua
    final deletedGlobal = await store.deleteAnnouncement(ann.id);
    expect(deletedGlobal, isTrue);
    expect(store.announcements.where((a) => a.id == ann.id), isEmpty);
    expect(store.announcementsForTenant(t2.id).where((a) => a.id == ann.id), isEmpty);

    // Keluhan: Penghuni 1 tidak boleh hapus keluhan Penghuni 2, tapi boleh hapus keluhannya sendiri
    store.createComplaint(tenant: t1, category: 'Air', description: 'Mati');
    store.createComplaint(tenant: t2, category: 'Wi-Fi', description: 'Lemot');
    final cmp1 = store.complaints.firstWhere((c) => c.tenantId == t1.id);
    final cmp2 = store.complaints.firstWhere((c) => c.tenantId == t2.id);

    store.login('satu@gmail.com', 'password123');
    expect(await store.deleteComplaint(cmp2.id), isFalse);
    expect(store.complaints.where((c) => c.id == cmp2.id), isNotEmpty);
    expect(await store.deleteComplaint(cmp1.id), isTrue);
    expect(store.complaints.where((c) => c.id == cmp1.id), isEmpty);
  });
}
