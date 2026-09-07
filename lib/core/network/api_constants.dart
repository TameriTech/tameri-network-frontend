import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConstants {
  // Use 10.0.2.2 for Android Emulator, 127.0.0.1 for iOS Simulator/Web
  // You can override this in a .env file.
  static String get baseUrl => dotenv.env['API_BASE_URL'] ?? 'http://10.0.2.2:8000';
  static String get wsUrl => dotenv.env['WS_BASE_URL'] ?? 'ws://10.0.2.2:8011';
  static String get mediaBaseUrl => dotenv.env['MEDIA_BASE_URL'] ?? 'http://10.0.2.2:9000/tameri-media';

  // --- Profile & Auth Endpoints ---
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String getProfileMe = '/profiles/me';
  static const String updateProfileMe = '/profiles/me';
  static const String getUserSettings = '/profiles/me/settings';
  static const String updateUserSettings = '/profiles/me/settings';

  // --- Post Endpoints ---
  static const String posts = '/posts';
  static const String createPost = '/posts/';
  static const String getFeed = '/posts/';
  static String getPostById(String id) => '/posts/$id';
  static String getPostsByProfile(String profileId) => '/posts/by-profile/$profileId';
  static String deletePost(String id) => '/posts/$id';
  
  // --- Post Interactions ---
  static String likeItem(String itemId) => '/posts/$itemId/like';
  static String unlikeItem(String itemId) => '/posts/$itemId/like';
  static String getLikes(String itemId) => '/posts/$itemId/likes';
  static String getComments(String postId) => '/posts/$postId/comments';
  static String createComment(String postId) => '/posts/$postId/comments';
  static String repost(String postId) => '/posts/$postId/repost';
  static String getReposts(String postId) => '/posts/$postId/reposts';
  static String sharePost(String postId) => '/posts/$postId/share';
  static String savePost(String postId) => '/posts/$postId/save';
  static String unsavePost(String postId) => '/posts/$postId/save';

  // --- Media Endpoints ---
  static const String uploadMedia = '/media/upload';

  // --- Message Endpoints ---
  static const String conversations = '/messages/conversations';
  static String getMessages(String conversationId) => '/messages/conversations/$conversationId/messages';
  static const String sendMessage = '/messages/send';
  static const String markMessagesRead = '/messages/conversations/read';
  static String pinConversation(String conversationId) => '/messages/conversations/$conversationId/pin';
  static String unpinConversation(String conversationId) => '/messages/conversations/$conversationId/unpin';
  static String archiveConversation(String conversationId) => '/messages/conversations/$conversationId/archive';
  static String unarchiveConversation(String conversationId) => '/messages/conversations/$conversationId/unarchive';
  static String blockUser = '/messages/block';

  // --- Search & History Endpoints ---
  static const String search = '/search';
  static const String searchHistory = '/search/history';

  // --- Profile Needs Endpoints ---
  static String getProfileNeeds(String profileId) => '/profiles/$profileId/needs';

  // --- Donation Endpoints ---
  static const String getGiftCatalog = '/gifts/catalog';
  static const String sendGift = '/gifts/send-gift';
  static String getWalletBalance(String profileId) => '/wallet/$profileId/balance';
  static String buyStars(String profileId) => '/wallet/$profileId/buy-stars';
  static String getTransactionHistory(String profileId) => '/transactions/$profileId/history';

  // --- Notification Endpoints ---
  static String getNotifications(String profileId, {int skip = 0, int limit = 20}) => '/notifications/?profile_id=$profileId&skip=$skip&limit=$limit';
  static String getUnreadNotificationCount(String profileId) => '/notifications/count/unread?profile_id=$profileId';
  static String markAllNotificationsRead(String profileId) => '/notifications/read-all?profile_id=$profileId';
  static String markNotificationRead(String notificationId, String profileId) => '/notifications/$notificationId/read?profile_id=$profileId';
  static String archiveNotification(String notificationId, String profileId) => '/notifications/$notificationId/archive?profile_id=$profileId';
  static String deleteNotification(String notificationId, String profileId) => '/notifications/$notificationId?profile_id=$profileId';
}
