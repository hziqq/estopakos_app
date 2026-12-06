import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/estopa_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';
import '../widgets/receipt_dialog.dart';
import 'public_home_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  final EstopaStore store;

  const AdminDashboardScreen({super.key, required this.store});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final pages = [
          _AdminBillingAndFinanceTab(store: widget.store),
          _AdminTenantsAndRoomsTab(store: widget.store),
          _AdminComplaintsTab(store: widget.store),
          _AdminAnnouncementsAndNotifTab(store: widget.store),
        ];

        final unpaidCount = widget.store.unpaidOrOverdueInvoices.length;
        final openComplaints = widget.store.complaints
            .where((c) => c.status != ComplaintStatus.resolved)
            .length;
        final occupiedCount = widget.store.rooms
            .where((r) => !r.isTestOneRupiahRoom && r.status == RoomStatus.occupied)
            .length;
        final totalNormalRooms =
            widget.store.rooms.where((r) => !r.isTestOneRupiahRoom).length;

        const titles = [
          'Tagihan & Dana Masuk',
          'Penghuni & Kamar',
          'Keluhan Penghuni',
          'Pengumuman & Notif',
        ];
        final subtitles = [
          'Ringkasan kas & status pembayaran kos',
          '$occupiedCount/$totalNormalRooms kamar terisi • ${widget.store.bookingHolds.length} calon masuk',
          '$openComplaints keluhan perlu ditindaklanjuti',
          'Siaran info ke seluruh penghuni aktif',
        ];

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
                    fontWeight: FontWeight.w800,
                    fontSize: 21,
                    color: EstopaColors.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                Text(
                  subtitles[_selectedIndex],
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
                padding: const EdgeInsets.only(right: 12),
                child: IconButton(
                  tooltip: 'Keluar Admin',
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
                NavigationDestination(
                  icon: Badge(
                    backgroundColor: EstopaColors.accent,
                    isLabelVisible: unpaidCount > 0,
                    label: Text('$unpaidCount'),
                    child: const Icon(Icons.credit_card_outlined),
                  ),
                  selectedIcon: const Icon(Icons.credit_card_rounded),
                  label: 'Tagihan',
                ),
                NavigationDestination(
                  icon: Badge(
                    backgroundColor: EstopaColors.accent,
                    isLabelVisible: widget.store.bookingHolds.isNotEmpty,
                    label: Text('${widget.store.bookingHolds.length}'),
                    child: const Icon(Icons.people_outline_rounded),
                  ),
                  selectedIcon: const Icon(Icons.people_rounded),
                  label: 'Penghuni',
                ),
                NavigationDestination(
                  icon: Badge(
                    backgroundColor: EstopaColors.dangerText,
                    isLabelVisible: openComplaints > 0,
                    label: Text('$openComplaints'),
                    child: const Icon(Icons.error_outline_rounded),
                  ),
                  selectedIcon: const Icon(Icons.error_rounded),
                  label: 'Keluhan',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.notifications_none_rounded),
                  selectedIcon: Icon(Icons.notifications_rounded),
                  label: 'Pengumuman',
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ==================== TAB 1: TAGIHAN & DANA MASUK (MOCKUP 5) ====================
class _AdminBillingAndFinanceTab extends StatefulWidget {
  final EstopaStore store;

  const _AdminBillingAndFinanceTab({required this.store});

  @override
  State<_AdminBillingAndFinanceTab> createState() =>
      _AdminBillingAndFinanceTabState();
}

class _AdminBillingAndFinanceTabState
    extends State<_AdminBillingAndFinanceTab> {
  String _statusFilter = 'ALL'; // ALL, UNPAID, OVERDUE, PAID

  void _showFinanceBreakdownSheet(BuildContext context) {
    final store = widget.store;
    final totalRoom = store.payments.fold(0, (s, p) => s + p.roomCost);
    final totalWater = store.payments.fold(0, (s, p) => s + p.waterCost);
    final totalLate = store.payments.fold(0, (s, p) => s + p.lateFee);
    final bookingIncome = store.payments
        .where((p) => p.type.toLowerCase().contains('pemesanan'))
        .fold(0, (s, p) => s + p.totalAmount);
    final routineIncome = store.payments
        .where((p) => !p.type.toLowerCase().contains('pemesanan'))
        .fold(0, (s, p) => s + p.totalAmount);
    final occupied = store.rooms
        .where((r) => !r.isTestOneRupiahRoom && r.status == RoomStatus.occupied)
        .length;
    final avail = store.availableRooms
        .where((r) => !r.isTestOneRupiahRoom)
        .length;

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Rincian Sumber Dana Masuk',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: EstopaColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              _BreakdownRow(
                'Total Dana Masuk',
                AppFormatters.currency(store.totalIncome),
                bold: true,
              ),
              const Divider(height: 18),
              _BreakdownRow(
                'Dari Pemesanan Awal',
                AppFormatters.currency(bookingIncome),
              ),
              _BreakdownRow(
                'Dari Tagihan Rutin',
                AppFormatters.currency(routineIncome),
              ),
              const Divider(height: 18),
              _BreakdownRow(
                'Komponen Sewa Kamar',
                AppFormatters.currency(totalRoom),
              ),
              _BreakdownRow(
                'Komponen Biaya Air',
                AppFormatters.currency(totalWater),
              ),
              if (totalLate > 0)
                _BreakdownRow(
                  'Komponen Denda Terlambat',
                  AppFormatters.currency(totalLate),
                ),
              const Divider(height: 18),
              _BreakdownRow(
                'Okupansi Kos',
                '$occupied Terisi • $avail Kosong',
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showInvoiceActionSheet(BuildContext context, Invoice inv) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Kamar ${inv.roomNumber} • ${inv.tenantName}',
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: EstopaColors.textPrimary,
                      ),
                    ),
                  ),
                  inv.status == InvoiceStatus.overdue
                      ? EstopaStatusBadge.danger(inv.statusLabel)
                      : EstopaStatusBadge.warning(inv.statusLabel),
                ],
              ),
              const SizedBox(height: 10),
              _BreakdownRow(
                'Jatuh Tempo',
                AppFormatters.date(inv.dueDate),
              ),
              _BreakdownRow(
                'Uang Kamar (${inv.selectedMonths} bln)',
                AppFormatters.currency(inv.roomSubtotal),
              ),
              _BreakdownRow(
                'Uang Air',
                AppFormatters.currency(inv.waterSubtotal),
              ),
              _BreakdownRow(
                'Uang Admin',
                AppFormatters.currency(inv.transactionFee),
              ),
              if (inv.lateFeeSubtotal > 0)
                _BreakdownRow(
                  inv.selectedMonths > 1
                      ? 'Denda (${inv.lateDays} hr × ${inv.selectedMonths} bln)'
                      : 'Denda (${inv.lateDays} hari)',
                  AppFormatters.currency(inv.lateFeeSubtotal),
                ),
              const Divider(height: 16),
              _BreakdownRow(
                'Total Tagihan',
                AppFormatters.currency(inv.totalAmount),
                bold: true,
              ),
              const SizedBox(height: 6),
              Text(
                'Pengingat terkirim: ${inv.sentReminders.isEmpty ? "Belum ada" : inv.sentReminders.join(", ")}',
                style: const TextStyle(fontSize: 11.5, color: EstopaColors.muted),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: EstopaColors.successText,
                  ),
                  onPressed: () {
                    widget.store.payInvoice(inv.id);
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Tagihan Kamar ${inv.roomNumber} ditandai Lunas.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('Tandai Lunas (Webhook)'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    widget.store.simulateAddLateDay(inv.id);
                    Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.add_alarm_rounded, size: 18),
                  label: Text(
                    'Simulasi +1 Hari Terlambat (+${AppFormatters.currency(CostConstants.lateFeePerDay * inv.selectedMonths)})',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final unpaidInvoices = store.invoices
        .where((i) => i.status == InvoiceStatus.unpaid)
        .toList();
    final overdueInvoices = store.invoices
        .where((i) => i.status == InvoiceStatus.overdue)
        .toList();
    final unpaidOrOverdue = store.unpaidOrOverdueInvoices;
    final payments = store.payments;

    final showUnpaid = _statusFilter == 'ALL' || _statusFilter == 'UNPAID';
    final showOverdue = _statusFilter == 'ALL' || _statusFilter == 'OVERDUE';
    final showPaid = _statusFilter == 'ALL' || _statusFilter == 'PAID';

    final visibleInvoices = <Invoice>[
      if (showOverdue) ...overdueInvoices,
      if (showUnpaid) ...unpaidInvoices,
    ];
    final visiblePayments = showPaid ? payments : <PaymentRecord>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        // 2 Hero Summary Cards berdampingan ala Mockup 5
        Row(
          children: [
            Expanded(
              flex: 12,
              child: GestureDetector(
                onTap: () => _showFinanceBreakdownSheet(context),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [EstopaColors.accent, EstopaColors.accentDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Dana Masuk',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          AppFormatters.currency(store.totalIncome),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${payments.length} transaksi lunas',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 9,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: EstopaColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Belum Bayar',
                      style: TextStyle(
                        color: EstopaColors.muted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${unpaidOrOverdue.length} kamar',
                      style: const TextStyle(
                        color: EstopaColors.textPrimary,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      overdueInvoices.isEmpty
                          ? 'Tidak ada telat'
                          : '${overdueInvoices.length} terlambat',
                      style: TextStyle(
                        color: overdueInvoices.isEmpty
                            ? EstopaColors.muted
                            : EstopaColors.dangerText,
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
        const SizedBox(height: 12),

        // Baris aksi cepat rapi (Rincian Kas & Kirim Pengingat)
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showFinanceBreakdownSheet(context),
                icon: const Icon(Icons.pie_chart_outline_rounded, size: 16),
                label: const Text('Rincian Kas', style: TextStyle(fontSize: 12.5)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  final sent = store.triggerScheduledReminders();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Pengingat terjadwal dikirim via Sistem & Email ke $sent penghuni.',
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.notifications_active_outlined, size: 16),
                label: const Text(
                  'Kirim Pengingat',
                  style: TextStyle(fontSize: 12.5),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Pill Filter Status ala Mockup 5: Semua, Belum Bayar, Terlambat, Lunas
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              EstopaFilterPill(
                label: 'Semua',
                selected: _statusFilter == 'ALL',
                onTap: () => setState(() => _statusFilter = 'ALL'),
              ),
              const SizedBox(width: 8),
              EstopaFilterPill(
                label: 'Belum Bayar (${unpaidInvoices.length})',
                selected: _statusFilter == 'UNPAID',
                onTap: () => setState(() => _statusFilter = 'UNPAID'),
              ),
              const SizedBox(width: 8),
              EstopaFilterPill(
                label: 'Terlambat (${overdueInvoices.length})',
                selected: _statusFilter == 'OVERDUE',
                onTap: () => setState(() => _statusFilter = 'OVERDUE'),
              ),
              const SizedBox(width: 8),
              EstopaFilterPill(
                label: 'Lunas (${payments.length})',
                selected: _statusFilter == 'PAID',
                onTap: () => setState(() => _statusFilter = 'PAID'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        if (visibleInvoices.isEmpty && visiblePayments.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: Text(
                  'Tidak ada data pada filter ini.',
                  style: TextStyle(color: EstopaColors.muted),
                ),
              ),
            ),
          ),

        // Daftar Tagihan Belum Bayar & Terlambat (Kartu rapi ala Mockup 5)
        for (final inv in visibleInvoices)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _showInvoiceActionSheet(context, inv),
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: EstopaColors.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        inv.roomNumber.split(' ').first,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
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
                            inv.tenantName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: EstopaColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            inv.status == InvoiceStatus.overdue
                                ? 'Terlambat ${inv.lateDays} hari • denda ${AppFormatters.currency(inv.lateFeeSubtotal)}'
                                : 'Jatuh tempo ${AppFormatters.date(inv.dueDate)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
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
                          AppFormatters.currency(inv.totalAmount),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: EstopaColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        inv.status == InvoiceStatus.overdue
                            ? EstopaStatusBadge.danger('Terlambat')
                            : EstopaStatusBadge.warning('Belum Bayar'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Daftar Pembayaran Lunas (Kartu rapi ala Mockup 5)
        for (final p in visiblePayments)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => PaymentReceiptDialog.show(context, p),
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: EstopaColors.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        p.roomNumber.split(' ').first,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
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
                            p.tenantName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: EstopaColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Dibayar via QRIS • ${p.type}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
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
                          AppFormatters.currency(p.totalAmount),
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
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _BreakdownRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: bold ? 13.5 : 12.5,
              color: bold ? EstopaColors.textPrimary : EstopaColors.muted,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: bold ? 15 : 13,
              color: bold ? EstopaColors.accent : EstopaColors.textPrimary,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// ==================== TAB 2: PENGHUNI, CALON MASUK & KAMAR ====================
class _AdminTenantsAndRoomsTab extends StatefulWidget {
  final EstopaStore store;

  const _AdminTenantsAndRoomsTab({required this.store});

  @override
  State<_AdminTenantsAndRoomsTab> createState() =>
      _AdminTenantsAndRoomsTabState();
}

class _AdminTenantsAndRoomsTabState extends State<_AdminTenantsAndRoomsTab> {
  String _searchQuery = '';
  bool _showRoomsView = false;
  String _tenantStatusFilter = 'ALL'; // ALL, ACTIVE, INACTIVE

  void _showAddTenantModal(BuildContext context) {
    final availRooms = widget.store.availableRooms;
    if (availRooms.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada kamar kosong tersedia.')),
      );
      return;
    }

    String selectedRoomId = availRooms.first.id;
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final addressCtrl = TextEditingController();
    final parentNameCtrl = TextEditingController();
    final parentPhoneCtrl = TextEditingController();
    final ktpCtrl = TextEditingController();
    final pwdCtrl = TextEditingController(text: 'password123');

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Tambah Penghuni'),
          content: SizedBox(
            width: 320,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedRoomId,
                    decoration: const InputDecoration(
                      labelText: 'Pilih Kamar Kosong',
                    ),
                    items: availRooms
                        .map(
                          (r) => DropdownMenuItem(
                            value: r.id,
                            child: Text(
                              'Kamar ${r.number} (${r.genderLabel} - ${AppFormatters.currency(r.pricePerMonth)})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => selectedRoomId = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Nama Lengkap'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: EstopaValidators.phoneInputFormatters(),
                    maxLength: 13,
                    decoration: const InputDecoration(
                      labelText: 'Nomor HP (11–13 digit)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email (contoh: nama@gmail.com)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: ktpCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: EstopaValidators.nikInputFormatters(),
                    maxLength: 16,
                    decoration: const InputDecoration(
                      labelText: 'NIK KTP (16 digit)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(labelText: 'Alamat Asal'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: parentNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Orang Tua',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: parentPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: EstopaValidators.phoneInputFormatters(),
                    maxLength: 13,
                    decoration: const InputDecoration(
                      labelText: 'HP Orang Tua (11–13 digit)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: pwdCtrl,
                    decoration: const InputDecoration(labelText: 'Password Awal'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final err = nameCtrl.text.trim().isEmpty
                    ? 'Nama lengkap wajib diisi.'
                    : (EstopaValidators.validatePhone(
                          phoneCtrl.text,
                          label: 'Nomor HP',
                        ) ??
                        EstopaValidators.validateEmail(emailCtrl.text) ??
                        EstopaValidators.validateNik(ktpCtrl.text) ??
                        EstopaValidators.validatePhone(
                          parentPhoneCtrl.text,
                          label: 'HP Orang Tua',
                          required: false,
                        ));
                if (err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: Colors.red.shade700,
                      content: Text(err),
                    ),
                  );
                  return;
                }
                widget.store.addTenantByAdmin(
                  fullName: nameCtrl.text,
                  phone: phoneCtrl.text,
                  email: emailCtrl.text.trim(),
                  originAddress: addressCtrl.text,
                  parentName: parentNameCtrl.text,
                  parentPhone: parentPhoneCtrl.text,
                  password: pwdCtrl.text,
                  ktpNumber: ktpCtrl.text.trim(),
                  roomId: selectedRoomId,
                  monthsPaid: 1,
                );
                Navigator.pop(ctx);
              },
              child: const Text('Simpan & Aktifkan'),
            ),
          ],
        ),
      ),
    );
  }

  Uint8List? _decodeKtpBytes(String? ktpImageBase64) {
    if (ktpImageBase64 == null || ktpImageBase64.trim().isEmpty) return null;
    try {
      var raw = ktpImageBase64.trim();
      final commaIdx = raw.indexOf(',');
      if (raw.startsWith('data:') && commaIdx != -1) {
        raw = raw.substring(commaIdx + 1);
      }
      return base64Decode(raw);
    } catch (_) {
      return null;
    }
  }

  void _showFullScreenKtp(
    BuildContext context,
    Uint8List bytes,
    String ownerName,
    String ktpNumber,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(
                'KTP $ownerName ($ktpNumber)',
                style: const TextStyle(fontSize: 14),
              ),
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

  Widget _buildKtpPreviewSection(
    BuildContext context, {
    required String ownerName,
    required String ktpNumber,
    required String ktpFileName,
    required bool consentAccepted,
    String? ktpImageBase64,
  }) {
    final bytes = _decodeKtpBytes(ktpImageBase64);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: EstopaColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: EstopaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Row(
            children: [
              Icon(Icons.badge_outlined, size: 18, color: EstopaColors.accent),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Dokumen KTP Tersimpan (Hanya Admin)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: EstopaColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'NIK: $ktpNumber\nFile: $ktpFileName\nPersetujuan Privasi: ${consentAccepted ? "Disetujui" : "Belum disetujui"}',
            style: const TextStyle(
              fontSize: 12,
              color: EstopaColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (bytes != null) ...[
            GestureDetector(
              onTap: () =>
                  _showFullScreenKtp(context, bytes, ownerName, ktpNumber),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: 170,
                      width: 280,
                      child: Image.memory(bytes, fit: BoxFit.cover),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: EstopaColors.textPrimary.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.zoom_in, size: 13, color: Colors.white),
                          SizedBox(width: 4),
                          Text(
                            'Perbesar KTP',
                            style: TextStyle(color: Colors.white, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: EstopaColors.warningBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Foto KTP belum berupa gambar (berasal dari data awal atau pemesanan tanpa lampiran gambar).',
                style: TextStyle(fontSize: 11, color: EstopaColors.textPrimary),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDetailInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: EstopaColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: EstopaColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showBookingHoldDetailDialog(BuildContext context, BookingHold hold) {
    final statusLabel = hold.isPaid
        ? 'Sudah Dibayar'
        : (hold.isExpired
              ? 'Kedaluwarsa'
              : 'Menunggu Pembayaran QRIS (s.d. ${AppFormatters.dateTime(hold.expiresAt)})');

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Data Calon Penghuni: ${hold.fullName}'),
        content: SizedBox(
          width: 320,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildKtpPreviewSection(
                  context,
                  ownerName: hold.fullName,
                  ktpNumber: hold.ktpNumber,
                  ktpFileName: hold.ktpFileName,
                  consentAccepted: hold.ktpConsent,
                  ktpImageBase64: hold.ktpImageBase64,
                ),
                const SizedBox(height: 12),
                _buildDetailInfoRow('Status Pesanan', statusLabel),
                _buildDetailInfoRow('Kamar Pilihan', 'Kamar ${hold.roomNumber}'),
                _buildDetailInfoRow('Durasi Sewa', '${hold.months} Bulan'),
                _buildDetailInfoRow(
                  'Total Tagihan',
                  AppFormatters.currency(hold.totalAmount),
                ),
                const Divider(height: 16),
                _buildDetailInfoRow('Nama Lengkap', hold.fullName),
                _buildDetailInfoRow('Nomor HP / WA', hold.phone),
                _buildDetailInfoRow('Email', hold.email),
                _buildDetailInfoRow('Alamat Asal', hold.originAddress),
                _buildDetailInfoRow('Nama Orang Tua', hold.parentName),
                _buildDetailInfoRow('No. HP Orang Tua', hold.parentPhone),
                _buildDetailInfoRow('NIK KTP', hold.ktpNumber),
                _buildDetailInfoRow(
                  'Waktu Masuk Data',
                  AppFormatters.dateTime(hold.createdAt),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _showTenantDetailAndActions(BuildContext context, Tenant tenant) {
    final nameCtrl = TextEditingController(text: tenant.fullName);
    final phoneCtrl = TextEditingController(text: tenant.phone);
    final emailCtrl = TextEditingController(text: tenant.email);
    final addressCtrl = TextEditingController(text: tenant.originAddress);
    final parentNameCtrl = TextEditingController(text: tenant.parentName);
    final parentPhoneCtrl = TextEditingController(text: tenant.parentPhone);
    final ktpCtrl = TextEditingController(text: tenant.ktpNumber);
    final newPwdCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          tenant.isActive
              ? 'Data Penghuni & KTP: ${tenant.fullName}'
              : 'Arsip Penghuni Nonaktif: ${tenant.fullName}',
        ),
        content: SizedBox(
          width: 320,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (tenant.isActive) ...[
                  _buildKtpPreviewSection(
                    context,
                    ownerName: tenant.fullName,
                    ktpNumber: tenant.ktpNumber,
                    ktpFileName: tenant.ktpFileName,
                    consentAccepted: tenant.ktpConsentAccepted,
                    ktpImageBase64: tenant.ktpImageBase64,
                  ),
                ] else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: EstopaColors.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: EstopaColors.border),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 20,
                          color: Color(0xFF0F6B58),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Data Pribadi & Foto KTP Telah Dihapus',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                  color: EstopaColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Untuk meminimalkan penyalahgunaan data pribadi, foto KTP, NIK, email, nomor HP, alamat, dan kontak orang tua telah dihapus otomatis saat kamar dikosongkan. Email & nomor HP lama kini dapat dipakai mendaftar kembali.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: EstopaColors.muted,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                _buildDetailInfoRow('Nama Lengkap', tenant.fullName),
                _buildDetailInfoRow(
                  'Kamar',
                  'Kamar ${tenant.roomNumberSnapshot} (${tenant.isActive ? "Aktif" : "Nonaktif"})',
                ),
                _buildDetailInfoRow(
                  'Periode Sewa',
                  '${AppFormatters.date(tenant.leaseStartDate)} s.d. ${AppFormatters.date(tenant.leaseEndDate)}',
                ),
                if (tenant.isActive) ...[
                  const Divider(height: 22),
                  const Row(
                    children: [
                      Icon(
                        Icons.edit_note_rounded,
                        size: 18,
                        color: EstopaColors.accent,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Edit Data Penghuni',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                          color: EstopaColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Lengkap',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: EstopaValidators.phoneInputFormatters(),
                    maxLength: 13,
                    decoration: const InputDecoration(
                      labelText: 'Nomor HP (11–13 digit)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: ktpCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: EstopaValidators.nikInputFormatters(),
                    maxLength: 16,
                    decoration: const InputDecoration(
                      labelText: 'NIK KTP (16 digit)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(labelText: 'Alamat Asal'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: parentNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Orang Tua',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: parentPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: EstopaValidators.phoneInputFormatters(),
                    maxLength: 13,
                    decoration: const InputDecoration(
                      labelText: 'HP Orang Tua (11–13 digit)',
                    ),
                  ),
                  const Divider(height: 22),
                  const Text(
                    'Reset Kata Sandi Penghuni',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: newPwdCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Password Baru (min. 4 karakter)',
                      hintText: 'Masukkan kata sandi baru...',
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        if (newPwdCtrl.text.trim().length < 4) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Password baru minimal 4 karakter.',
                              ),
                            ),
                          );
                          return;
                        }
                        widget.store.resetTenantPassword(
                          tenant.id,
                          newPwdCtrl.text.trim(),
                        );
                        newPwdCtrl.clear();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Password penghuni berhasil direset!'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.lock_reset_rounded, size: 17),
                      label: const Text('Reset Kata Sandi'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          if (tenant.isActive && tenant.roomId != null)
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: EstopaColors.dangerText,
              ),
              onPressed: () {
                widget.store.vacateRoom(tenant.roomId!);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Kamar dikosongkan, akun dinonaktifkan, foto KTP & data pribadi dihapus. Riwayat pembayaran tetap tersimpan.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.meeting_room_outlined, size: 16),
              label: const Text('Kosongkan Kamar'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          if (tenant.isActive)
            FilledButton(
              onPressed: () {
                final cleanedName = nameCtrl.text.trim();
                final cleanedPhone = phoneCtrl.text.trim();
                final err = cleanedName.isEmpty
                    ? 'Nama lengkap wajib diisi.'
                    : (EstopaValidators.validatePhone(
                          cleanedPhone,
                          label: 'Nomor HP',
                        ) ??
                        EstopaValidators.validateEmail(emailCtrl.text) ??
                        EstopaValidators.validateNik(ktpCtrl.text) ??
                        EstopaValidators.validatePhone(
                          parentPhoneCtrl.text,
                          label: 'HP Orang Tua',
                          required: false,
                        ));
                if (err != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: Colors.red.shade700,
                      content: Text(err),
                    ),
                  );
                  return;
                }
                widget.store.updateTenantByAdmin(
                  tenantId: tenant.id,
                  fullName: cleanedName,
                  phone: cleanedPhone,
                  email: emailCtrl.text,
                  originAddress: addressCtrl.text,
                  parentName: parentNameCtrl.text,
                  parentPhone: parentPhoneCtrl.text,
                  ktpNumber: ktpCtrl.text,
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Data penghuni $cleanedName berhasil diperbarui!',
                    ),
                  ),
                );
              },
              child: const Text('Simpan Perubahan'),
            ),
        ],
      ),
    );
  }

  void _showEditRoomDialog(BuildContext context, Room room) {
    final numCtrl = TextEditingController(text: room.number);
    final priceCtrl = TextEditingController(text: room.pricePerMonth.toString());
    final facCtrl = TextEditingController(text: room.facilities.join(', '));
    int floor = room.floor;
    RoomGender gender = room.gender;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Kelola Kamar ${room.number}'),
          content: SizedBox(
            width: 320,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: numCtrl,
                    decoration: const InputDecoration(labelText: 'Nomor Kamar'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<int>(
                    initialValue: floor,
                    decoration: const InputDecoration(labelText: 'Lantai'),
                    items: [1, 2, 3, 4]
                        .map(
                          (f) => DropdownMenuItem(
                            value: f,
                            child: Text('Lantai $f'),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setDialogState(() => floor = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<RoomGender>(
                    initialValue: gender,
                    decoration: const InputDecoration(labelText: 'Jenis Kos'),
                    items: const [
                      DropdownMenuItem(
                        value: RoomGender.putri,
                        child: Text('Putri'),
                      ),
                      DropdownMenuItem(
                        value: RoomGender.putra,
                        child: Text('Putra'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setDialogState(() => gender = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Harga Sewa / Bulan (Rp)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: facCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Fasilitas (pisahkan dengan koma)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final price =
                    int.tryParse(priceCtrl.text.trim()) ?? room.pricePerMonth;
                final facilities = facCtrl.text
                    .split(',')
                    .map((e) => e.trim())
                    .where((e) => e.isNotEmpty)
                    .toList();
                widget.store.updateRoom(
                  roomId: room.id,
                  number: numCtrl.text,
                  floor: floor,
                  pricePerMonth: price,
                  gender: gender,
                  facilities: facilities,
                );
                Navigator.pop(ctx);
              },
              child: const Text('Simpan Kamar'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchQuery.trim().toLowerCase();
    final filteredHolds = widget.store.bookingHolds.where((b) {
      if (q.isEmpty) return true;
      return b.fullName.toLowerCase().contains(q) ||
          b.roomNumber.toLowerCase().contains(q) ||
          b.phone.contains(q) ||
          b.email.toLowerCase().contains(q) ||
          b.ktpNumber.contains(q);
    }).toList();

    final searchedTenants = widget.store.tenants.where((t) {
      if (q.isEmpty) return true;
      return t.fullName.toLowerCase().contains(q) ||
          t.roomNumberSnapshot.toLowerCase().contains(q) ||
          t.phone.contains(q) ||
          t.email.toLowerCase().contains(q) ||
          t.ktpNumber.contains(q);
    }).toList();

    final activeTenantCount = searchedTenants.where((t) => t.isActive).length;
    final inactiveTenantCount =
        searchedTenants.where((t) => !t.isActive).length;

    final statusFilteredTenants = searchedTenants.where((t) {
      if (_tenantStatusFilter == 'ACTIVE') return t.isActive;
      if (_tenantStatusFilter == 'INACTIVE') return !t.isActive;
      return true;
    }).toList();

    // Penghuni aktif selalu di atas, penghuni nonaktif otomatis pindah ke bawah
    final filteredTenants = [
      ...statusFilteredTenants.where((t) => t.isActive),
      ...statusFilteredTenants.where((t) => !t.isActive),
    ];

    final showHoldsSection =
        _tenantStatusFilter != 'INACTIVE' && filteredHolds.isNotEmpty;

    final tenantSectionTitle = _tenantStatusFilter == 'ACTIVE'
        ? 'Penghuni Aktif (${filteredTenants.length})'
        : _tenantStatusFilter == 'INACTIVE'
            ? 'Penghuni Nonaktif (${filteredTenants.length})'
            : 'Penghuni Aktif & Nonaktif (${filteredTenants.length})';

    final filteredRooms = widget.store.rooms.where((r) {
      if (q.isEmpty) return true;
      return r.number.toLowerCase().contains(q) ||
          r.facilities.any((f) => f.toLowerCase().contains(q));
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
          child: Row(
            children: [
              EstopaFilterPill(
                label: 'Penghuni',
                selected: !_showRoomsView,
                icon: Icons.people_outline_rounded,
                onTap: () => setState(() => _showRoomsView = false),
              ),
              const SizedBox(width: 8),
              EstopaFilterPill(
                label: 'Daftar Kamar',
                selected: _showRoomsView,
                icon: Icons.meeting_room_outlined,
                onTap: () => setState(() => _showRoomsView = true),
              ),
              const Spacer(),
              if (!_showRoomsView)
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: () => _showAddTenantModal(context),
                  icon: const Icon(Icons.person_add_rounded, size: 16),
                  label: const Text('Tambah', style: TextStyle(fontSize: 12.5)),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 2, 18, 8),
          child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: _showRoomsView
                  ? 'Cari nomor kamar atau fasilitas...'
                  : 'Cari nama, kamar, HP, atau NIK...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 20,
                color: EstopaColors.muted,
              ),
              filled: true,
              fillColor: EstopaColors.surface,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: const BorderSide(
                  color: EstopaColors.accent,
                  width: 1.4,
                ),
              ),
            ),
          ),
        ),
        if (!_showRoomsView) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  EstopaFilterPill(
                    label: 'Semua (${searchedTenants.length})',
                    selected: _tenantStatusFilter == 'ALL',
                    onTap: () => setState(() => _tenantStatusFilter = 'ALL'),
                  ),
                  const SizedBox(width: 8),
                  EstopaFilterPill(
                    label: 'Aktif ($activeTenantCount)',
                    selected: _tenantStatusFilter == 'ACTIVE',
                    icon: Icons.check_circle_outline_rounded,
                    onTap: () =>
                        setState(() => _tenantStatusFilter = 'ACTIVE'),
                  ),
                  const SizedBox(width: 8),
                  EstopaFilterPill(
                    label: 'Nonaktif ($inactiveTenantCount)',
                    selected: _tenantStatusFilter == 'INACTIVE',
                    icon: Icons.person_off_outlined,
                    onTap: () =>
                        setState(() => _tenantStatusFilter = 'INACTIVE'),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: (!showHoldsSection && filteredTenants.isEmpty)
                ? Center(
                    child: Text(
                      _tenantStatusFilter == 'INACTIVE'
                          ? 'Belum ada penghuni berstatus nonaktif.'
                          : _tenantStatusFilter == 'ACTIVE'
                              ? 'Tidak ada penghuni aktif yang cocok.'
                              : 'Tidak ada data calon penghuni / penghuni.',
                      style: const TextStyle(color: EstopaColors.muted),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                    children: [
                      if (showHoldsSection) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.pending_actions_rounded,
                                size: 17,
                                color: EstopaColors.accent,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Calon Penghuni Masuk (${filteredHolds.length})',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                  color: EstopaColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...filteredHolds.map((h) {
                          final roomTag = h.roomNumber.split(' ').first;
                          final hasKtpImg =
                              _decodeKtpBytes(h.ktpImageBase64) != null;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                              side: const BorderSide(
                                color: EstopaColors.accent,
                                width: 1.1,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () =>
                                  _showBookingHoldDetailDialog(context, h),
                              child: Padding(
                                padding: const EdgeInsets.all(13),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: EstopaColors.warningBg,
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        roomTag,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: EstopaColors.accent,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            h.fullName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                              color: EstopaColors.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${h.phone} • ${h.months} bln • ${hasKtpImg ? "Foto KTP ada" : "KTP terlampir"}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: EstopaColors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    EstopaStatusBadge.warning('Menunggu'),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                        const SizedBox(height: 10),
                      ],
                      if (filteredTenants.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            tenantSectionTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: EstopaColors.textPrimary,
                            ),
                          ),
                        ),
                        ...filteredTenants.map((t) {
                          final roomTag =
                              t.roomNumberSnapshot.split(' ').first;
                          final hasKtpImg =
                              _decodeKtpBytes(t.ktpImageBase64) != null;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            color: t.isActive
                                ? EstopaColors.card
                                : EstopaColors.surface.withValues(alpha: 0.65),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () =>
                                  _showTenantDetailAndActions(context, t),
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
                                        roomTag,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                          color: t.isActive
                                              ? EstopaColors.accent
                                              : EstopaColors.muted,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            t.fullName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                              color: t.isActive
                                                  ? EstopaColors.textPrimary
                                                  : EstopaColors.muted,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            t.isActive
                                                ? '${t.phone} • ${hasKtpImg ? "Foto KTP tersimpan" : "NIK ${t.ktpNumber}"}'
                                                : 'Data pribadi & KTP dihapus (Privasi)',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: EstopaColors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        t.isActive
                                            ? EstopaStatusBadge.success('Aktif')
                                            : EstopaStatusBadge.neutral(
                                                'Nonaktif',
                                              ),
                                        const SizedBox(height: 4),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          onTap: () =>
                                              _showTenantDetailAndActions(
                                                context,
                                                t,
                                              ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 2,
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  t.isActive
                                                      ? Icons.edit_outlined
                                                      : Icons.info_outline_rounded,
                                                  size: 13,
                                                  color: EstopaColors.accent,
                                                ),
                                                const SizedBox(width: 3),
                                                Text(
                                                  t.isActive ? 'Edit' : 'Detail',
                                                  style: const TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: EstopaColors.accent,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
          ),
        ] else
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
              itemCount: filteredRooms.length,
              itemBuilder: (context, idx) {
                final r = filteredRooms[idx];
                final badge = r.status == RoomStatus.available
                    ? EstopaStatusBadge.success('Kosong')
                    : (r.status == RoomStatus.held
                        ? EstopaStatusBadge.warning('Ditahan')
                        : EstopaStatusBadge.neutral('Terisi'));
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => _showEditRoomDialog(context, r),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.asset(
                              r.effectivePhotoAsset,
                              width: 58,
                              height: 58,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                width: 58,
                                height: 58,
                                color: EstopaColors.surface,
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.apartment_rounded,
                                  color: EstopaColors.accent,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Kamar ${r.number} • Lt. ${r.floor} (${r.genderLabel})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: EstopaColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${AppFormatters.currency(r.pricePerMonth)}/bln • ${r.isLargeRoom ? "Besar" : "Kecil"}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: EstopaColors.accent,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          badge,
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

// ==================== TAB 3: KELOLA KELUHAN ====================
class _AdminComplaintsTab extends StatelessWidget {
  final EstopaStore store;

  const _AdminComplaintsTab({required this.store});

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

  void _showFullScreenComplaintPhoto(
    BuildContext context,
    Uint8List bytes,
    String title,
  ) {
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

  void _showUpdateStatusDialog(BuildContext context, Complaint cmp) {
    ComplaintStatus selected = cmp.status;
    final noteCtrl = TextEditingController(text: cmp.adminNote ?? '');
    final photoBytes = _decodePhotoBytes(cmp.attachmentImageBase64);
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Tindak Lanjut Kamar ${cmp.roomNumber}'),
          content: SizedBox(
            width: 320,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (photoBytes != null) ...[
                    GestureDetector(
                      onTap: () => _showFullScreenComplaintPhoto(
                        context,
                        photoBytes,
                        'Bukti Keluhan Kamar ${cmp.roomNumber}',
                      ),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: SizedBox(
                              height: 170,
                              width: 280,
                              child: Image.memory(
                                photoBytes,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.zoom_in,
                                    color: Colors.white,
                                    size: 13,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    'Perbesar Foto',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10.5,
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
                    const SizedBox(height: 12),
                  ],
                  DropdownButtonFormField<ComplaintStatus>(
                    initialValue: selected,
                    decoration: const InputDecoration(
                      labelText: 'Status Keluhan',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: ComplaintStatus.submitted,
                        child: Text('Masuk'),
                      ),
                      DropdownMenuItem(
                        value: ComplaintStatus.inProgress,
                        child: Text('Diproses'),
                      ),
                      DropdownMenuItem(
                        value: ComplaintStatus.resolved,
                        child: Text('Selesai'),
                      ),
                    ],
                    onChanged: isSaving
                        ? null
                        : (v) {
                            if (v != null) setDialogState(() => selected = v);
                          },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: noteCtrl,
                    enabled: !isSaving,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Admin / Progres Perbaikan',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      setDialogState(() => isSaving = true);
                      final ok = await store.updateComplaintStatus(
                        complaintId: cmp.id,
                        newStatus: selected,
                        adminNote: noteCtrl.text,
                      );
                      if (!ctx.mounted) return;
                      Navigator.pop(ctx);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                                ? 'Status & catatan keluhan berhasil disimpan dan dikirim ke penghuni!'
                                : 'Gagal menyinkronkan ke server (${store.lastSyncError ?? "cek koneksi"}).',
                          ),
                        ),
                      );
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Simpan & Kirim Notif'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = store.complaints;

    if (list.isEmpty) {
      return RefreshIndicator(
        color: EstopaColors.accent,
        onRefresh: () async {
          await store.syncFromBackend();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 120),
            Center(
              child: Text(
                'Belum ada keluhan masuk.',
                style: TextStyle(color: EstopaColors.muted),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: EstopaColors.accent,
      onRefresh: () async {
        await store.syncFromBackend();
      },
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      itemCount: list.length,
      itemBuilder: (context, idx) {
        final cmp = list[idx];
        final photoBytes = _decodePhotoBytes(cmp.attachmentImageBase64);
        final badge = cmp.status == ComplaintStatus.resolved
            ? EstopaStatusBadge.success(cmp.statusLabel)
            : (cmp.status == ComplaintStatus.inProgress
                ? EstopaStatusBadge.warning(cmp.statusLabel)
                : EstopaStatusBadge.danger(cmp.statusLabel));
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => _showUpdateStatusDialog(context, cmp),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: EstopaColors.surface,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      cmp.roomNumber.split(' ').first,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: EstopaColors.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                cmp.category,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: EstopaColors.textPrimary,
                                ),
                              ),
                            ),
                            badge,
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Pelapor: ${cmp.tenantName}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: EstopaColors.muted,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          cmp.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: EstopaColors.textPrimary,
                          ),
                        ),
                        if (photoBytes != null) ...[
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () => _showFullScreenComplaintPhoto(
                              context,
                              photoBytes,
                              'Bukti Keluhan Kamar ${cmp.roomNumber}',
                            ),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.memory(
                                    photoBytes,
                                    height: 150,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  right: 8,
                                  bottom: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.zoom_in,
                                          color: Colors.white,
                                          size: 13,
                                        ),
                                        SizedBox(width: 4),
                                        Text(
                                          'Lihat Foto',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 10.5,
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
                        ] else if (cmp.attachmentName != null &&
                            cmp.attachmentName!.trim().isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              const Icon(
                                Icons.attach_file_rounded,
                                size: 14,
                                color: EstopaColors.muted,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  'Lampiran: ${cmp.attachmentName}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: EstopaColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (cmp.adminNote != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Tindak lanjut: ${cmp.adminNote}',
                              style: const TextStyle(
                                color: EstopaColors.accent,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ),
    );
  }
}

// ==================== TAB 4: PENGUMUMAN & NOTIFIKASI ADMIN ====================
class _AdminAnnouncementsAndNotifTab extends StatefulWidget {
  final EstopaStore store;

  const _AdminAnnouncementsAndNotifTab({required this.store});

  @override
  State<_AdminAnnouncementsAndNotifTab> createState() =>
      _AdminAnnouncementsAndNotifTabState();
}

class _AdminAnnouncementsAndNotifTabState
    extends State<_AdminAnnouncementsAndNotifTab> {
  final _titleCtrl = TextEditingController();
  final _contentCtrl = TextEditingController();

  @override
  void dispose() {
    _titleCtrl.dispose();
    _contentCtrl.dispose();
    super.dispose();
  }

  void _publishAnnouncement() {
    if (_titleCtrl.text.trim().isEmpty || _contentCtrl.text.trim().isEmpty) {
      return;
    }
    widget.store.createAnnouncement(
      title: _titleCtrl.text,
      content: _contentCtrl.text,
    );
    _titleCtrl.clear();
    _contentCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pengumuman diterbitkan ke seluruh penghuni aktif.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeTenantsCount =
        widget.store.tenants.where((t) => t.isActive).length;
    final adminNotifs = widget.store.notifications
        .where((n) => n.targetAudience == 'ADMIN')
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Buat Pengumuman Baru',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: EstopaColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Judul Pengumuman',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _contentCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Isi Pengumuman',
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _publishAnnouncement,
                    icon: const Icon(Icons.send_rounded, size: 16),
                    label: const Text('Kirim ke Seluruh Penghuni'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Pengumuman Terkirim',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            color: EstopaColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        if (widget.store.announcements.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Text(
                'Belum ada pengumuman terkirim.',
                style: TextStyle(color: EstopaColors.muted, fontSize: 13),
              ),
            ),
          ),
        for (final ann in widget.store.announcements)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ann.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: EstopaColors.textPrimary,
                          ),
                        ),
                      ),
                      EstopaStatusBadge.success(
                        '${ann.readByTenantIds.length}/$activeTenantsCount dibaca',
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ann.content,
                    style: const TextStyle(
                      fontSize: 13,
                      color: EstopaColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        AppFormatters.dateTime(ann.createdAt),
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
                              title: const Text('Hapus Pengumuman?'),
                              content: Text(
                                'Pengumuman "${ann.title}" akan dihapus permanen untuk Admin dan seluruh penghuni.',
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
                          final ok = await widget.store.deleteAnnouncement(
                            ann.id,
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: ok
                                  ? const Color(0xFF0F6B58)
                                  : Colors.red.shade700,
                              content: Text(
                                ok
                                    ? 'Pengumuman berhasil dihapus.'
                                    : 'Gagal menghapus pengumuman di server.',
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
          ),
        if (adminNotifs.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Notifikasi Sistem Masuk',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: EstopaColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          for (final n in adminNotifs)
            Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: EstopaColors.surface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.notifications_none_rounded,
                    size: 18,
                    color: EstopaColors.accent,
                  ),
                ),
                title: Text(
                  n.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: EstopaColors.textPrimary,
                  ),
                ),
                subtitle: Text(
                  '${n.message} (${AppFormatters.dateTime(n.createdAt)})',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: EstopaColors.muted,
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
