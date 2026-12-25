import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../app/shown_entries.dart';
import '../../components/peek_row.dart';
import '../../components/pressable.dart';
import '../../design/tokens.dart';
import '../../detail/recommended_titles.dart';
import '../../detail/strip_title.dart';
import '../../library/count_format.dart';
import 'detail_section.dart';
import 'section_note.dart';
import 'strip_card.dart';

/// What MAL's users recommend after this title, as strip cards in a peeking
/// row. A title on the list says its state; the rest say how many recommend
/// them. A click opens that title's page.
class RecommendationsPart extends StatelessWidget {
  const RecommendationsPart({
    super.key,
    required this.titles,
    required this.onOpen,
  });

  final List<RecommendedTitle> titles;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    return DetailSection(
      title: 'If you liked this',
      count: formatCountOf(titles.length, 'title'),
      aside: const SectionNote('By MyAnimeList users'),
      child: PeekRow(
        count: titles.length,
        minItemWidth: Tokens.peekItemMinWidth,
        items: 'titles',
        arrowTop: StripCard.arrowTop,
        itemBuilder: (context, i, width) => _Recommended(
          key: ValueKey(titles[i].title.malId),
          title: titles[i],
          width: width,
          onOpen: () => onOpen(titles[i].title.malId),
        ),
      ),
    );
  }
}

/// One recommendation, fetched while it shows when its details are not in.
class _Recommended extends ConsumerWidget {
  const _Recommended({
    super.key,
    required this.title,
    required this.width,
    required this.onOpen,
  });

  final RecommendedTitle title;
  final double width;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = title.title;
    // as shown: an edit not saved yet, an add and a removal waiting on its
    // toast included; the saved copy until the shown entries are up
    final (:read, :entry) = ref.watch(
      shownEntryProvider.select(
        (map) => (
          read: map.hasValue,
          entry: map.value?.findTitle(saved.malId, own: buildOwnEntry(saved)),
        ),
      ),
    );
    final shown = read
        ? StripTitle.withEntry(
            saved,
            entryId: entry?.entryId,
            status: entry?.status,
            episodesWatched: entry?.episodes ?? 0,
          )
        : saved;
    if (shown.isLoadingDetails || shown.isScorePending) {
      ref.watch(detailOnScreenProvider(shown.malId, lane: Lane.page));
    }
    return Pressable(
      label: 'Open ${HiddenTitles.nameFor(ref, shown.malId, shown.name)}',
      onPressed: onOpen,
      builder: (context, state) => StripCard(
        title: shown,
        width: width,
        pictureUrl: title.pictureUrl,
        state: shown.status?.label ?? title.note ?? '',
        lit: state.hovered || state.focused,
      ),
    );
  }
}
