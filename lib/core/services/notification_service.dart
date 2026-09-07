import 'dart:convert';
import 'package:http/http.dart' as http;
import '../network/api_constants.dart';
import '../storage/secure_storage.dart';

class NotificationService {
  Future<Map<String, String>> _getHeaders() async {
    final token = await SecureStorage.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<List<Map<String, dynamic>>> getNotifications({int skip = 0, int limit = 20}) async {
    try {
      final profileId = await SecureStorage.getProfileId();
      if (profileId == null) return [];

      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.getNotifications(profileId, skip: skip, limit: limit)}');
      final response = await http.get(url, headers: await _getHeaders());

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data);
      } else {
        print('Error fetching notifications: ${response.body}');
        return [];
      }
    } catch (e) {
      print('Exception fetching notifications: $e');
      return [];
    }
  }

  Future<int> getUnreadCount() async {
    try {
      final profileId = await SecureStorage.getProfileId();
      if (profileId == null) return 0;

      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.getUnreadNotificationCount(profileId)}');
      final response = await http.get(url, headers: await _getHeaders());

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['unread_count'] ?? 0;
      }
      return 0;
    } catch (e) {
      print('Exception fetching unread count: $e');
      return 0;
    }
  }

  Future<bool> markAllAsRead() async {
    try {
      final profileId = await SecureStorage.getProfileId();
      if (profileId == null) return false;

      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.markAllNotificationsRead(profileId)}');
      final response = await http.post(url, headers: await _getHeaders());

      return response.statusCode == 200;
    } catch (e) {
      print('Exception marking all as read: $e');
      return false;
    }
  }

  Future<bool> markAsRead(String notificationId) async {
    try {
      final profileId = await SecureStorage.getProfileId();
      if (profileId == null) return false;

      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.markNotificationRead(notificationId, profileId)}');
      final response = await http.patch(url, headers: await _getHeaders());

      return response.statusCode == 200;
    } catch (e) {
      print('Exception marking as read: $e');
      return false;
    }
  }

  Future<bool> archiveNotification(String notificationId) async {
    try {
      final profileId = await SecureStorage.getProfileId();
      if (profileId == null) return false;

      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.archiveNotification(notificationId, profileId)}');
      final response = await http.put(url, headers: await _getHeaders());

      return response.statusCode == 200;
    } catch (e) {
      print('Exception archiving notification: $e');
      return false;
    }
  }

  Future<bool> deleteNotification(String notificationId) async {
    try {
      final profileId = await SecureStorage.getProfileId();
      if (profileId == null) return false;

      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.deleteNotification(notificationId, profileId)}');
      final response = await http.delete(url, headers: await _getHeaders());

      return response.statusCode == 204;
    } catch (e) {
      print('Exception deleting notification: $e');
      return false;
    }
  }
}
