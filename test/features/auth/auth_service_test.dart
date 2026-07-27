import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/auth/data/auth_service.dart';

class _MockHttpClient extends Mock implements HttpClient {}

void main() {
  late _MockHttpClient http;
  late AuthService service;

  setUp(() {
    http = _MockHttpClient();
    service = AuthService(http);
  });

  group('AuthService.login', () {
    test('returns response map on success', () async {
      when(
        () => http.post(
          any(),
          body: any(named: 'body'),
          auth: any(named: 'auth'),
        ),
      ).thenAnswer((_) async => {
            'access_token': 'access123',
            'refresh_token': 'refresh123',
            'role': 'admin',
          });

      final result = await service.login(
        email: 'test@uac.bj',
        password: 'secret',
      );

      expect(result['access_token'], equals('access123'));
      expect(result['role'], equals('admin'));
    });

    test('propagates AuthException from http client', () async {
      when(
        () => http.post(
          any(),
          body: any(named: 'body'),
          auth: any(named: 'auth'),
        ),
      ).thenThrow(const AuthException(message: 'Invalid credentials.'));

      expect(
        () => service.login(email: 'bad@uac.bj', password: 'wrong'),
        throwsA(isA<AuthException>()),
      );
    });

    test('otp_required flow returns otp_required flag', () async {
      when(
        () => http.post(
          any(),
          body: any(named: 'body'),
          auth: any(named: 'auth'),
        ),
      ).thenAnswer((_) async => {
            'otp_required': true,
            'user_id': 42,
          });

      final result = await service.login(
        email: 'otp@uac.bj',
        password: 'secret',
      );

      expect(result['otp_required'], isTrue);
      expect(result['user_id'], equals(42));
    });
  });

  group('AuthService.verifyOtpLogin', () {
    test('returns tokens on valid OTP', () async {
      when(
        () => http.post(
          any(),
          body: any(named: 'body'),
          auth: any(named: 'auth'),
        ),
      ).thenAnswer((_) async => {
            'access_token': 'accessOtp',
            'refresh_token': 'refreshOtp',
          });

      final result = await service.verifyOtpLogin(
        userId: 42,
        otpCode: '123456',
      );

      expect(result['access_token'], equals('accessOtp'));
    });

    test('propagates ValidationException on wrong OTP', () async {
      when(
        () => http.post(
          any(),
          body: any(named: 'body'),
          auth: any(named: 'auth'),
        ),
      ).thenThrow(
        const ValidationException(message: 'Invalid OTP.', fieldErrors: {}),
      );

      expect(
        () => service.verifyOtpLogin(userId: 42, otpCode: '000000'),
        throwsA(isA<ValidationException>()),
      );
    });
  });

  group('AuthService.logout', () {
    test('calls POST logout and then clearAll', () async {
      when(() => http.post(any())).thenAnswer((_) async => null);
      when(() => http.clearAll()).thenAnswer((_) async {});

      await service.logout();

      verify(() => http.post(any())).called(1);
      verify(() => http.clearAll()).called(1);
    });

    test('clearAll is called even when POST logout fails', () async {
      when(() => http.post(any()))
          .thenThrow(const NetworkException());
      when(() => http.clearAll()).thenAnswer((_) async {});

      await service.logout();

      verify(() => http.clearAll()).called(1);
    });
  });
}
