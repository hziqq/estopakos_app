import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';

/// Client HTTP REST API untuk komunikasi aplikasi Flutter dengan Backend PostgreSQL Estopa Kos
/// (mendukung server Cloud HTTPS seperti Render/Railway maupun server lokal LAN/ADB).
class EstopaApiClient {
  /// Isi URL backend online Anda di sini setelah deploy ke Render (mis. 'https://estopa-kos-api.onrender.com/api'),
  /// atau jalankan flutter run --dart-define=API_BASE_URL=https://estopa-kos-api.onrender.com/api
  static const String defaultCloudBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  String baseUrl;

  final HttpClient _localHttpClient = HttpClient()
    ..connectionTimeout = const Duration(seconds: 2);

  final HttpClient _cloudHttpClient = HttpClient()
    ..connectionTimeout = const Duration(seconds: 25);

  EstopaApiClient({String? baseUrl})
      : baseUrl = _normalizeBaseUrl(baseUrl ?? _defaultBaseUrl());

  static String _defaultBaseUrl() {
    if (defaultCloudBaseUrl.trim().isNotEmpty) {
      return _normalizeBaseUrl(defaultCloudBaseUrl);
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://127.0.0.1:8080/api';
    }
    return 'http://localhost:8080/api';
  }

  static String _normalizeBaseUrl(String raw) {
    var trimmed = raw.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    if (trimmed.isNotEmpty && !trimmed.endsWith('/api')) {
      trimmed = '$trimmed/api';
    }
    return trimmed;
  }

  static const List<String> _localFallbackUrls = [
    'http://127.0.0.1:8080/api',
    'http://192.168.1.60:8080/api',
    'http://192.168.1.8:8080/api',
    'http://192.168.1.97:8080/api',
    'http://192.168.1.32:8080/api',
    'http://192.168.1.66:8080/api',
    'http://10.0.2.2:8080/api',
    'http://localhost:8080/api',
  ];

  void setBaseUrl(String url) {
    baseUrl = _normalizeBaseUrl(url);
  }

  Future<Map<String, dynamic>> getJson(String path) async {
    return _request('GET', path);
  }

  Future<Map<String, dynamic>> postJson(
    String path, [
    Map<String, dynamic>? payload,
  ]) async {
    return _request('POST', path, payload);
  }

  Future<Map<String, dynamic>> putJson(
    String path,
    Map<String, dynamic> payload,
  ) async {
    return _request('PUT', path, payload);
  }

  Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> payload,
  ) async {
    return _request('PATCH', path, payload);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, [
    Map<String, dynamic>? payload,
  ]) async {
    final cleanBase = _normalizeBaseUrl(baseUrl);
    final isCloudUrl = cleanBase.startsWith('https://');
    final candidates = isCloudUrl
        ? <String>[cleanBase]
        : <String>[
            cleanBase,
            ..._localFallbackUrls.where((u) => u != cleanBase),
          ];

    Object? lastError;
    for (final candidateBase in candidates) {
      try {
        final result = await _sendSingle(candidateBase, method, path, payload);
        baseUrl = candidateBase;
        return result;
      } on SocketException catch (e) {
        lastError = e;
      } on TimeoutException catch (e) {
        lastError = e;
      } on HandshakeException catch (e) {
        lastError = e;
      }
    }
    throw lastError ??
        const SocketException('Tidak dapat terhubung ke server backend.');
  }

  Future<Map<String, dynamic>> _sendSingle(
    String targetBaseUrl,
    String method,
    String path, [
    Map<String, dynamic>? payload,
  ]) async {
    final isCloud = targetBaseUrl.startsWith('https://');
    final client = isCloud ? _cloudHttpClient : _localHttpClient;
    final timeout =
        isCloud ? const Duration(seconds: 35) : const Duration(seconds: 3);

    final uri = Uri.parse('$targetBaseUrl$path');
    final request = await client.openUrl(method, uri);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    if (payload != null) {
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.add(utf8.encode(jsonEncode(payload)));
    }
    final response = await request.close().timeout(timeout);
    final body = await response.transform(utf8.decoder).join();
    final decoded =
        body.trim().isEmpty ? <String, dynamic>{} : jsonDecode(body);
    if (response.statusCode >= 400) {
      final msg = decoded is Map && decoded['error'] != null
          ? decoded['error'].toString()
          : 'HTTP ${response.statusCode}';
      throw HttpException(msg, uri: uri);
    }
    return decoded as Map<String, dynamic>;
  }
}
