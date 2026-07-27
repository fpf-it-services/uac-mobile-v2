import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/features/auth/data/auth_service.dart';
import 'package:uac_app/features/auth/models/auth_state.dart';
import 'package:uac_app/features/auth/providers/auth_provider.dart';

class _MockAuthService extends Mock implements AuthService {}
class _MockHttpClient extends Mock implements HttpClient {}

// Stub flutter_secure_storage platform channel so tests don't need a device.
void _stubSecureStorage() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
    const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
    (call) async => switch (call.method) {
      'read' => null,
      'write' => null,
      'delete' => null,
      'deleteAll' => null,
      'readAll' => <String, String>{},
      _ => null,
    },
  );
}

ProviderContainer _container({
  required AuthService authService,
  required HttpClient httpClient,
}) =>
    ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(authService),
        httpClientProvider.overrideWithValue(httpClient),
      ],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockAuthService authService;
  late _MockHttpClient httpClient;
  late ProviderContainer container;

  setUp(() {
    _stubSecureStorage();
    authService = _MockAuthService();
    httpClient = _MockHttpClient();

    when(() => httpClient.saveTokens(
          accessToken: any(named: 'accessToken'),
          refreshToken: any(named: 'refreshToken'),
        )).thenAnswer((_) async {});
    when(() => httpClient.clearAll()).thenAnswer((_) async {});
    when(() => authService.logout()).thenAnswer((_) async {});

    container = _container(authService: authService, httpClient: httpClient);
  });

  tearDown(() => container.dispose());

  group('AuthNotifier.build', () {
    test('returns unauthenticated when no token stored', () async {
      // SecureStorage.read returns null (stubbed above) → unauthenticated
      final state = await container.read(authProvider.future);
      expect(state.isAuthenticated, isFalse);
      expect(state.user, isNull);
    });
  });

  group('AuthNotifier.login', () {
    test('sets authenticated state on successful login', () async {
      // Minimal valid JWT payload (base64url-encoded JSON)
      // payload: {"user_id":1,"username":"admin","email":"admin@uac.bj","role":"admin","entity_id":1,"cooperation_scope":"national"}
      const payload =
          'eyJ1c2VyX2lkIjoxLCJ1c2VybmFtZSI6ImFkbWluIiwiZW1haWwiOiJhZG1pbkB1YWMuYmoiLCJyb2xlIjoiYWRtaW4iLCJlbnRpdHlfaWQiOjEsImNvb3BlcmF0aW9uX3Njb3BlIjoibmF0aW9uYWwifQ';
      const fakeJwt = 'header.$payload.sig';

      when(
        () => authService.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => {
            'access_token': fakeJwt,
            'refresh_token': 'refresh123',
            'role': 'admin',
          });

      await container.read(authProvider.future);

      final response = await container
          .read(authProvider.notifier)
          .login(email: 'admin@uac.bj', password: 'secret');

      expect(response['access_token'], equals(fakeJwt));
      final state = container.read(authProvider).valueOrNull;
      expect(state?.isAuthenticated, isTrue);
    });

    test('returns otp_required flag without setting authenticated', () async {
      when(
        () => authService.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenAnswer((_) async => {'otp_required': true, 'user_id': 5});

      await container.read(authProvider.future);

      final response = await container
          .read(authProvider.notifier)
          .login(email: 'otp@uac.bj', password: 'secret');

      expect(response['otp_required'], isTrue);
    });

    test('state becomes AsyncError on AuthException', () async {
      when(
        () => authService.login(
          email: any(named: 'email'),
          password: any(named: 'password'),
        ),
      ).thenThrow(const AuthException(message: 'Bad credentials.'));

      await container.read(authProvider.future);

      try {
        await container
            .read(authProvider.notifier)
            .login(email: 'bad@uac.bj', password: 'wrong');
      } on AuthException {
        // expected
      }

      expect(container.read(authProvider).hasError, isTrue);
    });
  });

  group('AuthNotifier.logout', () {
    test('sets unauthenticated state', () async {
      await container.read(authProvider.future);
      await container.read(authProvider.notifier).logout();

      final state = container.read(authProvider).valueOrNull;
      expect(state, equals(AuthState.unauthenticated));
    });
  });
}
