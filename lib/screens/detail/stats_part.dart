import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../components/status_chip.dart';
import '../../components/tag.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/title_details.dart';
import '../../library/count_format.dart';
import '../../library/entry_status.dart';
import 'detail_section.dart';
import 'section_note.dart';

/// MAL's numbers on who has the title: how many scored it and how many have
/// it on a list as figures across the top, then a ring of how the lists
/// split with a legend beside it. The ring's middle says how many share the
/// user's own status, whose arc is drawn thicker and whose legend line is
/// marked YOU; for a title not on the list it says the largest status. Each
/// legend line is the status's colour as a bar, its chip, a bar of its share,
/// its count and its share. It fills its column; under [Tokens.statsWidth]
/// the ring sits centred over the legend (DECISIONS "Detail Stats, round
/// 34").
class StatsPart extends StatelessWidget {
  const StatsPart({super.key, required this.details, this.yours});

  final TitleDetails details;

  /// The user's status for the title, when it is on the list.
  final EntryStatus? yours;

  static bool hasAny(TitleDetails details) =>
      details.scoredBy != null ||
      details.listUsers != null ||
      details.listCounts != null;

  /// The statuses MAL counts, in its order, each with its count and colour.
  static List<StatsSlice> slicesOf(ListCounts counts) => [
    (EntryStatus.watching, counts.watching, Tokens.ink),
    (EntryStatus.completed, counts.completed, Tokens.live),
    (EntryStatus.onHold, counts.onHold, Tokens.pop),
    (EntryStatus.dropped, counts.dropped, Tokens.red),
    (EntryStatus.planned, counts.planned, Tokens.keyFace),
  ];

  /// The status MAL counts the user's [status] under: rewatching is
  /// watching, and not interested is none of them.
  static EntryStatus? countedAs(EntryStatus? status) => switch (status) {
    EntryStatus.rewatching => EntryStatus.watching,
    EntryStatus.notInterested || null => null,
    _ => status,
  };

