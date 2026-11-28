import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/estopa_store.dart';
import '../theme/app_theme.dart';
import 'admin_dashboard_screen.dart';
import 'tenant_dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  final EstopaStore store;

  const LoginScreen({super.key, required this.store});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _idCtrl = TextEditingController();
  final _pwdCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _showDemoAccounts = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _redirectIfAuthenticated();
    });
  }

  void _redirectIfAuthenticated() {
    if (widget.store.currentUserRole == UserRole.admin) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => AdminDashboardScreen(store: widget.store),
        ),
      );
    } else if (widget.store.currentUserRole == UserRole.tenant &&
        widget.store.currentTenant != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TenantDashboardScreen(store: widget.store),
        ),
      );
    }
  }

  @override
  void dispose() {
    _idCtrl.dispose();
    _pwdCtrl.dispose();
    super.dispose();
  }

  void _attemptLogin([String? quickId, String? quickPwd]) {
    if (quickId != null && quickPwd != null) {
      _idCtrl.text = quickId;
      _pwdCtrl.text = quickPwd;
    }

    setState(() => _errorMessage = null);
    final res = widget.store.login(_idCtrl.text, _pwdCtrl.text);
    if (!res.success) {
      setState(() => _errorMessage = res.message);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(res.message)),
    );
    _redirectIfAuthenticated();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: EstopaColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Tombol kembali bulat lembut
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  style: IconButton.styleFrom(
                    backgroundColor: EstopaColors.surface,
                    foregroundColor: EstopaColors.textPrimary,
                  ),
                  icon: const Icon(Icons.chevron_left_rounded, size: 24),
                ),
              ),
              const SizedBox(height: 18),

              // Ikon logo & judul terpusat sesuai Mockup 3 Cream Mocha
              Center(
                child: Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    color: EstopaColors.accent,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(
                    Icons.apartment_rounded,
                    color: Colors.white,
                    size: 38,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Estopa Kos',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: EstopaColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Masuk untuk mengelola kos dan tagihanmu',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: EstopaColors.muted,
                ),
              ),
              const SizedBox(height: 28),

              if (_errorMessage != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: EstopaColors.dangerBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: EstopaColors.dangerText,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: EstopaColors.dangerText,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              const Text(
                'Email atau Nomor HP',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: EstopaColors.muted,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _idCtrl,
                decoration: const InputDecoration(
                  hintText: 'nama@email.com',
                  prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 16),

              const Text(
                'Kata Sandi',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: EstopaColors.muted,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _pwdCtrl,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  hintText: '••••••••',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: IconButton(
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 20,
                      color: EstopaColors.muted,
                    ),
                  ),
                ),
                onSubmitted: (_) => _attemptLogin(),
              ),
              const SizedBox(height: 22),

              SizedBox(
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: EstopaColors.accent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => _attemptLogin(),
                  child: const Text(
                    'Masuk',
                    style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              const Text(
                'Belum punya akun? Pesan kamar dulu',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: EstopaColors.muted),
              ),
              const SizedBox(height: 12),

              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: EstopaColors.surface,
                    foregroundColor: EstopaColors.textPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.search_rounded, size: 18),
                  label: const Text(
                    'Lihat Kamar Kosong',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Pintasan cepat Admin & Akun Uji (dibuat rapi dan bisa dibuka/tutup)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => _attemptLogin(
                      EstopaStore.adminEmail,
                      EstopaStore.adminPassword,
                    ),
                    child: const Text(
                      'Masuk Admin',
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                  const Text('•', style: TextStyle(color: EstopaColors.muted)),
                  TextButton(
                    onPressed: () => setState(
                      () => _showDemoAccounts = !_showDemoAccounts,
                    ),
                    child: Text(
                      _showDemoAccounts
                          ? 'Sembunyikan Akun Demo'
                          : 'Pintasan Akun Demo',
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
              ),

              if (_showDemoAccounts) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: EstopaColors.card,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: EstopaColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Pintasan Akun Penghuni (Demo Uji)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: EstopaColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _QuickLoginTile(
                        roomNumber: '2',
                        title: 'Nadia Salsabila (Putri)',
                        subtitle: 'nadia@gmail.com • Belum Bayar',
                        badge: EstopaStatusBadge.warning('Belum Bayar'),
                        onTap: () => _attemptLogin(
                          'nadia@gmail.com',
                          'password123',
                        ),
                      ),
                      _QuickLoginTile(
                        roomNumber: '23',
                        title: 'Rizky Pratama (Putra)',
                        subtitle: 'rizky@gmail.com • Terlambat 3 Hari',
                        badge: EstopaStatusBadge.danger('Terlambat'),
                        onTap: () => _attemptLogin(
                          'rizky@gmail.com',
                          'password123',
                        ),
                      ),
                      _QuickLoginTile(
                        roomNumber: '24',
                        title: 'Kevin Immanuel (Putra)',
                        subtitle: 'kevin@gmail.com • Sudah Lunas',
                        badge: EstopaStatusBadge.success('Lunas'),
                        onTap: () => _attemptLogin(
                          'kevin@gmail.com',
                          'password123',
                        ),
                      ),
                      _QuickLoginTile(
                        roomNumber: '12',
                        title: 'Dinda Maharani (Keluar)',
                        subtitle: 'dinda@gmail.com • Nonaktif',
                        badge: EstopaStatusBadge.neutral('Nonaktif'),
                        onTap: () => _attemptLogin(
                          'dinda@gmail.com',
                          'password123',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickLoginTile extends StatelessWidget {
  final String roomNumber;
  final String title;
  final String subtitle;
  final Widget badge;
  final VoidCallback onTap;

  const _QuickLoginTile({
    required this.roomNumber,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: EstopaColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Text(
                roomNumber,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: EstopaColors.accent,
                  fontSize: 13.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: EstopaColors.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: EstopaColors.muted,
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
    );
  }
}
