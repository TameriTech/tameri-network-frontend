import 'package:dio/dio.dart';

import '../network/api_client.dart';
import '../network/api_constants.dart';
import '../network/current_user.dart';
import '../utils/app_logger.dart';

class NotificationService {
  final Dio _dio = ApiClient().dio;

  Future<List<Map<String, dynamic>>> getNotifications({int skip = 0, int limit = 20}) async {
    try {
      final profileId = await CurrentUser.id();
      if (profileId == null) return [];

      final response = await _dio.get(
        ApiConstants.getNotifications(profileId, skip: skip, limit: limit),
      );
      final data = response.data;
      return data is List ? List<Map<String, dynamic>>.from(data) : <Map<String, dynamic>>[];
    } catch (e) {
      AppLog.e('fetching notifications', e);
      return [];
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final profileId = await CurrentUser.id();
      if (profileId == null) return 0;

      final response = await _dio.get(ApiConstants.getUnreadNotificationCount(profileId));
      final data = response.data;
      if (data is Map && data['unread_count'] is num) {
        return (data['unread_count'] as num).toInt();
      }
      return 0;
    } catch (e) {
      AppLog.e('fetching unread count', e);
      return 0;
    }
  }

  Future<bool> markAllAsRead() async {
    try {
      final profileId = await CurrentUser.id();
      if (profileId == null) return false;

      final response = await _dio.post(ApiConstants.markAllNotificationsRead(profileId));
      return response.statusCode == 200;
    } catch (e) {
      AppLog.e('marking all notifications read', e);
      return false;
    }
  }

  Future<bool> markAsRead(String notificationId) async {
    try {
      final profileId = await CurrentUser.id();
      if (profileId == null) return false;

      final response = await _dio.patch(
        ApiConstants.markNotificationRead(notificationId, profileId),
      );
      return response.statusCode == 200;
    } catch (e) {
      AppLog.e('marking notification read', e);
      return false;
    }
  }

  Future<bool> archiveNotification(String notificationId) async {
    try {
      final profileId = await CurrentUser.id();
      if (profileId == null) return false;

      final response = await _dio.put(
        ApiConstants.archiveNotification(notificationId, profileId),
      );
      return response.statusCode == 200;
    } catch (e) {
      AppLog.e('archiving notification', e);
      return false;
    }
  }

  Future<bool> deleteNotification(String notificationId) async {
    try {
      final profileId = await CurrentUser.id();
      if (profileId == null) return false;

      final response = await _dio.delete(
        ApiConstants.deleteNotification(notificationId, profileId),
      );
      return response.statusCode == 204 || response.statusCode == 200;
    } catch (e) {
      AppLog.e('deleting notification', e);
      return false;
    }
  }
}
