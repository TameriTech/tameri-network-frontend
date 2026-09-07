import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/error_parser.dart';
import '../models/profile_models.dart';

class ProfileApi {
  final ApiClient _apiClient = ApiClient();

  // ── Helpers ───────────────────────────────────────────────────────────────
  /// Detects MIME type and builds a MultipartFile with proper content type.
  Future<MultipartFile> _toMultipart(File file) async {
    final filename = p.basename(file.path);
    final mimeType = lookupMimeType(file.path) ?? 'application/octet-stream';
    final parts = mimeType.split('/');
    return MultipartFile.fromFile(
      file.path,
      filename: filename,
      contentType: MediaType(parts[0], parts[1]),
    );
  }

  // ── GET MY PROFILE ────────────────────────────────────────────────────────
  Future<ProfileResponse> getMyProfile() async {
    try {
      final response = await _apiClient.dio.get('/profiles/me');
      return ProfileResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('Could not load your profile. Please try again.');
    }
  }

  // ── UPDATE MY PROFILE ─────────────────────────────────────────────────────
  Future<ProfileResponse> updateMyProfile(String profileId, Map<String, dynamic> updateData) async {
    try {
      final response = await _apiClient.dio.put(
        '/profiles/$profileId',
        data: updateData,
      );
      return ProfileResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('Could not save your profile changes. Please try again.');
    }
  }

  // ── GET MY SETTINGS ───────────────────────────────────────────────────────
  Future<UserSettingsResponse> getMySettings() async {
    try {
      final response = await _apiClient.dio.get('/profiles/me/settings');
      return UserSettingsResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('Could not load your settings. Please try again.');
    }
  }

  // ── UPDATE MY SETTINGS ────────────────────────────────────────────────────
  Future<UserSettingsResponse> updateMySettings(Map<String, dynamic> settings) async {
    try {
      final response = await _apiClient.dio.put(
        '/profiles/me/settings',
        data: settings,
      );
      return UserSettingsResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('Could not save your settings. Please try again.');
    }
  }

  // ── GET ANY PROFILE BY ID ─────────────────────────────────────────────────
  Future<ProfileResponse> getProfileById(String profileId) async {
    try {
      final response = await _apiClient.dio.get('/profiles/$profileId');
      return ProfileResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('Could not load this profile. Please try again.');
    }
  }

  // ── UPLOAD AVATAR ─────────────────────────────────────────────────────────
  Future<ProfileResponse> uploadAvatar(String profileId, File file) async {
    try {
      final formData = FormData.fromMap({
        'file': await _toMultipart(file),
      });
      final response = await _apiClient.dio.post(
        '/profiles/$profileId/avatar',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );
      return ProfileResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('Could not upload profile picture. Please try again. ($e)');
    }
  }

  // ── UPLOAD COVER ──────────────────────────────────────────────────────────
  Future<ProfileResponse> uploadCover(String profileId, File file) async {
    try {
      final formData = FormData.fromMap({
        'file': await _toMultipart(file),
      });
      final response = await _apiClient.dio.post(
        '/profiles/$profileId/cover',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );
      return ProfileResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('Could not upload cover picture. Please try again. ($e)');
    }
  }

  // ── GET VERIFICATION STATUS ───────────────────────────────────────────────
  Future<Map<String, dynamic>> getMyVerification() async {
    try {
      final response = await _apiClient.dio.get('/profiles/me/verification');
      return response.data;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return {}; // No verification request yet
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('Could not load verification status. ($e)');
    }
  }

  // ── SUBMIT VERIFICATION ───────────────────────────────────────────────────
  /// [files] can be images (JPG/PNG), PDFs, or Word documents.
  Future<void> submitVerification(Map<String, dynamic> answers, List<File> files) async {
    try {
      final multiparts = await Future.wait(files.map(_toMultipart));

      final formData = FormData();
      formData.fields.add(MapEntry('answers', jsonEncode(answers)));
      for (final mp in multiparts) {
        formData.files.add(MapEntry('files', mp));
      }

      await _apiClient.dio.post(
        '/profiles/me/verification',
        data: formData,
        options: Options(headers: {'Content-Type': 'multipart/form-data'}),
      );
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('Could not submit verification. Please try again. ($e)');
    }
  }

  // ── FOLLOW / UNFOLLOW ─────────────────────────────────────────────────────
  Future<void> followProfile(String profileId) async {
    try {
      await _apiClient.dio.post('/profiles/$profileId/follow');
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('Could not follow profile. Please try again. ($e)');
    }
  }

  Future<void> unfollowProfile(String profileId) async {
    try {
      await _apiClient.dio.delete('/profiles/$profileId/follow');
    } on DioException catch (e) {
      throw Exception(parseError(e));
    } catch (e) {
      throw Exception('Could not unfollow profile. Please try again. ($e)');
    }
  }
}
