import 'package:shared_preferences/shared_preferences.dart';

import '../design/palette.dart';
import 'saved_choice.dart';

/// Which colors the app is in: one palette for good, or Auto.
enum Appearance { dark, white, auto }

/// What Auto goes by.
enum AutoBy { time, device }

/// What was chosen for the app's colors on this device.
class AppearanceSetting {
  const AppearanceSetting({
    this.picked = Appearance.dark,
    this.autoBy = AutoBy.time,
    this.whiteFrom = 7,
    this.darkFrom = 19,
  });

  final Appearance picked;
  final AutoBy autoBy;

  /// The hours of the day the colors change at, while Auto goes by time.
  final int whiteFrom;
  final int darkFrom;

  bool get goesByTime => picked == Appearance.auto && autoBy == AutoBy.time;
  bool get goesByDevice => picked == Appearance.auto && autoBy == AutoBy.device;

  AppearanceSetting copyWith({
    Appearance? picked,
    AutoBy? autoBy,
    int? whiteFrom,
    int? darkFrom,
  }) => AppearanceSetting(
    picked: picked ?? this.picked,
    autoBy: autoBy ?? this.autoBy,
    whiteFrom: whiteFrom ?? this.whiteFrom,
    darkFrom: darkFrom ?? this.darkFrom,
  );

  /// The colors at [now], on a device that is itself set to light or not.
  Palette paletteAt(DateTime now, {required bool deviceIsLight}) {
    final white = switch (picked) {
      Appearance.dark => false,
      Appearance.white => true,
      Appearance.auto => switch (autoBy) {
        AutoBy.device => deviceIsLight,
        // white may run past midnight, for whoever is up at night
        AutoBy.time =>
          whiteFrom < darkFrom
              ? now.hour >= whiteFrom && now.hour < darkFrom
              : now.hour >= whiteFrom || now.hour < darkFrom,
      },
    };
    return white ? Palette.white : Palette.dark;
  }

  /// When the time of day changes them next, null when it never does.
  DateTime? nextChange(DateTime now) {
    if (!goesByTime) return null;
    DateTime next(int hour) {
      final today = DateTime(now.year, now.month, now.day, hour);
      return today.isAfter(now)
          ? today
          : DateTime(now.year, now.month, now.day + 1, hour);
    }

    final white = next(whiteFrom);
    final dark = next(darkFrom);
    return white.isBefore(dark) ? white : dark;
  }

  @override
  bool operator ==(Object other) =>
      other is AppearanceSetting &&
      other.picked == picked &&
      other.autoBy == autoBy &&
      other.whiteFrom == whiteFrom &&
      other.darkFrom == darkFrom;

  @override
  int get hashCode => Object.hash(picked, autoBy, whiteFrom, darkFrom);
}

const _pickedKey = 'appearance.picked';
const _autoByKey = 'appearance.autoBy';
const _whiteFromKey = 'appearance.whiteFrom';
const _darkFromKey = 'appearance.darkFrom';

/// The colors this device was set to, Dark when it never was.
Future<AppearanceSetting> readAppearance() async {
  const start = AppearanceSetting();
  final read = start.copyWith(
    picked: await readChoice(_pickedKey, Appearance.values, start.picked),
    autoBy: await readChoice(_autoByKey, AutoBy.values, start.autoBy),
  );
  try {
    final kept = await SharedPreferences.getInstance();
    final white = kept.getInt(_whiteFromKey);
    final dark = kept.getInt(_darkFromKey);
    if (white == null || dark == null || white == dark) return read;
    if ([white, dark].any((hour) => hour < 0 || hour > 23)) return read;
    return read.copyWith(whiteFrom: white, darkFrom: dark);
  } on Exception {
    return read;
  }
}

/// Keeps [setting] on this device.
Future<void> saveAppearance(AppearanceSetting setting) async {
  await saveChoice(_pickedKey, setting.picked);
  await saveChoice(_autoByKey, setting.autoBy);
  try {
    final kept = await SharedPreferences.getInstance();
    await kept.setInt(_whiteFromKey, setting.whiteFrom);
    await kept.setInt(_darkFromKey, setting.darkFrom);
  } on Exception {
    // not remembered, but it still applies
  }
}
