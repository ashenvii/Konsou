import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/cover_view.dart';
import '../../app/detail_providers.dart';
import '../../app/entry_overrides.dart';
import '../../app/library_providers.dart';
import '../../app/providers.dart';
import '../../components/app_checkbox.dart';
import '../../components/key_cap.dart';
import '../../components/pressable.dart';
import '../../components/row_glide.dart';
import '../../components/row_titles.dart';
import '../../components/status_chip.dart';
import '../../components/tag.dart';
import '../../components/toggle_chip.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/franchise_order.dart';
import '../../detail/watch_order.dart';
import '../../library/aired_episodes.dart';
import '../../library/count_format.dart';
import '../../library/earlier_titles.dart';
import '../../library/entry_status.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import '../library/library_row_menu.dart';
import 'airing_tag.dart';
import 'detail_frame.dart';
import 'detail_section.dart';
import 'section_note.dart';

/// The franchise as one list in Quick search's rows, in MAL's order or
/// by release date, picked at the heading and kept between runs. Extras say
/// so and can be hidden, the story title after this one says it is next,
/// titles not aired yet wait at the end, and a title on the air carries its
/// airing tag. A long franchise shows the rows round this title until Show
/// more (DECISIONS "Detail Franchise: one list").
class FranchiseSection extends ConsumerStatefulWidget {
  const FranchiseSection({
    super.key,
    required this.order,
    required this.onOpen,
    this.onWrongTitle,
  });

  final WatchOrder order;
  final ValueChanged<WatchOrderRow> onOpen;

  /// The entry bar's Wrong title for the page's own title, told its entry
  /// id; its row's panel offers it too. Null when nothing can be linked.
  final ValueChanged<String>? onWrongTitle;

  /// The rows shown before Show more.
  static const shownRows = 8;

  @override
  ConsumerState<FranchiseSection> createState() => _FranchiseSectionState();
}

class _FranchiseSectionState extends ConsumerState<FranchiseSection> {
  bool _all = false;
  late final void Function() _dropReread;

  @override
  void initState() {
    super.initState();
    // a saved edit reaches the rows before its patch goes, so a row never
    // shows the old status in between
    _dropReread = ref.read(entryOverridesProvider.notifier).addReread(_reread);
  }

  @override
  void dispose() {
    _dropReread();
    super.dispose();
  }

