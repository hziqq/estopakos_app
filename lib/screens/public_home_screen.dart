import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/estopa_store.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'booking_flow_screen.dart';
import 'login_screen.dart';

class PublicHomeScreen extends StatefulWidget {
  final EstopaStore store;

  const PublicHomeScreen({super.key, required this.store});

  @override
  State<PublicHomeScreen> createState() => _PublicHomeScreenState();
}

class _PublicHomeScreenState extends State<PublicHomeScreen> {
  int? _selectedFloor; // null = Semua lantai (1-4)
  RoomGender? _selectedGender; // null = Semua (Putra & Putri)
  bool _onlyAvailable = true;
  bool _isFloorMapMode = false; // Toggle Daftar vs Denah Visual 4 Lantai
  String _searchQuery = '';
  bool _sortCheapestFirst = true;

  void _showDbConfigDialog() {
    final urlCtrl = TextEditingController(text: widget.store.backendUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Koneksi Backend PostgreSQL'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.store.isBackendConnected
                  ? 'Status: Terhubung ke Server PostgreSQL'
                  : 'Status: Mode Offline Lokal (Server belum aktif / tidak terjangkau)',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: widget.store.isBackendConnected
                    ? EstopaColors.successText
                    : EstopaColors.warningText,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(
                labelText: 'URL API Backend',
                hintText: 'https://estopakos-app.onrender.com/api',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Online (Render + Neon): https://estopakos-app.onrender.com/api\nLokal ADB: http://127.0.0.1:8080/api\nHP Fisik (Wi-Fi): http://192.168.1.60:8080/api',
              style: TextStyle(fontSize: 11, color: EstopaColors.muted),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
          FilledButton.icon(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final ok = await widget.store.syncFromBackend(urlCtrl.text);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Berhasil terhubung & sinkron dengan PostgreSQL!'
                        : 'Gagal terhubung ke server (${widget.store.lastSyncError ?? "cek backend/server.dart"}).',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.sync, size: 16),
            label: const Text('Hubungkan & Sinkron'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final allRooms = widget.store.rooms;
        final filteredRooms = allRooms.where((r) {
          if (_onlyAvailable && r.status != RoomStatus.available) return false;
          if (_selectedFloor != null && r.floor != _selectedFloor) return false;
          if (_selectedGender != null && r.gender != _selectedGender) {
            return false;
          }
          if (_searchQuery.trim().isNotEmpty) {
            final q = _searchQuery.trim().toLowerCase();
            final matchNumber = r.number.toLowerCase().contains(q);
            final matchFac =
                r.facilities.any((f) => f.toLowerCase().contains(q));
            if (!matchNumber && !matchFac) return false;
          }
          return true;
        }).toList()
          ..sort(
            (a, b) => _sortCheapestFirst
                ? a.pricePerMonth.compareTo(b.pricePerMonth)
                : b.pricePerMonth.compareTo(a.pricePerMonth),
          );

        final availableCount = widget.store.availableRooms.length;
        final activeHolds = widget.store.bookingHolds
            .where((h) => !h.isExpired && !h.isPaid)
            .toList();

        return Scaffold(
          backgroundColor: EstopaColors.background,
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header hangat ala mockup Cream Mocha
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Estopa Kos',
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w800,
                                      color: EstopaColors.textPrimary,
                                      letterSpacing: -0.4,
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'Sei Padang, Medan Baru',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: EstopaColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: widget.store.isBackendConnected
                                  ? 'PostgreSQL Terhubung'
                                  : 'Pengaturan Server PostgreSQL',
                              onPressed: _showDbConfigDialog,
                              style: IconButton.styleFrom(
                                backgroundColor: EstopaColors.surface,
                              ),
                              icon: Icon(
                                widget.store.isBackendConnected
                                    ? Icons.cloud_done_rounded
                                    : Icons.cloud_off_rounded,
                                size: 19,
                                color: widget.store.isBackendConnected
                                    ? EstopaColors.successText
                                    : EstopaColors.muted,
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: EstopaColors.accent,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        LoginScreen(store: widget.store),
                                  ),
                                );
                              },
                              child: const Text(
                                'Masuk',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Search Bar Pill (Surface #E9DCCB)
                        if (!_isFloorMapMode) ...[
                          TextField(
                            onChanged: (v) => setState(() => _searchQuery = v),
                            decoration: InputDecoration(
                              hintText: 'Cari nomor kamar atau fasilitas...',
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
                                vertical: 13,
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
                          const SizedBox(height: 12),
                        ],

                        // Filter Pill Bar (Kosong, Semua, Termurah, Denah, Putri/Putra, Lantai)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              EstopaFilterPill(
                                label: 'Kosong',
                                selected: !_isFloorMapMode && _onlyAvailable,
                                onTap: () => setState(() {
                                  _isFloorMapMode = false;
                                  _onlyAvailable = true;
                                }),
                              ),
                              const SizedBox(width: 8),
                              EstopaFilterPill(
                                label: 'Semua',
                                selected: !_isFloorMapMode && !_onlyAvailable,
                                onTap: () => setState(() {
                                  _isFloorMapMode = false;
                                  _onlyAvailable = false;
                                }),
                              ),
                              const SizedBox(width: 8),
                              EstopaFilterPill(
                                label: _sortCheapestFirst
                                    ? 'Termurah'
                                    : 'Tertinggi',
                                selected: false,
                                icon: Icons.swap_vert_rounded,
                                onTap: () => setState(
                                  () =>
                                      _sortCheapestFirst = !_sortCheapestFirst,
                                ),
                              ),
                              const SizedBox(width: 8),
                              EstopaFilterPill(
                                label: 'Denah',
                                selected: _isFloorMapMode,
                                icon: Icons.grid_view_rounded,
                                onTap: () => setState(
                                  () => _isFloorMapMode = !_isFloorMapMode,
                                ),
                              ),
                              if (!_isFloorMapMode) ...[
                                const SizedBox(width: 8),
                                EstopaFilterPill(
                                  label: 'Putri',
                                  selected: _selectedGender == RoomGender.putri,
                                  onTap: () => setState(
                                    () => _selectedGender =
                                        _selectedGender == RoomGender.putri
                                            ? null
                                            : RoomGender.putri,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                EstopaFilterPill(
                                  label: 'Putra',
                                  selected: _selectedGender == RoomGender.putra,
                                  onTap: () => setState(
                                    () => _selectedGender =
                                        _selectedGender == RoomGender.putra
                                            ? null
                                            : RoomGender.putra,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                for (int floor = 1; floor <= 4; floor++) ...[
                                  EstopaFilterPill(
                                    label: 'Lt. $floor',
                                    selected: _selectedFloor == floor,
                                    onTap: () => setState(
                                      () => _selectedFloor =
                                          _selectedFloor == floor
                                              ? null
                                              : floor,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Banner Ringkasan Kos hangat (Mocha #A8643A)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                EstopaColors.accent,
                                EstopaColors.accentDark,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withValues(
                                          alpha: 0.2,
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        '$availableCount dari ${allRooms.length} Kamar Kosong',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Text(
                                    'Pesan Tanpa Login',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'Cek Kamar Kosong & Pesan Langsung via QRIS',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Air Rp35.000/bln • Admin QRIS Rp4.000 • Akun aktif otomatis',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Pintasan pemesanan ditahan 20 menit
                        if (activeHolds.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Material(
                            color: EstopaColors.warningBg,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => BookingQrPaymentScreen(
                                      store: widget.store,
                                      hold: activeHolds.first,
                                    ),
                                  ),
                                );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.qr_code_scanner_rounded,
                                      color: EstopaColors.accent,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Pemesanan Kamar ${activeHolds.first.roomNumber} menunggu pembayaran (20m). Ketuk buka QR.',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: EstopaColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: EstopaColors.accent,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],

                        if (!_isFloorMapMode) ...[
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _onlyAvailable
                                      ? 'Kamar Tersedia (${filteredRooms.length})'
                                      : 'Semua Kamar (${filteredRooms.length})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: EstopaColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Urut: ${_sortCheapestFirst ? "Termurah" : "Tertinggi"}',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: EstopaColors.accent,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                ),

                // Daftar Kamar atau Denah Visual 4 Lantai
                if (_isFloorMapMode)
                  SliverToBoxAdapter(
                    child: _FloorMapVisualView(
                      rooms: allRooms,
                      onSelectRoom: (room) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RoomDetailAndBookingScreen(
                              store: widget.store,
                              room: room,
                            ),
                          ),
                        );
                      },
                    ),
                  )
                else if (filteredRooms.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Tidak ada kamar yang sesuai dengan filter.',
                          style: TextStyle(color: EstopaColors.muted),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                    sliver: SliverList.builder(
                      itemCount: filteredRooms.length,
                      itemBuilder: (context, index) {
                        final room = filteredRooms[index];
                        return _RoomCard(
                          room: room,
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => RoomDetailAndBookingScreen(
                                  store: widget.store,
                                  room: room,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _FloorMapVisualView extends StatelessWidget {
  final List<Room> rooms;
  final ValueChanged<Room> onSelectRoom;

  const _FloorMapVisualView({
    required this.rooms,
    required this.onSelectRoom,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              _LegendDot(color: EstopaColors.successText, label: 'Kosong'),
              SizedBox(width: 16),
              _LegendDot(color: EstopaColors.warningText, label: 'Ditahan'),
              SizedBox(width: 16),
              _LegendDot(color: EstopaColors.muted, label: 'Terisi'),
            ],
          ),
          const SizedBox(height: 14),
          for (int floor = 1; floor <= 4; floor++) ...[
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
                        Text(
                          'Lantai $floor (${floor <= 2 ? "Putri" : "Putra"})',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: EstopaColors.textPrimary,
                          ),
                        ),
                        EstopaStatusBadge.success(
                          '${rooms.where((r) => r.floor == floor && r.status == RoomStatus.available).length} Kosong',
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: rooms
                          .where((r) => r.floor == floor)
                          .map((room) {
                            final isAvail = room.status == RoomStatus.available;
                            final isHeld = room.status == RoomStatus.held;
                            final bgColor = isAvail
                                ? EstopaColors.successBg
                                : (isHeld
                                    ? EstopaColors.warningBg
                                    : EstopaColors.surface);
                            final textColor = isAvail
                                ? EstopaColors.successText
                                : (isHeld
                                    ? EstopaColors.warningText
                                    : EstopaColors.neutralText);

                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => onSelectRoom(room),
                              child: Container(
                                width: 64,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                  horizontal: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: bgColor,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      room.number,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                        color: textColor,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      room.isTestOneRupiahRoom
                                          ? 'Rp1'
                                          : '${(room.pricePerMonth / 1000).round()}rb',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        color: EstopaColors.muted,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          })
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: EstopaColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _RoomCard extends StatelessWidget {
  final Room room;
  final VoidCallback onTap;

  const _RoomCard({required this.room, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isAvailable = room.status == RoomStatus.available;
    final isHeld = room.status == RoomStatus.held;

    final badge = isAvailable
        ? EstopaStatusBadge.success('Kosong')
        : (isHeld
            ? EstopaStatusBadge.warning('Ditahan')
            : EstopaStatusBadge.neutral('Terisi'));

    final typeSubtitle = room.isTestOneRupiahRoom
        ? 'Uji QRIS Duitku • Total Murni Rp1'
        : '${room.isLargeRoom ? "Kamar Besar" : "Kamar Kecil"} • ${room.facilities.contains("AC") ? "AC" : "Kipas"} • Lt. ${room.floor} (${room.genderLabel})';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Thumbnail foto kamar asli bergaya rounded Cream Mocha
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      room.effectivePhotoAsset,
                      width: 84,
                      height: 84,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 84,
                        height: 84,
                        color: EstopaColors.surface,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.apartment_rounded,
                          color: EstopaColors.accent,
                          size: 32,
                        ),
                      ),
                    ),
                  ),
                  if (room.isTestOneRupiahRoom)
                    Positioned(
                      left: 5,
                      bottom: 5,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: EstopaColors.accent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'UJI Rp1',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Kamar ${room.number}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: EstopaColors.textPrimary,
                            ),
                          ),
                        ),
                        badge,
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      typeSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: EstopaColors.muted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          AppFormatters.currency(room.pricePerMonth),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: EstopaColors.accent,
                          ),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          room.isTestOneRupiahRoom ? 'murni' : '/bulan',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: EstopaColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
