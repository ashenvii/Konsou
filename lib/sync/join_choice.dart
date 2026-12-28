import 'dart:convert';

import '../data/record_database.dart';

// stays on this device: not in syncedSettings
const _joinKey = 'sync.join';

/// How the list here meets the one in Drive at the first sync after a
/// sign-in: whether Drive's takes its place, and whether titles of the old
/// app's list that were removed since come back.
typedef JoinChoice = ({bool takeDrives, bool bringBack});

/// Keeps [choice] until a sync with [email]'s Drive has carried it out, so a
/// lost connection and a restart do not turn it into an ordinary merge.
Future<void> saveJoinChoice(
  RecordDatabase record,
  String email,
  JoinChoice choice,
) => record.writeSetting(
  _joinKey,
  jsonEncode({
    'email': email,
    'take_drives': choice.takeDrives,
    'bring_back': choice.bringBack,
  }),
  0,
);

/// The choice waiting for a sync with [email]'s Drive. One made for another
/// account does not count.
Future<JoinChoice?> readJoinChoice(RecordDatabase record, String email) async {
  final saved = await record.readSetting(_joinKey);
  if (saved == null) return null;
  final choice = jsonDecode(saved) as Map<String, dynamic>;
  if (choice['email'] != email) return null;
  return (
    takeDrives: choice['take_drives'] as bool,
    bringBack: choice['bring_back'] as bool,
  );
}

/// Forgets what [saveJoinChoice] kept.
Future<void> removeJoinChoice(RecordDatabase record) => (record.delete(
  record.setting,
)..where((setting) => setting.key.equals(_joinKey))).go();
