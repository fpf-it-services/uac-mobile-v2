import 'package:flutter_test/flutter_test.dart';
import 'package:uac_app/core/utils/validators.dart';

void main() {
  group('Validators.email', () {
    test('accepte une adresse UAC', () {
      expect(Validators.email('prenom.nom@uac.bj'), isNull);
    });

    test('accepte une adresse externe (partenaires et porteurs)', () {
      expect(Validators.email('contact@partenaire.com'), isNull);
    });

    test('ignore les espaces autour', () {
      expect(Validators.email('  jean@uac.bj  '), isNull);
    });

    test('refuse une valeur vide', () {
      expect(Validators.email(''), 'L\'email est requis.');
      expect(Validators.email('   '), 'L\'email est requis.');
      expect(Validators.email(null), 'L\'email est requis.');
    });

    test('refuse une adresse malformée', () {
      for (final bad in [
        'pasdarobase.bj',
        '@uac.bj',
        'jean@',
        'jean@uac',
        'jean @uac.bj',
      ]) {
        expect(Validators.email(bad), 'Email invalide.', reason: bad);
      }
    });
  });

  group('Validators.password', () {
    test('accepte un mot de passe conforme', () {
      expect(Validators.password('MotDePasse1'), isNull);
    });

    test('refuse une valeur vide', () {
      expect(Validators.password(''), 'Le mot de passe est requis.');
      expect(Validators.password(null), 'Le mot de passe est requis.');
    });

    test('exige au moins 6 caractères', () {
      expect(Validators.password('Ab1'), 'Au moins 6 caractères.');
    });

    test('exige une majuscule', () {
      expect(Validators.password('motdepasse1'), 'Au moins une majuscule.');
    });

    test('exige une minuscule', () {
      expect(Validators.password('MOTDEPASSE1'), 'Au moins une minuscule.');
    });

    test('exige un chiffre', () {
      expect(Validators.password('MotDePasse'), 'Au moins un chiffre.');
    });
  });

  group('Validators.loginPassword', () {
    test('n\'exige que la présence du champ', () {
      expect(Validators.loginPassword('x'), isNull);
      expect(Validators.loginPassword('motdepasse-ancien-non-conforme'), isNull);
    });

    test('refuse une valeur vide', () {
      expect(Validators.loginPassword(''), 'Le mot de passe est requis.');
      expect(Validators.loginPassword(null), 'Le mot de passe est requis.');
    });
  });

  group('Validators.confirmPassword', () {
    test('accepte deux saisies identiques', () {
      expect(Validators.confirmPassword('MotDePasse1', 'MotDePasse1'), isNull);
    });

    test('refuse deux saisies différentes', () {
      expect(
        Validators.confirmPassword('MotDePasse1', 'MotDePasse2'),
        'Les mots de passe ne correspondent pas.',
      );
    });

    test('refuse une confirmation vide', () {
      expect(Validators.confirmPassword('', 'MotDePasse1'),
          'Confirmez le mot de passe.');
      expect(Validators.confirmPassword(null, 'MotDePasse1'),
          'Confirmez le mot de passe.');
    });

    test('est sensible à la casse', () {
      expect(
        Validators.confirmPassword('motdepasse1', 'MotDePasse1'),
        'Les mots de passe ne correspondent pas.',
      );
    });
  });

  group('Validators.otp', () {
    test('accepte 6 chiffres', () {
      expect(Validators.otp('123456'), isNull);
    });

    test('ignore les espaces autour', () {
      expect(Validators.otp(' 123456 '), isNull);
    });

    test('refuse une valeur vide', () {
      expect(Validators.otp(''), 'Le code OTP est requis.');
      expect(Validators.otp(null), 'Le code OTP est requis.');
    });

    test('refuse une longueur incorrecte', () {
      expect(Validators.otp('12345'), 'Le code OTP doit contenir 6 chiffres.');
      expect(Validators.otp('1234567'), 'Le code OTP doit contenir 6 chiffres.');
    });

    test('refuse les caractères non numériques', () {
      expect(Validators.otp('12a456'), 'Le code OTP doit contenir 6 chiffres.');
      expect(Validators.otp('abcdef'), 'Le code OTP doit contenir 6 chiffres.');
    });
  });

  group('Validators.required', () {
    test('accepte une valeur renseignée', () {
      expect(Validators.required('valeur'), isNull);
    });

    test('refuse une valeur vide ou blanche', () {
      expect(Validators.required(''), 'Ce champ est requis.');
      expect(Validators.required('   '), 'Ce champ est requis.');
      expect(Validators.required(null), 'Ce champ est requis.');
    });

    test('utilise le nom de champ fourni dans le message', () {
      expect(Validators.required('', field: 'Le titre'), 'Le titre est requis.');
    });
  });
}
