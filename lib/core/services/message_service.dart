import 'dart:io';
import 'package:dio/dio.dart';
import '../network/api_client.dart';
import '../network/api_constants.dart';
import '../storage/secure_storage.dart';

class MessageService {
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> getConversations() async {
    final profileId = await SecureStorage.getProfileId();
    if (profileId == null) return [];
    
    final response = await _dio.get(
      ApiConstants.conversations,
      queryParameters: {'profile_id': profileId},
    );
    return List<Map<String, dynamic>>.from(response.data);
  }

  Future<List<Map<String, dynamic>>> getMessages(String conversationId, {int skip = 0, int limit = 50}) async {
    final profileId = await SecureStorage.getProfileId();
    if (profileId == null) return [];

    final response = await _dio.get(
      ApiConstants.getMessages(conversationId),
      queryParameters: {
        'profile_id': profileId,
        'skip': skip,
        'limit': limit,
      },
    );
    return List<Map<String, dynamic>>.from(response.data);
  }

  Future<Map<String, dynamic>> sendMessage({
    required String recipientProfileId,
    String? content,
    String? parentMessageId,
    File? mediaFile,
  }) async {
    final profileId = await SecureStorage.getProfileId();
    if (profileId == null) throw Exception("Not logged in");

    final formData = FormData.fromMap({
      'sender_profile_id': profileId,
      'recipient_profile_id': recipientProfileId,
      if (content != null && content.isNotEmpty) 'content': content,
      if (parentMessageId != null) 'parent_message_id_str': parentMessageId,
    });

    if (mediaFile != null) {
      final fileName = mediaFile.path.split('/').last;
      formData.files.add(
        MapEntry('file', await MultipartFile.fromFile(mediaFile.path, filename: fileName)),
      );
    }

    final response = await _dio.post(
      ApiConstants.sendMessage,
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    return response.data;
  }

  Future<void> markMessagesAsRead(String conversationId) async {
    final profileId = await SecureStorage.getProfileId();
    if (profileId == null) return;

    await _dio.post(
      ApiConstants.markMessagesRead,
      data: {
        'conversation_id': conversationId,
        'profile_id': profileId,
      },
    );
  }

  Future<void> pinConversation(String conversationId, {bool isPinned = false}) async {
    final profileId = await SecureStorage.getProfileId();
    if (profileId == null) return;

    if (isPinned) {
      await _dio.put(
        ApiConstants.unpinConversation(conversationId),
        queryParameters: {'profile_id': profileId},
      );
    } else {
      await _dio.put(
        ApiConstants.pinConversation(conversationId),
        queryParameters: {'profile_id': profileId},
      );
    }
  }

  Future<void> archiveConversation(String conversationId) async {
    final profileId = await SecureStorage.getProfileId();
    if (profileId == null) return;

    await _dio.post(
      ApiConstants.archiveConversation(conversationId),
      queryParameters: {'profile_id': profileId},
    );
  }

  Future<void> unarchiveConversation(String conversationId) async {
    final profileId = await SecureStorage.getProfileId();
    if (profileId == null) return;

    await _dio.post(
      ApiConstants.unarchiveConversation(conversationId),
      queryParameters: {'profile_id': profileId},
    );
  }

  Future<void> blockUser(String blockedProfileId) async {
    final profileId = await SecureStorage.getProfileId();
    if (profileId == null) return;

    await _dio.post(
      ApiConstants.blockUser,
      data: {
        'blocked_profile_id': blockedProfileId,
      },
      queryParameters: {'blocker_profile_id': profileId},
    );
  }
}
