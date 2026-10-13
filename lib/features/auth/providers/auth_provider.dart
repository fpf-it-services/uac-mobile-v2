import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';
import 'package:uac_app/core/storage/secure_storage.dart';
import 'package:uac_app/core/utils/jwt_decoder.dart';
import 'package:uac_app/features/auth/data/auth_service.dart';
import 'package:uac_app/features/auth/models/auth_state.dart';
import 'package:uac_app/shared/models/user.dart';

// ─── Providers ──────────────────────────────────────────────────────────────

final httpClientProvider = Provider<HttpClient>((ref) {
  final client = HttpClient();
  ref.onDispose(client.dispose);
  return client;
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService(ref.watch(httpClientProvider));
});

final authProvider = AsyncNotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

// ─── Notifier ───────────────────────────────────────────────────────────────

class AuthNotifier extends AsyncNotifier<AuthState> {
  StreamSubscription<void>? _authErrorSub;

  @override
  Future<AuthState> build() async {
    _authErrorSub?.cancel();
    _authErrorSub = HttpClient.authErrors.listen((_) => _onAuthError());
    ref.onDispose(() => _authErrorSub?.cancel());

    final token = await SecureStorage.instance.read(ApiConstants.accessTokenKey);
    final refresh = await SecureStorage.instance.read(ApiConstants.refreshTokenKey);
    
    if (token == null) return AuthState.unauthenticated;

    final client = ref.read(httpClientProvider);
    await client.saveTokens(accessToken: token, refreshToken: refresh ?? '');

    final payload = JwtDecoder.decode(token);
    if (payload == null) return AuthState.unauthenticated;

    final jwtUser = AppUser.fromJwt(payload);
    // Fetch full profile to get firstName/lastName
    try {
      final service = ref.read(authServiceProvider);
      final profileJson = await service.getProfile();
      final fullUser = AppUser.fromJson(profileJson);
      return AuthState(
        isAuthenticated: true,
        accessToken: token,
        user: fullUser,
      );
    } catch (_) {
      // If profile fetch fails (network), fall back to JWT-only user
      return AuthState(
        isAuthenticated: true,
        accessToken: token,
        user: jwtUser,
      );
    }
  }

  // ─── Public API ───────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    final service = ref.read(authServiceProvider);
    final client = ref.read(httpClientProvider);

    try {
      final response = await service.login(email: email, password: password);

      final access = response['access_token'] as String?;
      final refresh = response['refresh_token'] as String?;
      final role = response['role'] as String?;

      if (access != null && refresh != null) {
        await client.saveTokens(accessToken: access, refreshToken: refresh);
        if (role != null) {
          await SecureStorage.instance.write(ApiConstants.userRoleKey, role);
        }
        final payload = JwtDecoder.decode(access);
        final jwtUser = payload != null ? AppUser.fromJwt(payload) : null;
        // Fetch full profile to populate firstName/lastName
        AppUser? fullUser = jwtUser;
        try {
          final profileJson = await service.getProfile();
          fullUser = AppUser.fromJson(profileJson);
        } catch (_) {}
        state = AsyncData(AuthState(
          isAuthenticated: true,
          accessToken: access,
          user: fullUser,
        ));
      }

      return response;
    } catch (e, st) {
      state = AsyncError(e, st);
      rethrow;
    }
  }

  Future<void> completeOtpLogin({
    required String accessToken,
    required String refreshToken,
  }) async {
    final client = ref.read(httpClientProvider);
    await client.saveTokens(accessToken: accessToken, refreshToken: refreshToken);
    final payload = JwtDecoder.decode(accessToken);
    final jwtUser = payload != null ? AppUser.fromJwt(payload) : null;
    // Fetch full profile
    AppUser? fullUser = jwtUser;
    try {
      final service = ref.read(authServiceProvider);
      final profileJson = await service.getProfile();
      fullUser = AppUser.fromJson(profileJson);
    } catch (_) {}
    state = AsyncData(AuthState(
      isAuthenticated: true,
      accessToken: accessToken,
      user: fullUser,
    ));
  }

  Future<void> logout() async {
    final service = ref.read(authServiceProvider);
    await service.logout();
    state = const AsyncData(AuthState.unauthenticated);
  }

  Future<void> updateProfile(Map<String, dynamic> data) async {
    final service = ref.read(authServiceProvider);
    final profileJson = await service.updateProfile(data);
    // Ignorer si la réponse n'est pas un vrai profil (ex: OTP_REQUIRED sans données)
    if (profileJson['id'] == null && profileJson['email'] == null) return;
    final fullUser = AppUser.fromJson(profileJson);

    if (state.valueOrNull?.isAuthenticated == true) {
      state = AsyncData(AuthState(
        isAuthenticated: true,
        accessToken: state.valueOrNull!.accessToken,
        user: fullUser,
      ));
    }
  }

  Future<void> updateProfilePicture(List<int> bytes, String fileName) async {
    final service = ref.read(authServiceProvider);
    final profileJson = await service.updateProfilePicture(bytes, fileName);
    final fullUser = AppUser.fromJson(profileJson);
    
    if (state.valueOrNull?.isAuthenticated == true) {
      state = AsyncData(AuthState(
        isAuthenticated: true,
        accessToken: state.valueOrNull!.accessToken,
        user: fullUser,
      ));
    }
  }

  void _onAuthError() {
    state = const AsyncData(AuthState.unauthenticated);
  }
}