  Future<void> _reread(String entryId) async {
    final rows = widget.order.rows;
    if (!rows.any((row) => row.entryId == entryId)) return;
    // the page's own title keys the list it was read for
    for (final row in rows) {
      if (row.isOpenTitle) {
        final list = watchOrderProvider(row.malId);
        ref.invalidate(list);
        await ref.read(list.future);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // an edit not saved yet shows at once
    final patches = ref.watch(entryOverridesProvider);
    // a removal waiting on its toast is off the list here at once, as on
    // the entry bar; Undo brings it back
    final order = _withoutRemoving(
      mergeOrderPatches(widget.order, patches),
      ref.watch(libraryRemovingProvider),
    );
    final view =
        ref.watch(franchiseViewChoiceProvider).value ??
        (order: FranchiseOrder.story, hideExtras: false);
    final choice = ref.read(franchiseViewChoiceProvider.notifier);
    final story = hasStory(order);
    final by = story ? view.order : FranchiseOrder.release;
    final list = listFranchise(
      order,
      by: by,
      hideExtras: story && view.hideExtras,
    );
    final nextUp = findNextUp(order);
    final many = list.length > FranchiseSection.shownRows;
    final folded = many && !_all;
    final here = math.max(0, list.indexWhere((row) => row.isOpenTitle));
    final start = folded
        ? math.max(
            0,
            math.min(here - 1, list.length - FranchiseSection.shownRows),
          )
        : 0;
    final shown = folded
        ? list.sublist(start, start + FranchiseSection.shownRows)
        : list;
    final airing = order.rows.where((row) => row.isAiring).length;
    final now = DateTime.now();

    // by story the list is three groups, each under a band with its count
    // (DECISIONS "Franchise groups"); by release date it is one list, with
    // only the titles not aired yet set apart
    _Group groupOf(WatchOrderRow row) => row.isNotAired
        ? _Group.upcoming
        : by == FranchiseOrder.story
        ? (row.isExtra ? _Group.extras : _Group.story)
        : _Group.none;
    final sizes = <_Group, int>{};
    for (final row in list) {
      sizes.update(groupOf(row), (n) => n + 1, ifAbsent: () => 1);
    }
    final rows = <Widget>[];
    for (final row in shown) {
      final number = list.indexOf(row) + 1;
      final group = groupOf(row);
      // a band over each group, and over a window that opens inside one
      if (group.title != null &&
          (number - 1 == start || groupOf(list[number - 2]) != group)) {
        rows.add(
          _GroupBand(
            group.title!,
            sizes[group]!,
            roomAbove: number - 1 == start ? 0 : Tokens.space4,
          ),
        );
      }
      rows.add(
        _FranchiseRow(
          key: ValueKey(row.malId),
          row: row,
          number: number,
          showExtra: story && row.isExtra,
          nextUp: row.malId == nextUp,
          now: now,
          onOpen: () => widget.onOpen(row),
          onWrongTitle: widget.onWrongTitle,
        ),
      );
    }

    return DetailSection(
      title: 'Franchise',
      count: joinParts([
        formatCountOf(order.rows.length, 'title'),
        if (airing > 0) '$airing airing',
      ]),
      aside: story
          ? Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: Tokens.space2,
              runSpacing: Tokens.space2,
              alignment: WrapAlignment.end,
              children: [
                ToggleChip(
                  label: 'Hide extras',
                  on: view.hideExtras,
                  onPressed: choice.toggleHideExtras,
                ),
                const SizedBox(width: Tokens.space2),
                ToggleChip(
                  label: 'MAL order',
                  on: by == FranchiseOrder.story,
                  onPressed: () => choice.pickOrder(FranchiseOrder.story),
                ),
                ToggleChip(
                  label: 'Release date',
                  on: by == FranchiseOrder.release,
                  onPressed: () => choice.pickOrder(FranchiseOrder.release),
                ),
              ],
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: Tokens.space3),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SectionNote(
                story
                    ? (by == FranchiseOrder.story ? storyNote : releaseNote)
                    : noStoryNote,
              ),
            ),
          ),
          const _Rule(height: 0),
          RowGlideScope(child: Column(children: rows)),
          if (many)
            _ShowMore(
              all: _all,
              hidden: list.length - shown.length,
              onPressed: () => setState(() => _all = !_all),
            ),
        ],
      ),
    );
  }
}

/// [order] with the titles whose removal waits on its toast off the list.
WatchOrder _withoutRemoving(WatchOrder order, Set<String> removing) {
  if (removing.isEmpty) return order;
  return WatchOrder([
    for (final row in order.rows)
      removing.contains(row.entryId) ? row.offList() : row,
  ], order.sequels);
}

/// A hairline under some room, as between the rows.
class _Rule extends StatelessWidget {
  const _Rule({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) => Container(
    height: height + 1,
    alignment: Alignment.bottomCenter,
    child: const ColoredBox(
      color: Tokens.line,
      child: SizedBox(height: 1, width: double.infinity),
    ),
  );
}

/// The groups of the list: the story, the extras, the titles not aired yet.
/// By release date the aired titles are one group with no band.
enum _Group {
  story('STORY'),
  extras('EXTRAS'),
  upcoming('UPCOMING'),
  none(null);

  const _Group(this.title);

  final String? title;
}

/// The band over a group of rows: its name and how many titles it holds, on
/// the surface. [roomAbove] leaves a gap that shows the ground.
class _GroupBand extends StatelessWidget {
  const _GroupBand(this.name, this.count, {this.roomAbove = 0});

  final String name;
  final int count;
  final double roomAbove;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: roomAbove),
    child: Container(
      height: Tokens.controlHeight,
      color: Tokens.surface,
      padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: AppText.label(
                  Tokens.inkSoft,
                  bold: true,
                  size: Tokens.text1,
                ),
              ),
            ),
            Text(
              '$count',
              style: AppText.tally(Tokens.inkMuted, size: Tokens.text1),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ShowMore extends StatelessWidget {
  const _ShowMore({
    required this.all,
    required this.hidden,
    required this.onPressed,
  });

  final bool all;
  final int hidden;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    label: all ? 'Show less' : 'Show more',
    onPressed: onPressed,
    builder: (context, state) => RowGlide(
      on: state.hovered || state.focused,
      child: SizedBox(
        height: Tokens.touchTarget,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  all ? 'Show less' : 'Show more',
                  style: AppText.label(Tokens.ink, bold: true),
                ),
              ),
              if (!all)
                Text('$hidden more', style: AppText.caption(Tokens.inkMuted)),
            ],
          ),
        ),
      ),
    ),
  );
}

