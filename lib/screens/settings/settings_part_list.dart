import 'package:flutter/widgets.dart';

import '../../components/word_icon.dart';
import '../../app/sync_account.dart';
import '../../components/section_frame.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import 'setting_text.dart';
import '../../app/open_settings.dart' show syncPartLabel;
import 'settings_parts.dart';
import 'settings_press_row.dart';
import 'sync_words.dart';

/// The parts of Settings on a phone, a row each in one frame that opens the
/// part's own page. Sync says how it stands, at [phase].
class SettingsPartList extends StatelessWidget {
  const SettingsPartList({
    super.key,
    required this.parts,
    required this.phase,
    required this.onOpen,
  });

  final List<SettingsPart> parts;
  final SyncPhase? phase;

  /// Told the name of the part pressed.
  final ValueChanged<String> onOpen;

  Widget _row(SettingsPart part) {
    final sync = part.label == syncPartLabel;
    return SettingsPressRow(
      text: SettingText(
        part.label,
        description: sync ? formatSyncPhase(phase) : null,
      ),
      icon: part.icon,
      mark: sync ? buildSyncLamp(phase) : null,
      onPressed: () => onOpen(part.label),
      end: (lit) => WordIcon(
        AppIcons.chevronRight,
        color: lit ? Tokens.ink : Tokens.inkMuted,
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      SectionFrame(rows: [for (final part in parts) _row(part)]);
}
