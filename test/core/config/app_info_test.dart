import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/config/app_info.dart';

void main() {
  test('nama aplikasi adalah Nyayur', () {
    expect(AppInfo.name, 'Nyayur');
  });

  test('versi AppInfo sama dengan version di pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match =
        RegExp(r'^version:\s*([^+\s]+)', multiLine: true).firstMatch(pubspec);

    expect(match, isNotNull);
    expect(AppInfo.version, match!.group(1));
  });
}
