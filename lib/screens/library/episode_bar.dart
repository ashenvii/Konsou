import 'package:flutter/widgets.dart';

import '../../components/progress_bar.dart';
import '../../design/tokens.dart';
import '../../library/entry_status.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';

/// How far a Library title is, as a bar every title has whatever its status,
/// so it never moves: garnet for what you watch, green and full for what is
/// completed, grey for the rest, empty for one not started.
class EpisodeBar extends StatelessWidget {
  const EpisodeBar(this.row, {super.key});

  final LibraryRow row;

  @override
  Widget build(BuildContext context) {
    final completed = row.status == EntryStatus.completed;
    return ProgressBar(
      completed ? 1 : getWatchedShare(row) ?? 0,
      color: completed
          ? Tokens.liveFill
          : row.status.isWatching
          ? Tokens.pop
          : Tokens.inkMuted,
    );
  }
}
