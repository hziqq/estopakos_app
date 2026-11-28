import 'package:flutter/material.dart';

/// Palet 02: Cream Mocha (Hangat) — sistem warna terpusat Estopa Kos.
class EstopaColors {
  static const Color background = Color(0xFFF6EFE6); // #F6EFE6 Latar
  static const Color surface = Color(0xFFE9DCCB); // #E9DCCB Permukaan
  static const Color card = Color(0xFFFCF9F4); // Kartu putih krem hangat
  static const Color border = Color(0xFFE5D7C6); // Garis tepi halus hangat
  static const Color textPrimary = Color(0xFF2B1D14); // #2B1D14 Teks
  static const Color accent = Color(0xFFA8643A); // #A8643A Aksen Mocha
  static const Color accentDark = Color(0xFF8B4F2B); // Aksen lebih gelap
  static const Color muted = Color(0xFF8C7B6B); // #8C7B6B Redup

  // Status pills hangat sesuai referensi mockup
  static const Color successBg = Color(0xFFDDE8D8);
  static const Color successText = Color(0xFF3C6E47);
  static const Color warningBg = Color(0xFFF6E4CE);
  static const Color warningText = Color(0xFFA8643A);
  static const Color dangerBg = Color(0xFFF6DADA);
  static const Color dangerText = Color(0xFFB23A3A);
  static const Color neutralBg = Color(0xFFE9DCCB);
  static const Color neutralText = Color(0xFF6E5E50);
}

class EstopaTheme {
  static ThemeData get light {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: EstopaColors.accent,
      onPrimary: Colors.white,
      primaryContainer: EstopaColors.surface,
      onPrimaryContainer: EstopaColors.textPrimary,
      secondary: EstopaColors.accentDark,
      onSecondary: Colors.white,
      secondaryContainer: EstopaColors.surface,
      onSecondaryContainer: EstopaColors.textPrimary,
      tertiary: EstopaColors.muted,
      onTertiary: Colors.white,
      error: EstopaColors.dangerText,
      onError: Colors.white,
      surface: EstopaColors.card,
      onSurface: EstopaColors.textPrimary,
      surfaceContainerHighest: EstopaColors.surface,
      onSurfaceVariant: EstopaColors.muted,
      outline: EstopaColors.border,
      outlineVariant: EstopaColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: EstopaColors.background,
      canvasColor: EstopaColors.background,
      dividerColor: EstopaColors.border,
      appBarTheme: const AppBarTheme(
        backgroundColor: EstopaColors.background,
        foregroundColor: EstopaColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: EstopaColors.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: EstopaColors.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: EstopaColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: EstopaColors.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: EstopaColors.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: EstopaColors.surface,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? EstopaColors.accent : EstopaColors.muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 22,
            color: selected ? EstopaColors.accent : EstopaColors.muted,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: EstopaColors.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: EstopaColors.accent,
          side: const BorderSide(color: EstopaColors.border, width: 1.2),
          backgroundColor: EstopaColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: EstopaColors.accent,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: EstopaColors.surface,
        selectedColor: EstopaColors.accent,
        disabledColor: EstopaColors.surface,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        labelStyle: const TextStyle(
          color: EstopaColors.textPrimary,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: const TextStyle(
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
        checkmarkColor: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: EstopaColors.card,
        hintStyle: const TextStyle(color: EstopaColors.muted, fontSize: 13.5),
        labelStyle: const TextStyle(color: EstopaColors.muted, fontSize: 13.5),
        prefixIconColor: EstopaColors.muted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EstopaColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EstopaColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: EstopaColors.accent, width: 1.5),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: EstopaColors.textPrimary,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: EstopaColors.surface,
          selectedBackgroundColor: EstopaColors.accent,
          selectedForegroundColor: Colors.white,
          foregroundColor: EstopaColors.textPrimary,
          side: BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textTheme: const TextTheme(
        bodyLarge: TextStyle(color: EstopaColors.textPrimary),
        bodyMedium: TextStyle(color: EstopaColors.textPrimary),
        bodySmall: TextStyle(color: EstopaColors.muted),
        titleLarge: TextStyle(
          color: EstopaColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        titleMedium: TextStyle(
          color: EstopaColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Pill badge status bergaya Cream Mocha yang konsisten di seluruh layar.
class EstopaStatusBadge extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const EstopaStatusBadge({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  factory EstopaStatusBadge.success(String label) => EstopaStatusBadge(
        label: label,
        backgroundColor: EstopaColors.successBg,
        textColor: EstopaColors.successText,
      );

  factory EstopaStatusBadge.warning(String label) => EstopaStatusBadge(
        label: label,
        backgroundColor: EstopaColors.warningBg,
        textColor: EstopaColors.warningText,
      );

  factory EstopaStatusBadge.danger(String label) => EstopaStatusBadge(
        label: label,
        backgroundColor: EstopaColors.dangerBg,
        textColor: EstopaColors.dangerText,
      );

  factory EstopaStatusBadge.neutral(String label) => EstopaStatusBadge(
        label: label,
        backgroundColor: EstopaColors.neutralBg,
        textColor: EstopaColors.neutralText,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Tombol pill filter hangat bergaya mockup Cream Mocha.
class EstopaFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  const EstopaFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? EstopaColors.accent : EstopaColors.surface,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 15,
                color: selected ? Colors.white : EstopaColors.textPrimary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : EstopaColors.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
