import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../components/progress_bar.dart';
import '../../components/season_tag.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';

/// How far a Library title is: a bar and the count for one you are partway
/// through, and only its length in quiet words for one finished or not
/// started. A franchise has its season in front.
class TitleProgress extends StatelessWidget {
  const TitleProgress(
    this.row, {
    super.key,
    this.centred = false,
    this.bar = true,
  });

  /// Words with no bar stand in the middle, as under a list's caption.
  final bool centred;

  /// Off where the bar has a line of its own under the numbers.
  final bool bar;

  final LibraryRow row;

  // the numbers keep their size, and shrink only where there is no room for
  // them alone
  Widget _numbers() {
    if (!isUnderway(row)) {
      return CapCenteredText(
        formatLength(row),
        style: AppText.caption(Tokens.inkMuted),
      );
    }
    final count = countLibraryRow(row);
    return Semantics(
      label: '${count.done} of ${count.total} episodes',
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          text: count.done,
          style: AppText.tally(Tokens.ink),
          children: [
            TextSpan(text: ' / ', style: AppText.tally(Tokens.inkMuted)),
            TextSpan(text: count.total),
          ],
        ),
        maxLines: 1,
        softWrap: false,
      ),
    );
  }

  Widget _barAndNumbers(double share, Widget numbers) => LayoutBuilder(
    builder: (context, room) => Row(
      children: [
        Expanded(child: ProgressBar(share, quiet: !row.status.isWatching)),
        const SizedBox(width: Tokens.space2),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: max(0, room.maxWidth - Tokens.space2),
          ),
          child: numbers,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) {
      // a card too narrow for them keeps the numbers alone
      final roomy = room.maxWidth >= Tokens.gridCardNarrowMinWidth / 2;
      final season = roomy ? row.seasonNumber : null;
      final share = bar && roomy && isUnderway(row)
          ? getWatchedShare(row)
          : null;
      final numbers = FittedBox(fit: BoxFit.scaleDown, child: _numbers());
      return Row(
        mainAxisAlignment: centred
            ? MainAxisAlignment.center
            : MainAxisAlignment.start,
        children: [
          if (season != null) ...[
            SeasonTag(season),
            const SizedBox(width: Tokens.besideGap),
          ],
          if (share == null)
            Flexible(child: numbers)
          else
            Expanded(child: _barAndNumbers(share, numbers)),
        ],
      );
    },
  );
}
