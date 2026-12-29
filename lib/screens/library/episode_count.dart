import 'package:flutter/widgets.dart';

import '../../components/cap_centered.dart';
import '../../app/turned_count.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';

/// A Library title's episodes, always written the same way: "0 / 28",
/// "4 / 12", "12 / 12". They shrink only where there is no room for them.
class EpisodeCount extends StatelessWidget {
  const EpisodeCount(this.row, {super.key, required this.plate});

  final LibraryRow row;

  /// What it stands on, behind the number while it turns over.
  final Color plate;

  @override
  Widget build(BuildContext context) {
    final count = countLibraryRow(row);
    return Semantics(
      label: '${count.done} of ${count.total} episodes',
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: TurnedCount(
          entryId: row.entryId,
          plate: plate,
          child: CapCentered(
            style: AppText.tally(Tokens.ink),
            child: Text.rich(
              TextSpan(
                text: count.done,
                style: AppText.tally(Tokens.ink),
                children: [
                  TextSpan(text: ' / ', style: AppText.tally(Tokens.inkMuted)),
                  TextSpan(text: count.total),
                ],
              ),
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ),
      ),
    );
  }
}
