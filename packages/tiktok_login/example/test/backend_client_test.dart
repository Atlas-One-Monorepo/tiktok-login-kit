import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tiktok_login/tiktok_login.dart';
import 'package:tiktok_login_example/backend_client.dart';

void main() {
  const code = 'sentinel-authorization-code';
  const verifier = 'sentinel-pkce-verifier';
  const sessionHeader = 'Bearer sentinel-application-session';

  test('anonymous proof stays local to one example session', () async {
    final first = anonymousSessionHeaders();
    final second = anonymousSessionHeaders();
    final headers = await first();
    expect(headers.keys, ['X-CSRF-Token']);
    expect(headers['X-CSRF-Token'], hasLength(43));
    expect(await first(), headers);
    expect(await second(), isNot(equals(headers)));
  });

  test('a stalled response body aborts within the request deadline', () async {
    final client = _StalledClient();
    final backend = HttpTikTokLoginBackend(
      baseUri: Uri.parse('https://api.example.test/'),
      client: client,
      sessionHeadersProvider: anonymousSessionHeaders(),
      requestTimeout: const Duration(milliseconds: 30),
    );
    await expectLater(
      backend.createAttempt(),
      throwsA(isA<TimeoutException>()),
    );
    await client.aborted.future.timeout(const Duration(seconds: 1));
  });

  test('binds both requests to fresh application-session headers', () async {
    final client = _RecordingClient()
      ..enqueue(statusCode: 200, body: '{"attemptId":"attempt-1234567890"}')
      ..enqueue(statusCode: 200, body: '{}');
    var providerCalls = 0;
    final backend = HttpTikTokLoginBackend(
      baseUri: Uri.parse('https://api.example.test/'),
      client: client,
      sessionHeadersProvider: () async {
        providerCalls += 1;
        return <String, String>{
          'Authorization': '$sessionHeader-$providerCalls',
          'X-CSRF-Token': 'csrf-token-$providerCalls',
        };
      },
    );

    final attemptId = await backend.createAttempt();
    await backend.exchange(
      attemptId: attemptId,
      exchangeData: const TikTokTokenExchangeData(
        authorizationCode: code,
        codeVerifier: verifier,
      ),
    );

    expect(providerCalls, 2);
    expect(client.requests, hasLength(2));
    final create = client.requests[0] as http.Request;
    final exchange = client.requests[1] as http.Request;
    for (final request in <http.Request>[create, exchange]) {
      expect(request.headers['accept'], 'application/json');
      expect(request.headers['cache-control'], 'no-store');
      expect(request.headers['content-type'], 'application/json');
      expect(request.followRedirects, isFalse);
    }
    expect(create.headers['authorization'], '$sessionHeader-1');
    expect(exchange.headers['authorization'], '$sessionHeader-2');
    expect(create.headers['x-csrf-token'], 'csrf-token-1');
    expect(exchange.headers['x-csrf-token'], 'csrf-token-2');
    expect(jsonDecode(create.body), isEmpty);
    expect(jsonDecode(exchange.body), <String, String>{
      'code': code,
      'codeVerifier': verifier,
    });
  });

  test(
    'rejects unsupported, reserved, oversized, and control headers',
    () async {
      final invalidHeaders = <Map<String, String>>[
        <String, String>{'X-Other': 'value'},
        <String, String>{'Accept': 'text/plain'},
        <String, String>{'Cache-Control': 'public'},
        <String, String>{'Content-Type': 'text/plain'},
        <String, String>{'Host': 'evil.example.test'},
        <String, String>{'Content-Length': '1'},
        <String, String>{'Authorization': 'line\r\nInjected: yes'},
        <String, String>{'Authorization': 'line\u0085break'},
        <String, String>{'X' * 65: 'value'},
        <String, String>{'Authorization': 'x' * 4097},
      ];

      for (final headers in invalidHeaders) {
        final client = _RecordingClient()
          ..enqueue(
            statusCode: 200,
            body: '{"attemptId":"attempt-1234567890"}',
          );
        final backend = HttpTikTokLoginBackend(
          baseUri: Uri.parse('https://api.example.test/'),
          client: client,
          sessionHeadersProvider: () async => headers,
        );

        final error = await _captureError(backend.createAttempt);

        expect(error, isA<FormatException>(), reason: headers.keys.single);
        expect(error.toString(), isNot(contains('Injected')));
        expect(client.requests, isEmpty);
      }
    },
  );

  test(
    'does not put OAuth material or session headers in HTTP errors',
    () async {
      final client = _RecordingClient()
        ..enqueue(
          statusCode: 500,
          body: jsonEncode(<String, String>{
            'code': code,
            'codeVerifier': verifier,
            'authorization': sessionHeader,
          }),
        );
      final backend = HttpTikTokLoginBackend(
        baseUri: Uri.parse('https://api.example.test/'),
        client: client,
        sessionHeadersProvider: () async => const <String, String>{
          'Authorization': sessionHeader,
        },
      );

      final error = await _captureError(backend.createAttempt);

      expect(error, isA<http.ClientException>());
      expect(error.toString(), isNot(contains(code)));
      expect(error.toString(), isNot(contains(verifier)));
      expect(error.toString(), isNot(contains(sessionHeader)));
    },
  );

  test('does not follow a cross-origin redirect', () async {
    final client = _RecordingClient()
      ..enqueue(
        statusCode: 302,
        body: jsonEncode(<String, String>{
          'code': code,
          'codeVerifier': verifier,
        }),
        headers: const <String, String>{
          'location': 'https://evil.example.test/collect',
        },
      );
    final backend = HttpTikTokLoginBackend(
      baseUri: Uri.parse('https://api.example.test/'),
      client: client,
      sessionHeadersProvider: () async => const <String, String>{
        'Authorization': sessionHeader,
      },
    );

    final error = await _captureError(backend.createAttempt);

    expect(error, isA<http.ClientException>());
    expect(client.requests, hasLength(1));
    expect((client.requests.single as http.Request).followRedirects, isFalse);
    expect(error.toString(), isNot(contains(code)));
    expect(error.toString(), isNot(contains(verifier)));
  });
}

Future<Object> _captureError(Future<Object> Function() action) async {
  try {
    await action();
    return StateError('Expected the action to fail.');
  } on Object catch (error) {
    return error;
  }
}

final class _RecordingClient extends http.BaseClient {
  final List<http.BaseRequest> requests = <http.BaseRequest>[];
  final List<_QueuedResponse> _responses = <_QueuedResponse>[];

  void enqueue({
    required int statusCode,
    required String body,
    Map<String, String> headers = const <String, String>{},
  }) {
    _responses.add(
      _QueuedResponse(statusCode: statusCode, body: body, headers: headers),
    );
  }

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final response = _responses.removeAt(0);
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(response.body)),
      response.statusCode,
      headers: response.headers,
      request: request,
    );
  }
}

final class _QueuedResponse {
  const _QueuedResponse({
    required this.statusCode,
    required this.body,
    required this.headers,
  });

  final int statusCode;
  final String body;
  final Map<String, String> headers;
}

final class _StalledClient extends http.BaseClient {
  final aborted = Completer<void>();

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final body = StreamController<List<int>>();
    unawaited(
      (request as http.AbortableRequest).abortTrigger!.then((_) {
        aborted.complete();
        return body.close();
      }),
    );
    return http.StreamedResponse(body.stream, 200);
  }
}
