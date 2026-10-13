import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/shared/models/pagination.dart';

/// Élément minimal pour exercer la désérialisation générique.
class _Item {
  const _Item(this.name);
  final String name;
  static _Item fromJson(Map<String, dynamic> j) => _Item(j['name'] as String);
}

void main() {
  group('PaginatedResponse.fromJson', () {
    test('lit le total et les éléments', () {
      final page = PaginatedResponse.fromJson({
        'count': 2,
        'results': [
          {'name': 'A'},
          {'name': 'B'},
        ],
      }, _Item.fromJson);

      expect(page.count, 2);
      expect(page.results.map((e) => e.name), ['A', 'B']);
    });

    test('expose les liens de pagination', () {
      final page = PaginatedResponse.fromJson({
        'count': 50,
        'results': <dynamic>[],
        'next': 'http://api.test/?page=2',
        'previous': 'http://api.test/?page=1',
      }, _Item.fromJson);

      expect(page.next, 'http://api.test/?page=2');
      expect(page.previous, 'http://api.test/?page=1');
    });

    group('hasMore', () {
      test('vrai quand une page suivante existe', () {
        final page = PaginatedResponse.fromJson({
          'count': 50,
          'results': <dynamic>[],
          'next': 'http://api.test/?page=2',
        }, _Item.fromJson);
        expect(page.hasMore, isTrue);
      });

      test('faux sur la dernière page', () {
        final page = PaginatedResponse.fromJson({
          'count': 2,
          'results': <dynamic>[],
          'next': null,
        }, _Item.fromJson);
        expect(page.hasMore, isFalse);
      });
    });

    group('réponses dégradées', () {
      test('results absent donne une liste vide', () {
        final page = PaginatedResponse.fromJson({'count': 0}, _Item.fromJson);
        expect(page.results, isEmpty);
      });

      test('results non-liste donne une liste vide sans lever', () {
        // Certains endpoints renvoient un objet au lieu d'une liste.
        final page = PaginatedResponse.fromJson(
          {'count': 0, 'results': {'erreur': 'x'}},
          _Item.fromJson,
        );
        expect(page.results, isEmpty);
      });

      test('count absent retombe sur 0', () {
        final page = PaginatedResponse.fromJson(
          {'results': <dynamic>[]},
          _Item.fromJson,
        );
        expect(page.count, 0);
      });

      test('JSON vide ne lève pas', () {
        final page = PaginatedResponse.fromJson({}, _Item.fromJson);
        expect(page.count, 0);
        expect(page.results, isEmpty);
        expect(page.hasMore, isFalse);
      });
    });
  });
}
