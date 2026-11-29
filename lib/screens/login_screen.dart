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
  bool _isSubmitting = false;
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

  Future<void> _attemptLogin() async {
    if (_isSubmitting) return;
    setState(() => _errorMessage = null);
    if (_idCtrl.text.trim().isEmpty || _pwdCtrl.text.isEmpty) {
      setState(
        () => _errorMessage =
            'Harap masukkan username/email/No. HP beserta kata sandi Anda.',
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final res = await widget.store.loginAsync(_idCtrl.text, _pwdCtrl.text);
    if (!mounted) return;
    setState(() => _isSubmitting = false);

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
              const SizedBox(height: 22),

              // Ikon logo & judul terpusat Cream Mocha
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
                'Masuk menggunakan akun Penghuni atau Admin',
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
                'Username, Email, atau Nomor HP',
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
                  hintText: 'admin atau nama@email.com',
                  prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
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
                  hintText: 'Masukkan kata sandi',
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
              const SizedBox(height: 24),

              SizedBox(
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: EstopaColors.accent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _isSubmitting ? null : _attemptLogin,
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Masuk',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 20),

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
            ],
          ),
        ),
      ),
    );
  }
}
