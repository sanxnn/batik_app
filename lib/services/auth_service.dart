import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../core/network/token_store.dart';
import '../core/utils/api_result.dart';
import '../models/user_model.dart';

class AuthService {
  AuthService({Dio? dio}) : _dio = dio ?? ApiClient.instance.dio;

  final Dio _dio;

  Map<String, dynamic>? _errorBody(DioException error) {
    final data = error.response?.data;
    return data is Map<String, dynamic> ? data : null;
  }

  Map<String, dynamic>? _validationErrors(DioException error) {
    final errors = _errorBody(error)?['errors'];
    return errors is Map<String, dynamic> ? errors : null;
  }

  String _extractErrorMessage(DioException error) {
    final message = _errorBody(error)?['message'];
    if (message is String && message.isNotEmpty) return message;
    for (final field in _validationErrors(error)?.values ?? const []) {
      if (field is List && field.isNotEmpty && field.first is String) {
        return field.first as String;
      }
    }
    if (error.response?.statusCode == 429) {
      return 'Terlalu banyak percobaan. Coba lagi sebentar.';
    }
    return 'Terjadi kesalahan jaringan. Silakan coba lagi.';
  }

  Future<ApiResult<({UserModel? user, String? verificationEmail})>> login(
    String email,
    String password,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        data: {'email': email, 'password': password},
      );

      final data = response.data['data'];
      final user = UserModel.fromJson(data['user']);
      await TokenStore.instance.save(data['token'] as String);
      return ApiResult.success((
        user: user,
        verificationEmail: null,
      ), message: response.data['message']);
    } on DioException catch (error) {
      final data = _errorBody(error)?['data'];
      if (error.response?.statusCode == 403 &&
          data is Map &&
          data['email_verified'] == false) {
        final verificationEmail = data['email'];
        if (verificationEmail is String && verificationEmail.isNotEmpty) {
          return ApiResult.success((
            user: null,
            verificationEmail: verificationEmail,
          ));
        }
      }
      return ApiResult.error(
        _extractErrorMessage(error),
        errors: _validationErrors(error),
      );
    }
  }

  Future<ApiResult<UserModel>> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String gender,
    required DateTime birthDate,
    String? phone,
  }) async {
    try {
      final response = await _dio.post(
        '/auth/register',
        data: {
          'name': name,
          'email': email,
          'phone': ?phone,
          'gender': gender,
          'birth_date': birthDate.toIso8601String().split('T').first,
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      );

      final data = response.data['data'];
      final user = UserModel.fromJson(data['user']);
      return ApiResult.success(user, message: response.data['message']);
    } on DioException catch (e) {
      return ApiResult.error(
        _extractErrorMessage(e),
        errors: _validationErrors(e),
      );
    }
  }

  Future<ApiResult<void>> verifyEmail(String email, String otp) async {
    try {
      final response = await _dio.post(
        '/auth/email/verify',
        data: {'email': email, 'otp': otp},
      );

      return ApiResult.success(null, message: response.data['message']);
    } on DioException catch (e) {
      return ApiResult.error(_extractErrorMessage(e));
    }
  }

  Future<ApiResult<void>> resendVerificationOtp(String email) async {
    try {
      final response = await _dio.post(
        '/auth/email/resend',
        data: {'email': email},
      );
      return ApiResult.success(null, message: response.data['message']);
    } on DioException catch (e) {
      return ApiResult.error(_extractErrorMessage(e));
    }
  }

  Future<ApiResult<void>> forgotPassword(String email) async {
    try {
      final response = await _dio.post(
        '/auth/password/forgot',
        data: {'email': email},
      );
      return ApiResult.success(null, message: response.data['message']);
    } on DioException catch (e) {
      return ApiResult.error(_extractErrorMessage(e));
    }
  }

  Future<ApiResult<Map<String, dynamic>>> verifyPasswordResetOtp(
    String email,
    String otp,
  ) async {
    try {
      final response = await _dio.post(
        '/auth/password/verify-otp',
        data: {'email': email, 'otp': otp},
      );

      final data = response.data['data'] as Map<String, dynamic>;

      return ApiResult.success(data, message: response.data['message']);
    } on DioException catch (e) {
      return ApiResult.error(
        _extractErrorMessage(e),
        errors: _validationErrors(e),
      );
    }
  }

  Future<ApiResult<void>> resetPassword({
    required String email,
    required String resetToken,
    required String password,
    required String passwordConfirmation,
  }) async {
    try {
      final response = await _dio.post(
        '/auth/password/reset',
        data: {
          'email': email,
          'reset_token': resetToken,
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      );
      return ApiResult.success(null, message: response.data['message']);
    } on DioException catch (e) {
      return ApiResult.error(
        _extractErrorMessage(e),
        errors: _validationErrors(e),
      );
    }
  }

  Future<ApiResult<UserModel>> getMe() async {
    try {
      final response = await _dio.get('/auth/me');
      final user = UserModel.fromJson(response.data['data']);
      return ApiResult.success(user, message: response.data['message']);
    } on DioException catch (e) {
      return ApiResult.error(_extractErrorMessage(e));
    }
  }

  Future<ApiResult<UserModel>> updateProfile({
    required String name,
    required String email,
    required String gender,
    required DateTime birthDate,
    String? phone,
  }) async {
    try {
      final response = await _dio.put(
        '/auth/profile',
        data: {
          'name': name,
          'email': email,
          'phone': phone,
          'gender': gender,
          'birth_date': birthDate.toIso8601String().split('T').first,
        },
      );

      final user = UserModel.fromJson(response.data['data']['user']);
      return ApiResult.success(user, message: response.data['message']);
    } on DioException catch (e) {
      return ApiResult.error(
        _extractErrorMessage(e),
        errors: _validationErrors(e),
      );
    }
  }

  Future<ApiResult<void>> logout() async {
    try {
      await _dio.post('/auth/logout');
    } catch (_) {
      // Abaikan error jaringan saat logout
    } finally {
      await TokenStore.instance.clear();
    }
    return ApiResult.success(null, message: 'Logout berhasil');
  }
}
