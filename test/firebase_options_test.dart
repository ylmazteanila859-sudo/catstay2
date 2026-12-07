import 'package:flutter_test/flutter_test.dart';

import 'package:catstay/firebase_options.dart';

void main() {
  test('Firebase options target the CatStay project', () {
    expect(DefaultFirebaseOptions.web.projectId, 'catstay-e38ea');
    expect(DefaultFirebaseOptions.android.projectId, 'catstay-e38ea');
    expect(DefaultFirebaseOptions.ios.projectId, 'catstay-e38ea');
    expect(DefaultFirebaseOptions.windows.projectId, 'catstay-e38ea');
  });
}
