import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/shell/placement.dart';
import 'package:konsou/shell/window_memory.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('nothing saved gives null', () async {
    expect(await WindowMemory.load(), isNull);
  });

  test('save then load returns the same values', () async {
    const memory = WindowMemory(
      size: Size(1096, 700),
      position: Offset(231, 106),
      maximized: true,
      scale: 1.5,
    );
    await memory.save();
    final loaded = await WindowMemory.load();
    expect(loaded?.size, const Size(1096, 700));
    expect(loaded?.position, const Offset(231, 106));
    expect(loaded?.maximized, isTrue);
    expect(loaded?.scale, 1.5);
  });

  test('a place saved before the scaling was kept is still read', () async {
    SharedPreferences.setMockInitialValues({
      'window.width': 1000.0,
      'window.height': 700.0,
      'window.x': 100.0,
      'window.y': 40.0,
      'window.maximized': true,
    });
    final loaded = (await WindowMemory.load())!;
    expect(loaded.scale, isNull);
    expect(loaded.maximized, isTrue);
    expect(loaded.toPixels(1.25), const PixelRect(125, 50, 1375, 925));
  });

  test('screen pixels come back as they were at every scaling', () async {
    for (final scale in [1.0, 1.25, 1.5, 1.75]) {
      const rect = PixelRect(2601, -37, 3888, 811);
      await WindowMemory.ofPixels(rect, scale, maximized: false).save();
      expect((await WindowMemory.load())!.toPixels(1), rect);
    }
  });

  test('a partly saved state gives null', () async {
    SharedPreferences.setMockInitialValues({'window.width': 1000.0});
    expect(await WindowMemory.load(), isNull);
  });

  test('a value of the wrong type gives null instead of throwing', () async {
    SharedPreferences.setMockInitialValues({
      'window.width': 'wide',
      'window.height': 700.0,
      'window.x': 10.0,
      'window.y': 10.0,
    });
    expect(await WindowMemory.load(), isNull);
  });

  test('a zero or negative size is ignored', () async {
    SharedPreferences.setMockInitialValues({
      'window.width': 0.0,
      'window.height': -5.0,
      'window.x': 10.0,
      'window.y': 10.0,
    });
    expect(await WindowMemory.load(), isNull);
  });
}
