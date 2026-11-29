import 'dart:async';
import 'package:flutter/material.dart';
import 'models/models.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/public_home_screen.dart';
import 'screens/tenant_dashboard_screen.dart';
import 'state/estopa_store.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const EstopaKosApp());
}

class EstopaKosApp extends StatefulWidget {
  const EstopaKosApp({super.key});

  @override
  State<EstopaKosApp> createState() => _EstopaKosAppState();
}

class _EstopaKosAppState extends State<EstopaKosApp> {
  final EstopaStore _store = EstopaStore();
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    _initAppSession();
  }

  Future<void> _initAppSession() async {
    final restored = await _store.restoreSession();
    if (restored && mounted) {
      final nav = _navigatorKey.currentState;
      if (nav != null) {
        if (_store.currentUserRole == UserRole.admin) {
          nav.pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => AdminDashboardScreen(store: _store),
            ),
            (_) => false,
          );
        } else if (_store.currentUserRole == UserRole.tenant &&
            _store.currentTenant != null) {
          nav.pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => TenantDashboardScreen(store: _store),
            ),
            (_) => false,
          );
        }
      }
    }
    unawaited(_store.syncFromBackend());
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Estopa Kos — Sistem Informasi & Pemesanan Kos Medan',
      debugShowCheckedModeBanner: false,
      theme: EstopaTheme.light,
      builder: (context, child) {
        if (child == null) return const SizedBox.shrink();
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth <= 560) return child;
            return ColoredBox(
              color: EstopaColors.surface,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: EstopaColors.background,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 28,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRect(child: child),
                  ),
                ),
              ),
            );
          },
        );
      },
      home: PublicHomeScreen(store: _store),
    );
  }
}
