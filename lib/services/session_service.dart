import 'package:shared_preferences/shared_preferences.dart';

/// Keeps people logged in after they close the app, for [maxAge] after their last login.
/// (Firebase itself keeps the account signed in; this adds the 15-day limit.)
class SessionService {
  static const _key = 'loginAt';
  static const maxAge = Duration(days: 15);
  static const storageTimeout = Duration(seconds: 3);

  static Future<void> markLogin() async {
    final p = await SharedPreferences.getInstance().timeout(storageTimeout);
    await p
        .setInt(_key, DateTime.now().millisecondsSinceEpoch)
        .timeout(storageTimeout);
  }

  static Future<void> clear() async {
    final p = await SharedPreferences.getInstance().timeout(storageTimeout);
    await p.remove(_key).timeout(storageTimeout);
  }

  /// True while the saved login is still fresh.
  static Future<bool> isValid() async {
    final p = await SharedPreferences.getInstance().timeout(storageTimeout);
    final t = p.getInt(_key);
    if (t == null) {
      await markLogin(); // account that was signed in before this feature existed
      return true;
    }

    final lastLogin = DateTime.fromMillisecondsSinceEpoch(t);
    final elapsed = DateTime.now().difference(lastLogin);

    if (elapsed.isNegative) {
      await markLogin();
      return true;
    }

    if (elapsed >= maxAge) {
      await clear();
      return false;
    }

    return true;
  }
}
