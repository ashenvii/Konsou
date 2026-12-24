import 'package:flutter/widgets.dart';

import '../../app/links.dart';
import '../../app/settings_providers.dart';
import '../../app/sync_account.dart';
import '../../app/update_providers.dart';
import '../../icons/app_icons.dart';
import '../../icons/icon_def.dart';
import 'backup_row.dart';
import 'copies_row.dart';
import 'covers_row.dart';
import 'delete_row.dart';
import 'export_row.dart';
import 'google_drive_row.dart';
import 'import_row.dart';
import 'log_row.dart';
import 'setting_text.dart';
import 'settings_link_row.dart';
import 'settings_switch_row.dart';
import 'shortcuts_row.dart';
import 'sync_row.dart';
import 'sync_words.dart';
import 'title_names_row.dart';
import 'update_row.dart';
import 'version_row.dart';

/// One part of the page: its name, its icon, and each row with the words the
/// search finds it by.
typedef SettingsPart = ({
  String label,
  IconDef icon,
  List<({SettingText text, Widget row})> rows,
});

const _markEarlier = SettingText(
  'Finishing a season marks the earlier ones too',
  description: 'Without asking you each time. You can undo it.',
  words: 'auto automatic previous completed',
);
const _streamer = SettingText(
  'Streamer mode',
  description: 'Hides covers and descriptions of adult titles.',
  words: 'nsfw adult screen share hide',
);
const _whatsNew = SettingText(
  "What's new",
  description: 'What changed in each version.',
  words: 'release notes changes update',
);
const _report = SettingText(
  'Report a problem',
  description: 'Opens a page where you can say what went wrong.',
  words: 'bug help support contact feedback',
);
const _privacy = SettingText(
  'Privacy policy',
  description: 'What Konsou keeps, and where.',
  words: 'terms data legal',
);

/// Every setting there is to show, in the page's order. A phone has no
/// keyboard shortcuts.
List<SettingsPart> listSettingsParts({
  required bool phone,
  required SyncAccountState? account,
  required DateTime now,
  required bool canSave,
  required bool keepsCovers,
  required UpdateStatus? update,
}) => [
  (
    label: 'Sync',
    icon: AppIcons.sync,
    rows: [
      (text: describeSync(account, now), row: SyncRow(phone: phone)),
      if (isSignedIn(account))
        (text: GoogleDriveRow.text, row: const GoogleDriveRow()),
    ],
  ),
  (
    label: 'Library',
    icon: AppIcons.library,
    rows: [
      (text: TitleNamesRow.text, row: TitleNamesRow(phone: phone)),
      (
        text: _markEarlier,
        row: const SettingsSwitchRow(
          text: _markEarlier,
          settingKey: autoMarkEarlierKey,
        ),
      ),
      (
        text: _streamer,
        row: const SettingsSwitchRow(
          text: _streamer,
          settingKey: streamerModeKey,
        ),
      ),
    ],
  ),
  (
    label: 'Your data',
    icon: AppIcons.data,
    rows: [
      (text: ImportRow.text, row: ImportRow(phone: phone)),
      if (canSave) ...[
        (text: ExportRow.text, row: ExportRow(phone: phone)),
        (text: BackupRow.text, row: const BackupRow()),
      ],
      (text: CopiesRow.text, row: CopiesRow(phone: phone)),
      if (keepsCovers) (text: CoversRow.text, row: const CoversRow()),
      (text: DeleteRow.text, row: const DeleteRow()),
    ],
  ),
  if (!phone)
    (
      label: 'Shortcuts',
      icon: AppIcons.keyboard,
      rows: [(text: ShortcutsRow.text, row: const ShortcutsRow())],
    ),
  (
    label: 'About',
    icon: AppIcons.about,
    rows: [
      (text: VersionRow.text, row: const VersionRow()),
      if (update != null)
        (text: describeUpdate(update, now), row: const UpdateRow()),
      (
        text: _whatsNew,
        row: SettingsLinkRow(text: _whatsNew, page: Links.releases),
      ),
      (text: _report, row: SettingsLinkRow(text: _report, page: Links.report)),
      (text: LogRow.text, row: const LogRow()),
      (
        text: _privacy,
        row: SettingsLinkRow(text: _privacy, page: Links.privacy),
      ),
    ],
  ),
];

/// The [parts] with only the rows that [typed] finds, and none left empty.
List<SettingsPart> filterSettings(List<SettingsPart> parts, String typed) => [
  for (final part in parts)
    if ([
          for (final entry in part.rows)
            if (entry.text.matches(typed, part: part.label)) entry,
        ]
        case final rows when rows.isNotEmpty)
      (label: part.label, icon: part.icon, rows: rows),
];
