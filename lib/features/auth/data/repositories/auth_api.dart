import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/error_parser.dart';
import '../models/auth_models.dart';

class AuthApi {
  final ApiClient _apiClient = ApiClient();

  // ── REGISTER ──────────────────────────────────────────────────────────────
  Future<LoginResponse> register(UserRegister user) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/register',
        data: user.toJson(),
      );
      return LoginResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('An unexpected error occurred during registration.');
    }
  }

  // ── LOGIN ──────────────────────────────────────────────────────────────────
  Future<LoginResponse> login(String identifier, String password) async {
    try {
      final response = await _apiClient.dio.post(
        '/auth/login',
        data: {
          'identifier': identifier,
          'password': password,
        },
      );
      return LoginResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('An unexpected error occurred during login.');
    }
  }

  // ── FORGOT PASSWORD ────────────────────────────────────────────────────────
  Future<void> forgotPassword(String identifier) async {
    try {
      await _apiClient.dio.post(
        '/auth/forgot-password',
        data: {'identifier': identifier},
      );
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('An unexpected error occurred.');
    }
  }

  // ── VERIFY OTP CODE ────────────────────────────────────────────────────────
  Future<void> verifyCode(String identifier, String code) async {
    try {
      await _apiClient.dio.post(
        '/auth/verify-code',
        data: {
          'identifier': identifier,
          'code': code,
        },
      );
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('An unexpected error occurred during verification.');
    }
  }

  // ── RESET PASSWORD WITH OTP ────────────────────────────────────────────────
  Future<void> resetPasswordWithOtp(
      String identifier, String code, String newPassword) async {
    try {
      await _apiClient.dio.post(
        '/auth/reset-password-otp',
        data: {
          'identifier': identifier,
          'code': code,
          'new_password': newPassword,
        },
      );
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('An unexpected error occurred.');
    }
  }
}
