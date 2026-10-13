import 'dart:async' as dartasync;
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/errors/app_exception.dart';
import 'package:uac_app/core/storage/secure_storage.dart';

class HttpClient {
  HttpClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final SecureStorage _storage = SecureStorage.instance;

  static final dartasync.StreamController<void> _authErrorCtrl =
      dartasync.StreamController<void>.broadcast();
  static Stream<void> get authErrors => _authErrorCtrl.stream;

  // ─── Token helpers ──────────────────────────────────────────────────────────

  String? _memAccess;
  String? _memRefresh;

  Future<String?> getAccessToken() async {
    if (_memAccess != null) return _memAccess;
    try {
      _memAccess = await _storage.read(ApiConstants.accessTokenKey);
    } catch (_) {}
    return _memAccess;
  }

  Future<String?> getRefreshToken() async {
    if (_memRefresh != null) return _memRefresh;
    try {
      _memRefresh = await _storage.read(ApiConstants.refreshTokenKey);
    } catch (_) {}
    return _memRefresh;
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _memAccess = accessToken;
    _memRefresh = refreshToken;
    try {
      await _storage.write(ApiConstants.accessTokenKey, accessToken);
      await _storage.write(ApiConstants.refreshTokenKey, refreshToken);
    } catch (_) {}
  }

  Future<void> clearTokens() async {
    _memAccess = null;
    _memRefresh = null;
    try {
      await _storage.delete(ApiConstants.accessTokenKey);
      await _storage.delete(ApiConstants.refreshTokenKey);
      await _storage.delete(ApiConstants.userRoleKey);
    } catch (_) {}
  }

  Future<void> clearAll() async {
    _memAccess = null;
    _memRefresh = null;
    try {
      await _storage.deleteAll();
    } catch (_) {}
  }

  // ─── Headers ────────────────────────────────────────────────────────────────

