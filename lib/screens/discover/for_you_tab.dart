import 'dart:math' show Random;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/discover_providers.dart';
import '../../app/providers.dart';
import '../../components/foot_room.dart';
import '../../components/new_day.dart';
import '../../components/page_frame.dart';
import '../../components/part_heading.dart';
import '../../components/peek_row.dart';
import '../../components/smooth_scroll.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../discover/shelf.dart';
import '../../library/quick_search.dart';
import '../../library/row_labels.dart';
import 'found_card.dart';
import 'lead_title.dart';
import 'list_note.dart';

/// Discover's For you: one title that leads, then shelves to run through
/// sideways, each saying what it goes by. With a list that says nothing yet it
/// says so, and shows what most people watch.
class ForYouTab extends ConsumerStatefulWidget {
  const ForYouTab({super.key, required this.onOpen});

  final ValueChanged<QuickRow> onOpen;

  @override
  ConsumerState<ForYouTab> createState() => _ForYouTabState();
}

class _ForYouTabState extends ConsumerState<ForYouTab> with NewDay<ForYouTab> {
  static const _skeletonCards = 8;

  final _random = Random();

  // the title that leads, by its MAL id, once another was asked for
  int? _lead;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(forYouProvider.notifier).open();
    });
  }

  @override
  void onNewDay() => ref.read(forYouProvider.notifier).open();

  // what can lead: the titles picked for the user, or what most people watch
  // while there are none
  static List<(Shelf, QuickRow)> _listLeads(List<Shelf> shelves) {
    final yours = [
      for (final shelf in shelves)
        if (shelf is! PopularShelf) shelf,
    ];
    return [
      for (final shelf in yours.isEmpty ? shelves : yours)
        for (final row in shelf.rows) (shelf, row),
    ];
  }

  void _surprise(List<(Shelf, QuickRow)> leads, int shown) {
    final others = [
      for (final (_, row) in leads)
        if (row.malId != shown) row.malId!,
    ];
    if (others.isEmpty) return;
    setState(() => _lead = others[_random.nextInt(others.length)]);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(forYouProvider);
    final leads = _listLeads(state.shelves);
    final lead =
        leads.where((one) => one.$2.malId == _lead).firstOrNull ??
        leads.firstOrNull;
    String nameLiked(Shelf shelf) => shelf is AfterShelf
        ? HiddenTitles.nameFor(
            ref,
            shelf.liked.malId,
            formatTitle(shelf.liked.name),
          )
        : '';
    final parts = <Widget Function()>[
      if (state.failed)
        () => ListNote(onRetry: () => ref.read(forYouProvider.notifier).open()),
      if (lead case (final shelf, final row))
        () => LeadTitle(
          row: row,
          reason: formatReason(shelf, row, likedName: nameLiked(shelf)),
          onOpen: widget.onOpen,
          onSurprise: () => _surprise(leads, row.malId!),
        )
      else if (state.asking)
        () => LeadTitle(
          row: null,
          reason: '',
          onOpen: widget.onOpen,
          onSurprise: () {},
        ),
      if (!state.knowsYou && !state.asking && !state.failed)
        () => const _NothingYet(),
      for (final shelf in state.shelves)
        () => _ShelfPart(
          key: ValueKey(switch (shelf) {
            AfterShelf(:final liked) => liked.entryId,
            _ => shelf.runtimeType,
          }),
          title: switch (shelf) {
            AfterShelf() => 'After ${nameLiked(shelf)}',
            StudioShelf() => 'More by studios you rate high',
            PopularShelf() => 'Most watched',
          },
          note: switch (shelf) {
            AfterShelf(:final liked) => switch (liked.score) {
              final score? => 'you gave it $score',
              null => 'you finished it',
            },
            StudioShelf() => _nameStudios(shelf),
            PopularShelf() => 'on MyAnimeList, not on your list',
          },
          rows: shelf.rows,
          onOpen: widget.onOpen,
        ),
      if (state.asking && state.shelves.length < 2)
        () => _ShelfPart(
          title: 'Finding titles for you',
          rows: null,
          onOpen: widget.onOpen,
        ),
    ];
    return SmoothScroll(
      builder: (context, scroll) => ListView.builder(
        controller: scroll,
        padding: EdgeInsets.only(
          top: Tokens.space2,
          bottom: FootRoom.of(context),
        ),
        itemCount: parts.length,
        itemBuilder: (context, index) => parts[index](),
      ),
    );
  }

  // the two that made most of what is on the shelf
  static String _nameStudios(StudioShelf shelf) {
    final counts = <String, int>{};
    for (final row in shelf.rows) {
      for (final studio in row.page!.studios) {
        if (shelf.studios.contains(studio)) {
          counts[studio] = (counts[studio] ?? 0) + 1;
        }
      }
    }
    final names = counts.keys.toList()
      ..sort((first, second) => counts[second]!.compareTo(counts[first]!));
    return names.take(2).join(', ');
  }
}

class _ShelfPart extends StatelessWidget {
  const _ShelfPart({
    super.key,
    required this.title,
    this.note,
    required this.rows,
    required this.onOpen,
  });

  final String title;
  final String? note;

  /// Null while they are on their way.
  final List<QuickRow>? rows;
  final ValueChanged<QuickRow> onOpen;

  @override
  Widget build(BuildContext context) {
    final rows = this.rows;
    return Padding(
      padding: const EdgeInsets.only(bottom: Tokens.space5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PartHeading(title, note: note),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: PageFrame.edge),
            child: PeekRow(
              count: rows?.length ?? _ForYouTabState._skeletonCards,
              minItemWidth: TouchTarget.active
                  ? Tokens.peekItemMinWidth
                  : Tokens.foundCardMinWidth,
              items: 'titles',
              arrowTop: FoundCard.arrowTop,
              itemBuilder: (context, i, width) => rows == null
                  ? FoundCardSkeleton(width: width)
                  : FoundCard(
                      key: ValueKey(rows[i].key),
                      row: rows[i],
                      width: width,
                      onOpen: onOpen,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

// a list with nothing on it to go by
class _NothingYet extends StatelessWidget {
  const _NothingYet();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const PartHeading('Nothing to go on yet'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: PageFrame.edge),
        child: Text(
          'Finish or score a few titles and your own picks show up here. '
          'Until then these are what most people watch.',
          style: AppText.paragraph(Tokens.inkSoft),
        ),
      ),
      const SizedBox(height: Tokens.space5),
    ],
  );
}
