import 'dart:math' show max, min;

import 'package:flutter/widgets.dart';

import '../../components/page_frame.dart';
import '../../components/touch_target.dart';
import '../../design/tokens.dart';
import '../../library/quick_search.dart';
import 'found_card.dart';

/// How cards stand across a page [width] wide: three on a phone upright, as
/// many as have the room anywhere else, and fewer with large text.
({int across, double card}) fitCards(double width, TextScaler textScaler) {
  final least = max(
    1.0,
    textScaler.scale(
      TouchTarget.active
          ? Tokens.foundCardPhoneWidth
          : Tokens.foundCardMinWidth,
    ),
  );
  final room = width - 2 * PageFrame.edge;
  final across = max(2, (room + Tokens.space3) ~/ (least + Tokens.space3));
  // an even width, so a cover two by three ends on a whole pixel
  final card =
      ((room - (across - 1) * Tokens.space3) / across / 2).floor() * 2.0;
  return (across: across, card: card);
}

/// One line of cards of a grid, the titles of [rows] from [from] on. With no
/// [rows] yet it holds their place.
class CardLine extends StatelessWidget {
  const CardLine({
    super.key,
    required this.rows,
    required this.from,
    required this.across,
    required this.card,
    required this.onOpen,
    this.lineOf,
  });

  final List<QuickRow>? rows;
  final int from;
  final int across;
  final double card;
  final ValueChanged<QuickRow> onOpen;

  /// See [FoundCard.line].
  final String Function(QuickRow row)? lineOf;

  @override
  Widget build(BuildContext context) {
    final rows = this.rows;
    final to = min(from + across, rows?.length ?? from + across);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        PageFrame.edge,
        0,
        PageFrame.edge,
        Tokens.space4,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Tokens.space3,
        children: [
          for (var i = from; i < to; i++)
            SizedBox(
              width: card,
              child: rows == null
                  ? FoundCardSkeleton(width: card)
                  : FoundCard(
                      key: ValueKey(rows[i].key),
                      row: rows[i],
                      width: card,
                      onOpen: onOpen,
                      line: lineOf?.call(rows[i]),
                    ),
            ),
        ],
      ),
    );
  }
}
