/// Traduction des réponses HTTP en exceptions applicatives.
///
/// Chaque statut doit produire le bon type d'exception : c'est ce qui décide du
/// message affiché à l'écran (`AppError`) et du comportement de reconnexion.
library;

import 'dart:async' as dartasync;
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mocktail/mocktail.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/core/http/http_client.dart';

class _MockInner extends Mock implements http.Client {}

HttpClient _clientResponding(int status, Object? body) {
  final inner = _MockInner();
  when(() => inner.get(any(), headers: any(named: 'headers'))).thenAnswer(
    (_) async => http.Response(
      body == null ? '' : jsonEncode(body),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    ),
  );
  return HttpClient(client: inner);
}

/// Client renvoyant un corps brut (non JSON).
HttpClient _clientRespondingRaw(int status, String body) {
  final inner = _MockInner();
  when(() => inner.get(any(), headers: any(named: 'headers')))
      .thenAnswer((_) async => http.Response(body, status));
  return HttpClient(client: inner);
}

Future<T> _captureError<T extends Object>(HttpClient client) async {
  try {
    await client.get('test/', auth: false);
    fail('une exception était attendue');
  } on Object catch (e) {
    expect(e, isA<T>());
    return e as T;
  }
}

void main() {
  setUpAll(() => registerFallbackValue(Uri()));

  group('Succès', () {
    test('un corps vide renvoie null', () async {
      final inner = _MockInner();
      when(() => inner.get(any(), headers: any(named: 'headers')))
          .thenAnswer((_) async => http.Response('', 204));

      expect(await HttpClient(client: inner).get('test/', auth: false), isNull);
    });

    test('les accents sont décodés correctement', () async {
      final client = _clientResponding(200, {'nom': 'Coopération Université'});
      final result = await client.get('test/', auth: false) as Map;
      expect(result['nom'], 'Coopération Université');
    });

    test('201 est traité comme un succès', () async {
      final client = _clientResponding(201, {'id': 1});
      final result = await client.get('test/', auth: false) as Map;
      expect(result['id'], 1);
    });
  });

  group('Mapping des statuts', () {
    test('403 -> PermissionException', () async {
      await _captureError<PermissionException>(_clientResponding(403, {}));
    });

    test('404 -> ServerException avec le code', () async {
      final e = await _captureError<ServerException>(_clientResponding(404, {}));
      expect(e.statusCode, 404);
    });

    test('429 -> ServerException', () async {
      final e = await _captureError<ServerException>(_clientResponding(429, {}));
      expect(e.statusCode, 429);
    });

    test('500 -> ServerException', () async {
      final e = await _captureError<ServerException>(_clientResponding(500, {}));
      expect(e.statusCode, 500);
    });

    test('400 sans erreurs de champ -> ServerException', () async {
      final e = await _captureError<ServerException>(
        _clientResponding(400, {'message': 'Requête incorrecte'}),
      );
      expect(e.statusCode, 400);
    });

    test('400 avec erreurs de champ -> ValidationException', () async {
      final e = await _captureError<ValidationException>(
        _clientResponding(400, {
          'message': 'Données invalides',
          'errors': {'email': ['Adresse déjà utilisée']},
        }),
      );
      expect(e.fieldErrors['email'], ['Adresse déjà utilisée']);
    });

    test('422 avec validation_errors est aussi reconnu', () async {
      final e = await _captureError<ValidationException>(
        _clientResponding(422, {
          'validation_errors': {'name': ['Champ obligatoire']},
        }),
      );
      expect(e.fieldErrors['name'], ['Champ obligatoire']);
    });

    test('une erreur de champ scalaire est normalisée en liste', () async {
      final e = await _captureError<ValidationException>(
        _clientResponding(400, {
          'errors': {'role': 'Rôle invalide'},
        }),
      );
      expect(e.fieldErrors['role'], ['Rôle invalide']);
    });
  });

  group('Messages d\'erreur', () {
    test('utilise « message » quand il est présent', () async {
      final e = await _captureError<ServerException>(
        _clientResponding(500, {'message': 'Panne du service'}),
      );
      expect(e.message, 'Panne du service');
    });

    test('retombe sur « detail » (format DRF)', () async {
      final e = await _captureError<PermissionException>(
        _clientResponding(403, {'detail': 'Permission refusée.'}),
      );
      expect(e.message, 'Permission refusée.');
    });

    test('retombe sur « error »', () async {
      final e = await _captureError<ServerException>(
        _clientResponding(500, {'error': 'Boum'}),
      );
      expect(e.message, 'Boum');
    });

    test('message par défaut selon le statut', () async {
      expect(
        (await _captureError<PermissionException>(_clientResponding(403, {})))
            .message,
        'Accès refusé.',
      );
      expect(
        (await _captureError<ServerException>(_clientResponding(404, {}))).message,
        'Ressource introuvable.',
      );
      expect(
        (await _captureError<ServerException>(_clientResponding(429, {}))).message,
        'Trop de requêtes. Veuillez patienter.',
      );
    });

    test('expose le code applicatif renvoyé par le serveur', () async {
      final e = await _captureError<PermissionException>(
        _clientResponding(403, {'code': 'ACCESS_DENIED'}),
      );
      expect(e.code, 'ACCESS_DENIED');
    });
  });

  group('Réponses non JSON', () {
    test('une page HTML d\'erreur ne fait pas planter le parsing', () async {
      final e = await _captureError<ServerException>(
        _clientRespondingRaw(500, '<html><body>Erreur 500</body></html>'),
      );
      expect(e.statusCode, 500);
      expect(e.message, 'Erreur serveur (500).');
    });

    test('un corps vide sur une erreur garde le message par défaut', () async {
      final e = await _captureError<ServerException>(
        _clientRespondingRaw(502, ''),
      );
      expect(e.statusCode, 502);
    });
  });

  group('Erreurs de transport', () {
    test('un timeout réseau devient TimeoutException applicative', () async {
      // dartasync.TimeoutException, pas celle du domaine : on vérifie bien la
      // traduction, pas le simple rethrow des AppException.
      final inner = _MockInner();
      when(() => inner.get(any(), headers: any(named: 'headers')))
          .thenThrow(dartasync.TimeoutException('trop long'));

      expect(
        () => HttpClient(client: inner).get('test/', auth: false),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('une coupure réseau devient NetworkException', () async {
      final inner = _MockInner();
      when(() => inner.get(any(), headers: any(named: 'headers')))
          .thenThrow(http.ClientException('connexion perdue'));

      expect(
        () => HttpClient(client: inner).get('test/', auth: false),
        throwsA(isA<NetworkException>()),
      );
    });

    test('une erreur inattendue devient UnknownException', () async {
      final inner = _MockInner();
      when(() => inner.get(any(), headers: any(named: 'headers')))
          .thenThrow(StateError('inattendu'));

      expect(
        () => HttpClient(client: inner).get('test/', auth: false),
        throwsA(isA<UnknownException>()),
      );
    });
  });
}
