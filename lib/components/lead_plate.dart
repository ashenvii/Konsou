import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cover_image.dart';
import 'edged_plate.dart';
import 'page_frame.dart';
import 'phone_window.dart';

/// The plate of the one title that leads a page: its cover, words and keys over
/// a faint picture of itself.
class LeadPlate extends StatelessWidget {
  const LeadPlate({
    super.key,
    required this.cover,
    required this.words,
    this.keys,
    this.behind,
    this.keysBeside = false,
    this.foot,
  });

  /// [coverWidthOf] wide.
  final Widget cover;
  final Widget words;
  final Widget? keys;
  final Widget? behind;

  /// Whether the keys stand under the words however narrow it is, rather than
  /// under the cover.
  final bool keysBeside;

  /// Under all the rest, as wide as the plate.
  final Widget? foot;

  // with this much room the keys stand under the words, beside the cover
  static const _wide = 480.0;

  // the least the words need beside the cover, with ordinary text
  static const _wordRoom = 140.0;

  static double _padding(BuildContext context) =>
      isPhone(context) ? Tokens.space4 : Tokens.space5;

  static double coverWidthOf(BuildContext context) =>
      isPhone(context) ? Tokens.leadCoverPhoneWidth : Tokens.leadCoverWidth;

  static TextStyle nameStyle({required bool small}) => small
      ? AppText.heading.wrapped
      : AppText.label(Tokens.ink, bold: true, size: Tokens.text5).wrapped;

  /// Where the cover lies in [item], the whole of it.
  static Rect findCover(BuildContext context, Rect item) {
    final padding = _padding(context);
    final width = coverWidthOf(context);
    return Rect.fromLTWH(
      item.left + PageFrame.edge + padding,
      item.top + padding,
      width,
      CoverImage.heightFor(width),
    );
  }

  @override
  Widget build(BuildContext context) {
    final coverWidth = coverWidthOf(context);
    final padding = _padding(context);
    final keys = this.keys;
    return Padding(
      padding: PageFrame.content,
      child: EdgedPlate(
        fill: Tokens.panelFill,
        child: Stack(
          children: [
            if (behind case final behind?) Positioned.fill(child: behind),
            Padding(
              padding: EdgeInsets.all(padding),
              child: LayoutBuilder(
                builder: (context, room) {
                  // with large text the words go under the cover, or a name
                  // breaks inside a word
                  if (room.maxWidth - coverWidth <
                      MediaQuery.textScalerOf(context).scale(_wordRoom)) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Tokens.space4,
                      children: [cover, words, ?keys, ?foot],
                    );
                  }
                  final beside = keysBeside || room.maxWidth >= _wide;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Tokens.space4,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: padding,
                        children: [
                          cover,
                          Expanded(
                            // as tall as the cover, so another title moves
                            // nothing under it
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: CoverImage.heightFor(coverWidth),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                spacing: Tokens.space4,
                                children: [words, if (beside) ?keys],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (!beside) ?keys,
                      ?foot,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
