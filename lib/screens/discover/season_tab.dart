import 'dart:math' show min;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/discover_providers.dart';
import '../../components/foot_room.dart';
import '../../components/message.dart';
import '../../components/page_frame.dart';
import '../../components/smooth_scroll.dart';
import '../../components/text_action.dart';
import '../../design/tokens.dart';
import '../../library/count_format.dart';
import '../../library/quick_search.dart';
import '../../library/row_labels.dart';
import '../../library/search_filter.dart';
import 'card_rows.dart';
import 'discover_heading.dart';
import 'list_note.dart';

/// Discover's This season: what began in it, most people first, then what
/// comes in the next one. Each shows a few lines, and the rest when asked.
class SeasonTab extends ConsumerStatefulWidget {
  const SeasonTab({super.key, required this.onOpen});

  final ValueChanged<QuickRow> onOpen;

  @override
  ConsumerState<SeasonTab> createState() => _SeasonTabState();
}

class _SeasonTabState extends ConsumerState<SeasonTab> {
  // the lines each has at first: more where few cards stand across
  static const _fewLines = 3;
  static const _manyLines = 6;
  static const _skeletonLines = 3;

  final _now = findSeason(DateTime.now());
  late final _next = findNextSeason(_now);

  // those shown whole
  final _whole = <AnimeSeason>{};

  static MalListProvider _listOf(AnimeSeason season) =>
      malListProvider(SeasonSource([season]));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refresh();
    });
  }

  void _refresh() {
    for (final season in [_now, _next]) {
      ref.read(_listOf(season).notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) {
      final fit = fitCards(room.maxWidth, MediaQuery.textScalerOf(context));
      final nextName = getSeasonName(_next);
      final lists = [
        for (final season in [_now, _next]) ref.watch(_listOf(season)),
      ];
      final parts = [
        // once for both, by the older of what is shown
        if (lists.any((list) => list.failed))
          () => ListNote(
            fetchedAt: ([
              for (final list in lists) ?list.fetchedAt,
            ]..sort()).firstOrNull,
            onRetry: _refresh,
          ),
        ..._lay(
          _now,
          fit,
          title: 'Airing now',
          note: formatAnimeSeason(_now),
          // the heading has the year
          lineOf: (row) => switch (row.page?.mediaType) {
            final type? => formatType(type),
            null => '',
          },
          none: 'Nothing has begun this season yet.',
        ),
        ..._lay(
          _next,
          fit,
          title: 'Coming in $nextName',
          note: 'from ${formatMonth(_next.quarter * 3 + 1)}',
          lineOf: (row) => formatMalDate(row.page?.startDate) ?? '',
          none: 'Nothing is announced for $nextName yet.',
        ),
      ];
      return SmoothScroll(
        builder: (context, scroll) => ListView.builder(
          controller: scroll,
          padding: EdgeInsets.only(
            top: Tokens.space2,
            bottom: Tokens.space4 + FootRoom.of(context),
          ),
          itemCount: parts.length,
          itemBuilder: (context, index) => parts[index](),
        ),
      );
    },
  );

  // each built only once it is on screen
  List<Widget Function()> _lay(
    AnimeSeason season,
    ({int across, double card}) fit, {
    required String title,
    required String note,
    required String none,
    required String Function(QuickRow row) lineOf,
  }) {
    final list = ref.watch(_listOf(season));
    final rows = list.rows;
    if (rows == null && list.failed) return const [];
    final few = (fit.across < 5 ? _manyLines : _fewLines) * fit.across;
    final whole = _whole.contains(season);
    final shown = rows == null
        ? _skeletonLines * fit.across
        : whole
        ? rows.length
        : min(few, rows.length);
    return [
      () => DiscoverHeading(title, note: note),
      if (rows != null && rows.isEmpty)
        () => Message(
          none,
          padding: const EdgeInsets.symmetric(horizontal: PageFrame.edge),
        ),
      for (var from = 0; from < shown; from += fit.across)
        () => CardLine(
          key: ValueKey((season, from)),
          rows: rows == null || whole ? rows : rows.sublist(0, shown),
          from: from,
          across: fit.across,
          card: fit.card,
          onOpen: widget.onOpen,
          lineOf: lineOf,
        ),
      if (rows != null && rows.length > shown)
        () => Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tokens.space1),
            child: TextAction(
              label: 'All ${formatCountOf(rows.length, 'title')}',
              onPressed: () => setState(() => _whole.add(season)),
            ),
          ),
        ),
      () => const SizedBox(height: Tokens.space5),
    ];
  }
}