  Future<Map<String, String>> _headers({bool auth = true}) async {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'ngrok-skip-browser-warning': 'true',
    };
    if (auth) {
      final token = await getAccessToken();
      if (token != null) h['Authorization'] = 'Bearer $token';
    }
    return h;
  }

  // ─── Response handling ──────────────────────────────────────────────────────

  dynamic _handleResponse(http.Response response, {bool auth = true}) {
    final status = response.statusCode;
    // Always decode as UTF-8 to handle accented characters correctly
    final bodyString = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (status >= 200 && status < 300) {
      if (bodyString.isEmpty) return null;
      return jsonDecode(bodyString);
    }

    dynamic body;
    try {
      body = jsonDecode(bodyString);
    } catch (_) {
      body = bodyString;
    }

    final message = _extractMessage(body, status);
    final code = body is Map ? body['code']?.toString() : null;

    switch (status) {
      case 401:
        if (auth) {
          _storage.delete(ApiConstants.accessTokenKey);
          _authErrorCtrl.add(null);
        }
        throw AuthException(message: message, code: code);
      case 400:
      case 422:
        final fieldErrors = _extractFieldErrors(body);
        if (fieldErrors.isNotEmpty) {
          throw ValidationException(
            message: message,
            fieldErrors: fieldErrors,
            code: code,
          );
        }
        throw ServerException(message: message, statusCode: status, code: code);
      case 403:
        throw PermissionException(message: message, code: code);
      default:
        throw ServerException(message: message, statusCode: status, code: code);
    }
  }

  String _extractMessage(dynamic body, int status) {
    if (body is Map<String, dynamic>) {
      return (body['message'] ?? body['detail'] ?? body['error'] ??
              _defaultMessage(status))
          .toString();
    }
    return _defaultMessage(status);
  }

  String _defaultMessage(int status) => switch (status) {
        400 => 'Requête invalide.',
        401 => 'Session expirée. Veuillez vous reconnecter.',
        403 => 'Accès refusé.',
        404 => 'Ressource introuvable.',
        429 => 'Trop de requêtes. Veuillez patienter.',
        _ => 'Erreur serveur ($status).',
      };

  Map<String, List<String>> _extractFieldErrors(dynamic body) {
    final result = <String, List<String>>{};
    if (body is! Map<String, dynamic>) return result;
    final errors = body['errors'] ?? body['validation_errors'];
    if (errors is Map<String, dynamic>) {
      errors.forEach((key, value) {
        result[key] = value is List
            ? value.map((e) => e.toString()).toList()
            : [value.toString()];
      });
    }
    return result;
  }

  // ─── Refresh token logic ─────────────────────────────────────────────────

  bool _isRefreshing = false;

  Future<void> _attemptRefresh() async {
    if (_isRefreshing) return;
    _isRefreshing = true;
    try {
      final refreshToken = await getRefreshToken();
      if (refreshToken == null) throw const AuthException(message: 'No refresh token.');
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.refresh}');
      final response = await _client
          .post(
            url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh_token': refreshToken}),
          )
          .timeout(const Duration(seconds: ApiConstants.timeoutSeconds));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final newAccess = data['access_token'] as String?;
        final newRefresh = data['refresh_token'] as String?;
        if (newAccess != null && newRefresh != null) {
          await saveTokens(accessToken: newAccess, refreshToken: newRefresh);
        } else if (newAccess != null) {
          // If backend only returns new access token
          await saveTokens(accessToken: newAccess, refreshToken: refreshToken);
        }
      } else {
        await clearTokens();
        _authErrorCtrl.add(null);
        throw const AuthException(message: 'Session expirée.');
      }
    } finally {
      _isRefreshing = false;
    }
  }

  // ─── HTTP verbs ─────────────────────────────────────────────────────────────

  Future<dynamic> get(
    String endpoint, {
    Map<String, String>? query,
    bool auth = true,
    bool retry = true,
  }) async {
    final uri = _buildUri(endpoint, query);
    try {
      final response = await _client
          .get(uri, headers: await _headers(auth: auth))
          .timeout(const Duration(seconds: ApiConstants.timeoutSeconds));
      if (response.statusCode == 401 && auth && retry) {
        await _attemptRefresh();
        return get(endpoint, query: query, auth: auth, retry: false);
      }
      return _handleResponse(response, auth: auth);
    } on http.ClientException {
      throw const NetworkException();
    } on dartasync.TimeoutException {
      throw const TimeoutException();
    } on AppException {
      rethrow;
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  Future<dynamic> post(
    String endpoint, {
    dynamic body,
    bool auth = true,
    bool retry = true,
    Map<String, String>? extraHeaders,
  }) async {
    final uri = _buildUri(endpoint, null);
    final headers = await _headers(auth: auth);
    if (extraHeaders != null) headers.addAll(extraHeaders);
    try {
      final response = await _client
          .post(uri,
              headers: headers,
              body: body != null ? jsonEncode(body) : null)
          .timeout(const Duration(seconds: ApiConstants.timeoutSeconds));
      if (response.statusCode == 401 && auth && retry) {
        await _attemptRefresh();
        return post(endpoint, body: body, auth: auth, retry: false);
      }
      return _handleResponse(response, auth: auth);
    } on http.ClientException {
      throw const NetworkException();
    } on dartasync.TimeoutException {
      throw const TimeoutException();
    } on AppException {
      rethrow;
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  Future<dynamic> postMultipart(
    String endpoint, {
    Map<String, dynamic>? fields,
    Map<String, dynamic>? files,
    bool auth = true,
    bool retry = true,
  }) async {
    return _sendMultipart('POST', endpoint, fields: fields, files: files, auth: auth, retry: retry);
  }

  Future<dynamic> patchMultipart(
    String endpoint, {
    Map<String, dynamic>? fields,
    Map<String, dynamic>? files,
    bool auth = true,
    bool retry = true,
  }) async {
    return _sendMultipart('PATCH', endpoint, fields: fields, files: files, auth: auth, retry: retry);
  }

  Future<dynamic> _sendMultipart(
    String method,
    String endpoint, {
    Map<String, dynamic>? fields,
    Map<String, dynamic>? files,
    bool auth = true,
    bool retry = true,
  }) async {
    final uri = _buildUri(endpoint, null);
    final headers = await _headers(auth: auth);
    headers.remove('Content-Type');

    final request = http.MultipartRequest(method, uri);
    request.headers.addAll(headers);

    if (fields != null) {
      for (final entry in fields.entries) {
        final key = entry.key;
        final val = entry.value;
        if (val == null) continue;
        if (val is List) {
          for (final item in val) {
            request.files.add(http.MultipartFile.fromString(key, item.toString()));
          }
        } else {
          request.fields[key] = val.toString();
        }
      }
    }

    if (files != null) {
      for (final entry in files.entries) {
        final key = entry.key;
        final value = entry.value;
        if (value == null) continue;

        if (value is List<int>) {
          request.files.add(http.MultipartFile.fromBytes(
            key,
            value,
            filename: 'upload_${DateTime.now().millisecondsSinceEpoch}',
          ));
        } else if (value is Map<String, dynamic>) {
          request.files.add(http.MultipartFile.fromBytes(
            key,
            value['bytes'] as List<int>,
            filename: value['filename'] as String? ?? 'upload',
          ));
        } else if (value is List) {
          for (final item in value) {
            if (item is Map<String, dynamic>) {
              request.files.add(http.MultipartFile.fromBytes(
                key,
                item['bytes'] as List<int>,
                filename: item['filename'] as String? ?? 'upload',
              ));
            }
          }
        } else if (value is String) {
          request.files.add(await http.MultipartFile.fromPath(key, value));
        }
      }
    }

    try {
      final streamedResponse = await _client.send(request).timeout(const Duration(seconds: ApiConstants.timeoutSeconds * 2));
      final response = await http.Response.fromStream(streamedResponse);
      
      if (response.statusCode == 401 && auth && retry) {
        await _attemptRefresh();
        return _sendMultipart(method, endpoint, fields: fields, files: files, auth: auth, retry: false);
      }
      return _handleResponse(response, auth: auth);
    } on http.ClientException {
      throw const NetworkException();
    } on dartasync.TimeoutException {
      throw const TimeoutException();
    } on AppException {
      rethrow;
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  Future<dynamic> patch(
    String endpoint, {
    dynamic body,
    bool auth = true,
    bool retry = true,
  }) async {
    final uri = _buildUri(endpoint, null);
    try {
      final response = await _client
          .patch(uri,
              headers: await _headers(auth: auth),
              body: body != null ? jsonEncode(body) : null)
          .timeout(const Duration(seconds: ApiConstants.timeoutSeconds));
      if (response.statusCode == 401 && auth && retry) {
        await _attemptRefresh();
        return patch(endpoint, body: body, auth: auth, retry: false);
      }
      return _handleResponse(response, auth: auth);
    } on http.ClientException {
      throw const NetworkException();
    } on dartasync.TimeoutException {
      throw const TimeoutException();
    } on AppException {
      rethrow;
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  Future<dynamic> put(
    String endpoint, {
    dynamic body,
    bool auth = true,
    bool retry = true,
  }) async {
    final uri = _buildUri(endpoint, null);
    try {
      final response = await _client
          .put(uri,
              headers: await _headers(auth: auth),
              body: body != null ? jsonEncode(body) : null)
          .timeout(const Duration(seconds: ApiConstants.timeoutSeconds));
      if (response.statusCode == 401 && auth && retry) {
        await _attemptRefresh();
        return put(endpoint, body: body, auth: auth, retry: false);
      }
      return _handleResponse(response, auth: auth);
    } on http.ClientException {
      throw const NetworkException();
    } on dartasync.TimeoutException {
      throw const TimeoutException();
    } on AppException {
      rethrow;
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  Future<dynamic> delete(
    String endpoint, {
    dynamic body,
    bool auth = true,
    bool retry = true,
  }) async {
    final uri = _buildUri(endpoint, null);
    try {
      final response = await _client
          .delete(uri,
              headers: await _headers(auth: auth),
              body: body != null ? jsonEncode(body) : null)
          .timeout(const Duration(seconds: ApiConstants.timeoutSeconds));
      if (response.statusCode == 401 && auth && retry) {
        await _attemptRefresh();
        return delete(endpoint, body: body, auth: auth, retry: false);
      }
      return _handleResponse(response, auth: auth);
    } on http.ClientException {
      throw const NetworkException();
    } on dartasync.TimeoutException {
      throw const TimeoutException();
    } on AppException {
      rethrow;
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  Future<dynamic> uploadFile(
    String endpoint, {
    required List<int> bytes,
    required String fileName,
    required String fieldName,
    Map<String, String>? fields,
    bool auth = true,
    String method = 'POST',
  }) async {
    final uri = _buildUri(endpoint, null);
    final headers = await _headers(auth: auth);
    headers.remove('Content-Type');
    try {
      final request = http.MultipartRequest(method, uri)
        ..headers.addAll(headers)
        ..files.add(http.MultipartFile.fromBytes(fieldName, bytes, filename: fileName));
      if (fields != null) request.fields.addAll(fields);
      final streamed = await request.send();
      final response = await http.Response.fromStream(streamed);
      return _handleResponse(response, auth: auth);
    } on http.ClientException {
      throw const NetworkException();
    } on AppException {
      rethrow;
    } catch (e) {
      throw UnknownException(message: e.toString());
    }
  }

  Uri _buildUri(String endpoint, Map<String, String>? query) {
    final base = Uri.parse('${ApiConstants.baseUrl}$endpoint');
    if (query == null || query.isEmpty) return base;
    return base.replace(queryParameters: {...base.queryParameters, ...query});
  }

  void dispose() => _client.close();
}
