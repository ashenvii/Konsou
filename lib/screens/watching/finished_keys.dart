import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../app/rate_toggle.dart';
import '../../app/toast_words.dart';
import '../../components/app_button.dart';
import '../../components/foot_room.dart';
import '../../components/motion.dart';
import '../../components/star_rating.dart';
import '../../design/tokens.dart';
import '../../library/library_row.dart';

/// Rate and Undo for a title completed on a phone while the page is open,
/// built by [builder] into its row, with the ten stars once Rate brought them
/// out.
class FinishedKeys extends ConsumerStatefulWidget {
  const FinishedKeys({super.key, required this.row, required this.builder});

  final LibraryRow row;
  final Widget Function(BuildContext context, Widget keys, Widget? stars)
  builder;

  @override
  ConsumerState<FinishedKeys> createState() => _FinishedKeysState();
}

class _FinishedKeysState extends ConsumerState<FinishedKeys> {
  var _open = false;
  final _starsKey = GlobalKey();

  // the last row of the page brings them out under the bar
  void _toggle(bool open) {
    setState(() => _open = open);
    if (!open) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final stars = _starsKey.currentContext?.findRenderObject() as RenderBox?;
      if (stars == null) return;
      final foot = FootRoom.of(context) + Tokens.space3;
      stars.showOnScreen(
        rect: Offset.zero & (stars.size + Offset(0, foot)),
        duration: chooseMotionDuration(context, Tokens.motionSlide),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final LibraryRow(:entryId, :score) = widget.row;
    return widget.builder(
      context,
      Wrap(
        spacing: Tokens.space2,
        runSpacing: Tokens.space2,
        children: [
          RateToggle(score: score, open: _open, onToggle: _toggle),
          AppButton(
            label: undoLabel,
            kind: ButtonKind.secondary,
            onPressed: () => ref.read(entryActionsProvider).undoFinish(entryId),
          ),
        ],
      ),
      !_open
          ? null
          : StarRating(
              key: _starsKey,
              spread: true,
              oneRow: true,
              value: score,
              labelFor: formatRateStarLabel,
              clearLabel: clearRatingLabel,
              onChanged: (score) {
                setState(() => _open = false);
                ref.read(entryActionsProvider).rate(entryId, score);
              },
            ),
    );
  }
}
