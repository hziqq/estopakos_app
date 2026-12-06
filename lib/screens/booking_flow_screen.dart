import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../state/estopa_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';
import '../widgets/qris_box.dart';
import 'login_screen.dart';

class RoomDetailAndBookingScreen extends StatefulWidget {
  final EstopaStore store;
  final Room room;

  const RoomDetailAndBookingScreen({
    super.key,
    required this.store,
    required this.room,
  });

  @override
  State<RoomDetailAndBookingScreen> createState() =>
      _RoomDetailAndBookingScreenState();
}

class _RoomDetailAndBookingScreenState
    extends State<RoomDetailAndBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _parentNameCtrl = TextEditingController();
  final _parentPhoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _ktpNumberCtrl = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  int _selectedMonths = 1;
  String? _uploadedKtpFileName;
  Uint8List? _uploadedKtpBytes;
  bool _ktpConsent = false;
  bool _isSubmittingBooking = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _parentNameCtrl.dispose();
    _parentPhoneCtrl.dispose();
    _passwordCtrl.dispose();
    _ktpNumberCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickKtpImage(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1000,
        imageQuality: 75,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      final fileName = picked.name.trim().isNotEmpty
          ? picked.name.trim()
          : 'ktp_${DateTime.now().millisecondsSinceEpoch}.jpg';
      setState(() {
        _uploadedKtpFileName = fileName;
        _uploadedKtpBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal membuka ${source == ImageSource.camera ? 'kamera' : 'galeri'}: $e',
          ),
        ),
      );
    }
  }

  void _showKtpSourcePicker() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text(
                'Pilih Sumber Foto KTP',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                'Ambil foto langsung menggunakan kamera atau pilih dari galeri HP Anda.',
              ),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Buka Kamera (Foto Langsung)'),
              onTap: () {
                Navigator.pop(ctx);
                _pickKtpImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Buka Galeri (Pilih Gambar)'),
              onTap: () {
                Navigator.pop(ctx);
                _pickKtpImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitBooking() async {
    if (_isSubmittingBooking) return;
    if (!_formKey.currentState!.validate()) return;
    if (_uploadedKtpFileName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harap unggah foto KTP terlebih dahulu.'),
        ),
      );
      return;
    }
    if (!_ktpConsent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Harap centang persetujuan penyimpanan data KTP.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSubmittingBooking = true);
    try {
      final hold = await widget.store.createBookingHoldAsync(
        room: widget.room,
        months: _selectedMonths,
        fullName: _nameCtrl.text,
        phone: _phoneCtrl.text,
        email: _emailCtrl.text,
        originAddress: _addressCtrl.text,
        parentName: _parentNameCtrl.text,
        parentPhone: _parentPhoneCtrl.text,
        password: _passwordCtrl.text,
        ktpNumber: _ktpNumberCtrl.text,
        ktpFileName: _uploadedKtpFileName!,
        ktpImageBase64: _uploadedKtpBytes == null
            ? null
            : base64Encode(_uploadedKtpBytes!),
        ktpConsent: _ktpConsent,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => BookingQrPaymentScreen(
            store: widget.store,
            hold: hold,
            plainPassword: _passwordCtrl.text.trim(),
          ),
        ),
      );
    } on StateError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 5),
          content: Text(e.message),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 5),
          content: Text('Gagal memproses pemesanan: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmittingBooking = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final isAvailable = room.status == RoomStatus.available;
    final roomCost = room.isTestOneRupiahRoom
        ? 1
        : room.pricePerMonth * _selectedMonths;
    final waterCost = room.isTestOneRupiahRoom
        ? 0
        : CostConstants.waterFeePerMonth * _selectedMonths;
    final txFee =
        room.isTestOneRupiahRoom ? 0 : CostConstants.transactionFee;
    final total = CostConstants.calculateTotal(
      roomPricePerMonth: room.pricePerMonth,
      months: _selectedMonths,
    );

    return Scaffold(
      backgroundColor: EstopaColors.background,
      appBar: AppBar(
        backgroundColor: EstopaColors.background,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              style: IconButton.styleFrom(
                backgroundColor: EstopaColors.surface,
                foregroundColor: EstopaColors.textPrimary,
              ),
              icon: const Icon(Icons.chevron_left_rounded, size: 22),
            ),
          ),
        ),
        title: const Text(
          'Detail Kamar',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Foto Kamar Besar (ketuk untuk perbesar) bergaya Mockup 2
            GestureDetector(
              onTap: () {
                showDialog<void>(
                  context: context,
                  builder: (ctx) => Dialog(
                    insetPadding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppBar(
                          title: Text(
                            'Foto Kamar ${room.number} (${room.isLargeRoom ? "Kamar Besar" : "Kamar Kecil"})',
                            style: const TextStyle(fontSize: 15),
                          ),
                          automaticallyImplyLeading: false,
                          actions: [
                            IconButton(
                              onPressed: () => Navigator.pop(ctx),
                              icon: const Icon(Icons.close),
                            ),
                          ],
                        ),
                        InteractiveViewer(
                          child: Image.asset(
                            room.effectivePhotoAsset,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  children: [
                    Image.asset(
                      room.effectivePhotoAsset,
                      height: 210,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        height: 180,
                        color: EstopaColors.surface,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.apartment_rounded,
                          size: 48,
                          color: EstopaColors.accent,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: EstopaColors.textPrimary.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.zoom_in, size: 14, color: Colors.white),
                            SizedBox(width: 4),
                            Text(
                              'Perbesar Foto',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Judul, Status, Harga bergaya Mockup 2
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kamar ${room.number}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: EstopaColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${room.isLargeRoom ? "Kamar Besar" : "Kamar Kecil"} • ${room.facilities.contains("AC") ? "AC" : "Kipas"} • Lt. ${room.floor} (${room.genderLabel})',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: EstopaColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    room.status == RoomStatus.available
                        ? EstopaStatusBadge.success('Kosong')
                        : (room.status == RoomStatus.held
                            ? EstopaStatusBadge.warning('Ditahan')
                            : EstopaStatusBadge.neutral('Terisi')),
                    const SizedBox(height: 6),
                    Text(
                      '${AppFormatters.currency(room.pricePerMonth)}/bln',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: EstopaColors.accent,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Pill Fasilitas Kamar
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: room.facilities
                  .map(
                    (f) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: EstopaColors.surface,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        f,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: EstopaColors.textPrimary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 16),

            if (!isAvailable)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.shade300),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.lock_clock, color: Colors.deepOrange),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        room.status == RoomStatus.held
                            ? 'Kamar ini sedang ditahan selama 20 menit untuk proses pembayaran calon penghuni lain.'
                            : 'Kamar ini sudah terisi. Silakan pilih kamar lain yang berstatus Kosong.',
                      ),
                    ),
                  ],
                ),
              )
            else
              Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Formulir Pemesanan Online',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: EstopaColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap Sesuai KTP',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      inputFormatters: EstopaValidators.phoneInputFormatters(),
                      maxLength: 13,
                      decoration: const InputDecoration(
                        labelText: 'Nomor HP (WhatsApp)',
                        hintText: 'Contoh: 081234567890 (11–13 digit)',
                        prefixIcon: Icon(Icons.phone_android),
                      ),
                      validator: (v) => EstopaValidators.validatePhone(
                        v,
                        label: 'Nomor HP',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email Aktif',
                        hintText: 'Contoh: nama@gmail.com',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (v) => EstopaValidators.validateEmail(v),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _addressCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Alamat Asal',
                        prefixIcon: Icon(Icons.home_outlined),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _parentNameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Orang Tua / Wali',
                        prefixIcon: Icon(Icons.family_restroom),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _parentPhoneCtrl,
                      keyboardType: TextInputType.phone,
                      inputFormatters: EstopaValidators.phoneInputFormatters(),
                      maxLength: 13,
                      decoration: const InputDecoration(
                        labelText: 'No. HP Orang Tua (Darurat)',
                        hintText: 'Contoh: 081234567890 (11–13 digit)',
                        prefixIcon: Icon(Icons.call_outlined),
                      ),
                      validator: (v) => EstopaValidators.validatePhone(
                        v,
                        label: 'No. HP Orang Tua',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _ktpNumberCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: EstopaValidators.nikInputFormatters(),
                      maxLength: 16,
                      decoration: const InputDecoration(
                        labelText: 'NIK KTP (Tepat 16 Digit)',
                        hintText: 'Masukkan 16 digit angka sesuai KTP',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                      validator: (v) => EstopaValidators.validateNik(v),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _passwordCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Buat Password Akun',
                        prefixIcon: Icon(Icons.lock_outline),
                      ),
                      validator: (v) => v == null || v.length < 6
                          ? 'Minimal 6 karakter'
                          : null,
                    ),
                    const SizedBox(height: 16),

                    // Pilihan Durasi Bulan Sewa (1, 3, 6, 12 Bulan) bergaya Mockup 2
                    const Text(
                      'Lama sewa',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: EstopaColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [1, 3, 6, 12].map((m) {
                        final selected = _selectedMonths == m;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: m == 12 ? 0 : 8),
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedMonths = m),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? EstopaColors.accent
                                      : EstopaColors.surface,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '$m bln',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                    color: selected
                                        ? Colors.white
                                        : EstopaColors.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // Unggah Foto KTP & Persetujuan Privasi (FR-13 & NFR-04)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.credit_card, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _uploadedKtpFileName == null
                                      ? 'Unggah Foto KTP (Wajib via Kamera / Galeri)'
                                      : 'File KTP: $_uploadedKtpFileName',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _showKtpSourcePicker,
                                icon: const Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 16,
                                ),
                                label: Text(
                                  _uploadedKtpFileName == null
                                      ? 'Pilih Foto KTP'
                                      : 'Ganti Foto',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _pickKtpImage(ImageSource.camera),
                                  icon: const Icon(
                                    Icons.camera_alt_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Buka Kamera'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _pickKtpImage(ImageSource.gallery),
                                  icon: const Icon(
                                    Icons.photo_library_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Buka Galeri'),
                                ),
                              ),
                            ],
                          ),
                          if (_uploadedKtpBytes != null) ...[
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.memory(
                                _uploadedKtpBytes!,
                                height: 150,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _ktpConsent,
                            onChanged: (v) =>
                                setState(() => _ktpConsent = v ?? false),
                            title: const Text(
                              'Saya menyetujui foto KTP & biodata saya disimpan untuk administrasi Estopa Kos. Data otomatis dihapus jika pembayaran kedaluwarsa.',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Rincian Pembayaran bergaya Mockup 2
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: EstopaColors.card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: EstopaColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Rincian Pembayaran',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: EstopaColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _PriceRow(
                            label: 'Uang kamar ($_selectedMonths bulan)',
                            value: AppFormatters.currency(roomCost),
                          ),
                          _PriceRow(
                            label: room.isTestOneRupiahRoom
                                ? 'Uang air (Mode Uji Rp1)'
                                : 'Uang air',
                            value: AppFormatters.currency(waterCost),
                          ),
                          _PriceRow(
                            label: room.isTestOneRupiahRoom
                                ? 'Uang admin (Mode Uji Rp1)'
                                : 'Uang admin',
                            value: AppFormatters.currency(txFee),
                          ),
                          const Divider(height: 20),
                          _PriceRow(
                            label: 'Total',
                            value: AppFormatters.currency(total),
                            isBold: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: EstopaColors.accent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        onPressed:
                            _isSubmittingBooking ? null : _submitBooking,
                        child: _isSubmittingBooking
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    'Memproses Pemesanan...',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              )
                            : const Text(
                                'Pesan Kamar Ini',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class BookingQrPaymentScreen extends StatefulWidget {
  final EstopaStore store;
  final BookingHold hold;
  final String? plainPassword;

  const BookingQrPaymentScreen({
    super.key,
    required this.store,
    required this.hold,
    this.plainPassword,
  });

  @override
  State<BookingQrPaymentScreen> createState() => _BookingQrPaymentScreenState();
}

class _BookingQrPaymentScreenState extends State<BookingQrPaymentScreen> {
  Timer? _timer;
  Duration _remaining = const Duration(minutes: 20);
  bool _isProcessingWebhook = false;
  bool _isLoadingDuitku = true;
  bool _isCheckingDuitku = false;
  bool _isSimulatingWebhook = false;
  bool _isDuitkuSandbox = false;
  String? _duitkuQrString;
  String? _duitkuPaymentUrl;
  String? _duitkuReference;
  String? _duitkuOrderId;
  String? _duitkuStatusNote;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateRemaining();
    });
    _initDuitkuPayment();
  }

  Future<void> _initDuitkuPayment() async {
    final hold = widget.hold;
    final res = await widget.store.createDuitkuPayment(
      type: 'booking',
      holdId: hold.id,
      roomNumber: hold.roomNumber,
      amount: hold.totalAmount,
      productDetails:
          'Pemesanan Kamar ${hold.roomNumber} Estopa Kos (${hold.months} Bulan)',
      email: hold.email,
      phone: hold.phone,
      customerName: hold.fullName,
      expiryMinutes: CostConstants.bookingHoldMinutes,
    );
    String? env = res?['environment']?.toString();
    if (env == null || env.isEmpty) {
      final cfg = await widget.store.getDuitkuConfig();
      env = cfg?['environment']?.toString();
    }
    if (!mounted) return;
    setState(() {
      _isLoadingDuitku = false;
      _isDuitkuSandbox = (env ?? '').toLowerCase() == 'sandbox';
      if (res != null && res['success'] == true) {
        _duitkuQrString = (res['qrString'] as String?)?.trim();
        _duitkuPaymentUrl = (res['paymentUrl'] as String?)?.trim();
        _duitkuReference = res['reference']?.toString();
        _duitkuOrderId = res['merchantOrderId']?.toString();
        _duitkuStatusNote =
            'Terhubung ke Payment Gateway Duitku${_isDuitkuSandbox ? ' Sandbox' : ''} (${res['merchantCode'] ?? 'Duitku'})';
      } else {
        _duitkuStatusNote =
            (res?['statusMessage'] as String?) ??
            'Mode QR Lokal (Duitku belum terhubung)';
      }
    });
  }

  Future<void> _openDuitkuPaymentPage() async {
    final urlStr = _duitkuPaymentUrl;
    if (urlStr == null || urlStr.isEmpty) return;
    final uri = Uri.tryParse(urlStr);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tidak dapat membuka URL: $urlStr')),
      );
    }
  }

  Future<void> _checkDuitkuStatus() async {
    final orderId = _duitkuOrderId;
    if (orderId == null || orderId.isEmpty || _isCheckingDuitku) return;
    setState(() => _isCheckingDuitku = true);
    final res = await widget.store.checkDuitkuPaymentStatus(
      merchantOrderId: orderId,
      type: 'booking',
      holdId: widget.hold.id,
      roomNumber: widget.hold.roomNumber,
      plainPassword: _resolvedPlainPassword,
    );
    if (!mounted) return;
    setState(() => _isCheckingDuitku = false);

    if (res != null && res['isPaid'] == true) {
      final emailDelivery = res['emailDelivery'] is Map<String, dynamic>
          ? res['emailDelivery'] as Map<String, dynamic>
          : null;
      _handleSuccessWebhook(
        settledOnServer: true,
        serverEmailDelivery: emailDelivery,
      );
      return;
    }

    final code = res?['statusCode']?.toString() ?? '-';
    final msg =
        res?['statusMessage']?.toString() ?? 'Pembayaran belum diterima.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Status Duitku ($code): $msg'),
      ),
    );
  }

  Future<void> _triggerSandboxWebhook() async {
    if (_isSimulatingWebhook || _isProcessingWebhook) return;
    setState(() => _isSimulatingWebhook = true);
    final res = await widget.store.triggerDuitkuSandboxWebhook(
      type: 'booking',
      holdId: widget.hold.id,
      roomNumber: widget.hold.roomNumber,
      plainPassword: _resolvedPlainPassword,
    );
    if (!mounted) return;
    setState(() => _isSimulatingWebhook = false);

    if (res != null && res['isPaid'] == true) {
      final emailDelivery = res['emailDelivery'] is Map<String, dynamic>
          ? res['emailDelivery'] as Map<String, dynamic>
          : null;
      _handleSuccessWebhook(
        settledOnServer: true,
        serverEmailDelivery: emailDelivery,
      );
      return;
    }

    final msg = (res?['error'] ?? res?['statusMessage'])?.toString() ??
        'Gagal memproses simulasi webhook Duitku Sandbox.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.red.shade700,
        content: Text(msg),
      ),
    );
  }

  void _updateRemaining() {
    final diff = widget.hold.expiresAt.difference(DateTime.now());
    if (diff.inSeconds <= 0) {
      _timer?.cancel();
      _handleExpired();
    } else {
      if (mounted) {
        setState(() => _remaining = diff);
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _handleExpired() {
    widget.store.expireBookingHold(widget.hold.id, widget.hold);
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.timer_off_outlined, color: Colors.red),
            SizedBox(width: 8),
            Expanded(child: Text('Waktu Pembayaran Habis (20 Menit)')),
          ],
        ),
        content: Text(
          'Waktu pembayaran 20 menit telah berakhir:\n'
          '• Kode QR Pemesanan (${widget.hold.id}) tidak berlaku lagi.\n'
          '• Kamar ${widget.hold.roomNumber} kembali berstatus Kosong.\n'
          '• Data biodata sementara dan file KTP (${widget.hold.ktpFileName}) telah dihapus otomatis dari sistem.',
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.popUntil(context, (route) => route.isFirst);
            },
            child: const Text('Kembali ke Daftar Kamar'),
          ),
        ],
      ),
    );
  }

  String? get _resolvedPlainPassword =>
      widget.plainPassword ??
      widget.store.pendingPlainPasswordFor(
        holdId: widget.hold.id,
        email: widget.hold.email,
      );

  Future<Map<String, dynamic>?> _dispatchWelcomeEmail(Tenant newTenant) async {
    final hold = widget.hold;
    try {
      return await widget.store.triggerWelcomeEmail(
        fullName: newTenant.fullName,
        email: newTenant.email,
        phone: newTenant.phone,
        roomNumber: newTenant.roomNumberSnapshot,
        months: hold.months,
        roomCost: hold.roomSubtotal,
        waterCost: hold.waterSubtotal,
        transactionFee: hold.transactionFee,
        totalAmount: hold.totalAmount,
        plainPassword: _resolvedPlainPassword,
      );
    } catch (e) {
      return {
        'sentViaSmtp': false,
        'statusMessage':
            'Mode lokal aktif (belum terhubung ke server): salinan email tercatat di aplikasi.',
      };
    }
  }

  void _showEmailPreviewDialog(BuildContext parentCtx, Tenant newTenant) {
    final hold = widget.hold;
    final visiblePwd = _resolvedPlainPassword ?? '-';
    showDialog(
      context: parentCtx,
      builder: (previewCtx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.mark_email_read_outlined, color: Color(0xFF0F6B58)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Isi Email Konfirmasi Otomatis',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Dari: Manajemen Estopa Kos\n'
                'Kepada: ${newTenant.email}\n'
                'Subjek: [Estopa Kos] Bukti Pembayaran Lunas & Aktivasi Akun Kamar ${newTenant.roomNumberSnapshot}',
                style: const TextStyle(fontSize: 12, color: Colors.black87),
              ),
              const Divider(height: 20),
              Text(
                'Halo ${newTenant.fullName},\n\n'
                'Terima kasih! Pembayaran pemesanan Kamar ${newTenant.roomNumberSnapshot} telah kami terima secara lunas dan akun penghuni Anda kini aktif otomatis.\n\n'
                'INFORMASI LOGIN AKUN PENGHUNI:\n'
                '• Email Login: ${newTenant.email}\n'
                '• No. HP Login: ${newTenant.phone}\n'
                '• Kata Sandi: $visiblePwd\n'
                '• Status Kamar ${newTenant.roomNumberSnapshot}: TERISI (Aktif)\n\n'
                'RINCIAN PEMBAYARAN (${hold.months} Bulan):\n'
                '• Sewa Kamar: ${AppFormatters.currency(hold.roomSubtotal)}\n'
                '• Biaya Air: ${AppFormatters.currency(hold.waterSubtotal)}\n'
                '• Biaya Transaksi: ${AppFormatters.currency(hold.transactionFee)}\n'
                '• TOTAL LUNAS: ${AppFormatters.currency(hold.totalAmount)}',
                style: const TextStyle(fontSize: 12.5, height: 1.4),
              ),
            ],
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(previewCtx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _handleSuccessWebhook({
    bool settledOnServer = false,
    Map<String, dynamic>? serverEmailDelivery,
  }) {
    if (_isProcessingWebhook) return;
    _isProcessingWebhook = true;
    _timer?.cancel();
    final newTenant = widget.store.completeBookingPayment(
      widget.hold.id,
      widget.hold,
      !settledOnServer,
    );
    if (!mounted) return;

    bool emailSentViaSmtp = false;
    String emailStatusText =
        'Mengirim email konfirmasi otomatis ke ${newTenant.email}...';
    bool emailTriggered = false;
    bool isLoggingIn = false;

    if (settledOnServer) {
      emailTriggered = true;
      if (serverEmailDelivery != null) {
        emailSentViaSmtp = serverEmailDelivery['sentViaSmtp'] == true;
        emailStatusText =
            (serverEmailDelivery['statusMessage'] as String?) ??
            (emailSentViaSmtp
                ? 'Email konfirmasi telah terkirim ke ${newTenant.email}.'
                : 'Akun aktif. Salinan detail akun tercatat di sistem.');
      } else {
        emailSentViaSmtp = true;
        emailStatusText =
            'Pembayaran lunas terverifikasi server & email konfirmasi diproses ke ${newTenant.email}.';
      }
    }

    // FR-16: Pop-up terima kasih tampil, akun aktif, email otomatis terkirim, admin dapat notifikasi
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          if (!emailTriggered) {
            emailTriggered = true;
            _dispatchWelcomeEmail(newTenant).then((res) {
              if (!ctx.mounted) return;
              setDialogState(() {
                emailSentViaSmtp = res?['sentViaSmtp'] == true;
                emailStatusText = (res?['statusMessage'] as String?) ??
                    'Email konfirmasi telah dikirim ke ${newTenant.email}.';
              });
            });
          }

          return AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Expanded(child: Text('Terima Kasih! Pembayaran Berhasil')),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selamat datang di Estopa Kos, ${newTenant.fullName}!',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Kamar ${newTenant.roomNumberSnapshot} kini berstatus Terisi.',
                  ),
                  const Text('• Akun penghuni Anda otomatis aktif.'),
                  Text(
                    '• Email konfirmasi telah dikirim ke ${newTenant.email}.',
                  ),
                  const Text('• Admin Estopa Kos telah menerima notifikasi.'),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Info Login Anda:\n'
                      'Email / HP: ${newTenant.email} / ${newTenant.phone}\n'
                      'Kata Sandi: ${_resolvedPlainPassword ?? "-"}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: emailSentViaSmtp
                          ? Colors.teal.shade50
                          : Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: emailSentViaSmtp
                            ? Colors.teal.shade300
                            : Colors.amber.shade300,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              emailSentViaSmtp
                                  ? Icons.mark_email_read
                                  : Icons.outgoing_mail,
                              size: 16,
                              color: emailSentViaSmtp
                                  ? Colors.teal.shade800
                                  : Colors.orange.shade900,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                emailSentViaSmtp
                                    ? 'Email Terkirim ke Inbox (SMTP Aktif)'
                                    : 'Status Pengiriman Email Otomatis',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          emailStatusText,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        const SizedBox(height: 6),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                            ),
                          ),
                          onPressed: () =>
                              _showEmailPreviewDialog(ctx, newTenant),
                          icon: const Icon(Icons.visibility, size: 14),
                          label: const Text(
                            'Lihat Isi Email Konfirmasi',
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                child: const Text('Ke Beranda'),
              ),
              FilledButton.icon(
                onPressed: isLoggingIn
                    ? null
                    : () async {
                        setDialogState(() => isLoggingIn = true);
                        // Kirim email otomatis hanya jika belum diproses server
                        if (!settledOnServer && !emailSentViaSmtp) {
                          unawaited(_dispatchWelcomeEmail(newTenant));
                        }
                        final plainPwd = _resolvedPlainPassword;
                        final authRes = await widget.store.loginAsync(
                          newTenant.email,
                          plainPwd ?? newTenant.password,
                        );
                        if (!mounted) return;
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: const Color(0xFF0F6B58),
                            content: Text(
                              authRes.success
                                  ? 'Akun aktif & berhasil masuk sebagai ${newTenant.fullName}!'
                                  : 'Akun aktif! Silakan login dengan ${newTenant.email}.',
                            ),
                          ),
                        );
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => LoginScreen(store: widget.store),
                          ),
                          (route) => route.isFirst,
                        );
                      },
                icon: isLoggingIn
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.login),
                label: Text(isLoggingIn ? 'Masuk...' : 'Masuk ke Akun Saya'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hold = widget.hold;
    return Scaffold(
      appBar: AppBar(
        title: Text('Pembayaran QRIS Kamar ${hold.roomNumber}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Countdown Banner 20 Menit bergaya Cream Mocha
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: EstopaColors.warningBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: EstopaColors.border),
              ),
              child: Row(
                children: [
                  const Icon(Icons.timer_rounded, color: EstopaColors.accent),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kamar Ditahan Selama 20 Menit',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: EstopaColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Selesaikan pembayaran sebelum waktu habis.',
                          style: TextStyle(
                            fontSize: 12,
                            color: EstopaColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: EstopaColors.accent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      AppFormatters.countdown(_remaining),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Kartu QRIS Pemesanan (Duitku Payment Gateway Sandbox / Fallback)
            QrisPaymentCard(
              title: 'Estopa Kos • Pemesanan Kamar ${hold.roomNumber}',
              subtitle: 'Pemesan: ${hold.fullName} (${hold.months} Bulan)',
              qrPayload: (_duitkuQrString != null && _duitkuQrString!.isNotEmpty)
                  ? _duitkuQrString!
                  : hold.qrPayload,
              totalAmount: hold.totalAmount,
              expiryLabel:
                  'Batas Waktu QR Pemesanan: ${AppFormatters.countdown(_remaining)} (20 Menit)',
              isBookingQr: true,
              gatewayBadge: _duitkuReference != null
                  ? 'DUITKU • $_duitkuReference'
                  : 'DUITKU QRIS',
            ),
            const SizedBox(height: 12),

            // Panel Pembayaran Langsung Duitku.com
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: EstopaColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: EstopaColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 18,
                        color: EstopaColors.accent,
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'Payment Gateway Duitku',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (_isDuitkuSandbox && !_isLoadingDuitku)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0xFFF59E0B),
                              width: 0.8,
                            ),
                          ),
                          child: const Text(
                            'SANDBOX',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF92400E),
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      if (_isLoadingDuitku)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _isLoadingDuitku
                        ? 'Menghubungi Duitku untuk membuat QRIS...'
                        : (_duitkuStatusNote ??
                            'Siap melakukan pembayaran melalui Duitku.'),
                    style: const TextStyle(fontSize: 12, color: Colors.black87),
                  ),
                  if (_duitkuOrderId != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Order ID: $_duitkuOrderId${_duitkuReference != null ? " • Ref: $_duitkuReference" : ""}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontFamily: 'monospace',
                        color: Colors.black54,
                      ),
                    ),
                  ],
                  if (_duitkuPaymentUrl != null &&
                      _duitkuPaymentUrl!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _openDuitkuPaymentPage,
                        icon: const Icon(Icons.open_in_new, size: 18),
                        label: const Text('Buka Halaman Bayar Duitku'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed:
                            _isCheckingDuitku ? null : _checkDuitkuStatus,
                        icon: _isCheckingDuitku
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.sync, size: 18),
                        label: Text(
                          _isCheckingDuitku
                              ? 'Mengecek Status ke Duitku...'
                              : 'Cek Status Pembayaran Duitku',
                        ),
                      ),
                    ),
                  ] else if (!_isLoadingDuitku) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () {
                        setState(() => _isLoadingDuitku = true);
                        _initDuitkuPayment();
                      },
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Coba Hubungkan Ulang ke Duitku'),
                    ),
                  ],
                  if (!_isLoadingDuitku && _isDuitkuSandbox) ...[
                    const Divider(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0F6B58),
                          foregroundColor: Colors.white,
                        ),
                        onPressed:
                            (_isSimulatingWebhook || _isProcessingWebhook)
                            ? null
                            : _triggerSandboxWebhook,
                        icon: _isSimulatingWebhook
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.bolt_rounded, size: 18),
                        label: Text(
                          _isSimulatingWebhook
                              ? 'Memproses Webhook Sandbox...'
                              : 'Simulasi Webhook Lunas (Sandbox)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Khusus mode Sandbox/Presentasi: mengirim callback webhook Duitku ber-signature valid ke server untuk aktivasi akun & email otomatis. Otomatis nonaktif saat Production.',
                      style: TextStyle(
                        fontSize: 11,
                        color: EstopaColors.muted,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: Colors.grey.shade300),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _PriceRow(
                      label: 'Sewa Kamar (${hold.months} bln)',
                      value: AppFormatters.currency(hold.roomSubtotal),
                    ),
                    _PriceRow(
                      label: 'Biaya Air (Rp35.000 × ${hold.months})',
                      value: AppFormatters.currency(hold.waterSubtotal),
                    ),
                    _PriceRow(
                      label: 'Biaya Transaksi Gateway',
                      value: AppFormatters.currency(hold.transactionFee),
                    ),
                    const Divider(),
                    _PriceRow(
                      label: 'Total Tagihan QRIS',
                      value: AppFormatters.currency(hold.totalAmount),
                      isBold: true,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _PriceRow({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: isBold ? 14 : 13,
                color: isBold ? EstopaColors.textPrimary : EstopaColors.muted,
                fontWeight: isBold ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 16 : 13,
              color: isBold ? EstopaColors.accent : EstopaColors.textPrimary,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
