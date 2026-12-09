import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/theme/app_palette.dart';

void main() {
  testWidgets('AppPalette returns dark shimmer colors when dark mode', (
    WidgetTester tester,
  ) async {
    late Color shimmerBase;
    late Color shimmerHighlight;
    late Color shimmerContent;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Builder(
          builder: (context) {
            shimmerBase = context.appPalette.shimmerBase;
            shimmerHighlight = context.appPalette.shimmerHighlight;
            shimmerContent = context.appPalette.shimmerContent;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(shimmerBase, equals(Colors.grey.shade800));
    expect(shimmerHighlight, equals(Colors.grey.shade700));
    expect(shimmerContent, equals(Colors.white));
  });

  testWidgets('AppPalette returns light shimmer colors when light mode', (
    WidgetTester tester,
  ) async {
    late Color shimmerBase;
    late Color shimmerContent;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        home: Builder(
          builder: (context) {
            shimmerBase = context.appPalette.shimmerBase;
            shimmerContent = context.appPalette.shimmerContent;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(shimmerBase, isNot(equals(Colors.grey.shade800)));
    expect(shimmerContent, equals(Colors.white));
  });
}
