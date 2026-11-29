import 'package:flutter/widgets.dart';

import '../../components/app_popover.dart';
import '../../components/menu_chevron.dart';
import '../../components/one_line_text.dart';
import '../../components/pressable.dart';
import '../../components/toggle_chip.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// One of the filter bar's dropdowns: a well that reads what is set ("Any"
/// until then), pop once set, opening [panel] under it on a click. [content]
/// replaces the reading, as More's icon and count do.
class FilterDropdown extends StatefulWidget {
  const FilterDropdown({
    super.key,
    required this.label,
    required this.on,
    required this.panel,
    this.summary,
    this.content,
    this.width = fullWidth,
  });

  /// The dropdown's width where the bar has room; it narrows when not.
  static const fullWidth = Tokens.space5 * 5 + Tokens.space4;

  final String label;
  final String? summary;
  final Widget Function(Color color)? content;
  final bool on;
  final WidgetBuilder panel;
  final double? width;

  @override
  State<FilterDropdown> createState() => _FilterDropdownState();
}

class _FilterDropdownState extends State<FilterDropdown> {
  final _well = GlobalKey();

  // a panel taller than the room under the bar scrolls there instead of
  // moving up over the bar
  double _roomBelow(BuildContext context) {
    final box = _well.currentContext?.findRenderObject() as RenderBox?;
    final window = MediaQuery.sizeOf(context).height;
    if (box == null || !box.hasSize) return window;
    final bottom = box.localToGlobal(Offset(0, box.size.height)).dy;
    return window - bottom - Tokens.space1 - Tokens.space4;
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    final summary = widget.summary;
    final on = widget.on;
    final content = widget.content;
    return AppPopover(
      gap: Tokens.space1,
      builder: (context, handle) => Pressable(
        label: summary == null ? label : '$label, $summary',
        expanded: handle.isOpen,
        onPressed: handle.open,
        builder: (context, state) {
          final lit = state.hovered || state.focused || handle.isOpen;
          final color = choiceInk(on: on, lit: lit);
          return Container(
            key: _well,
            width: widget.width,
            height: Tokens.controlHeight,
            padding: const EdgeInsets.only(left: Tokens.space2),
            decoration: choiceDecoration(on: on, lit: lit),
            child: Row(
              // a reading fills the well; More's content sizes it
              mainAxisSize: content == null
                  ? MainAxisSize.max
                  : MainAxisSize.min,
              children: [
                if (content case final content?)
                  content(color)
                else
                  Expanded(
                    child: OneLineText(
                      summary ?? '',
                      style: AppText.label(color, size: Tokens.text1),
                    ),
                  ),
                MenuChevron(color: color, open: handle.isOpen),
                const SizedBox(width: Tokens.space1),
              ],
            ),
          );
        },
      ),
      // focus moves into the panel, so Escape and Tab reach it
      popoverBuilder: (context, handle) => Focus(
        autofocus: true,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: _roomBelow(context)),
          child: widget.panel(context),
        ),
      ),
    );
  }
}
