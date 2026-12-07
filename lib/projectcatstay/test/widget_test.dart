import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('CatStay runner bundles the app logo', (tester) async {
    final logo = await rootBundle.load(
      'packages/catstay/assets/images/branding/catstay_logo.png',
    );

    expect(logo.lengthInBytes, greaterThan(0));
  });
}
