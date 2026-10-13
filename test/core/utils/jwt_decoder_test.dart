import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/core/utils/jwt_decoder.dart';

/// Fabrique un JWT dont seule la charge utile compte ici (signature factice).
String makeToken(Map<String, dynamic> payload) {
  String seg(Map<String, dynamic> m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  return '${seg({'alg': 'HS256', 'typ': 'JWT'})}.${seg(payload)}.signature';
}

void main() {
  group('JwtDecoder.decode', () {
    test('extrait la charge utile', () {
      final token = makeToken({
        'user_id': 42,
        'role': 'charge_cooperation_national',
        'cooperation_scope': 'national',
      });
      final payload = JwtDecoder.decode(token);

      expect(payload, isNotNull);
      expect(payload!['user_id'], 42);
      expect(payload['role'], 'charge_cooperation_national');
      expect(payload['cooperation_scope'], 'national');
    });

    test('gère les caractères accentués', () {
      final token = makeToken({'username': 'Chargé Coopération'});
      expect(JwtDecoder.decode(token)!['username'], 'Chargé Coopération');
    });

    test('gère une charge utile sans padding base64', () {
      // base64Url.normalize doit rétablir le padding retiré par le serveur.
      final token = makeToken({'a': 'b'});
      expect(JwtDecoder.decode(token), isNotNull);
    });

    group('entrées invalides -> null, jamais d\'exception', () {
      test('chaîne vide', () {
        expect(JwtDecoder.decode(''), isNull);
      });

      test('nombre de segments incorrect', () {
        expect(JwtDecoder.decode('a.b'), isNull);
        expect(JwtDecoder.decode('a.b.c.d'), isNull);
        expect(JwtDecoder.decode('sanspoint'), isNull);
      });

      test('charge utile non base64', () {
        expect(JwtDecoder.decode('header.<<<pas-du-base64>>>.sig'), isNull);
      });

      test('charge utile base64 mais pas du JSON', () {
        final notJson = base64Url.encode(utf8.encode('juste du texte'));
        expect(JwtDecoder.decode('header.$notJson.sig'), isNull);
      });

      test('charge utile JSON mais pas un objet', () {
        final jsonArray = base64Url.encode(utf8.encode('[1,2,3]'));
        expect(JwtDecoder.decode('header.$jsonArray.sig'), isNull);
      });
    });
  });
}
