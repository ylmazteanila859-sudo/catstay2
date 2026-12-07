import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:catstay/services/session_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  test('fresh sessions stay valid', () async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setInt(
      'loginAt',
      DateTime.now().subtract(const Duration(days: 14)).millisecondsSinceEpoch,
    );

    expect(await SessionService.isValid(), isTrue);
    expect(
      (await SharedPreferences.getInstance()).getInt('loginAt'),
      isNotNull,
    );
  });

  test('markLogin saves the current login timestamp', () async {
    await SessionService.markLogin();

    expect(
      (await SharedPreferences.getInstance()).getInt('loginAt'),
      isNotNull,
    );
  });

  test('expired sessions are rejected at the 15-day cutoff', () async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setInt(
      'loginAt',
      DateTime.now().subtract(SessionService.maxAge).millisecondsSinceEpoch,
    );

    expect(await SessionService.isValid(), isFalse);
    expect((await SharedPreferences.getInstance()).getInt('loginAt'), isNull);
  });
}
