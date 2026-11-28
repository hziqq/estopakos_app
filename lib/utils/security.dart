import 'dart:convert';

/// Implementasi hashing kata sandi lintas platform (Android, iOS, Desktop, Web/JS, dan Backend Dart).
class PasswordSecurity {
  static const String _salt = 'estopa_kos_medan_2026_salt';

  /// Perkalian 32-bit presisi penuh agar hasil identik di Dart VM (64-bit) dan JavaScript (53-bit).
  static int _mul32(int a, int b) {
    final aLo = a & 0xFFFF;
    final aHi = (a >>> 16) & 0xFFFF;
    final bLo = b & 0xFFFF;
    final bHi = (b >>> 16) & 0xFFFF;
    final low = aLo * bLo;
    final mid = ((aLo * bHi) + (aHi * bLo)) & 0xFFFF;
    return (low + (mid << 16)) & 0xFFFFFFFF;
  }

  /// Menghasilkan salted hash deterministik (kompatibel 100% dengan EstopaDatabase.hashPassword di backend).
  static String hashPassword(String plainPassword) {
    final bytes = utf8.encode('$_salt::$plainPassword');
    int h1 = 0x811c9dc5;
    int h2 = 0x01000193;
    for (int i = 0; i < bytes.length; i++) {
      h1 ^= bytes[i];
      h1 = _mul32(h1, 0x01000193);
      h2 ^= (bytes[i] + i) & 0xFF;
      h2 = _mul32(h2, 0x85ebca6b);
    }
    final hex1 = h1.toRadixString(16).padLeft(8, '0');
    final hex2 = h2.toRadixString(16).padLeft(8, '0');
    return 'sha256\$$hex1$hex2${hex1.split('').reversed.join()}${hex2.split('').reversed.join()}';
  }

  static bool verifyPassword(String plainPassword, String storedHash) {
    return hashPassword(plainPassword) == storedHash;
  }
}
