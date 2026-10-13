sealed class AppException implements Exception {
  const AppException(this.message, {this.code});
  final String message;
  final String? code;

  @override
  String toString() => 'AppException($runtimeType): $message';
}

/// Returns the human-readable error message from any exception.
String friendlyError(Object e) {
  if (e is AppException) return e.message;
  final s = e.toString();
  // Strip "ExceptionType: " prefix if present
  final idx = s.indexOf(': ');
  if (idx != -1 && idx < 40) return s.substring(idx + 2);
  return s;
}

final class NetworkException extends AppException {
  const NetworkException({String message = 'Connexion internet indisponible.'})
      : super(message);
}

final class TimeoutException extends AppException {
  const TimeoutException({String message = 'Le serveur ne répond pas.'})
      : super(message);
}

final class AuthException extends AppException {
  const AuthException({required String message, String? code})
      : super(message, code: code);
}

final class PermissionException extends AppException {
  const PermissionException({
    String message = 'Accès refusé.',
    String? code,
  }) : super(message, code: code);
}

final class ValidationException extends AppException {
  const ValidationException({
    required String message,
    this.fieldErrors = const {},
    String? code,
  }) : super(message, code: code);
  final Map<String, List<String>> fieldErrors;
}

final class ServerException extends AppException {
  const ServerException({
    required String message,
    required this.statusCode,
    String? code,
  }) : super(message, code: code);
  final int statusCode;
}

final class UnknownException extends AppException {
  const UnknownException({String message = 'Une erreur inattendue est survenue.'})
      : super(message);
}
