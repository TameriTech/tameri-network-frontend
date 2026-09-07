import 'dart:convert';
import 'package:http/http.dart' as http;
import '../network/api_constants.dart';
import '../storage/secure_storage.dart';

class DonationService {
  Future<Map<String, String>> _getHeaders() async {
    final token = await SecureStorage.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Get the full catalog of gifts/needs
  Future<List<Map<String, dynamic>>> getGiftCatalog() async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.getGiftCatalog}');
      final response = await http.get(url, headers: await _getHeaders());

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data);
      } else {
        print('Error fetching gift catalog: ${response.body}');
        return [];
      }
    } catch (e) {
      print('Exception fetching gift catalog: $e');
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
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.sendGift}?sender_profile_id=$senderProfileId');
      final body = {
        'receiver_profile_id': receiverProfileId,
        'gift_id': giftId,
        'quantity': quantity,
        if (postId != null) 'post_id': postId,
      };

      final response = await http.post(
        url,
        headers: await _getHeaders(),
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        print('Error sending gift: ${response.body}');
        return false;
      }
    } catch (e) {
      print('Exception sending gift: $e');
      return false;
    }
  }

  /// Get wallet balance for a profile
  Future<Map<String, dynamic>?> getWalletBalance(String profileId) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.getWalletBalance(profileId)}');
      final response = await http.get(url, headers: await _getHeaders());

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print('Error fetching wallet balance: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Exception fetching wallet balance: $e');
      return null;
    }
  }

  /// Buy stars for a profile
  Future<bool> buyStars(String profileId, double amountUsd, String paymentToken) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.buyStars(profileId)}');
      final body = {
        'amount_usd': amountUsd,
        'payment_token': paymentToken,
      };

      final response = await http.post(
        url,
        headers: await _getHeaders(),
        body: jsonEncode(body),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return true;
      } else {
        print('Error buying stars: ${response.body}');
        return false;
      }
    } catch (e) {
      print('Exception buying stars: $e');
      return false;
    }
  }

  /// Get transaction history
  Future<Map<String, dynamic>?> getTransactionHistory(String profileId, {int page = 1, int limit = 20}) async {
    try {
      final url = Uri.parse('${ApiConstants.baseUrl}${ApiConstants.getTransactionHistory(profileId)}?page=$page&limit=$limit');
      final response = await http.get(url, headers: await _getHeaders());

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        print('Error fetching transaction history: ${response.body}');
        return null;
      }
    } catch (e) {
      print('Exception fetching transaction history: $e');
      return null;
    }
  }
}
