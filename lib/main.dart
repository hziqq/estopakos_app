import 'package:flutter/material.dart';
import 'screens/public_home_screen.dart';
import 'state/estopa_store.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const EstopaKosApp());
}

class EstopaKosApp extends StatefulWidget {
  const EstopaKosApp({super.key});

  @override
  State<EstopaKosApp> createState() => _EstopaKosAppState();
}

class _EstopaKosAppState extends State<EstopaKosApp> {
  final EstopaStore _store = EstopaStore();

  @override
  void initState() {
    super.initState();
    _store.syncFromBackend();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
