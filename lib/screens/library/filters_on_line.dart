import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../components/flat_key.dart';
import '../../components/pressable.dart';
import '../../components/tap_room.dart';
import '../../components/text_action.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../library/library_filter.dart';

/// The filters that are on, as one line under the Library's heading: each a
/// pop chip naming it, which opens the filters there, with an X that takes it
/// off, then Clear all. Chips past the line's width scroll sideways (touchpad,
/// Shift and the wheel, or a drag) while Clear all stays in place, so every
/// filter can be seen and taken off in one click. On a touch screen the chips
/// are taller, their words larger, and the X stands apart behind a line.
class FiltersOnLine extends StatelessWidget {
  const FiltersOnLine({
    super.key,
    required this.filter,
    required this.onOpen,
    required this.onClear,
    required this.onClearAll,
  });

  final LibraryFilter filter;

  /// Opens the filters where this one is set.
  final ValueChanged<FilterField> onOpen;
  final ValueChanged<FilterField> onClear;
  final VoidCallback onClearAll;

  /// How much room it takes under the heading.
  static double get height =>
      (TouchTarget.active ? _chipHeight : Tokens.controlHeight) + Tokens.space2;

  static double get _chipHeight =>
      TouchTarget.active ? Tokens.chipTouchHeight : Tokens.chipHeight;

  static const _gap = Tokens.space2;

  static const _decoration = BoxDecoration(
    color: Tokens.popFill,
    borderRadius: Tokens.keyCorners,
  );

  static TextStyle _style(Color color) => TouchTarget.active
      ? AppText.label(color, size: Tokens.chipTouchText)
      : AppText.caption(color);

  static String _text(LibraryFilter filter, FilterField field) =>
      '${formatFilterField(field)}: ${formatFilterSummary(filter, field)}';

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: TouchTarget.active ? height : Tokens.controlHeight,
      child: Row(
        children: [
          Flexible(
            // a finger just over or under a chip is on it
            child: TapRoom.around(
              child: ScrollConfiguration(
                // a mouse drags it too; the wheel stays with the rows
                behavior: ScrollConfiguration.of(context).copyWith(
                  scrollbars: false,
                  dragDevices: PointerDeviceKind.values.toSet(),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final field in FilterField.values.where(filter.isOn))
                        Padding(
                          padding: const EdgeInsets.only(right: _gap),
                          child: _Chip(
                            text: _text(filter, field),
                            name: formatFilterField(field),
                            onOpen: () => onOpen(field),
                            onClear: () => onClear(field),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          TextAction(label: 'Clear all', quiet: true, onPressed: onClearAll),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.text,
    required this.name,
    required this.onOpen,
    required this.onClear,
  });

  final String text;
  final String name;
  final VoidCallback onOpen;
  final VoidCallback onClear;

  // washed under the pointer as every key is
  Widget _part(PressState state, Widget child) => FlatKey(
    lit: state.hovered || state.focused,
    sunk: state.pressed,
    shrink: false,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final height = FiltersOnLine._chipHeight;
    final touch = TouchTarget.active;
    return Container(
      height: height,
      decoration: FiltersOnLine._decoration,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TapRoom(
            child: Pressable(
              label: 'Change $text',
              onPressed: onOpen,
              builder: (context, state) => _part(
                state,
                Container(
                  height: height,
                  padding: EdgeInsets.symmetric(
                    horizontal: touch ? Tokens.space3 : Tokens.space2,
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: ExcludeSemantics(
                      child: CapCenteredText(
                        text,
                        style: FiltersOnLine._style(Tokens.onPop),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (touch)
            SizedBox(
              width: 1,
              height: height,
              child: ColoredBox(
                color: Tokens.onPop.withValues(alpha: Tokens.chipLineAlpha),
              ),
            ),
          TapRoom(
            child: Pressable(
              label: 'Remove $name',
              onPressed: onClear,
              builder: (context, state) => _part(
                state,
                SizedBox(
                  width: touch ? Tokens.touchTarget : height,
                  height: height,
                  child: const Center(
                    child: AppIcon(
                      AppIcons.close,
                      size: Tokens.text1,
                      color: Tokens.onPop,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