/// One title of the franchise, as a Quick search row: its place, the
/// Completed check, the cover, the name over its small line, the airing tag
/// for a title on the air, then the status well. A click opens the title's
/// page; a right click, a long press or the well opens the Library's quick
/// panel under the row from the well, on the list or not (DECISIONS "One
/// entry panel everywhere", "Franchise panel look, round 1"). The open
/// title is this page, tinted pop with a pop edge: a click on it does
/// nothing and its panel has no Open details.
class _FranchiseRow extends ConsumerWidget {
  const _FranchiseRow({
    super.key,
    required this.row,
    required this.number,
    required this.showExtra,
    required this.nextUp,
    required this.now,
    required this.onOpen,
    this.onWrongTitle,
  });

  final ValueChanged<String>? onWrongTitle;
  final WatchOrderRow row;
  final int number;
  final bool showExtra;
  final bool nextUp;
  final DateTime now;
  final VoidCallback onOpen;

  EarlierTitle get _title => EarlierTitle(
    malId: row.malId,
    entryId: row.entryId,
    name: row.name,
    isExtra: row.isExtra,
    mediaType: row.mediaType,
    startDate: row.startDate,
    episodes: row.episodes,
  );

  String? get _airing => row.isNotAired ? 'not_yet_aired' : null;

  // where the status well lies in a row, so the panel opens from it
  static Rect _wellOf(Rect item) => Rect.fromLTRB(
    item.right - Tokens.space4 - Tokens.statusChipHeight,
    item.top,
    item.right - Tokens.space4,
    item.bottom,
  );

  /// The row as the quick panel takes it; a title not on the list has an id
  /// of its own that no entry has.
  LibraryRow get _panelRow {
    final entry = LibraryEntry(
      entryId: row.entryId ?? 'm${row.malId}',
      name: formatTitle(row.name),
      status: row.status ?? EntryStatus.planned,
      episodesWatched: row.episodesWatched,
      addedAt: 0,
      changedAt: 0,
      score: row.score,
      malScore: row.malScore,
      malId: row.malId,
      scorePending: row.isScorePending,
      episodes: row.episodes,
      mediaType: row.mediaType,
      startDate: row.startDate,
      isExtra: row.isExtra,
      isNotAired: row.isNotAired,
      airingStatus: row.isAiring ? 'currently_airing' : _airing,
      airedEpisodes: row.airedEpisodes,
    );
    return LibraryRow(
      current: entry,
      entryIds: [entry.entryId],
      addedAt: 0,
      changedAt: 0,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (row.isLoadingDetails || row.isScorePending) {
      ref.watch(detailOnScreenProvider(row.malId, lane: Lane.page));
    }
    final completed = row.status == EntryStatus.completed;
    final textScaler = MediaQuery.textScalerOf(context);
    final entryId = row.entryId;
    final wrongTitle = onWrongTitle;
    return LibraryRowMenu(
      row: _panelRow,
      // the same panel once a status picked in it adds the title
      menuKey: ValueKey(row.malId),
      grid: false,
      endOf: _wellOf,
      onAdd: row.entryId == null
          ? (status) => ref
                .read(entryActionsProvider)
                .setOrAdd(_title, status, airing: _airing)
          : null,
      onOpen: row.isOpenTitle ? null : (_) => onOpen(),
      // only the page's own title offers Wrong title
      onWrongTitle: row.isOpenTitle && entryId != null && wrongTitle != null
          ? () => wrongTitle(entryId)
          : null,
      builder: (context, handle, held) {
        void openPanel() =>
            openQuickPanel(context, handle, grid: false, endOf: _wellOf);
        return Pressable(
          label: formatTitle(row.name),
          // the open title is this page
          onPressed: row.isOpenTitle ? null : onOpen,
          builder: (context, state) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onSecondaryTapUp: (_) => openPanel(),
            onLongPress: openPanel,
            child: RowGlide(
              on: state.hovered || state.focused || held,
              rests: row.isOpenTitle,
              child: _frame(
                context,
                ref,
                lit: state.hovered || state.focused || held,
                completed: completed,
                textScaler: textScaler,
                onStatus: openPanel,
              ),
            ),
          ),
        );
      },
    );
  }

