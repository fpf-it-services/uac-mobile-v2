/// Filtres de la liste des partenariats et application du périmètre.
///
/// Point sensible : le périmètre du rôle doit primer sur le filtre manuel —
/// sinon un chargé de coopération peut élargir sa vue depuis l'interface.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';
import 'package:uac_app/features/partnerships/data/partnership_service.dart';
import 'package:uac_app/features/partnerships/providers/partnership_provider.dart';
import 'package:uac_app/shared/models/pagination.dart';

import '../../helpers/auth.dart';

class _MockPartnershipService extends Mock implements PartnershipService {}

PaginatedResponse<T> _emptyPage<T>() =>
    PaginatedResponse<T>(count: 0, results: const []);

void main() {
  group('PartnershipFilter.copyWith', () {
    test('conserve les valeurs non fournies', () {
      const base = PartnershipFilter(
        status: 'actif', cooperationScope: 'national', search: 'Lyon', page: 2,
      );
      final next = base.copyWith(page: 3);

      expect(next.status, 'actif');
      expect(next.cooperationScope, 'national');
      expect(next.search, 'Lyon');
      expect(next.page, 3);
    });

    test('les indicateurs clear remettent un champ à null', () {
      const base = PartnershipFilter(
        status: 'actif', cooperationScope: 'national', search: 'Lyon',
      );

      expect(base.copyWith(clearStatus: true).status, isNull);
      expect(base.copyWith(clearScope: true).cooperationScope, isNull);
      expect(base.copyWith(clearSearch: true).search, isNull);
    });

    test('clear prime sur une valeur fournie simultanément', () {
      const base = PartnershipFilter(status: 'actif');
      expect(base.copyWith(status: 'inactif', clearStatus: true).status, isNull);
    });

    test('un filtre neuf est vide et sur la première page', () {
      const f = PartnershipFilter();
      expect(f.status, isNull);
      expect(f.cooperationScope, isNull);
      expect(f.search, isNull);
      expect(f.page, 1);
    });
  });

  group('PartnershipFilterNotifier', () {
    late ProviderContainer container;
    PartnershipFilterNotifier notifier() =>
        container.read(partnershipFilterProvider.notifier);
    PartnershipFilter state() => container.read(partnershipFilterProvider);

    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
    });

    test('setStatus applique le filtre', () {
      notifier().setStatus('actif');
      expect(state().status, 'actif');
    });

    test('setStatus(null) efface le filtre', () {
      notifier().setStatus('actif');
      notifier().setStatus(null);
      expect(state().status, isNull);
    });

    test('changer un filtre ramène à la première page', () {
      notifier().nextPage();
      notifier().nextPage();
      expect(state().page, 3);

      notifier().setStatus('actif');
      expect(state().page, 1,
          reason: 'rester en page 3 afficherait une page vide');
    });

    test('setSearch ramène aussi à la première page', () {
      notifier().nextPage();
      notifier().setSearch('Lyon');
      expect(state().page, 1);
    });

    test('nextPage incrémente', () {
      notifier().nextPage();
      expect(state().page, 2);
    });

    test('prevPage décrémente sans passer sous 1', () {
      notifier().nextPage();
      notifier().prevPage();
      expect(state().page, 1);

      notifier().prevPage();
      expect(state().page, 1, reason: 'la page 0 n\'existe pas');
    });

    test('reset remet tout à zéro', () {
      notifier().setStatus('actif');
      notifier().setSearch('Lyon');
      notifier().nextPage();

      notifier().reset();

      expect(state().status, isNull);
      expect(state().search, isNull);
      expect(state().page, 1);
    });
  });

  group('Application du périmètre à la requête', () {
    late _MockPartnershipService service;

    setUp(() {
      service = _MockPartnershipService();
      when(() => service.getPartnerships(
            page: any(named: 'page'),
            status: any(named: 'status'),
            cooperationScope: any(named: 'cooperationScope'),
            search: any(named: 'search'),
          )).thenAnswer((_) async => _emptyPage());
    });

    Future<String?> scopeSentFor(String role, {String? manualScope}) async {
      final container = ProviderContainer(overrides: [
        authenticatedAs(role),
        partnershipServiceProvider.overrideWithValue(service),
      ]);
      addTearDown(container.dispose);
      await container.read(authProvider.future);

      if (manualScope != null) {
        container.read(partnershipFilterProvider.notifier).setScope(manualScope);
      }
      await container.read(partnershipsProvider.future);

      return verify(() => service.getPartnerships(
            page: any(named: 'page'),
            status: any(named: 'status'),
            cooperationScope: captureAny(named: 'cooperationScope'),
            search: any(named: 'search'),
          )).captured.last as String?;
    }

    test('un rôle national force le périmètre national', () async {
      expect(await scopeSentFor('charge_cooperation_national'), 'national');
    });

    test('un rôle international force le périmètre international', () async {
      expect(
        await scopeSentFor('charge_cooperation_international'),
        'international',
      );
    });

    test('le périmètre du rôle écrase un filtre manuel contraire', () async {
      // Un chargé national ne doit pas pouvoir demander l'international.
      expect(
        await scopeSentFor('charge_cooperation_national',
            manualScope: 'international'),
        'national',
      );
    });

    test('un super_admin peut choisir son périmètre manuellement', () async {
      expect(
        await scopeSentFor('super_admin', manualScope: 'national'),
        'national',
      );
    });

    test('un super_admin sans filtre ne restreint rien', () async {
      expect(await scopeSentFor('super_admin'), isNull);
    });
  });
}
