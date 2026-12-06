import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/models.dart';
import '../state/estopa_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/qris_box.dart';
import '../widgets/receipt_dialog.dart';
import 'public_home_screen.dart';

class TenantDashboardScreen extends StatefulWidget {
  final EstopaStore store;

  const TenantDashboardScreen({super.key, required this.store});

  @override
  State<TenantDashboardScreen> createState() => _TenantDashboardScreenState();
}

class _TenantDashboardScreenState extends State<TenantDashboardScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final tenant = widget.store.currentTenant;
        if (tenant == null || !tenant.isActive) {
          return Scaffold(
            backgroundColor: EstopaColors.background,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Sesi berakhir atau akun telah dinonaktifkan.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () async {
                      await widget.store.logout();
                      if (!context.mounted) return;
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(
                          builder: (_) => PublicHomeScreen(store: widget.store),
                        ),
                        (_) => false,
                      );
                    },
                    child: const Text('Kembali ke Beranda'),
                  ),
                ],
              ),
            ),
          );
        }

        final pages = [
          _TenantInvoicesAndPaymentsTab(store: widget.store, tenant: tenant),
          _TenantComplaintsTab(store: widget.store, tenant: tenant),
          _TenantAnnouncementsTab(store: widget.store, tenant: tenant),
          _TenantProfileAndNotifTab(store: widget.store, tenant: tenant),
        ];

        final unreadAnnCount = widget.store
            .announcementsForTenant(tenant.id)
            .where((a) => !a.readByTenantIds.contains(tenant.id))
            .length;

        const titles = ['Tagihan', 'Keluhan', 'Pengumuman', 'Profil'];

        return Scaffold(
          backgroundColor: EstopaColors.background,
          appBar: AppBar(
            backgroundColor: EstopaColors.background,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titles[_selectedIndex],
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: EstopaColors.textPrimary,
                  ),
                ),
                Text(
                  'Kamar ${tenant.roomNumberSnapshot} • ${tenant.fullName}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: EstopaColors.muted,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Segarkan Data',
                style: IconButton.styleFrom(
                  backgroundColor: EstopaColors.surface,
                  foregroundColor: EstopaColors.textPrimary,
                ),
                onPressed: () async {
                  await widget.store.syncFromBackend();
                },
                icon: const Icon(Icons.refresh_rounded, size: 19),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(right: 10),
                child: IconButton(
                  tooltip: 'Keluar',
                  style: IconButton.styleFrom(
                    backgroundColor: EstopaColors.surface,
                    foregroundColor: EstopaColors.textPrimary,
                  ),
                  onPressed: () async {
                    await widget.store.logout();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (_) => PublicHomeScreen(store: widget.store),
                      ),
                      (_) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded, size: 19),
                ),
              ),
            ],
          ),
          body: pages[_selectedIndex],
          bottomNavigationBar: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: EstopaColors.border)),
            ),
            child: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (idx) =>
                  setState(() => _selectedIndex = idx),
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long_rounded),
                  label: 'Tagihan',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.error_outline_rounded),
                  selectedIcon: Icon(Icons.error_rounded),
                  label: 'Keluhan',
                ),
                NavigationDestination(
                  icon: Badge(
                    backgroundColor: EstopaColors.accent,
                    isLabelVisible: unreadAnnCount > 0,
                    label: Text('$unreadAnnCount'),
                    child: const Icon(Icons.notifications_none_rounded),
                  ),
                  selectedIcon: const Icon(Icons.notifications_rounded),
                  label: 'Pengumuman',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.person_outline_rounded),
                  selectedIcon: Icon(Icons.person_rounded),
                  label: 'Profil',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ==================== TAB 1: TAGIHAN, QR 24 JAM & RIWAYAT (MOCKUP 4) ====================
class _TenantInvoicesAndPaymentsTab extends StatelessWidget {
  final EstopaStore store;
  final Tenant tenant;

  const _TenantInvoicesAndPaymentsTab({
    required this.store,
    required this.tenant,
  });

