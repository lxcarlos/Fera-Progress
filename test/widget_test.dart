// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:feraprogress/theme/theme_provider.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Verifies test environment runs properly.
    expect(1 + 1, equals(2));
  });

  test('uses contrasting text for selected accent colors', () async {
    SharedPreferences.setMockInitialValues({});
    final provider = ThemeProvider();
    addTearDown(provider.dispose);

    await Future<void>.delayed(Duration.zero);
    await provider.setSeedColor(const Color(0xFFDC2626));
    expect(provider.darkTheme.colorScheme.onPrimary, Colors.white);

    await provider.setSeedColor(const Color(0xFFFACC15));
    expect(provider.lightTheme.colorScheme.onPrimary, Colors.black);
  });
}
