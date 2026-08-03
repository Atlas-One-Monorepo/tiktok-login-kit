import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:tiktok_login/tiktok_login.dart';

abstract interface class TikTokLoginBackend {
  Future<String> createAttempt();

  Future<void> exchange({
    required String attemptId,
    required TikTokTokenExchangeData exchangeData,
  });
}

final class HttpTikTokLoginBackend implements TikTokLoginBackend {
  HttpTikTokLoginBackend({required Uri baseUri, http.Client? client})
    : _baseUri = _validateBase(baseUri),
      _client = client ?? http.Client();

  final Uri _baseUri;
  final http.Client _client;

  @override
  Future<String> createAttempt() async {
    final response = await _post(
      _sameOrigin('v1/tiktok/login-attempts'),
      const <String, Object?>{},
    );
    final body = _jsonObject(response.body);
    final attemptId = body['attemptId'];
    if (attemptId is! String ||
        !RegExp(r'^[A-Za-z0-9._~-]{16,256}$').hasMatch(attemptId)) {
      throw const FormatException('The backend returned an invalid attempt.');
    }
    return attemptId;
  }

  @override
  Future<void> exchange({
    required String attemptId,
    required TikTokTokenExchangeData exchangeData,
  }) async {
    final response = await _post(
      _sameOrigin('v1/tiktok/login-attempts/$attemptId/exchange'),
      <String, Object?>{
        'code': exchangeData.authorizationCode,
        'codeVerifier': exchangeData.codeVerifier,
      },
    );
    final lower = response.body.toLowerCase();
    if (lower.contains('access_token') || lower.contains('refresh_token')) {
      throw const FormatException('The backend returned forbidden token data.');
    }
  }

  Future<http.Response> _post(Uri uri, Map<String, Object?> body) async {
    final request = http.Request('POST', uri)
      ..followRedirects = false
      ..headers.addAll(const <String, String>{
        'Accept': 'application/json',
        'Cache-Control': 'no-store',
        'Content-Type': 'application/json',
      })
      ..body = jsonEncode(body);
    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 15));
    final response = await http.Response.fromStream(streamed);
    if (response.isRedirect ||
        response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw http.ClientException('The backend request failed.', uri);
    }
    return response;
  }

  Uri _sameOrigin(String path) {
    final resolved = _baseUri.resolve(path);
    if (resolved.scheme != _baseUri.scheme ||
        resolved.host != _baseUri.host ||
        resolved.port != _baseUri.port) {
      throw StateError('Backend path changed origin.');
    }
    return resolved;
  }

  static Uri _validateBase(Uri value) {
    if (!value.isAbsolute || value.scheme != 'https' || value.host.isEmpty) {
      throw ArgumentError.value(
        value,
        'baseUri',
        'Backend URL must use HTTPS.',
      );
    }
    return value.replace(
      path: value.path.endsWith('/') ? value.path : '${value.path}/',
    );
  }

  static Map<String, Object?> _jsonObject(String value) {
    final decoded = jsonDecode(value);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('The backend returned invalid JSON.');
    }
    return decoded;
  }
}
