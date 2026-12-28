import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/icon_def.dart';
import 'motion.dart';
import 'tab_key.dart';

/// One name of a [TabRow], with the icon before it and the count after it when
/// it has them.
typedef TabName = ({String label, IconDef? icon, String? count});

/// Tabs side by side, to swipe where they do not fit, with the [shown] one
/// brought into view. Its [padding] scrolls with them, so they pass under the
/// edge of whatever they stand in.
class TabRow extends StatefulWidget {
  const TabRow({
    super.key,
    required this.tabs,
    required this.shown,
    required this.onPick,
    this.padding = EdgeInsets.zero,
  });

  final List<TabName> tabs;

  /// Which of [tabs] is on.
  final int shown;
  final ValueChanged<int> onPick;
  final EdgeInsets padding;

  @override
  State<TabRow> createState() => _TabRowState();
}

class _TabRowState extends State<TabRow> {
  final _shown = GlobalKey();

  @override
  void initState() {
    super.initState();
    _bringIn(slides: false);
  }

  @override
  void didUpdateWidget(TabRow old) {
    super.didUpdateWidget(old);
    if (old.shown != widget.shown) _bringIn();
  }

  void _bringIn({bool slides = true}) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final name = _shown.currentContext;
        if (name == null) return;
        Scrollable.ensureVisible(
          name,
          alignment: 0.5,
          duration: slides
              ? chooseMotionDuration(name, Tokens.motionSlide)
              : Duration.zero,
          curve: Curves.easeOut,
        );
      });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: widget.padding,
    child: Row(
      spacing: Tokens.space1,
      children: [
        for (final (index, tab) in widget.tabs.indexed)
          KeyedSubtree(
            key: index == widget.shown ? _shown : ValueKey(index),
            child: TabKey(
              label: tab.label,
              icon: tab.icon,
              count: tab.count,
              selected: index == widget.shown,
              onPressed: () => widget.onPick(index),
            ),
          ),
      ],
    ),
  );
}
