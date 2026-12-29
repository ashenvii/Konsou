import 'package:shared_preferences/shared_preferences.dart';

/// What this device kept, as [read] takes it, or [fallback] when it cannot be
/// read.
Future<T> readKept<T>(
  T Function(SharedPreferences saved) read,
  T fallback,
) async {
  try {
    return read(await SharedPreferences.getInstance());
  } on Exception {
    return fallback;
  }
}

/// Keeps what [write] writes on this device. Where that fails it is not
/// remembered, but it still applies.
Future<void> saveKept(
  Future<void> Function(SharedPreferences saved) write,
) async {
  try {
    await write(await SharedPreferences.getInstance());
  } on Exception {
    // it applies until the app closes
  }
}

/// The choice of [values] this device kept under [key], [fallback] when none.
Future<T> readChoice<T extends Enum>(String key, List<T> values, T fallback) =>
    readKept(
      (saved) => values.asNameMap()[saved.getString(key)] ?? fallback,
      fallback,
    );

/// Keeps [choice] under [key] on this device.
Future<void> saveChoice(String key, Enum choice) =>
    saveKept((saved) => saved.setString(key, choice.name));
