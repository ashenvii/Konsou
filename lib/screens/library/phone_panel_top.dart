import 'package:flutter/widgets.dart';

import '../../components/phone_window.dart';
import '../../components/solid_icon_button.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';

/// What only a phone's quick panel has in its top, beside the title's picture
/// and words: the small cover, the line that says where you are, and the X.
typedef PhonePanelParts = ({Widget cover, Widget where, VoidCallback onClose});

/// The top of a phone's quick panel: the title's [picture] behind it, gone
/// into the panel's fill over the episode, and on it the small cover beside
/// the title's [words] with where you are under them.
class PhonePanelTop extends StatelessWidget {
  const PhonePanelTop({
    super.key,
    required this.picture,
    required this.words,
    required this.parts,
  });

  /// Null for a title with no page, or one Streamer mode hides, whose top is as
  /// low as its words.
  final Widget? picture;
  final Widget words;
  final PhonePanelParts parts;

  // how much of the picture shows over the cover, upright
  static const _overCover = 3 * Tokens.space5 + Tokens.space2;

  /// How wide the picture is, whatever the text's size.
  static const artWidth = Tokens.titlePanelTop;

  /// How wide the small cover is.
  static double coverWidthOf(BuildContext context) => isPhoneOnSide(context)
      ? Tokens.listCoverWidth
      : Tokens.rankCoverPhoneWidth;

  @override
  Widget build(BuildContext context) {
    final picture = this.picture;
    final side = isPhoneOnSide(context);
    final where = parts.where;
    final head = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ClipRRect(borderRadius: Tokens.coverCorners, child: parts.cover),
        const SizedBox(width: Tokens.space3),
        Expanded(
          child: side
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [words, where],
                )
              : words,
        ),
      ],
    );
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              children: [
                if (picture != null) ...[
                  // what the light beside it falls into
                  Positioned.fill(child: ColoredBox(color: Tokens.ground)),
                  Positioned.fill(child: picture),
                ],
                Padding(
                  padding: EdgeInsets.only(
                    left: Tokens.space4,
                    // a phone on its side has no height to spare
                    top: side
                        ? Tokens.space4
                        : picture == null
                        ? Tokens.space5
                        : MediaQuery.textScalerOf(context).scale(_overCover),
                    right: picture == null
                        // clear of the X
                        ? Tokens.touchTarget + Tokens.space4
                        // on its side there is no fade over a name's first
                        // line, so it ends where the picture is still faint
                        : side
                        ? artWidth - Tokens.touchTarget
                        : Tokens.space4,
                    bottom: side ? Tokens.space1 : Tokens.space2,
                  ),
                  child: head,
                ),
              ],
            ),
            if (!side)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Tokens.space4,
                  0,
                  Tokens.space4,
                  Tokens.space2,
                ),
                child: where,
              ),
          ],
        ),
        Positioned(
          top: Tokens.space2,
          right: Tokens.space2,
          child: SolidIconButton(
            icon: AppIcons.close,
            label: 'Close',
            onPressed: parts.onClose,
          ),
        ),
      ],
    );
  }
}
