import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/cover_backdrop.dart';
import '../../app/cover_view.dart';
import '../../app/discover_providers.dart';
import '../../app/providers.dart';
import '../../components/app_button.dart';
import '../../components/cover_image.dart';
import '../../components/edged_plate.dart';
import '../../components/mal_score_line.dart';
import '../../components/page_frame.dart';
import '../../components/phone_window.dart';
import '../../components/pressable.dart';
import '../../components/skeleton_lines.dart';
import '../../components/sweep_button.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/entry_status.dart';
import '../../library/quick_search.dart';
import '../../library/row_labels.dart';
import 'found_title.dart';

/// The one title that leads For you: its cover, what it is and why it is
/// there, over a faint picture of itself, with a key that puts it on the list
/// and one that brings up another.
class LeadTitle extends StatelessWidget {
  const LeadTitle({
    super.key,
    required this.row,
    required this.reason,
    required this.onOpen,
    required this.onSurprise,
  });

  /// Null while the page finds out.
  final QuickRow? row;
  final String reason;
  final ValueChanged<QuickRow> onOpen;
  final VoidCallback onSurprise;

  // with this much room the keys stand under the words, beside the cover
  static const _wide = 480.0;

  // the least the words need beside the cover, with ordinary text
  static const _wordRoom = 140.0;

  @override
  Widget build(BuildContext context) {
    final row = this.row;
    final small = isPhone(context);
    final coverWidth = small
        ? Tokens.leadCoverPhoneWidth
        : Tokens.leadCoverWidth;
    Widget lay({
      required Widget cover,
      required Widget words,
      List<Widget> keys = const [],
      Widget? behind,
    }) => Padding(
      padding: const EdgeInsets.fromLTRB(
        PageFrame.edge,
        0,
        PageFrame.edge,
        Tokens.space5,
      ),
      child: EdgedPlate(
        fill: Tokens.panelFill,
        child: Stack(
          children: [
            if (behind != null) Positioned.fill(child: behind),
            Padding(
              padding: EdgeInsets.all(small ? Tokens.space4 : Tokens.space5),
              child: LayoutBuilder(
                builder: (context, room) {
                  final wide = room.maxWidth >= _wide;
                  final row = Wrap(
                    spacing: Tokens.space2,
                    runSpacing: Tokens.space2,
                    children: keys,
                  );
                  // with large text the words go under the cover, or a name
                  // breaks inside a word
                  if (room.maxWidth - coverWidth <
                      MediaQuery.textScalerOf(context).scale(_wordRoom)) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: Tokens.space4,
                      children: [cover, words, row],
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: Tokens.space4,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: small ? Tokens.space4 : Tokens.space5,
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
                                children: [words, if (wide) row],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (!wide) row,
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    if (row == null) {
      return lay(
        cover: CoverImage(width: coverWidth, loading: true),
        words: const SkeletonLines(),
        // the keys' room
        keys: [const SizedBox(height: Tokens.touchTarget)],
      );
    }
    return FoundTitle(
      row: row,
      onOpen: onOpen,
      coverOf: (item) => Rect.fromLTWH(
        item.left + PageFrame.edge + (small ? Tokens.space4 : Tokens.space5),
        item.top + (small ? Tokens.space4 : Tokens.space5),
        coverWidth,
        CoverImage.heightFor(coverWidth),
      ),
      builder: (context, view) => lay(
        behind: CoverBackdrop(malId: row.malId!, pictureUrl: row.pictureUrl),
        cover: Pressable(
          label: 'Open ${view.name}',
          corners: Tokens.coverCorners,
          onPressed: () => onOpen(row),
          builder: (context, state) => ClipRRect(
            borderRadius: Tokens.coverCorners,
            child: CoverView(
              malId: row.malId,
              width: coverWidth,
              pictureUrl: row.pictureUrl,
              lane: Lane.page,
            ),
          ),
        ),
        words: _Words(row: row, name: view.name, reason: reason, small: small),
        keys: [
          if (view.row.status == null)
            Consumer(
              builder: (context, ref, _) => AppButton(
                label: 'Plan to watch',
                onPressed: () => ref
                    .read(foundTitlesProvider.notifier)
                    .add(row, EntryStatus.planned),
              ),
            )
          else
            view.mark,
          SweepButton(label: 'Surprise me', onPressed: onSurprise),
        ],
      ),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words({
    required this.row,
    required this.name,
    required this.reason,
    required this.small,
  });

  final QuickRow row;
  final String name;
  final String reason;
  final bool small;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    spacing: Tokens.space2,
    children: [
      Text(
        name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: small
            ? AppText.heading.wrapped
            : AppText.label(Tokens.ink, bold: true, size: Tokens.text5).wrapped,
      ),
      Wrap(
        spacing: Tokens.space2,
        runSpacing: Tokens.space1,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (row.malScore != null) MalScoreLine(score: row.malScore),
          Text(
            joinParts([
              row.line,
              if (row.episodes case final count?) formatEpisodes(count),
            ]),
            style: AppText.caption(Tokens.inkSoft).wrapped,
          ),
        ],
      ),
      Text(
        reason,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        style: small
            ? AppText.caption(Tokens.ink).wrapped
            : AppText.paragraph(Tokens.ink),
      ),
    ],
  );
}
