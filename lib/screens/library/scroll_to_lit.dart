import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/open_layer.dart';
import '../../design/tokens.dart';
import '../../library/library_row.dart';

/// Scrolls the Library to the row Undo or Redo just changed, when it is out
/// of view. Nothing moves while something is open over the page, while the
/// list is scrolling, or when no row shown holds the title.
class ScrollToLit extends ConsumerStatefulWidget {
  const ScrollToLit({
    super.key,
    required this.rows,
    required this.controller,
    required this.coveredTop,
    required this.findPlace,
    required this.child,
  });

  final List<LibraryRow> rows;
  final ScrollController controller;

  /// How much of the view's top the page lies over.
  final ValueListenable<double> coveredTop;

  /// Where the row at an index starts in the scroll view, and its height.
  final ({double top, double height}) Function(int index) findPlace;
  final Widget child;

  @override
  ConsumerState<ScrollToLit> createState() => _ScrollToLitState();
}

class _ScrollToLitState extends ConsumerState<ScrollToLit> {
  // the entries wanted in view until their light goes out, and the row they
  // were last found at: a reload can bring the row, or move it
  Set<String>? _wanted;
  int? _found;

  void _follow(Set<String>? entryIds) {
    _wanted = entryIds;
    _found = null;
    if (entryIds != null) _scheduleScroll();
  }

  @override
  void didUpdateWidget(ScrollToLit old) {
    super.didUpdateWidget(old);
    if (_wanted != null && !identical(old.rows, widget.rows)) _scheduleScroll();
  }

  void _scheduleScroll() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) _scroll();
  });

  void _scroll() {
    final wanted = _wanted;
    final controller = widget.controller;
    if (wanted == null || !controller.hasClients) return;
    final index = widget.rows.indexWhere(
      (row) => row.entryIds.any(wanted.contains),
    );
    if (index < 0 || index == _found) return;
    _found = index;
    final position = controller.position;
    if (OpenLayer.isAnyOpen || position.isScrollingNotifier.value) return;
    final (:top, :height) = widget.findPlace(index);
    final view = position.viewportDimension;
    final covered = widget.coveredTop.value;
    if (top >= position.pixels + covered &&
        top + height <= position.pixels + view) {
      return;
    }
    // to the middle of what the page's top leaves free
    final target = (top - (view + covered - height) / 2).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpTo(target);
      return;
    }
    // a row far away is first brought within one screen, so the rows between
    // are not all built on the way
    final away = target - position.pixels;
    if (away.abs() > view) controller.jumpTo(target - view * away.sign);
    controller.animateTo(
      target,
      duration: Tokens.motionSlide,
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(libraryLitProvider, (_, lit) => _follow(lit?.entryIds));
    return widget.child;
  }
}
