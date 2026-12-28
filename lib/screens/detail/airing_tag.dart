import 'package:flutter/widgets.dart';

import '../../components/cap_centered.dart';
import '../../components/cap_centered_text.dart';
import '../../components/lamp.dart';
import '../../components/tipped_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/title_details.dart';
import '../../library/aired_episodes.dart';

/// The tag above the title of a title on the air: a lit lamp and "AIRING",
/// then the episodes out and when the next one comes in soft ink, on the
/// live wash. The lamp pulses, since the title is on the air right now.
class AiringTag extends StatelessWidget {
  const AiringTag({super.key, this.rest, this.shorter = const []});

  /// What [rest] gives way to, longest first, when the tag has not room for
  /// it whole ([describeAll]); the whole line then shows in a tip.
  final List<String> shorter;

  /// What follows "AIRING", such as "EP 8 · NEXT IN 3 DAYS"; null when
  /// neither can be told.
  final String? rest;

  /// The tag for [details] at [now], or null for a title not on the air.
  static AiringTag? of(TitleDetails details, DateTime now) {
    if (details.airingStatus != 'currently_airing') return null;
    final aired = countAiredEpisodes(
      airingStatus: details.airingStatus,
      mediaType: details.mediaType,
      startDate: details.startDate,
      broadcastTime: details.broadcastTime,
      total: details.episodes,
      now: now,
    );
    final next = aired == null
        ? null
        : findNextEpisode(
            aired: aired,
            startDate: details.startDate,
            broadcastTime: details.broadcastTime,
            total: details.episodes,
          );
    return AiringTag(
      rest: describe(
        aired: aired,
        daysToNext: next == null ? null : countDaysUntil(next, now),
      ),
    );
  }

  /// The words after "AIRING": the episodes out, then when the next one
  /// comes, today, tomorrow or in a count of days. Null when neither is known.
  static String? describe({int? aired, int? daysToNext}) {
    final parts = [
      if (aired != null && aired > 0) 'EP $aired',
      if (daysToNext != null)
        switch (daysToNext) {
          <= 0 => 'NEXT TODAY',
          1 => 'NEXT TOMORROW',
          _ => 'NEXT IN $daysToNext DAYS',
        },
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  /// [describe] and then what it shortens to, longest first: NEXT goes
  /// first, then the episodes (DECISIONS "Row text").
  static List<String> describeAll({int? aired, int? daysToNext}) {
    final days = switch (daysToNext) {
      null => null,
      <= 0 => 'TODAY',
      1 => 'TOMORROW',
      _ => 'IN $daysToNext DAYS',
    };
    final eps = aired != null && aired > 0 ? 'EP $aired' : null;
    return [
      if (eps != null && days != null) ...[
        'EP $aired · NEXT $days',
        'EP $aired · $days',
        days,
      ] else if (days != null) ...[
        'NEXT $days',
        days,
      ] else
        ?eps,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final rest = this.rest;
    final quiet = AppText.label(Tokens.inkSoft, bold: true, size: Tokens.text1);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Tokens.space2,
        vertical: Tokens.space1,
      ),
      color: Tokens.liveWash,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Lamp(lit: Tokens.live, pulse: true),
          const SizedBox(width: Tokens.space2),
          CapCenteredText(
            'AIRING',
            style: AppText.label(Tokens.ink, bold: true, size: Tokens.text1),
          ),
          if (rest != null)
            Flexible(
              child: CapCentered(
                style: quiet,
                child: TippedText(
                  ' · $rest',
                  shorter: [for (final line in shorter) ' · $line'],
                  style: quiet,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
