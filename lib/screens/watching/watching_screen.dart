import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../app/providers.dart';
import '../../app/toast_host.dart';
import '../../components/ago_refresh.dart';
import '../../components/app_button.dart';
import '../../components/cap_centered.dart';
import '../../components/cover_image.dart';
import '../../components/heading_ground.dart';
import '../../components/heading_row.dart';
import '../../components/message.dart';
import '../../components/page_frame.dart';
import '../../components/page_title.dart';
import '../../components/part_list.dart';
import '../../components/skeleton_lines.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import '../../library/row_labels.dart';
import '../../library/watching_titles.dart';
import '../../library/when_format.dart';
import '../discover/discover_heading.dart';
import 'watching_lead.dart';
import 'watching_note.dart';
import 'watching_row.dart';

/// Watching: what can be watched now, the newest episode first and large, then
/// what comes by day, each with the time left. Side by side where there is
/// room.
class WatchingScreen extends ConsumerStatefulWidget {
  const WatchingScreen({
    super.key,
    required this.onOpen,
    required this.onDiscover,
  });

  final ValueChanged<LibraryRow> onOpen;

  /// Goes to where a title to watch is found.
  final VoidCallback onDiscover;

  @override
  ConsumerState<WatchingScreen> createState() => _WatchingScreenState();
}

class _WatchingScreenState extends ConsumerState<WatchingScreen>
    with AgoRefresh<WatchingScreen> {
  // the least width, with ordinary text, for the two parts side by side
  static const _besideRoom = 680.0;

  // the entries that were ready while the page has been open, in the order
  // they showed. A title keeps its place when it is watched, so a second press
  // never lands on another title's plus
  final _held = <String>[];

  // the same for the ones with every episode watched, once they are completed
  final _heldSeen = <String>[];

  late final ToastHost _messages;

  @override
  void initState() {
    super.initState();
    // not on first use: a page left before its list is in has none
    _messages = ref.read(toastHostProvider.notifier);
  }

  @override
  void dispose() {
    _messages.saidOnPage = const {};
    super.dispose();
  }

  void _open(LibraryRow row) => widget.onOpen(row);

  @override
  Widget build(BuildContext context) {
    final rows = ref.watch(libraryShownRowsProvider);
    final failed = ref.watch(
      libraryRowsProvider.select((rows) => rows.hasError),
    );
    return ColoredBox(
      color: Tokens.ground,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Heading(),
          Expanded(
            child: rows != null
                ? _page(rows)
                : failed
                ? const Message(
                    'Your library could not be read.',
                    padding: PageFrame.content,
                  )
                : const _Loading(),
          ),
        ],
      ),
    );
  }

  Widget _page(List<LibraryRow> rows) {
    final now = DateTime.now();
    final titles = groupWatching(
      filterRowsByTab(rows, LibraryTab.watching),
      now,
    );
    for (final title in titles.ready) {
      if (!_held.contains(title.row.entryId)) _held.add(title.row.entryId);
    }
    final byEntry = {
      for (final row in rows)
        for (final id in row.entryIds) id: row,
    };
    final held = {for (final id in _held) ?byEntry[id]}.toList();
    for (final title in titles.seen) {
      if (!_heldSeen.contains(title.row.entryId)) {
        _heldSeen.add(title.row.entryId);
      }
    }
    List<WatchingTitle> rest(List<WatchingTitle> titles) => [
      for (final title in titles)
        if (!held.contains(title.row)) title,
    ];
    final coming = rest(titles.coming);
    final undated = rest(titles.undated);
    final seen = [
      for (final row in {for (final id in _heldSeen) ?byEntry[id]})
        if (!held.contains(row))
          if (placeWatching(row, now) case final title
              when title.place == WatchingPlace.seen)
            title,
    ];
    final seenLeft = rest(titles.seen).length;
    // a phone has no room for a message over the page: the row says it. Not
    // while another page lies over this one
    _messages.saidOnPage =
        TouchTarget.active && TickerMode.valuesOf(context).enabled
        ? {..._held, ..._heldSeen}
        : const {};

    if (held.isEmpty && coming.isEmpty && undated.isEmpty && seen.isEmpty) {
      return PartList([
        () => WatchingNote(
          title: 'Nothing on your Watching list',
          text: 'Set a title to Watching and its next episode shows up here.',
          action: AppButton(
            label: 'Find something in Discover',
            onPressed: widget.onDiscover,
          ),
        ),
      ]);
    }

    WatchingRow buildRow(WatchingTitle title) => WatchingRow(
      key: ValueKey(title.row.entryId),
      title: title,
      now: now,
      onOpen: _open,
    );
    final ready = [
      () => DiscoverHeading(
        'Ready to watch',
        note: titles.ready.isEmpty ? null : '${titles.ready.length}',
      ),
      if (held.isEmpty)
        () => WatchingNote(
          title: 'You are up to date',
          text: _sayNext(coming.firstOrNull, now),
        )
      else
        () => WatchingLead(
          key: ValueKey(held.first.entryId),
          title: placeWatching(held.first, now),
          now: now,
          onOpen: _open,
        ),
      for (final row in held.skip(1)) () => buildRow(placeWatching(row, now)),
      () => const SizedBox(height: Tokens.space5),
    ];
    final waiting = [
      if (coming.isNotEmpty || undated.isNotEmpty) ...[
        () => DiscoverHeading(
          'Coming up',
          note: '${coming.length + undated.length}',
        ),
        for (final (index, title) in coming.indexed) ...[
          if (index == 0 ||
              nameDay(title, now) != nameDay(coming[index - 1], now))
            () => _Day(nameDay(title, now), first: index == 0),
          () => buildRow(title),
        ],
        if (undated.isNotEmpty) ...[
          () => _Day('Later', first: coming.isEmpty),
          for (final title in undated) () => buildRow(title),
        ],
        () => const SizedBox(height: Tokens.space5),
      ],
      if (seen.isNotEmpty) ...[
        () => DiscoverHeading(
          'All watched',
          note: seenLeft == 0 ? null : '$seenLeft',
        ),
        for (final title in seen) () => buildRow(title),
      ],
    ];
    return LayoutBuilder(
      builder: (context, room) {
        final beside =
            waiting.isNotEmpty &&
            room.maxWidth >=
                MediaQuery.textScalerOf(context).scale(_besideRoom);
        return beside
            ? Row(
                children: [
                  Expanded(flex: 3, child: PartList(ready)),
                  Expanded(flex: 2, child: PartList(waiting)),
                ],
              )
            : PartList([...ready, ...waiting]);
      },
    );
  }

  String _sayNext(WatchingTitle? next, DateTime now) {
    if (next == null) return 'No new episode has a time yet.';
    final row = next.row;
    final name = HiddenTitles.nameFor(ref, row.malId, formatTitle(row.name));
    return 'Next is $name, episode ${next.aired! + 1}, in '
        '${formatCountdown(next.nextAt!.difference(now))}.';
  }

  // the day over a title that is coming
  static String nameDay(WatchingTitle title, DateTime now) =>
      formatComingDay(title.nextAt!, now);
}

