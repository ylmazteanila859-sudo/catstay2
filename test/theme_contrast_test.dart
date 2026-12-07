import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:catstay/core/theme.dart';

void main() {
  testWidgets('light-mode input hints remain readable on white fields', (
    tester,
  ) async {
    final hint = buildTheme(Brightness.light)
        .inputDecorationTheme
        .hintStyle!
        .color!;
    final onWhite = Color.alphaBlend(hint, Colors.white);
    final contrastRatio = 1.05 / (onWhite.computeLuminance() + 0.05);

    expect(contrastRatio, greaterThanOrEqualTo(4.5));
  });
}
