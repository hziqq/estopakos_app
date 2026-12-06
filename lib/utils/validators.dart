import 'package:flutter/services.dart';

/// Validasi terpusat untuk input identitas penghuni Estopa Kos
/// (sinkron dengan validasi server di backend/server.dart).
class EstopaValidators {
  static final RegExp _digitsOnly = RegExp(r'^[0-9]+$');
  static final RegExp _allSameDigit = RegExp(r'^(\d)\1+$');
  static final RegExp _validEmail = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9-]+(?:\.[a-zA-Z0-9-]+)*\.(?:com|co\.id|ac\.id|id|net|org)$',
    caseSensitive: false,
  );

  static List<TextInputFormatter> phoneInputFormatters() => [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(13),
      ];

  static List<TextInputFormatter> nikInputFormatters() => [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(16),
      ];

  static String? validatePhone(
    String? raw, {
    String label = 'Nomor HP',
    bool required = true,
  }) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) {
      return required ? '$label wajib diisi' : null;
    }
    if (!_digitsOnly.hasMatch(value)) {
      return '$label hanya boleh berisi angka';
    }
    if (value.length < 11 || value.length > 13) {
      return '$label harus 11–13 digit angka';
    }
    if (_allSameDigit.hasMatch(value)) {
      return '$label tidak valid (tidak boleh angka sama semua)';
    }
    return null;
  }

  static String? validateEmail(String? raw, {bool required = true}) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) {
      return required ? 'Email wajib diisi' : null;
    }
    if (value.contains(' ') || !_validEmail.hasMatch(value)) {
      return 'Email wajib memuat @ dan domain valid (.com, .co.id, .ac.id, .id, .net, .org)';
    }
    return null;
  }

  static String? validateNik(String? raw, {bool required = true}) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) {
      return required ? 'NIK KTP wajib diisi' : null;
    }
    if (!_digitsOnly.hasMatch(value)) {
      return 'NIK KTP hanya boleh berisi angka';
    }
    if (value.length != 16) {
      return 'NIK KTP harus tepat 16 digit angka';
    }
    if (_allSameDigit.hasMatch(value)) {
      return 'NIK KTP tidak valid (tidak boleh angka sama semua)';
    }
    return null;
  }
}
