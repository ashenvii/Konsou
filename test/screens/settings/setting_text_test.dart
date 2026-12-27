import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/appearance_setting.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/screens/settings/setting_text.dart';
import 'package:konsou/screens/settings/settings_parts.dart';

void main() {
  final parts = listSettingsParts(
    phone: false,
    account: (status: const SyncStatus(SyncPhase.synced), signingIn: false),
    now: DateTime(2026, 12, 22),
    canSave: true,
    keepsCovers: true,
    update: null,
    appearance: const AppearanceSetting(picked: Appearance.auto),
  );
  List<String> found(String typed) => [
    for (final part in filterSettings(parts, typed))
      for (final entry in part.rows) entry.text.name,
  ];

  test('nothing typed leaves every part', () {
    expect(filterSettings(parts, '  '), hasLength(parts.length));
  });

  for (final (typed, name) in [
    ('import', 'Import a list'),
    ('EXPORT xml', 'Export for MyAnimeList'),
    ('ctrl+k', 'Keyboard shortcuts'),
    ('language', 'Title names'),
    ('log out', 'Google Drive'),
    ('reset', 'Delete library'),
    ('restore', 'Restore an earlier version'),
    ('go back', 'Restore an earlier version'),
    ('rollback', 'Restore an earlier version'),
    ('copy', 'Restore an earlier version'),
    ('sign in', 'Synced'),
    ('dark mode', 'Theme'),
    ('light', 'Theme'),
    ('night', 'Dark from'),
    ('login', 'Synced'),
  ]) {
    test('"$typed" finds "$name"', () => expect(found(typed), contains(name)));
  }

  test('a part is found by its name, with all its rows', () {
    expect(found('about'), hasLength(greaterThanOrEqualTo(5)));
  });

  test('every word typed has to be there', () {
    expect(found('import zzz'), isEmpty);
  });

  test('what was typed is marked in the text, whatever its case', () {
    expect(splitFound('Title names', 'NAME tit'), [
      (text: 'Tit', found: true),
      (text: 'le ', found: false),
      (text: 'name', found: true),
      (text: 's', found: false),
    ]);
    expect(splitFound('a (b', '('), [
      (text: 'a ', found: false),
      (text: '(', found: true),
      (text: 'b', found: false),
    ]);
  });
}
