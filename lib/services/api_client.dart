import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class EstopaApiException implements Exception {
  final String message;
  final int? statusCode;

  const EstopaApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Client HTTP REST API lintas platform (Android, iOS, Desktop, dan Web)
/// untuk komunikasi aplikasi Flutter dengan Backend PostgreSQL Estopa Kos.
class EstopaApiClient {
  /// URL backend online default di Render.com (terhubung ke Neon Cloud PostgreSQL).
  /// Bisa di-override saat build/run via: --dart-define=API_BASE_URL=https://...
  static const String defaultCloudBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://estopakos-app.onrender.com/api',
  );

  String baseUrl;
  String? authToken;

  final http.Client _client = http.Client();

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
    final candidates = (isCloudUrl || kIsWeb)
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
      } on http.ClientException catch (e) {
        lastError = e;
      } on TimeoutException catch (e) {
        lastError = e;
      } catch (e) {
        if (e is EstopaApiException) rethrow;
        lastError = e;
      }
    }
    throw EstopaApiException(
      lastError?.toString() ?? 'Tidak dapat terhubung ke server backend.',
    );
  }

  Future<Map<String, dynamic>> _sendSingle(
    String targetBaseUrl,
    String method,
    String path, [
    Map<String, dynamic>? payload,
  ]) async {
    final isCloud = targetBaseUrl.startsWith('https://');
    final timeout =
        isCloud ? const Duration(seconds: 65) : const Duration(seconds: 3);

    final uri = Uri.parse('$targetBaseUrl$path');
    final token = authToken?.trim();
    final headers = <String, String>{
      'Accept': 'application/json',
      if (payload != null) 'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    final encodedBody = payload != null ? jsonEncode(payload) : null;

    final http.Response response;
    switch (method) {
      case 'GET':
        response = await _client.get(uri, headers: headers).timeout(timeout);
        break;
      case 'POST':
        response = await _client
            .post(uri, headers: headers, body: encodedBody)
            .timeout(timeout);
        break;
      case 'PUT':
        response = await _client
            .put(uri, headers: headers, body: encodedBody)
            .timeout(timeout);
        break;
      case 'PATCH':
        response = await _client
            .patch(uri, headers: headers, body: encodedBody)
            .timeout(timeout);
        break;
      default:
        throw EstopaApiException('Metode HTTP tidak didukung: $method');
    }

    final body = utf8.decode(response.bodyBytes);
    final decoded =
        body.trim().isEmpty ? <String, dynamic>{} : jsonDecode(body);
    if (response.statusCode >= 400) {
      final msg = decoded is Map && decoded['error'] != null
          ? decoded['error'].toString()
          : 'HTTP ${response.statusCode}';
      throw EstopaApiException(msg, statusCode: response.statusCode);
    }
    return decoded as Map<String, dynamic>;
  }
}