  // the room a row keeps for its number, check, cover and a short name, past
  // the status chip
  static const _roomForName = Tokens.space5 * 14;

  Widget _frame(
    BuildContext context,
    WidgetRef ref, {
    required bool lit,
    required bool completed,
    required TextScaler textScaler,
    required VoidCallback onStatus,
  }) {
    final phone = DetailFrame.isPhone(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // on a phone, or in a row too short for the chip, the well stays a
        // square and the airing tag goes under the name, so the name keeps
        // its room
        final compact =
            phone ||
            constraints.maxWidth < StatusChip.widest(textScaler) + _roomForName;
        return _content(
          ref,
          compact: compact,
          lit: lit,
          completed: completed,
          textScaler: textScaler,
          onStatus: onStatus,
        );
      },
    );
  }

  Widget _content(
    WidgetRef ref, {
    required bool compact,
    required bool lit,
    required bool completed,
    required TextScaler textScaler,
    required VoidCallback onStatus,
  }) {
    final next = row.nextEpisode;
    final open = row.isOpenTitle;
    final airing = row.isAiring
        ? AiringTag(
            rest: AiringTag.describe(
              aired: row.airedEpisodes,
              daysToNext: next == null ? null : countDaysUntil(next, now),
            ),
            shorter: AiringTag.describeAll(
              aired: row.airedEpisodes,
              daysToNext: next == null ? null : countDaysUntil(next, now),
            ).skip(1).toList(),
          )
        : null;
    final titles = RowTitles(
      name: formatTitle(row.name),
      wrapName: true,
      nameTrailing: [
        if (nextUp) const Tag('NEXT UP', color: Tokens.onPop, fill: Tokens.pop),
        if (showExtra) const KeyCaps('Extra'),
      ],
      line: joinParts([
        if (row.isNotAired) 'Not aired yet',
        formatTypeWhen(row.mediaType, row.startDate, notAired: row.isNotAired),
        if ((row.episodes ?? 0) > 0) formatEpisodes(row.episodes!),
      ]),
    );
    return Container(
      constraints: const BoxConstraints(minHeight: Tokens.quickRowHeight),
      // the open row's edge takes from its padding, so every row's content
      // starts at the same place
      padding: EdgeInsets.fromLTRB(
        Tokens.space4 - (open ? Tokens.hoverEdge : 0),
        Tokens.space2,
        Tokens.space4,
        Tokens.space2,
      ),
      decoration: BoxDecoration(
        border: Border(
          left: open
              ? const BorderSide(color: Tokens.pop, width: Tokens.hoverEdge)
              : BorderSide.none,
          bottom: const BorderSide(color: Tokens.line),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: Tokens.space5,
            child: Text(
              '$number',
              textAlign: TextAlign.right,
              style: AppText.tally(
                open
                    ? Tokens.pop
                    : (row.isAiring ? Tokens.live : Tokens.inkMuted),
                size: Tokens.text1,
              ),
            ),
          ),
          const SizedBox(width: Tokens.space3),
          AppCheckbox(
            value: completed ? CheckValue.checked : CheckValue.empty,
            completes: true,
            onChanged: (_) {
              final actions = ref.read(entryActionsProvider);
              final entryId = row.entryId;
              entryId != null && completed
                  ? actions.uncheck(entryId)
                  : actions.setOrAdd(
                      _title,
                      EntryStatus.completed,
                      airing: _airing,
                    );
            },
          ),
          const SizedBox(width: Tokens.space3),
          CoverView(
            malId: row.malId,
            width: Tokens.quickCoverWidth,
            loading: row.isLoadingDetails,
            lane: Lane.page,
          ),
          const SizedBox(width: Tokens.space3),
          Expanded(
            child: compact && airing != null
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      titles,
                      const SizedBox(height: Tokens.space2),
                      airing,
                    ],
                  )
                : titles,
          ),
          if (!compact && airing != null) ...[
            const SizedBox(width: Tokens.space3),
            // shares the room with the name, so a narrow box shortens it
            Flexible(child: airing),
          ],
          const SizedBox(width: Tokens.space3),
          SizedBox(
            width: compact
                ? Tokens.statusChipHeight
                : StatusChip.widest(textScaler),
            child: Align(
              alignment: Alignment.centerRight,
              child: StatusChip(
                status: row.status,
                open: !compact && (lit || open),
                onPressed: onStatus,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
