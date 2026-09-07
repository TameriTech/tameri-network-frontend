import '../storage/secure_storage.dart';

/// Single source of truth for "who is the signed-in user".
///
/// Today the backend still expects the caller to pass its own `profile_id` on
/// most endpoints, so services read it from here. When the backend starts
/// deriving the user from the JWT, this is the one place that changes - the
/// call sites just stop passing the id.
class CurrentUser {
  CurrentUser._();

  /// The signed-in profile id, or `null` if nobody is logged in.
  static Future<String?> id() => SecureStorage.getProfileId();

  /// The signed-in profile id. Throws [StateError] if nobody is logged in -
  /// use this in flows that are only reachable while authenticated.
  static Future<String> requireId() async {
    final value = await SecureStorage.getProfileId();
    if (value == null || value.isEmpty) {
      throw StateError('CurrentUser.requireId() called while signed out');
    }
    return value;
  }
}