  @override
  Widget build(BuildContext context) {
    final counts = details.listCounts;
    final scoredBy = details.scoredBy;
    final members = details.listUsers;
    final slices = counts == null ? const <StatsSlice>[] : slicesOf(counts);
    final total = slices.fold(0, (sum, slice) => sum + slice.$2);
    final figures = [
      if (scoredBy != null) (formatCount(scoredBy), 'scored it'),
      if (members != null) (formatCount(members), 'have it on a list'),
    ];
    return DetailSection(
      title: 'Stats',
      aside: const SectionNote('On MyAnimeList'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < Tokens.statsWidth;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (figures.isNotEmpty) _Figures(figures),
              if (total > 0) ...[
                if (figures.isNotEmpty) const SizedBox(height: Tokens.space5),
                _Split(
                  slices: slices,
                  total: total,
                  yours: countedAs(yours),
                  narrow: narrow,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

/// A status MAL counts, how many have it, and its colour.
typedef StatsSlice = (EntryStatus, int, Color);

/// The figures side by side, each on a panel of an equal share of the
/// width.
class _Figures extends StatelessWidget {
  const _Figures(this.figures);

  final List<(String, String)> figures;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, (value, label)) in figures.indexed) ...[
            if (i > 0) const SizedBox(width: Tokens.space1 / 2),
            Expanded(
              child: ColoredBox(
                color: Tokens.panelFill,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Tokens.space4,
                    vertical: Tokens.space3,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        value,
                        style: AppText.tally(Tokens.ink, size: Tokens.text3),
                      ),
                      const SizedBox(height: Tokens.space2),
                      Text(
                        label,
                        style: AppText.caption(Tokens.inkMuted).wrapped,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// The ring and its legend: side by side, or the ring centred over the
/// legend when [narrow].
class _Split extends StatelessWidget {
  const _Split({
    required this.slices,
    required this.total,
    required this.yours,
    required this.narrow,
  });

  final List<StatsSlice> slices;
  final int total;
  final EntryStatus? yours;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    // a status nobody has on MAL is not one to say "like you" of
    final mine = slices
        .where((slice) => slice.$1 == yours && slice.$2 > 0)
        .firstOrNull;
    final marked = mine?.$1;
    final told = mine ?? slices.reduce((a, b) => b.$2 > a.$2 ? b : a);
    final count = formatCount(told.$2);
    final word = told.$1.label;
    final ring = Semantics(
      label: mine == null
          ? '$count ${word.toLowerCase()}, the most'
          : '$count ${word.toLowerCase()}, like you',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: Tokens.statsRingSize,
        child: CustomPaint(
          painter: StatsRingPainter(
            slices: slices,
            total: total,
            yours: marked,
          ),
          // the words shrink to stay inside the band under very large text
          child: Padding(
            padding: const EdgeInsets.all(
              Tokens.statsRingYours + Tokens.space2,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    count,
                    style: AppText.tally(Tokens.ink, size: Tokens.text4),
                  ),
                  const SizedBox(height: Tokens.space2),
                  Text(
                    word.toUpperCase(),
                    style: AppText.label(
                      Tokens.ink,
                      bold: true,
                      size: Tokens.text1,
                    ),
                  ),
                  if (mine != null) ...[
                    const SizedBox(height: Tokens.space1),
                    Text('like you', style: AppText.caption(Tokens.inkMuted)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final legend = _Legend(
      slices: slices,
      total: total,
      yours: marked,
      bars: !narrow,
    );
    if (narrow) {
      return Column(
        children: [
          ring,
          const SizedBox(height: Tokens.space5),
          legend,
        ],
      );
    }
    return Row(
      children: [
        ring,
        const SizedBox(width: Tokens.space5 + Tokens.space2),
        Expanded(child: legend),
      ],
    );
  }
}

/// One line per status, a hairline between: its colour as a bar, its chip
/// (marked YOU for the user's own), a bar of its share against the largest,
/// its count and its share.
class _Legend extends StatelessWidget {
  const _Legend({
    required this.slices,
    required this.total,
    required this.yours,
    required this.bars,
  });

  final List<StatsSlice> slices;
  final int total;
  final EntryStatus? yours;

  static const _you = Tag('YOU', color: Tokens.onPop, fill: Tokens.pop);

  /// Whether the share bars show; under the ring on a narrow page the ring
  /// shows the shares and the chips take the room.
  final bool bars;

  @override
  Widget build(BuildContext context) {
    final largest = slices.map((slice) => slice.$2).fold(0, math.max);
    final count = AppText.tally(Tokens.inkSoft, size: Tokens.text1);
    final share = AppText.tally(Tokens.inkMuted, size: Tokens.text1);
    const line = EdgeInsets.symmetric(vertical: Tokens.space1);
    return Table(
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: const TableBorder(
        horizontalInside: BorderSide(color: Tokens.line),
      ),
      columnWidths: {
        0: const FixedColumnWidth(Tokens.statsKeyBar),
        1: bars ? const IntrinsicColumnWidth() : const FlexColumnWidth(),
        if (bars) 2: const FlexColumnWidth(),
        (bars ? 3 : 2): const IntrinsicColumnWidth(),
        (bars ? 4 : 3): const IntrinsicColumnWidth(),
      },
      children: [
        for (final (status, n, color) in slices)
          TableRow(
            children: [
              Padding(
                padding: line,
                child: SizedBox(
                  width: Tokens.statsKeyBar,
                  height: Tokens.statusChipHeight,
                  child: ColoredBox(color: color),
                ),
              ),
              Padding(
                padding: line.copyWith(
                  left: Tokens.space3,
                  right: Tokens.space4,
                ),
                // under the ring YOU drops under the chip when the line is
                // short of room
                child: bars
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          StatusChip(status: status, open: true),
                          if (status == yours) ...[
                            const SizedBox(width: Tokens.space2),
                            _you,
                          ],
                        ],
                      )
                    : Wrap(
                        spacing: Tokens.space2,
                        runSpacing: Tokens.space1,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          StatusChip(status: status, open: true),
                          if (status == yours) _you,
                        ],
                      ),
              ),
              if (bars)
                _ShareBar(share: largest == 0 ? 0 : n / largest, color: color),
              Padding(
                padding: const EdgeInsets.only(left: Tokens.space4),
                child: Text(
                  formatCount(n),
                  textAlign: TextAlign.right,
                  style: count,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: Tokens.space3),
                child: Text(
                  formatShare(n, total),
                  textAlign: TextAlign.right,
                  style: share,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// A status's share as a bar in its colour on a dark track, square as
/// every flat part is.
class _ShareBar extends StatelessWidget {
  const _ShareBar({required this.share, required this.color});

  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: Tokens.statsShareBar,
      alignment: Alignment.centerLeft,
      color: Tokens.fieldFill,
      child: FractionallySizedBox(
        widthFactor: share.clamp(0.0, 1.0),
        heightFactor: 1,
        child: ColoredBox(color: color),
      ),
    );
  }
}

/// A count's share of [total] in whole percent; a share too small to round
/// to 1% still shows it is there.
String formatShare(int count, int total) {
  final percent = total == 0 ? 0.0 : count / total * 100;
  return percent > 0 && percent < 1 ? '<1%' : '${percent.round()}%';
}

/// The ring of how the lists split: a dark track, then each status an arc in
/// its colour from the top clockwise, a small gap between arcs, the user's
/// own status thicker.
class StatsRingPainter extends CustomPainter {
  StatsRingPainter({required this.slices, required this.total, this.yours});

  final List<StatsSlice> slices;
  final int total;
  final EntryStatus? yours;

  @override
  void paint(Canvas canvas, Size size) {
    // the circle leaves room for the thicker arc
    final radius = (size.shortestSide - Tokens.statsRingYours) / 2;
    final centre = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: centre, radius: radius);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = Tokens.statsRingStroke;
    canvas.drawCircle(centre, radius, paint..color = Tokens.fieldFill);
    if (total <= 0) return;
    // the gap is a length on the ring, turned into an angle
    final gap = Tokens.statsRingGap / radius;
    var start = -math.pi / 2;
    for (final (status, count, color) in slices) {
      if (count <= 0) continue;
      final sweep = count / total * 2 * math.pi;
      final drawn = sweep - gap;
      if (drawn > 0) {
        canvas.drawArc(
          rect,
          start,
          drawn,
          false,
          paint
            ..color = color
            ..strokeWidth = status == yours
                ? Tokens.statsRingYours
                : Tokens.statsRingStroke,
        );
      }
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(StatsRingPainter old) =>
      old.total != total || old.slices != slices || old.yours != yours;
}
