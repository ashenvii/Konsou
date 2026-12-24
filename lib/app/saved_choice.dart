import 'package:shared_preferences/shared_preferences.dart';

/// The choice of [values] this device kept under [key], [fallback] when none.
Future<T> readChoice<T extends Enum>(
  String key,
  List<T> values,
  T fallback,
) async {
  try {
    final saved = (await SharedPreferences.getInstance()).getString(key);
    return values.asNameMap()[saved] ?? fallback;
  } on Exception {
    return fallback;
  }
}

/// Keeps [choice] under [key] on this device.
Future<void> saveChoice(String key, Enum choice) async {
  try {
    await (await SharedPreferences.getInstance()).setString(key, choice.name);
  } on Exception {
    // not remembered, but it still applies
  }
}
