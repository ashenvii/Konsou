import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../components/close_only_guard.dart';
import '../../components/measure_text.dart';
import '../../components/one_line_text.dart';
import '../../components/status_mark.dart';
import '../../components/word_icon.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/entry_status.dart';
import 'panel_status_key.dart';

/// The six statuses in a phone's quick panel, three to a line with the icon
/// over the word. Where the longest word has no room at the text's size they go
/// two to a line and then one, the icon beside the word.
class PhoneStatusKeys extends StatelessWidget {
  const PhoneStatusKeys({
    super.key,
    required this.current,
    required this.onStatus,
  });

  /// The title's status; null for one not on the list, which cannot be watched
  /// again before it is.
  final EntryStatus? current;
  final ValueChanged<EntryStatus> onStatus;

  static const _gap = Tokens.space2;

  static TextStyle _style(Color ink) =>
      AppText.label(ink, size: Tokens.touchChipText);

  // how many stand in a line [width] wide
  static int _countAcross(double width, TextScaler textScaler) {
    final word = EntryStatus.values
        .map(
          (status) => measureText(
            status.label,
            _style(Tokens.ink),
            textScaler: textScaler,
          ).width,
        )
        .reduce((a, b) => a > b ? a : b);
    if ((width - 2 * _gap) / 3 >= word + 2 * Tokens.space1) return 3;
    final beside =
        word + WordIcon.sizeFor(textScaler) + 2 * Tokens.space2 + Tokens.space3;
    return (width - _gap) / 2 >= beside ? 2 : 1;
  }

  Widget _face(EntryStatus status, Color ink, {required bool over}) {
    final icon = WordIcon(StatusMark.iconFor(status), color: ink);
    return Container(
      width: double.infinity,
      padding: over
          ? const EdgeInsets.symmetric(
              horizontal: Tokens.space1,
              vertical: Tokens.space3,
            )
          : const EdgeInsets.fromLTRB(
              Tokens.space3,
              Tokens.space3,
              Tokens.space2,
              Tokens.space3,
            ),
      child: over
          ? Column(
              children: [
                icon,
                const SizedBox(height: Tokens.space2),
                OneLineText(status.label, style: _style(ink)),
              ],
            )
          : Row(
              children: [
                icon,
                const SizedBox(width: Tokens.space2),
                Flexible(
                  child: CapCenteredText(status.label, style: _style(ink)),
                ),
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) => CloseOnlyGuard(
    child: LayoutBuilder(
      builder: (context, room) {
        final across = _countAcross(
          room.maxWidth,
          MediaQuery.textScalerOf(context),
        );
        const all = EntryStatus.values;
        return Column(
          children: [
            for (var first = 0; first < all.length; first += across) ...[
              // the Nekomimi stands on the gap and not on the word over it
              if (first > 0) const SizedBox(height: Tokens.space3),
              Row(
                children: [
                  for (var i = first; i < first + across; i++) ...[
                    if (i > first) const SizedBox(width: _gap),
                    Expanded(
                      child: PanelStatusKey(
                        all[i],
                        current: all[i] == current,
                        onPressed:
                            current == null && all[i] == EntryStatus.rewatching
                            ? null
                            : () => onStatus(all[i]),
                        builder: (ink) => _face(all[i], ink, over: across == 3),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    ),
  );
}
