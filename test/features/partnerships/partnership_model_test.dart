/// Désérialisation d'un partenariat.
///
/// L'API renvoie certains champs sous deux formes (id nu ou objet imbriqué) et
/// sous deux noms selon l'endpoint : le parsing doit absorber les deux sans
/// faire tomber la liste.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/features/partnerships/models/partnership.dart';

Map<String, dynamic> minimal({Map<String, dynamic> extra = const {}}) => {
      'id': 1,
      ...extra,
    };

void main() {
  group('Champs de base', () {
    test('lit un partenariat complet', () {
      final p = Partnership.fromJson(minimal(extra: {
        'name': 'Accord Lyon',
        'status': 'actif',
        'cooperation_type': 'international',
        'start_date': '2026-01-15',
        'end_date': '2028-01-15',
        'description': 'Coopération scientifique',
        'slug': 'accord-lyon',
      }));

      expect(p.id, 1);
      expect(p.title, 'Accord Lyon');
      expect(p.status, 'actif');
      expect(p.cooperationScope, 'international');
      expect(p.startDate, DateTime(2026, 1, 15));
      expect(p.endDate, DateTime(2028, 1, 15));
      expect(p.slug, 'accord-lyon');
    });

    test('accepte « name » ou « title » pour l\'intitulé', () {
      expect(Partnership.fromJson(minimal(extra: {'name': 'A'})).title, 'A');
      expect(Partnership.fromJson(minimal(extra: {'title': 'B'})).title, 'B');
    });

    test('« name » prime sur « title » quand les deux sont présents', () {
      final p = Partnership.fromJson(
        minimal(extra: {'name': 'Depuis name', 'title': 'Depuis title'}),
      );
      expect(p.title, 'Depuis name');
    });

    test('accepte « cooperation_type » ou « cooperation_scope »', () {
      expect(
        Partnership.fromJson(minimal(extra: {'cooperation_type': 'national'}))
            .cooperationScope,
        'national',
      );
      expect(
        Partnership.fromJson(minimal(extra: {'cooperation_scope': 'international'}))
            .cooperationScope,
        'international',
      );
    });

    test('périmètre par défaut : national', () {
      expect(Partnership.fromJson(minimal()).cooperationScope, 'national');
    });
  });

  group('Dates', () {
    test('une date de début absente retombe sur maintenant', () {
      final before = DateTime.now();
      final p = Partnership.fromJson(minimal());
      expect(p.startDate.isAfter(before.subtract(const Duration(seconds: 5))),
          isTrue);
    });

    test('une date de début illisible ne fait pas planter', () {
      final p = Partnership.fromJson(minimal(extra: {'start_date': 'pas-une-date'}));
      expect(p.startDate, isNotNull);
    });

    test('les dates de fin optionnelles restent nulles', () {
      final p = Partnership.fromJson(minimal());
      expect(p.endDate, isNull);
      expect(p.signatureDate, isNull);
    });
  });

  group('Identifiants sous deux formes', () {
    test('un pays peut être un entier ou un objet imbriqué', () {
      expect(Partnership.fromJson(minimal(extra: {'country': 5})).countryId, 5);
      expect(
        Partnership.fromJson(minimal(extra: {'country': {'id': 7, 'name': 'Bénin'}}))
            .countryId,
        7,
      );
    });

    test('un identifiant absent ou invalide donne null', () {
      expect(Partnership.fromJson(minimal()).countryId, isNull);
      expect(
        Partnership.fromJson(minimal(extra: {'country': 'texte'})).countryId,
        isNull,
      );
    });

    test('une liste accepte entiers et objets mélangés', () {
      final p = Partnership.fromJson(minimal(extra: {
        'domains': [1, {'id': 2}, 3],
      }));
      expect(p.domainIds, [1, 2, 3]);
    });

    test('les entrées invalides d\'une liste sont écartées', () {
      final p = Partnership.fromJson(minimal(extra: {
        'domains': [1, 'texte', {'pas_d_id': true}, 2],
      }));
      expect(p.domainIds, [1, 2]);
    });

    test('une liste absente donne une liste vide', () {
      expect(Partnership.fromJson(minimal()).domainIds, isEmpty);
    });

    test('accepte « partnership_objects » ou « objects »', () {
      expect(
        Partnership.fromJson(minimal(extra: {'partnership_objects': [4]})).objectIds,
        [4],
      );
      expect(
        Partnership.fromJson(minimal(extra: {'objects': [5]})).objectIds,
        [5],
      );
    });
  });

  group('Champs imbriqués', () {
    test('extrait les noms du type et du pays', () {
      final p = Partnership.fromJson(minimal(extra: {
        'type_detail': {'name': 'Accord-cadre'},
        'country_detail': {'name': 'France'},
      }));
      expect(p.typeName, 'Accord-cadre');
      expect(p.countryName, 'France');
    });

    test('des détails absents donnent null', () {
      final p = Partnership.fromJson(minimal());
      expect(p.typeName, isNull);
      expect(p.countryName, isNull);
    });

    test('collecte les noms des partenaires', () {
      final p = Partnership.fromJson(minimal(extra: {
        'partners_detail': [
          {'name': 'Université de Lyon'},
          {'name': 'CNRS'},
        ],
      }));
      expect(p.partnerNames, ['Université de Lyon', 'CNRS']);
    });

    test('écarte les partenaires sans nom', () {
      final p = Partnership.fromJson(minimal(extra: {
        'partners_detail': [
          {'name': 'Université de Lyon'},
          {'name': ''},
          {'autre': 'champ'},
        ],
      }));
      expect(p.partnerNames, ['Université de Lyon']);
    });

    test('écarte les documents sans URL', () {
      final p = Partnership.fromJson(minimal(extra: {
        'documents': [
          {'name': 'Accord.pdf', 'url': 'http://x.test/a.pdf'},
          {'name': 'Sans URL', 'url': ''},
        ],
      }));
      expect(p.documents.length, 1);
      expect(p.documents.first['name'], 'Accord.pdf');
    });
  });

  group('Réponse minimale', () {
    test('un JSON réduit à l\'identifiant ne lève pas', () {
      final p = Partnership.fromJson(minimal());
      expect(p.id, 1);
      expect(p.title, '');
      expect(p.status, '');
      expect(p.autoRenewal, isFalse);
      expect(p.partnerNames, isEmpty);
      expect(p.documents, isEmpty);
    });
  });
}