  @override
  Widget build(BuildContext context) {
    final myInvoices =
        store.invoices.where((i) => i.tenantId == tenant.id).toList();
    final myPayments =
        store.payments.where((p) => p.tenantId == tenant.id).toList();

    return RefreshIndicator(
      color: EstopaColors.accent,
      onRefresh: () async {
        await store.syncFromBackend();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        children: [
        if (myInvoices.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'Belum ada tagihan.',
                style: TextStyle(color: EstopaColors.muted),
              ),
            ),
          ),
        for (final inv in myInvoices)
          _TenantInvoiceCard(store: store, invoice: inv),
        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Riwayat Pembayaran',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: EstopaColors.textPrimary,
              ),
            ),
            Text(
              '${myPayments.length} transaksi',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: EstopaColors.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (myPayments.isEmpty)
          const Text(
            'Belum ada riwayat pembayaran.',
            style: TextStyle(color: EstopaColors.muted),
          )
        else
          for (final pay in myPayments)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => PaymentReceiptDialog.show(context, pay),
                child: Padding(
                  padding: const EdgeInsets.all(13),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: EstopaColors.surface,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          pay.roomNumber.split(' ').first,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: EstopaColors.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              pay.type,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: EstopaColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${AppFormatters.dateTime(pay.paidAt)} • Ketuk kwitansi',
                              style: const TextStyle(
                                fontSize: 11.5,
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
                          Text(
                            AppFormatters.currency(pay.totalAmount),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: EstopaColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          EstopaStatusBadge.success('Lunas'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TenantInvoiceCard extends StatefulWidget {
  final EstopaStore store;
  final Invoice invoice;

  const _TenantInvoiceCard({
    required this.store,
    required this.invoice,
  });

  @override
  State<_TenantInvoiceCard> createState() => _TenantInvoiceCardState();
}

class _TenantInvoiceCardState extends State<_TenantInvoiceCard> {
  bool _isLoadingDuitku = false;
  bool _isCheckingDuitku = false;
  bool _isSimulatingWebhook = false;
  bool _isDuitkuSandbox = false;
  String? _duitkuQrString;
  String? _duitkuPaymentUrl;
  String? _duitkuReference;
  String? _duitkuOrderId;

  EstopaStore get store => widget.store;
  Invoice get invoice => widget.invoice;

  Future<void> _generateQrWithDuitku() async {
    store.generateInvoiceQr(invoice.id);
    if (!mounted) return;
    setState(() => _isLoadingDuitku = true);

    final tenant = store.currentTenant;
    final res = await store.createDuitkuPayment(
      type: 'invoice',
      invoiceId: invoice.id,
      roomNumber: invoice.roomNumber,
      amount: invoice.totalAmount,
      productDetails:
          'Tagihan Sewa Kamar ${invoice.roomNumber} (${invoice.selectedMonths} Bulan)',
      email: tenant?.email ?? 'penghuni@estopakos.id',
      phone: tenant?.phone ?? '081200000000',
      customerName: invoice.tenantName,
      expiryMinutes: CostConstants.invoiceQrValidHours * 60,
    );
    String? env = res?['environment']?.toString();
    if (env == null || env.isEmpty) {
      final cfg = await store.getDuitkuConfig();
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
      }
    });
  }

  Future<void> _openDuitkuUrl() async {
    final urlStr = _duitkuPaymentUrl;
    if (urlStr == null || urlStr.isEmpty) return;
    final uri = Uri.tryParse(urlStr);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _checkDuitkuInvoiceStatus() async {
    final orderId = _duitkuOrderId;
    if (orderId == null || orderId.isEmpty || _isCheckingDuitku) return;
    setState(() => _isCheckingDuitku = true);
    final res = await store.checkDuitkuPaymentStatus(
      merchantOrderId: orderId,
      type: 'invoice',
      invoiceId: invoice.id,
      roomNumber: invoice.roomNumber,
    );
    if (!mounted) return;
    setState(() => _isCheckingDuitku = false);

    if (res != null && res['isPaid'] == true) {
      store.payInvoice(invoice.id, syncRemote: false);
      await store.syncFromBackend();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Pembayaran Duitku terkonfirmasi Lunas! Tagihan periode berikutnya terjadwal.',
          ),
        ),
      );
      return;
    }

    final code = res?['statusCode']?.toString() ?? '-';
    final msg = res?['statusMessage']?.toString() ?? 'Belum dibayar.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Status Duitku ($code): $msg')),
    );
  }

  Future<void> _triggerSandboxInvoiceWebhook() async {
    if (_isSimulatingWebhook) return;
    setState(() => _isSimulatingWebhook = true);
    final res = await store.triggerDuitkuSandboxWebhook(
      type: 'invoice',
      invoiceId: invoice.id,
      roomNumber: invoice.roomNumber,
    );
    if (!mounted) return;
    setState(() => _isSimulatingWebhook = false);

    if (res != null && res['isPaid'] == true) {
      store.payInvoice(invoice.id, syncRemote: false);
      await store.syncFromBackend();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFF0F6B58),
          content: Text(
            'Webhook Duitku Sandbox berhasil! Tagihan Lunas & periode berikutnya terjadwal.',
          ),
        ),
      );
      return;
    }

    final msg = (res?['error'] ?? res?['statusMessage'])?.toString() ??
        'Gagal memproses webhook sandbox.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.red.shade700,
        content: Text(msg),
      ),
    );
  }

  Future<void> _confirmAddLateDay(BuildContext context) async {
    final perDayFine = CostConstants.lateFeePerDay * invoice.selectedMonths;
    final durNote = invoice.selectedMonths > 1
        ? ' (${invoice.selectedMonths} bln × Rp50.000 = +${AppFormatters.currency(perDayFine)}/hari)'
        : ' (+Rp50.000/hari)';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Konfirmasi Denda Keterlambatan'),
        content: Text(
          'Apakah anda ingin menambahkan 1 hari denda?$durNote',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, Tambahkan'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      store.simulateAddLateDay(invoice.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPaid = invoice.status == InvoiceStatus.paid;
    final isOverdue = invoice.status == InvoiceStatus.overdue;

    if (isPaid) {
      return Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: EstopaColors.successText,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tagihan #${invoice.id}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: EstopaColors.textPrimary,
                      ),
                    ),
                    Text(
                      'Jatuh tempo ${AppFormatters.date(invoice.dueDate)} • ${AppFormatters.currency(invoice.totalAmount)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: EstopaColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              EstopaStatusBadge.success('Lunas'),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // Hero Mocha Card ala Mockup 4
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isOverdue
                  ? [const Color(0xFFA04332), EstopaColors.accentDark]
                  : [EstopaColors.accent, EstopaColors.accentDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Tagihan Bulan Ini',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      invoice.statusLabel,
                      style: TextStyle(
                        color: isOverdue
                            ? EstopaColors.dangerText
                            : EstopaColors.accent,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                AppFormatters.currency(invoice.totalAmount),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Jatuh tempo ${AppFormatters.date(invoice.dueDate)}'
                '${invoice.sentReminders.isNotEmpty ? " • pengingat ${invoice.sentReminders.last}" : ""}',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              if (invoice.activeQrCode == null) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: EstopaColors.accent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _generateQrWithDuitku,
                    icon: const Icon(Icons.qr_code_2_rounded, size: 20),
                    label: const Text(
                      'Buat QR Tagihan (Berlaku 24 Jam)',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Kartu Rincian ala Mockup 4
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Rincian',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: EstopaColors.textPrimary,
                      ),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: () => _confirmAddLateDay(context),
                      child: const Text('+1 Hr Telat'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [1, 3, 6, 12].map((m) {
                    final selected = invoice.selectedMonths == m;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: m == 12 ? 0 : 6),
                        child: GestureDetector(
                          onTap: () => store.updateInvoiceMonths(invoice.id, m),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            decoration: BoxDecoration(
                              color: selected
                                  ? EstopaColors.accent
                                  : EstopaColors.surface,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$m bln',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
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
                const SizedBox(height: 12),
                _RowItem(
                  'Uang kamar (${invoice.selectedMonths} bulan)',
                  AppFormatters.currency(invoice.roomSubtotal),
                ),
                _RowItem(
                  'Uang air',
                  AppFormatters.currency(invoice.waterSubtotal),
                ),
                _RowItem(
                  'Uang admin',
                  AppFormatters.currency(invoice.transactionFee),
                ),
                if (invoice.lateFeeSubtotal > 0)
                  _RowItem(
                    invoice.selectedMonths > 1
                        ? 'Denda (${invoice.lateDays} hr × Rp50.000 × ${invoice.selectedMonths} bln)'
                        : 'Denda (${invoice.lateDays} hari × Rp50.000)',
                    AppFormatters.currency(invoice.lateFeeSubtotal),
                    isHighlight: true,
                  ),
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: EstopaColors.warningBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    invoice.selectedMonths > 1
                        ? 'Terlambat? Denda Rp50.000/hari dikali durasi ${invoice.selectedMonths} bulan (${AppFormatters.currency(CostConstants.lateFeePerDay * invoice.selectedMonths)}/hari).'
                        : 'Terlambat? Denda Rp50.000 per hari dikali durasi sewa ditambahkan saat QR baru dibuat.',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: EstopaColors.warningText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),

                if (invoice.activeQrCode != null) ...[
                  const SizedBox(height: 14),
                  QrisPaymentCard(
                    title: 'Estopa Kos • Tagihan Kamar ${invoice.roomNumber}',
                    subtitle:
                        '${invoice.tenantName} (${invoice.selectedMonths} Bulan)',
                    qrPayload: (_duitkuQrString != null &&
                            _duitkuQrString!.isNotEmpty)
                        ? _duitkuQrString!
                        : invoice.activeQrCode!,
                    totalAmount: invoice.totalAmount,
                    expiryLabel:
                        'Berlaku 24 Jam s.d. ${AppFormatters.dateTime(invoice.qrExpiresAt!)}',
                    isBookingQr: false,
                    gatewayBadge: _duitkuReference != null
                        ? 'DUITKU • $_duitkuReference'
                        : 'DUITKU QRIS',
                  ),
                  if (_isLoadingDuitku) ...[
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(),
                  ],
                  if (_duitkuPaymentUrl != null &&
                      _duitkuPaymentUrl!.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _openDuitkuUrl,
                            icon: const Icon(Icons.open_in_new, size: 16),
                            label: const Text('Bayar via Duitku'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isCheckingDuitku
                                ? null
                                : _checkDuitkuInvoiceStatus,
                            icon: const Icon(Icons.sync, size: 16),
                            label: Text(
                              _isCheckingDuitku ? 'Mengecek...' : 'Cek Status',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (!_isLoadingDuitku && _isDuitkuSandbox) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0F6B58),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _isSimulatingWebhook
                            ? null
                            : _triggerSandboxInvoiceWebhook,
                        icon: _isSimulatingWebhook
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.bolt_rounded, size: 17),
                        label: Text(
                          _isSimulatingWebhook
                              ? 'Memproses Webhook...'
                              : 'Simulasi Webhook Lunas (Sandbox)',
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RowItem extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final bool isHighlight;

  const _RowItem(
    this.label,
    this.value, {
    this.isBold = false,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final labelColor = isHighlight
        ? EstopaColors.dangerText
        : (isBold ? EstopaColors.textPrimary : EstopaColors.muted);
    final valueColor = isHighlight
        ? EstopaColors.dangerText
        : (isBold ? EstopaColors.accent : EstopaColors.textPrimary);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: isBold ? 13.5 : 12.5,
                fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
                color: labelColor,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isBold ? 14.5 : 12.5,
              fontWeight: isBold ? FontWeight.w800 : FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== TAB 2: LAPORAN KELUHAN ====================
class _TenantComplaintsTab extends StatefulWidget {
  final EstopaStore store;
  final Tenant tenant;

  const _TenantComplaintsTab({
    required this.store,
    required this.tenant,
  });

  @override
  State<_TenantComplaintsTab> createState() => _TenantComplaintsTabState();
}

class _TenantComplaintsTabState extends State<_TenantComplaintsTab> {
  String _selectedCategory = 'Air / Kamar Mandi';
  final _descCtrl = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  String? _photoName;
  Uint8List? _photoBytes;

  final _categories = const [
    'Air / Kamar Mandi',
    'Listrik / Lampu',
    'AC / Kipas Angin',
    'Wi-Fi / Internet',
    'Kunci / Pintu / Jendela',
    'Kebersihan',
    'Lainnya',
  ];

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickComplaintPhoto(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1000,
        imageQuality: 72,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      final cleanName = picked.name.trim().isNotEmpty
          ? picked.name.trim()
          : 'keluhan_${DateTime.now().millisecondsSinceEpoch}.jpg';
      setState(() {
        _photoName = cleanName;
        _photoBytes = bytes;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal membuka ${source == ImageSource.camera ? "kamera" : "galeri"}: $e',
          ),
        ),
      );
    }
  }

  Uint8List? _decodePhotoBytes(String? rawBase64) {
    if (rawBase64 == null || rawBase64.trim().isEmpty) return null;
    try {
      var raw = rawBase64.trim();
      final commaIdx = raw.indexOf(',');
      if (raw.startsWith('data:') && commaIdx != -1) {
        raw = raw.substring(commaIdx + 1);
      }
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  void _showFullScreenPhoto(BuildContext context, Uint8List bytes, String title) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(title, style: const TextStyle(fontSize: 14)),
              automaticallyImplyLeading: false,
              actions: [
                IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Flexible(
              child: InteractiveViewer(
                child: Image.memory(bytes, fit: BoxFit.contain),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submitComplaint() {
    if (_descCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Harap tulis deskripsi keluhan.')),
      );
      return;
    }
    widget.store.createComplaint(
      tenant: widget.tenant,
      category: _selectedCategory,
      description: _descCtrl.text,
      attachmentName: _photoName,
      attachmentImageBase64:
          _photoBytes == null ? null : base64Encode(_photoBytes!),
    );
    _descCtrl.clear();
    setState(() {
      _photoName = null;
      _photoBytes = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Keluhan & bukti foto berhasil dikirim ke Admin.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myComplaints = widget.store.complaints
        .where((c) => c.tenantId == widget.tenant.id)
        .toList();

    return RefreshIndicator(
      color: EstopaColors.accent,
      onRefresh: () async {
        await widget.store.syncFromBackend();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Buat Laporan Keluhan',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: EstopaColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(
                    labelText: 'Kategori Keluhan',
                  ),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedCategory = v);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Kerusakan / Keluhan',
                    hintText: 'Contoh: Lampu kamar mandi putus atau kran bocor...',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Bukti Foto Keluhan (Opsional)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: EstopaColors.muted,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _pickComplaintPhoto(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 17),
                        label: const Text('Buka Kamera'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _pickComplaintPhoto(ImageSource.gallery),
                        icon:
                            const Icon(Icons.photo_library_outlined, size: 17),
                        label: const Text('Dari Galeri'),
                      ),
                    ),
                  ],
                ),
                if (_photoBytes != null) ...[
                  const SizedBox(height: 10),
                  Stack(
                    children: [
                      GestureDetector(
                        onTap: () => _showFullScreenPhoto(
                          context,
                          _photoBytes!,
                          _photoName ?? 'Pratinjau Foto Keluhan',
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.memory(
                            _photoBytes!,
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                            foregroundColor: Colors.white,
                          ),
                          tooltip: 'Hapus Foto',
                          onPressed: () => setState(() {
                            _photoName = null;
                            _photoBytes = null;
                          }),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      ),
                    ],
                  ),
                  if (_photoName != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'File: $_photoName',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: EstopaColors.muted,
                        ),
                      ),
                    ),
                ],
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _submitComplaint,
                    icon: const Icon(Icons.send_rounded, size: 16),
                    label: const Text('Kirim Keluhan'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Status Keluhan Saya',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15.5,
            color: EstopaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        if (myComplaints.isEmpty)
          const Text(
            'Belum ada laporan keluhan.',
            style: TextStyle(color: EstopaColors.muted),
          )
        else
          for (final cmp in myComplaints) ...[
            Builder(
              builder: (context) {
                final cmpPhotoBytes =
                    _decodePhotoBytes(cmp.attachmentImageBase64);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                cmp.category,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: EstopaColors.textPrimary,
                                ),
                              ),
                            ),
                            cmp.status == ComplaintStatus.resolved
                                ? EstopaStatusBadge.success(cmp.statusLabel)
                                : (cmp.status == ComplaintStatus.inProgress
                                    ? EstopaStatusBadge.warning(cmp.statusLabel)
                                    : EstopaStatusBadge.danger(
                                        cmp.statusLabel,
                                      )),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          cmp.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: EstopaColors.textPrimary,
                          ),
                        ),
                        if (cmpPhotoBytes != null) ...[
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => _showFullScreenPhoto(
                              context,
                              cmpPhotoBytes,
                              cmp.attachmentName ?? 'Bukti Foto Keluhan',
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(
                                cmpPhotoBytes,
                                height: 145,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ] else if (cmp.attachmentName != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Lampiran: ${cmp.attachmentName}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: EstopaColors.muted,
                              ),
                            ),
                          ),
                        if (cmp.adminNote != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: EstopaColors.surface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'Tanggapan Admin: ${cmp.adminNote}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: EstopaColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              AppFormatters.dateTime(cmp.createdAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: EstopaColors.muted,
                              ),
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: EstopaColors.dangerText,
                                visualDensity: VisualDensity.compact,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                              ),
                              onPressed: () async {
                                final confirmed = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Hapus Keluhan?'),
                                    content: Text(
                                      'Keluhan "${cmp.category}" akan dihapus permanen dari daftar keluhan Anda.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        child: const Text('Batal'),
                                      ),
                                      FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              EstopaColors.dangerText,
                                        ),
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        child: const Text('Hapus'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmed != true) return;
                                final ok = await widget.store.deleteComplaint(
                                  cmp.id,
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: ok
                                        ? const Color(0xFF0F6B58)
                                        : Colors.red.shade700,
                                    content: Text(
                                      ok
                                          ? 'Keluhan berhasil dihapus.'
                                          : 'Gagal menghapus keluhan di server. Coba lagi.',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 16,
                              ),
                              label: const Text(
                                'Hapus',
                                style: TextStyle(fontSize: 11.5),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
      ],
    ),
    );
  }
}

// ==================== TAB 3: PENGUMUMAN ====================
class _TenantAnnouncementsTab extends StatelessWidget {
  final EstopaStore store;
  final Tenant tenant;

  const _TenantAnnouncementsTab({
    required this.store,
    required this.tenant,
  });

  @override
  Widget build(BuildContext context) {
    final list = store.announcementsForTenant(tenant.id);

    if (list.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => store.syncFromBackend(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 28, 18, 24),
          children: const [
            Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.campaign_outlined,
                      size: 36,
                      color: EstopaColors.muted,
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Belum ada pengumuman.',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: EstopaColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => store.syncFromBackend(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final ann = list[index];
          final isRead = ann.readByTenantIds.contains(tenant.id);

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color: isRead ? EstopaColors.border : EstopaColors.accent,
                width: isRead ? 1 : 1.5,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isRead
                            ? Icons.drafts_outlined
                            : Icons.notifications_active_rounded,
                        size: 18,
                        color:
                            isRead ? EstopaColors.muted : EstopaColors.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          ann.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: EstopaColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      isRead
                          ? EstopaStatusBadge.success('Dibaca')
                          : EstopaStatusBadge.warning('Baru'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppFormatters.dateTime(ann.createdAt),
                    style: const TextStyle(
                      fontSize: 11,
                      color: EstopaColors.muted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    ann.content,
                    style: const TextStyle(
                      fontSize: 13,
                      color: EstopaColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          foregroundColor: EstopaColors.dangerText,
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('Hapus Pengumuman?'),
                              content: Text(
                                'Pengumuman "${ann.title}" akan dihapus dari daftar Anda.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(ctx, false),
                                  child: const Text('Batal'),
                                ),
                                FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: EstopaColors.dangerText,
                                  ),
                                  onPressed: () => Navigator.pop(ctx, true),
                                  child: const Text('Hapus'),
                                ),
                              ],
                            ),
                          );
                          if (confirmed != true) return;
                          final ok = await store.deleteAnnouncement(
                            ann.id,
                            forTenantId: tenant.id,
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: ok
                                  ? const Color(0xFF0F6B58)
                                  : Colors.red.shade700,
                              content: Text(
                                ok
                                    ? 'Pengumuman dihapus dari daftar Anda.'
                                    : 'Gagal menghapus pengumuman di server.',
                              ),
                            ),
                          );
                        },
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 16,
                        ),
                        label: const Text('Hapus'),
                      ),
                      if (!isRead) ...[
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: () =>
                              store.markAnnouncementRead(ann.id, tenant.id),
                          icon: const Icon(Icons.done_all_rounded, size: 16),
                          label: const Text('Tandai Sudah Dibaca'),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ==================== TAB 4: PROFIL & NOTIFIKASI ====================
class _TenantProfileAndNotifTab extends StatelessWidget {
  final EstopaStore store;
  final Tenant tenant;

  const _TenantProfileAndNotifTab({
    required this.store,
    required this.tenant,
  });

  @override
  Widget build(BuildContext context) {
    final myNotifs = store.notifications
        .where((n) => n.targetAudience == tenant.id)
        .toList();

    return RefreshIndicator(
      color: EstopaColors.accent,
      onRefresh: () async {
        await store.syncFromBackend();
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      size: 18,
                      color: EstopaColors.accent,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Biodata Penghuni',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: EstopaColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Perubahan biodata atau reset sandi dilakukan melalui Admin Estopa Kos.',
                  style: TextStyle(fontSize: 12, color: EstopaColors.muted),
                ),
                const Divider(height: 20),
                _RowItem('Nama Lengkap', tenant.fullName),
                _RowItem('Kamar', 'Kamar ${tenant.roomNumberSnapshot}'),
                _RowItem('Nomor HP', tenant.phone),
                _RowItem('Email', tenant.email),
                _RowItem('Alamat Asal', tenant.originAddress),
                _RowItem(
                  'Orang Tua',
                  '${tenant.parentName} (${tenant.parentPhone})',
                ),
                _RowItem(
                  'Masa Sewa s.d.',
                  AppFormatters.date(tenant.leaseEndDate),
                  isBold: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Kotak Masuk Notifikasi',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15.5,
            color: EstopaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        if (myNotifs.isEmpty)
          const Text(
            'Belum ada notifikasi masuk.',
            style: TextStyle(color: EstopaColors.muted),
          )
        else
          for (final n in myNotifs)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: EstopaColors.surface,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    color: EstopaColors.accent,
                    size: 19,
                  ),
                ),
                title: Text(
                  n.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: EstopaColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '${n.message}\n${AppFormatters.dateTime(n.createdAt)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: EstopaColors.muted,
                  ),
                ),
                isThreeLine: true,
              ),
            ),
        ],
      ),
    );
  }
}
