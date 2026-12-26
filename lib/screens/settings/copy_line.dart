import 'package:flutter/widgets.dart';

import '../../app/settings_providers.dart';
import '../../components/app_button.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/count_format.dart';
import '../../library/when_format.dart';
import 'settings_row.dart';

/// When [copy] was made: its day, and the time for one made before a large
/// change.
String formatCopyTime(LocalCopy copy, DateTime now, {bool inSentence = false}) {
  final day = formatDay(copy.savedAt, now, inSentence: inSentence);
  return copy.isExtra ? '$day, ${formatClock(copy.savedAt)}' : day;
}

/// What happened since a version, "3 titles added, 12 episodes watched"; null
/// when nothing did, or when it cannot be told.
String? formatCopyChanges(CopyChanges? since) {
  if (since == null) return null;
  final parts = [
    if (since.added > 0) '${formatCountOf(since.added, 'title')} added',
    if (since.removed > 0) '${formatCountOf(since.removed, 'title')} removed',
    if (since.watched > 0) '${formatCountOf(since.watched, 'episode')} watched',
    if (since.changed > 0) '${formatCountOf(since.changed, 'title')} edited',
  ];
  return parts.isEmpty ? null : parts.join(', ');
}

/// One saved version: when and why it was saved, how many titles it holds,
/// what happened since, and Restore.
class CopyLine extends StatelessWidget {
  const CopyLine({
    super.key,
    required this.copy,
    required this.now,
    required this.onRestore,
  });

  final LocalCopy copy;
  final DateTime now;
  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context) {
    final muted = AppText.caption(Tokens.inkMuted).wrapped;
    final why = switch (copy.before) {
      ListChange.add => 'Before you added a list',
      ListChange.join => 'Before you signed in to Google',
      ListChange.restore => 'Before you restored a version',
      ListChange.delete => 'Before you deleted your library',
      ListChange.update => 'Before Konsou was updated',
      null => copy.isExtra ? 'Before a large change' : null,
    };
    final titles = formatCountOf(copy.titles, 'title');
    final changes = formatCopyChanges(copy.since);
    final restore = AppButton(
      label: 'Restore',
      kind: ButtonKind.secondary,
      onPressed: onRestore,
    );
    final crowded = SettingsRow.isCrowded(context);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          formatCopyTime(copy, now),
          style: AppText.label(Tokens.ink).wrapped,
        ),
        Text(why == null ? titles : '$why, $titles', style: muted),
        if (copy.since != null)
          Text(
            changes == null ? 'Nothing changed since' : 'Since then: $changes',
            style: AppText.caption(Tokens.inkSoft).wrapped,
          ),
        // large text leaves the key no room beside the words
        if (crowded) ...[const SizedBox(height: Tokens.space2), restore],
      ],
    );
    return crowded
        ? words
        : Row(
            children: [
              Expanded(child: words),
              const SizedBox(width: Tokens.space4),
              restore,
            ],
          );
  }
}
