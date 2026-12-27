import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/appearance_choice.dart';
import '../../app/links.dart';
import '../../app/settings_providers.dart';
import '../../app/sync_account.dart';
import '../../app/update_providers.dart';
import '../../components/app_button.dart';
import '../../components/key_cap.dart';
import '../../components/search_side.dart';
import '../../components/touch_target.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../icons/icon_def.dart';
import 'auto_theme_row.dart';
import 'backup_row.dart';
import 'copies_row.dart';
import 'covers_row.dart';
import 'data_link_row.dart';
import 'delete_row.dart';
import 'export_row.dart';
import 'google_drive_row.dart';
import 'import_row.dart';
import 'log_row.dart';
import 'other_device_row.dart';
import 'setting_text.dart';
import 'settings_link_row.dart';
import 'settings_switch_row.dart';
import 'search_side_row.dart';
import 'shortcuts_row.dart';
import 'sync_row.dart';
import 'sync_words.dart';
import 'theme_hour_row.dart';
import 'theme_row.dart';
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
  description: 'Hides the names, covers and descriptions of adult titles.',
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

/// The name of the part about sync.
const syncPartLabel = 'Sync';

/// The name of the part with the app's colors.
const appearancePartLabel = 'Appearance';

/// The name of the part with import, export and copies.
const dataPartLabel = 'Your data';

/// The name of the part about the app itself.
const aboutPartLabel = 'About';

// the picture of a key that does nothing here
Widget _key(String label) =>
    AppButton(label: label, kind: ButtonKind.secondary, onPressed: () {});

/// Every setting there is to show, in the page's order. [phone] is the narrow
/// page; a setting that does nothing on this device is greyed and says which
/// one it is for.
List<SettingsPart> listSettingsParts({
  required bool phone,
  required SyncAccountState? account,
  required DateTime now,
  required bool canSave,
  required bool keepsCovers,
  required UpdateStatus? update,
  required AppearanceSetting appearance,
}) => [
  (
    label: syncPartLabel,
    icon: AppIcons.sync,
    rows: [
      (text: describeSync(account, now), row: SyncRow(phone: phone)),
      if (isSignedIn(account))
        (text: GoogleDriveRow.text, row: const GoogleDriveRow()),
      // a phone shows one part at a time, and import is looked for here too
      if (phone && TouchTarget.active)
        (text: DataLinkRow.text, row: const DataLinkRow()),
    ],
  ),
  (
    label: appearancePartLabel,
    icon: AppIcons.contrast,
    rows: [
      (text: ThemeRow.text, row: ThemeRow(phone: phone)),
      if (appearance.picked == Appearance.auto)
        (text: AutoThemeRow.text, row: AutoThemeRow(phone: phone)),
      if (appearance.goesByTime) ...[
        (text: ThemeHourRow.whiteText, row: const ThemeHourRow.white()),
        (text: ThemeHourRow.darkText, row: const ThemeHourRow.dark()),
      ],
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
    label: dataPartLabel,
    icon: AppIcons.data,
    rows: [
      (text: ImportRow.text, row: ImportRow(phone: phone)),
      (
        text: ExportRow.text,
        row: canSave
            ? ExportRow(phone: phone)
            : OtherDeviceRow.desktop(
                ExportRow.text,
                control: _key(ExportRow.action),
              ),
      ),
      (
        text: BackupRow.text,
        row: canSave
            ? const BackupRow()
            : OtherDeviceRow.desktop(
                BackupRow.text,
                control: _key(BackupRow.action),
              ),
      ),
      (text: CopiesRow.text, row: CopiesRow(phone: phone)),
      if (keepsCovers) (text: CoversRow.text, row: const CoversRow()),
      (text: DeleteRow.text, row: const DeleteRow()),
    ],
  ),
  // a narrow window has no keyboard list and no search key to place
  if (TouchTarget.active || !phone)
    (
      label: 'Controls',
      icon: AppIcons.sliders,
      rows: [
        (
          text: SearchSideRow.text,
          row: TouchTarget.active
              ? const SearchSideRow()
              : OtherDeviceRow.mobile(
                  SearchSideRow.text,
                  control: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: Tokens.space3,
                    children: SearchSideRow.buildKeys(SearchSide.right, (_) {}),
                  ),
                ),
        ),
        (
          text: ShortcutsRow.text,
          row: TouchTarget.active
              ? OtherDeviceRow.desktop(
                  ShortcutsRow.text,
                  control: const KeyCaps('Ctrl+K'),
                )
              : const ShortcutsRow(),
        ),
      ],
    ),
  (
    label: aboutPartLabel,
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

/// Reads what [listSettingsParts] needs on this device, and lists the parts
/// once the width of the page is known.
List<SettingsPart> Function({required bool phone}) readSettingsParts(
  WidgetRef ref,
) {
  final account = ref.watch(syncAccountProvider);
  final canSave = ref.watch(canSaveFilesProvider);
  final update = ref.watch(appUpdateProvider);
  final appearance = ref.watch(appearanceChoiceProvider);
  final keepsCovers = ref.watch(
    coversSizeProvider.select((size) => size.value != null),
  );
  return ({required phone}) => listSettingsParts(
    phone: phone,
    account: account,
    now: clock.now(),
    canSave: canSave,
    keepsCovers: keepsCovers,
    update: update,
    appearance: appearance,
  );
}

/// The one of [parts] named [label], null when there is none.
SettingsPart? findSettingsPart(List<SettingsPart> parts, String? label) =>
    parts.where((part) => part.label == label).firstOrNull;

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
