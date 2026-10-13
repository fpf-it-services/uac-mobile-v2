import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/partnerships/data/partnership_service.dart';

class _MockHttpClient extends Mock implements HttpClient {}

Map<String, dynamic> _partnershipJson({int id = 1, String name = 'Accord Lyon'}) => {
      'id': id,
      'name': name,
      'status': 'actif',
      'cooperation_type': 'international',
      'start_date': '2026-01-01',
    };

void main() {
  late _MockHttpClient http;
  late PartnershipService service;

  setUp(() {
    http = _MockHttpClient();
    service = PartnershipService(http);
  });

  group('getPartnerships', () {
    test('désérialise une page de résultats', () async {
      when(() => http.get(any(), query: any(named: 'query')))
          .thenAnswer((_) async => {
                'count': 2,
                'results': [
                  _partnershipJson(id: 1, name: 'Accord Lyon'),
                  _partnershipJson(id: 2, name: 'Accord Dakar'),
                ],
              });

      final page = await service.getPartnerships();

      expect(page.count, 2);
      expect(page.results.map((p) => p.title), ['Accord Lyon', 'Accord Dakar']);
    });

    test('transmet le numéro de page', () async {
      when(() => http.get(any(), query: any(named: 'query')))
          .thenAnswer((_) async => {'count': 0, 'results': <dynamic>[]});

      await service.getPartnerships(page: 3);

      final query = verify(() => http.get(any(), query: captureAny(named: 'query')))
          .captured.single as Map<String, String>;
      expect(query['page'], '3');
    });

    test('transmet les filtres fournis', () async {
      when(() => http.get(any(), query: any(named: 'query')))
          .thenAnswer((_) async => {'count': 0, 'results': <dynamic>[]});

      await service.getPartnerships(
        status: 'actif',
        cooperationScope: 'national',
        search: 'Lyon',
      );

      final query = verify(() => http.get(any(), query: captureAny(named: 'query')))
          .captured.single as Map<String, String>;
      expect(query['status'], 'actif');
      expect(query['cooperation_type'], 'national');
      expect(query['search'], 'Lyon');
    });

    test('omet les filtres non renseignés', () async {
      when(() => http.get(any(), query: any(named: 'query')))
          .thenAnswer((_) async => {'count': 0, 'results': <dynamic>[]});

      await service.getPartnerships();

      final query = verify(() => http.get(any(), query: captureAny(named: 'query')))
          .captured.single as Map<String, String>;
      expect(query.containsKey('status'), isFalse);
      expect(query.containsKey('search'), isFalse);
    });

    test('une recherche vide n\'est pas envoyée', () async {
      when(() => http.get(any(), query: any(named: 'query')))
          .thenAnswer((_) async => {'count': 0, 'results': <dynamic>[]});

      await service.getPartnerships(search: '');

      final query = verify(() => http.get(any(), query: captureAny(named: 'query')))
          .captured.single as Map<String, String>;
      expect(query.containsKey('search'), isFalse);
    });

    test('propage une erreur de permission', () async {
      when(() => http.get(any(), query: any(named: 'query')))
          .thenThrow(const PermissionException());

      expect(service.getPartnerships(), throwsA(isA<PermissionException>()));
    });

    test('propage une erreur réseau', () async {
      when(() => http.get(any(), query: any(named: 'query')))
          .thenThrow(const NetworkException());

      expect(service.getPartnerships(), throwsA(isA<NetworkException>()));
    });
  });

  group('getPartnership', () {
    test('désérialise le détail', () async {
      when(() => http.get(any()))
          .thenAnswer((_) async => _partnershipJson(id: 9, name: 'Accord Tokyo'));

      final p = await service.getPartnership('accord-tokyo');

      expect(p.id, 9);
      expect(p.title, 'Accord Tokyo');
    });

    test('interroge l\'URL du slug demandé', () async {
      when(() => http.get(any())).thenAnswer((_) async => _partnershipJson());

      await service.getPartnership('mon-accord');

      final url = verify(() => http.get(captureAny())).captured.single as String;
      expect(url, endsWith('mon-accord/'));
    });

    test('propage un 404', () async {
      when(() => http.get(any())).thenThrow(
        const ServerException(message: 'introuvable', statusCode: 404),
      );

      expect(service.getPartnership('inconnu'), throwsA(isA<ServerException>()));
    });
  });

  group('createPartnership', () {
    test('poste le corps et désérialise la réponse', () async {
      when(() => http.post(any(), body: any(named: 'body')))
          .thenAnswer((_) async => _partnershipJson(id: 5, name: 'Nouveau'));

      final p = await service.createPartnership({'name': 'Nouveau'});

      expect(p.id, 5);
      expect(p.title, 'Nouveau');
    });

    test('propage les erreurs de validation', () async {
      when(() => http.post(any(), body: any(named: 'body'))).thenThrow(
        const ValidationException(
          message: 'Champs invalides',
          fieldErrors: {'name': ['Ce champ est obligatoire']},
        ),
      );

      expect(
        service.createPartnership({}),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('updatePartnership', () {
    test('utilise PATCH sur l\'URL du slug', () async {
      when(() => http.patch(any(), body: any(named: 'body')))
          .thenAnswer((_) async => _partnershipJson(name: 'Modifié'));

      final p = await service.updatePartnership('mon-accord', {'name': 'Modifié'});

      expect(p.title, 'Modifié');
      final url = verify(() => http.patch(captureAny(), body: any(named: 'body')))
          .captured.single as String;
      expect(url, endsWith('mon-accord/'));
    });
  });

  group('deletePartnership', () {
    test('appelle DELETE sur l\'URL du slug', () async {
      when(() => http.delete(any())).thenAnswer((_) async => null);

      await service.deletePartnership('mon-accord');

      final url = verify(() => http.delete(captureAny())).captured.single as String;
      expect(url, endsWith('mon-accord/'));
    });

    test('propage un refus de permission', () async {
      when(() => http.delete(any())).thenThrow(const PermissionException());

      expect(
        service.deletePartnership('mon-accord'),
        throwsA(isA<PermissionException>()),
      );
    });
  });
}
