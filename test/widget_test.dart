import 'package:flutter_test/flutter_test.dart';

import 'package:qrcheck/main.dart';

void main() {
  test('App widget can be instantiated', () {
    const app = QrCheckInApp();
    expect(app, isNotNull);
  });
}