class _Heading extends StatelessWidget {
  const _Heading();

  @override
  Widget build(BuildContext context) {
    final name = CapCentered(
      style: AppText.heading,
      child: const PageTitle('Watching'),
    );
    if (HeadingGround.maybeOf(context) case final shared?) {
      return HeadingRow(
        shared: shared,
        end: PageFrame.edge,
        child: Align(alignment: Alignment.centerLeft, child: name),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: PageFrame.edge,
        vertical: Tokens.space2,
      ),
      child: Align(alignment: Alignment.centerLeft, child: name),
    );
  }
}

// the day over the titles that come on it
class _Day extends StatelessWidget {
  const _Day(this.day, {required this.first});

  final String day;
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      PageFrame.edge,
      first ? 0 : Tokens.space3,
      PageFrame.edge,
      Tokens.space1,
    ),
    child: Semantics(
      header: true,
      child: Text(day, style: AppText.caption(Tokens.inkMuted).wrapped),
    ),
  );
}

// a few rows while the list is read
class _Loading extends StatelessWidget {
  const _Loading();

  static const _rows = 4;

  @override
  Widget build(BuildContext context) => PartList([
    for (var i = 0; i < _rows; i++)
      () => const Padding(
        padding: EdgeInsets.symmetric(
          horizontal: PageFrame.edge,
          vertical: Tokens.space2,
        ),
        child: Row(
          spacing: Tokens.space3,
          children: [
            CoverImage(width: Tokens.listCoverWidth, loading: true),
            Expanded(child: SkeletonLines()),
          ],
        ),
      ),
  ]);
}
