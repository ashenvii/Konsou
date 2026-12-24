import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/tokens.dart';

void main() {
  test("the Windows runner's edge line is the app's line grey", () {
    final runner = File('windows/runner/win32_window.cpp').readAsStringSync();
    final set = RegExp(r'kEdgeColor = RGB\(0x(\w\w), 0x(\w\w), 0x(\w\w)\)')
        .firstMatch(runner)!;
    final rgb = int.parse('${set[1]}${set[2]}${set[3]}', radix: 16);
    expect(rgb, Tokens.line.toARGB32() & 0xFFFFFF);
  });
}
