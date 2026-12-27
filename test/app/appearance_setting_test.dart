import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/appearance_setting.dart';
import 'package:konsou/design/palette.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Palette at(
    AppearanceSetting setting,
    int hour, {
    int minute = 0,
    bool light = false,
  }) => setting.paletteAt(
    DateTime(2026, 12, 27, hour, minute),
    deviceIsLight: light,
  );

  test('dark and white stay what they are at any hour', () {
    for (final hour in [3, 12, 22]) {
      expect(at(const AppearanceSetting(), hour, light: true), Palette.dark);
      expect(
        at(const AppearanceSetting(picked: Appearance.white), hour),
        Palette.white,
      );
    }
  });

  test('auto is white from the first hour up to the second', () {
    const auto = AppearanceSetting(picked: Appearance.auto);
    expect(at(auto, 6, minute: 59), Palette.dark);
    expect(at(auto, 7), Palette.white);
    expect(at(auto, 18, minute: 59), Palette.white);
    expect(at(auto, 19), Palette.dark);
  });

  test('white can run past midnight', () {
    const auto = AppearanceSetting(
      picked: Appearance.auto,
      whiteFrom: 20,
      darkFrom: 4,
    );
    expect(at(auto, 23), Palette.white);
    expect(at(auto, 3), Palette.white);
    expect(at(auto, 4), Palette.dark);
    expect(at(auto, 19), Palette.dark);
  });

  test('auto by device goes by the device alone', () {
    const auto = AppearanceSetting(
      picked: Appearance.auto,
      autoBy: AutoBy.device,
    );
    expect(at(auto, 12), Palette.dark);
    expect(at(auto, 2, light: true), Palette.white);
  });

  test('the next change is the hour that comes first', () {
    const auto = AppearanceSetting(picked: Appearance.auto);
    expect(
      auto.nextChange(DateTime(2026, 12, 27, 3)),
      DateTime(2026, 12, 27, 7),
    );
    expect(
      auto.nextChange(DateTime(2026, 12, 27, 7)),
      DateTime(2026, 12, 27, 19),
    );
    expect(
      auto.nextChange(DateTime(2026, 12, 31, 19)),
      DateTime(2027, 1, 1, 7),
    );
  });

  test('nothing changes by itself unless auto goes by time', () {
    final now = DateTime(2026, 12, 27, 3);
    expect(const AppearanceSetting().nextChange(now), isNull);
    expect(
      const AppearanceSetting(
        picked: Appearance.auto,
        autoBy: AutoBy.device,
      ).nextChange(now),
      isNull,
    );
  });

  group('saved', () {
    test('it starts dark, with auto by time from 7 to 19', () async {
      SharedPreferences.setMockInitialValues({});
      final read = await readAppearance();
      expect(read.picked, Appearance.dark);
      expect(read.autoBy, AutoBy.time);
      expect((read.whiteFrom, read.darkFrom), (7, 19));
    });

    test('it comes back as it was saved', () async {
      SharedPreferences.setMockInitialValues({});
      const setting = AppearanceSetting(
        picked: Appearance.auto,
        autoBy: AutoBy.device,
        whiteFrom: 9,
        darkFrom: 22,
      );
      await saveAppearance(setting);
      expect(await readAppearance(), setting);
    });

    test('hours that make no sense are left out', () async {
      for (final (white, dark) in [(8, 8), (-1, 5), (3, 24)]) {
        SharedPreferences.setMockInitialValues({
          'appearance.picked': 'white',
          'appearance.whiteFrom': white,
          'appearance.darkFrom': dark,
        });
        final read = await readAppearance();
        expect(read.picked, Appearance.white);
        expect((read.whiteFrom, read.darkFrom), (7, 19));
      }
    });
  });
}
