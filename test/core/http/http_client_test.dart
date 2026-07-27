import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/core/http/http_client.dart';

class _MockInner extends Mock implements http.Client {}

void main() {
  setUpAll(() => registerFallbackValue(Uri()));

  group('HttpClient', () {
    test('200 returns parsed body', () async {
      final inner = _MockInner();
      _stubGet(inner, 200, {'key': 'value'});

      final client = HttpClient(client: inner);
      final result = await client.get('test/', auth: false);

      expect((result as Map)['key'], equals('value'));
    });

    // auth: false so _handleResponse skips storage.delete on 401
    test('401 (auth:false) throws AuthException', () async {
      final inner = _MockInner();
      _stubGet(inner, 401, {'detail': 'Unauthorized'});

      final client = HttpClient(client: inner);

      expect(
        () => client.get('secure/', auth: false),
        throwsA(isA<AuthException>()),
      );
    });

    test('404 throws ServerException', () async {
      final inner = _MockInner();
      _stubGet(inner, 404, {'detail': 'Not found'});

      final client = HttpClient(client: inner);

      expect(
        () => client.get('missing/', auth: false),
        throwsA(isA<ServerException>()),
      );
    });

    test('422 with field errors throws ValidationException', () async {
      final inner = _MockInner();
      _stubPost(inner, 422, {
        'errors': {
          'email': ['This field is required.'],
        },
      });

      final client = HttpClient(client: inner);

      try {
        await client.post('auth/login/', body: {}, auth: false);
        fail('Expected ValidationException');
      } on ValidationException catch (e) {
        expect(e.fieldErrors.containsKey('email'), isTrue);
      }
    });

    test('network error throws NetworkException', () async {
      final inner = _MockInner();
      when(
        () => inner.get(any(), headers: any(named: 'headers')),
      ).thenThrow(http.ClientException('no network'));

      final client = HttpClient(client: inner);

      expect(
        () => client.get('test/', auth: false),
        throwsA(isA<NetworkException>()),
      );
    });
  });
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

void _stubGet(_MockInner inner, int status, Map<String, dynamic> body) {
  when(
    () => inner.get(any(), headers: any(named: 'headers')),
  ).thenAnswer((_) async => http.Response(jsonEncode(body), status));
}

void _stubPost(_MockInner inner, int status, Map<String, dynamic> body) {
  when(
    () => inner.post(
      any(),
      headers: any(named: 'headers'),
      body: any(named: 'body'),
      encoding: any(named: 'encoding'),
    ),
  ).thenAnswer((_) async => http.Response(jsonEncode(body), status));
}
