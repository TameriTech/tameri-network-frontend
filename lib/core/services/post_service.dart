import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../network/api_client.dart';
import '../network/api_constants.dart';
import '../storage/secure_storage.dart';

class PostService {
  final Dio _dio = ApiClient().dio;

  /// Create a new post with optional images
  Future<Map<String, dynamic>> createPost({
    required String content,
    required String profileId,
    required String postType, // 'visitor' or 'orphanage'
    String visibility = 'public',
    String? subject,
    bool isFundraisingPost = false,
    double? targetAmount,
    String? currency,
    String? location,
    List<File>? imageFiles,
  }) async {
    final formData = FormData.fromMap({
      'content': content,
      'profile_id': profileId,
      'post_type': postType,
      'visibility': visibility,
      'is_fundraising_post': isFundraisingPost,
      if (subject != null) 'subject': subject,
      if (targetAmount != null) 'target_amount': targetAmount,
      if (currency != null) 'currency': currency,
      if (location != null) 'location': location,
    });

    if (imageFiles != null && imageFiles.isNotEmpty) {
      for (final file in imageFiles) {
        final fileName = file.path.split('/').last;
        formData.files.add(
          MapEntry('files', await MultipartFile.fromFile(file.path, filename: fileName)),
        );
      }
    }

    final response = await _dio.post(
      ApiConstants.createPost,
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    return response.data;
  }

  /// Get the global feed with pagination
  Future<List<Map<String, dynamic>>> getFeed({int skip = 0, int limit = 20}) async {
    final profileId = await SecureStorage.getProfileId();
    final response = await _dio.get(
      ApiConstants.getFeed,
      queryParameters: {
        'skip': skip, 
        'limit': limit,
        if (profileId != null) 'viewer_profile_id': profileId,
      },
    );
    return List<Map<String, dynamic>>.from(response.data);
  }

  /// Get a single post by ID
  Future<Map<String, dynamic>> getPostById(String postId) async {
    final profileId = await SecureStorage.getProfileId();
    final response = await _dio.get(
      ApiConstants.getPostById(postId),
      queryParameters: {
        if (profileId != null) 'viewer_profile_id': profileId,
      },
    );
    return response.data;
  }

  /// Get posts by a specific profile
  Future<List<Map<String, dynamic>>> getPostsByProfile(String targetProfileId, {int skip = 0, int limit = 20, String? filterType}) async {
    final viewerProfileId = await SecureStorage.getProfileId();
    final response = await _dio.get(
      ApiConstants.getPostsByProfile(targetProfileId),
      queryParameters: {
        'skip': skip, 
        'limit': limit,
        if (viewerProfileId != null) 'viewer_profile_id': viewerProfileId,
        if (filterType != null) 'filter_type': filterType,
      },
    );
    return List<Map<String, dynamic>>.from(response.data);
  }

  /// Delete a post (owner only)
  Future<void> deletePost(String postId, String profileId) async {
    await _dio.delete(
      ApiConstants.deletePost(postId),
      queryParameters: {'profile_id': profileId},
    );
  }

  /// Save a post
  Future<void> savePost(String postId, String profileId) async {
    await _dio.post(
      ApiConstants.savePost(postId),
      queryParameters: {'profile_id': profileId},
    );
  }

  /// Unsave a post
  Future<void> unsavePost(String postId, String profileId) async {
    await _dio.delete(
      ApiConstants.unsavePost(postId),
      queryParameters: {'profile_id': profileId},
    );
  }

  /// Like a post or comment
  Future<Map<String, dynamic>> likeItem(String itemId, String profileId, {bool isComment = false}) async {
    final response = await _dio.post(
      ApiConstants.likeItem(itemId),
      queryParameters: {'profile_id': profileId, 'is_comment': isComment},
    );
    return response.data;
  }

  /// Unlike a post or comment
  Future<void> unlikeItem(String itemId, String profileId, {bool isComment = false}) async {
    await _dio.delete(
      ApiConstants.unlikeItem(itemId),
      queryParameters: {'profile_id': profileId, 'is_comment': isComment},
    );
  }

  /// Get comments for a post
  Future<List<Map<String, dynamic>>> getComments(String postId, {int skip = 0, int limit = 20}) async {
    final profileId = await SecureStorage.getProfileId();
    final response = await _dio.get(
      ApiConstants.getComments(postId),
      queryParameters: {
        'skip': skip, 
        'limit': limit,
        if (profileId != null) 'viewer_profile_id': profileId,
      },
    );
    return List<Map<String, dynamic>>.from(response.data);
  }

  /// Create a comment on a post
  Future<Map<String, dynamic>> createComment({
    required String postId,
    required String content,
    required String profileId,
    String? parentCommentId,
    File? mediaFile,
  }) async {
    final formData = FormData.fromMap({
      'content': content,
      'profile_id': profileId,
      if (parentCommentId != null) 'parent_comment_id_str': parentCommentId,
    });

    if (mediaFile != null) {
      final fileName = mediaFile.path.split('/').last;
      formData.files.add(
        MapEntry('file', await MultipartFile.fromFile(mediaFile.path, filename: fileName)),
      );
    }

    final response = await _dio.post(
      ApiConstants.createComment(postId),
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    return response.data;
  }

  /// Repost a post
  Future<Map<String, dynamic>> repost(String postId, String profileId) async {
    final response = await _dio.post(
      ApiConstants.repost(postId),
      queryParameters: {'profile_id': profileId},
    );
    return response.data;
  }

  /// Remove a repost
  Future<void> deleteRepost(String postId, String profileId) async {
    await _dio.delete(
      ApiConstants.repost(postId),
      queryParameters: {'profile_id': profileId},
    );
  }

  /// Share a post (increments share count)
  Future<Map<String, dynamic>> sharePost(String postId) async {
    final response = await _dio.post(ApiConstants.sharePost(postId));
    return response.data;
  }
}
