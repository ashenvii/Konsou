import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/flap.dart';
import 'shown_entries.dart';

/// An entry's count, which turns over like a split flap when something else
/// than a press here changed it, as another device does through sync. A press
/// changes it at once, with no turn.
class TurnedCount extends ConsumerWidget {
  const TurnedCount({
    super.key,
    required this.entryId,
    required this.plate,
    required this.child,
  });

  final String entryId;

  /// What it stands on, which fills the halves while they turn.
  final Color plate;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Flap(
    face: ref.watch(
      shownEntryProvider.select((map) => map.value?.countTurns(entryId) ?? 0),
    ),
    plate: plate,
    child: child,
  );
}
