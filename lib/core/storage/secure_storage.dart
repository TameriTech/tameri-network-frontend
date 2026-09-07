import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';

class SecureStorage {
  static const _storage = FlutterSecureStorage();
  
  static const String _tokenKey = 'jwt_token';
  static const String _refreshTokenKey = 'jwt_refresh_token';
  static const String _profileIdKey = 'profile_id';

  // --- Token Management ---
  static Future<void> saveToken(String token) async {
    await _storage.write(key: _tokenKey, value: token);
  }

  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  static Future<void> deleteToken() async {
    await _storage.delete(key: _tokenKey);
  }

  static Future<void> saveRefreshToken(String token) async {
    await _storage.write(key: _refreshTokenKey, value: token);
  }

  static Future<String?> getRefreshToken() async {
    return await _storage.read(key: _refreshTokenKey);
  }

  static Future<void> deleteRefreshToken() async {
    await _storage.delete(key: _refreshTokenKey);
  }

  // --- Profile ID Management ---
  static Future<void> saveProfileId(String profileId) async {
    await _storage.write(key: _profileIdKey, value: profileId);
  }

  static Future<String?> getProfileId() async {
    return await _storage.read(key: _profileIdKey);
  }

  static Future<void> deleteProfileId() async {
    await _storage.delete(key: _profileIdKey);
  }

  // --- Saved Accounts Management ---
  static Future<void> saveAccount(String identifier, String token, String refreshToken, String userId) async {
    final savedAccountsStr = await _storage.read(key: 'saved_accounts');
    List<dynamic> accounts = savedAccountsStr != null ? jsonDecode(savedAccountsStr) : [];
    
    // Remove if already exists to update
    accounts.removeWhere((acc) => acc['identifier'] == identifier || acc['userId'] == userId);
    
    accounts.add({
      'identifier': identifier,
      'token': token,
      'refreshToken': refreshToken,
      'userId': userId,
    });
    
    await _storage.write(key: 'saved_accounts', value: jsonEncode(accounts));
  }

  static Future<void> updateAccountProfile(String userId, String name, String avatarUrl) async {
    final savedAccountsStr = await _storage.read(key: 'saved_accounts');
    if (savedAccountsStr == null) return;
    
    List<dynamic> accounts = jsonDecode(savedAccountsStr);
    for (var acc in accounts) {
      if (acc['userId'] == userId) {
        acc['name'] = name;
        acc['avatarUrl'] = avatarUrl;
        break;
      }
    }
    await _storage.write(key: 'saved_accounts', value: jsonEncode(accounts));
  }

  static Future<List<Map<String, dynamic>>> getSavedAccounts() async {
    final savedAccountsStr = await _storage.read(key: 'saved_accounts');
    if (savedAccountsStr == null) return [];
    
    final List<dynamic> list = jsonDecode(savedAccountsStr);
    return list.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<void> removeAccount(String userId) async {
    final savedAccountsStr = await _storage.read(key: 'saved_accounts');
    if (savedAccountsStr == null) return;
    
    List<dynamic> accounts = jsonDecode(savedAccountsStr);
    accounts.removeWhere((acc) => acc['userId'] == userId);
    await _storage.write(key: 'saved_accounts', value: jsonEncode(accounts));
  }

  // --- App State Management ---
  static Future<void> setHasOpenedApp(bool value) async {
    await _storage.write(key: 'has_opened_app', value: value.toString());
  }

  static Future<bool> getHasOpenedApp() async {
    final val = await _storage.read(key: 'has_opened_app');
    return val == 'true';
  }

  static Future<void> setRememberMe(bool value) async {
    await _storage.write(key: 'remember_me', value: value.toString());
  }

  static Future<bool> getRememberMe() async {
    final val = await _storage.read(key: 'remember_me');
    return val == 'true'; // Defaults to false if not set
  }

  static Future<void> clearAll() async {
    // We only delete auth tokens, not app state like hasOpenedApp
    await deleteToken();
    await deleteRefreshToken();
    await deleteProfileId();
  }
}
