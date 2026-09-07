import 'package:dio/dio.dart';

import '../network/api_client.dart';
import '../network/api_constants.dart';
import '../utils/app_logger.dart';

class DonationService {
  final Dio _dio = ApiClient().dio;

  /// Get the full catalog of gifts/needs
  Future<List<Map<String, dynamic>>> getGiftCatalog() async {
    try {
      final response = await _dio.get(ApiConstants.getGiftCatalog);
      final data = response.data;
      return data is List ? List<Map<String, dynamic>>.from(data) : <Map<String, dynamic>>[];
    } catch (e) {
      AppLog.e('fetching gift catalog', e);
      return [];
    }
  }

  /// Send a gift to an orphanage
  Future<bool> sendGift({
    required String senderProfileId,
    required String receiverProfileId,
    required String giftId,
    required int quantity,
    String? postId,
  }) async {
    try {
      final response = await _dio.post(
        ApiConstants.sendGift,
        queryParameters: {'sender_profile_id': senderProfileId},
        data: {
          'receiver_profile_id': receiverProfileId,
          'gift_id': giftId,
          'quantity': quantity,
          if (postId != null) 'post_id': postId,
        },
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      AppLog.e('sending gift', e);
      return false;
    }
  }

  /// Get wallet balance for a profile
  Future<Map<String, dynamic>?> getWalletBalance(String profileId) async {
    try {
      final response = await _dio.get(ApiConstants.getWalletBalance(profileId));
      final data = response.data;
      return data is Map<String, dynamic> ? data : null;
    } catch (e) {
      AppLog.e('fetching wallet balance', e);
      return null;
    }
  }

  /// Buy stars for a profile
  Future<bool> buyStars(String profileId, double amountUsd, String paymentToken) async {
    try {
      final response = await _dio.post(
        ApiConstants.buyStars(profileId),
        data: {
          'amount_usd': amountUsd,
          'payment_token': paymentToken,
        },
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      AppLog.e('buying stars', e);
      return false;
    }
  }

  /// Get transaction history
  Future<Map<String, dynamic>?> getTransactionHistory(String profileId, {int page = 1, int limit = 20}) async {
    try {
      final response = await _dio.get(
        ApiConstants.getTransactionHistory(profileId),
        queryParameters: {'page': page, 'limit': limit},
      );
      final data = response.data;
      return data is Map<String, dynamic> ? data : null;
    } catch (e) {
      AppLog.e('fetching transaction history', e);
      return null;
    }
  }
}
