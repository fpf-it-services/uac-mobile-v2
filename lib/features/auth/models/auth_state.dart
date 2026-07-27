import 'package:uac_app/shared/models/user.dart';

class AuthState {
  const AuthState({
    this.isAuthenticated = false,
    this.user,
    this.accessToken,
  });

  final bool isAuthenticated;
  final AppUser? user;
  final String? accessToken;

  static const AuthState unauthenticated = AuthState();

  AuthState copyWith({
    bool? isAuthenticated,
    AppUser? user,
    String? accessToken,
  }) =>
      AuthState(
        isAuthenticated: isAuthenticated ?? this.isAuthenticated,
        user: user ?? this.user,
        accessToken: accessToken ?? this.accessToken,
      );
}
