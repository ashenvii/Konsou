import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/design/palette.dart';

/// What the Windows runner shows before the app gives it its colors.
void main() {
  int read(String file, String name) {
    final set = RegExp('$name = RGB\\(0x(\\w\\w), 0x(\\w\\w), 0x(\\w\\w)\\)')
        .firstMatch(File('windows/runner/$file').readAsStringSync())!;
    return int.parse('${set[1]}${set[2]}${set[3]}', radix: 16);
  }

  test("the runner's edge line is Dark's line grey", () {
    expect(
      read('win32_window.h', 'edge_color_'),
      Palette.dark.line.toARGB32() & 0xFFFFFF,
    );
  });

  test("the runner's ground is Dark's", () {
    expect(
      read('win32_window.cpp', 'kGroundColor'),
      Palette.dark.ground.toARGB32() & 0xFFFFFF,
    );
  });
}
