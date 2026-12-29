import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/cover_backdrop.dart';
import '../../app/cover_view.dart';
import '../../app/library_providers.dart';
import '../../app/shown_name.dart';
import '../../app/turned_count.dart';
import '../../components/app_button.dart';
import '../../components/cover_hero.dart';
import '../../components/lead_plate.dart';
import '../../components/page_frame.dart';
import '../../components/phone_window.dart';
import '../../components/row_small_line.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/entry_status.dart';
import '../../library/row_labels.dart';
import '../../library/watching_titles.dart';
import '../library/episode_bar.dart';
import 'watching_end.dart';
import 'watching_item.dart';
import 'watching_words.dart';

/// The title that leads Watching, the one with the newest episode to watch,
/// with one large key that marks it as watched.
class WatchingLead extends WatchingItem {
  const WatchingLead({
    super.key,
    required super.title,
    required super.now,
    required super.onOpen,
  });

  @override
  EdgeInsets get cardInset => PageFrame.content;

  @override
  Rect findCover(BuildContext context, Rect item) =>
      LeadPlate.findCover(context, item);

  @override
  Widget buildItem(BuildContext context, WatchingItemView view) {
    final row = title.row;
    final ready = row.status.isWatching && title.place == WatchingPlace.ready;
    final next = getNextEpisode(title);
    return LeadPlate(
      keysBeside: true,
      foot: view.stars,
      behind: switch (row.malId) {
        final malId? => CoverBackdrop(malId: malId),
        null => null,
      },
      cover: ClipRRect(
        borderRadius: Tokens.coverCorners,
        child: CoverHero(
          entryId: TouchTarget.active ? null : row.entryId,
          child: CoverView(
            malId: row.malId,
            width: LeadPlate.coverWidthOf(context),
            loading: row.isLoadingDetails,
          ),
        ),
      ),
      words: ExcludeSemantics(child: _words(context)),
      keys:
          view.finish ??
          Align(
            alignment: Alignment.centerLeft,
            // as tall as the key, so the plate stays as it is once it is pressed
            heightFactor: 1,
            child: ready
                ? Consumer(
                    builder: (context, ref, _) => AppButton(
                      label: 'Episode $next',
                      spoken: describeNextEpisode(next),
                      icon: AppIcons.plus,
                      onPressed: () => ref
                          .read(entryActionsProvider)
                          .addEpisode(row.entryId),
                    ),
                  )
                : ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: TouchTarget.keyHeight,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: Tokens.space2,
                      children: [
                        if (title.place == WatchingPlace.coming &&
                            row.status.isWatching)
                          ExcludeSemantics(
                            child: Text(
                              'Episode $next in',
                              style: AppText.caption(Tokens.inkSoft),
                            ),
                          ),
                        WatchingEnd(
                          title: title,
                          now: now,
                          onPanel: view.openPanel,
                        ),
                      ],
                    ),
                  ),
          ),
    );
  }

  Widget _words(BuildContext context) {
    final row = title.row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ShownName(
          malId: row.malId,
          name: row.name,
          builder: (name) => Text(
            formatTitle(name),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: isPhone(context)
                ? AppText.heading.wrapped
                : AppText.label(
                    Tokens.ink,
                    bold: true,
                    size: Tokens.text5,
                  ).wrapped,
          ),
        ),
        const SizedBox(height: Tokens.space2),
        TurnedCount(
          entryId: row.entryId,
          plate: Tokens.panelFill,
          child: finished
              ? RowSmallLine(formatFinished(row), status: row.status)
              : RowSmallLine(
                  formatWatched(title),
                  status: row.status == EntryStatus.rewatching
                      ? row.status
                      : null,
                  fresh: formatBehind(row, aired: title.aired),
                ),
        ),
        const SizedBox(height: Tokens.space3),
        EpisodeBar(row),
      ],
    );
  }
}
