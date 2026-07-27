import 'package:uac_app/core/constants/api_constants.dart';
import 'package:uac_app/core/http/http_client.dart';

class AuthService {
  const AuthService(this._client);
  final HttpClient _client;

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      ApiConstants.login,
      body: {'email': email, 'password': password},
      auth: false,
    );
    return response as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> verifyOtpLogin({
    required int userId,
    required String otpCode,
  }) async {
    final response = await _client.post(
      ApiConstants.otpVerifyLogin,
      body: {'user_id': userId, 'otp_code': otpCode},
      auth: false,
    );
    return response as Map<String, dynamic>;
  }

  Future<void> resendOtpLogin({required String email, int? userId}) async {
    final body = <String, dynamic>{'email': email};
    if (userId != null) body['user_id'] = userId;
    await _client.post(ApiConstants.resendOtpLogin, body: body, auth: false);
  }

  Future<void> forgotPassword(String email) async {
    await _client.post(
      ApiConstants.forgotPassword,
      body: {'email': email},
      auth: false,
    );
  }

  Future<void> resetPasswordWithOtp({
    required String email,
    required String otpCode,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _client.post(
      ApiConstants.resetPasswordWithOtp,
      body: {
        'email': email,
        'otp_code': otpCode,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      },
      auth: false,
    );
  }

  Future<Map<String, dynamic>> getProfile() async {
    final response = await _client.get(ApiConstants.profile);
    return response as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final response = await _client.patch(
      ApiConstants.updateProfile,
      body: data,
    );
    final resMap = response as Map<String, dynamic>;
    return resMap['data'] as Map<String, dynamic>? ?? resMap;
  }

  Future<Map<String, dynamic>> updateProfilePicture(List<int> bytes, String fileName) async {
    final response = await _client.uploadFile(
      ApiConstants.updateProfile,
      bytes: bytes,
      fileName: fileName,
      fieldName: 'profile_picture',
      method: 'PATCH',
    );
    final resMap = response as Map<String, dynamic>;
    return resMap['data'] as Map<String, dynamic>? ?? resMap;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _client.post(
      ApiConstants.changePassword,
      body: {
        'current_password': currentPassword,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      },
    );
  }

  Future<void> logout() async {
    try {
      await _client.post(ApiConstants.logout);
    } catch (_) {
      // Server unreachable — proceed with local cleanup regardless
    } finally {
      await _client.clearAll();
    }
  }
}
