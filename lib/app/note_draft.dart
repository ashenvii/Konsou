import 'package:shared_preferences/shared_preferences.dart';

String _keyOf(String entryId) => 'noteDraft.$entryId';

/// The note typed for [entryId] and not saved when Konsou closed, null when
/// there is none.
Future<String?> readNoteDraft(String entryId) async {
  try {
    return (await SharedPreferences.getInstance()).getString(_keyOf(entryId));
  } on Exception {
    return null;
  }
}

/// Keeps [text], a note still being typed for [entryId], on this device.
Future<void> saveNoteDraft(String entryId, String text) async {
  try {
    final saved = await SharedPreferences.getInstance();
    await saved.setString(_keyOf(entryId), text);
  } on Exception {
    // not kept, but it is still in the sheet
  }
}

/// Forgets the draft for [entryId]: its note was saved or thrown away.
Future<void> removeNoteDraft(String entryId) async {
  try {
    final saved = await SharedPreferences.getInstance();
    if (saved.containsKey(_keyOf(entryId))) await saved.remove(_keyOf(entryId));
  } on Exception {
    // it comes back once more, and can be discarded then
  }
}
