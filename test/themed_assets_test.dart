import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the theme-aware illustration convention (Constant.themedSvg):
/// assets/svg/illustrations/light and /dark must hold the SAME filenames, and
/// each name's light+dark pair must share a viewBox so the same render width
/// produces the same size in both themes. Fails the build if either drifts.
void main() {
  final light = Directory('assets/svg/illustrations/light');
  final dark = Directory('assets/svg/illustrations/dark');

  Set<String> svgNames(Directory d) => d
      .listSync()
      .whereType<File>()
      .map((f) => f.uri.pathSegments.last)
      .where((n) => n.endsWith('.svg'))
      .toSet();

  String? viewBox(File f) {
    final m = RegExp(r'viewBox="([^"]*)"').firstMatch(f.readAsStringSync());
    return m?.group(1);
  }

  test('light and dark folders hold the same illustration names', () {
    final l = svgNames(light);
    final d = svgNames(dark);
    expect(l.difference(d), isEmpty, reason: 'missing dark twin: ${l.difference(d)}');
    expect(d.difference(l), isEmpty, reason: 'missing light twin: ${d.difference(l)}');
  });

  test('each light/dark pair shares a viewBox', () {
    for (final name in svgNames(light)) {
      final lv = viewBox(File('${light.path}/$name'));
      final dv = viewBox(File('${dark.path}/$name'));
      expect(dv, lv, reason: '$name viewBox differs (light=$lv dark=$dv)');
    }
  });
}
