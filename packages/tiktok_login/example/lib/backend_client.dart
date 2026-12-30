import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:tiktok_login/tiktok_login.dart';

typedef SessionHeadersProvider = Future<Map<String, String>> Function();

abstract interface class TikTokLoginBackend {
  Future<String> createAttempt();

  Future<void> exchange({
    required String attemptId,
    required TikTokTokenExchangeData exchangeData,
  });
}

final class HttpTikTokLoginBackend implements TikTokLoginBackend {
  HttpTikTokLoginBackend({
    required Uri baseUri,
    http.Client? client,
    required this.sessionHeadersProvider,
    this.requestTimeout = const Duration(seconds: 15),
  }) : _baseUri = _validateBase(baseUri),
       _client = client ?? http.Client();

  final Duration requestTimeout;
  final Uri _baseUri;
  final http.Client _client;
  final SessionHeadersProvider sessionHeadersProvider;

  @override
  Future<String> createAttempt() async {
    final response = await _post(
      _sameOrigin('v1/tiktok/login-attempts'),
      const <String, Object?>{},
    );
    final body = _jsonObject(response.body);
    final attemptId = body['attemptId'];
    if (attemptId is! String || !_attemptId.hasMatch(attemptId)) {
      throw const FormatException('The backend returned an invalid attempt.');
    }
    return attemptId;
  }

  @override
  Future<void> exchange({
    required String attemptId,
    required TikTokTokenExchangeData exchangeData,
  }) async {
    if (!_attemptId.hasMatch(attemptId)) {
      throw const FormatException('The backend attempt identifier is invalid.');
    }
    final response = await _post(
      _sameOrigin('v1/tiktok/login-attempts/$attemptId/exchange'),
      <String, Object?>{
        'code': exchangeData.authorizationCode,
        'codeVerifier': exchangeData.codeVerifier,
      },
    );
    final lower = response.body.toLowerCase();
    if (lower.contains('access_token') ||
        lower.contains('access-token') ||
        lower.contains('accesstoken') ||
        lower.contains('refresh_token') ||
        lower.contains('refresh-token') ||
        lower.contains('refreshtoken')) {
      throw const FormatException('The backend returned forbidden token data.');
    }
  }

  Future<http.Response> _post(Uri uri, Map<String, Object?> body) async {
    final sessionHeaders = await _loadSessionHeaders().timeout(requestTimeout);
    final abort = Completer<void>();
    final request =
        http.AbortableRequest('POST', uri, abortTrigger: abort.future)
          ..followRedirects = false
          ..headers.addAll(const <String, String>{
            'Accept': 'application/json',
            'Cache-Control': 'no-store',
            'Content-Type': 'application/json',
          })
          ..headers.addAll(sessionHeaders)
          ..body = jsonEncode(body);
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(
          requestTimeout,
          onTimeout: () {
            abort.complete();
            throw TimeoutException('Backend request timed out.');
          },
        );
    if (response.isRedirect ||
        response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw http.ClientException('The backend request failed.');
    }
    return response;
  }

  Future<Map<String, String>> _loadSessionHeaders() async {
    try {
      final headers = await sessionHeadersProvider();
      return _validateSessionHeaders(headers);
    } on Object {
      throw const FormatException(
        'The application session headers are invalid.',
      );
    }
  }

  static Map<String, String> _validateSessionHeaders(
    Map<String, String> headers,
  ) {
    final normalized = <String, String>{};
    for (final entry in headers.entries) {
      if (entry.key.length > 64 || _hasControl(entry.key)) {
        throw const FormatException('Invalid application session header.');
      }
      final canonical = switch (entry.key.toLowerCase()) {
        'authorization' => 'Authorization',
        'x-csrf-token' => 'X-CSRF-Token',
        _ => throw const FormatException('Invalid application session header.'),
      };
      if (normalized.containsKey(canonical) ||
          entry.value.length > 4096 ||
          _hasControl(entry.value)) {
        throw const FormatException('Invalid application session header.');
      }
      normalized[canonical] = entry.value;
    }
    return Map<String, String>.unmodifiable(normalized);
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
    if (!value.isAbsolute ||
        value.scheme != 'https' ||
        value.host.isEmpty ||
        value.userInfo.isNotEmpty ||
        value.hasQuery ||
        value.hasFragment) {
      throw ArgumentError(
        'Use an HTTPS backend without credentials, query or fragment.',
      );
    }
    return value.replace(
      path: value.path.endsWith('/') ? value.path : '${value.path}/',
    );
  }

  static Map<String, Object?> _jsonObject(String value) {
    late final Object? decoded;
    try {
      decoded = jsonDecode(value);
    } on Object {
      throw const FormatException('The backend returned invalid JSON.');
    }
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('The backend returned invalid JSON.');
    }
    return decoded;
  }
}

final _attemptId = RegExp(r'^[A-Za-z0-9._~-]{16,256}$');

/// An ephemeral binding for the demo's anonymous flow. It conveys no identity.
/// The server must associate it with the attempt and check it on exchange.
SessionHeadersProvider anonymousSessionHeaders() {
  final random = Random.secure();
  final bytes = List<int>.generate(32, (_) => random.nextInt(256));
  final proof = base64Url.encode(bytes).replaceAll('=', '');
  return () async => {'X-CSRF-Token': proof};
}

bool _hasControl(String value) => value.runes.any(
  (rune) =>
      rune < 0x20 ||
      (rune >= 0x7f && rune <= 0x9f) ||
      rune == 0x2028 ||
      rune == 0x2029,
);
