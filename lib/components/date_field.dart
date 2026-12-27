import 'dart:math' show min;

import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'app_scroll_behavior.dart';
import 'app_popover.dart';
import 'floating_panel.dart';
import 'hairline.dart';
import 'hover_mark.dart';
import 'menu_chevron.dart';
import 'cap_centered_text.dart';
import 'pressable.dart';
import 'text_action.dart';
import 'icon_square_button.dart';
import 'touch_target.dart';
import '../icons/app_icons.dart';
import '../library/row_labels.dart';

// the most a month reaches over, so the panel keeps its height
const _weeks = 6;

const _weekdays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

/// A button showing a date that opens a month grid, with a Clear row. Flutter's
/// own date picker is a Material dialog, so it is not used.
class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.value,
    required this.onChanged,
    this.latest,
    this._fill,
  });

  final DateTime? value;

  /// The field's color; the ground when it sits on a filled plate.
  Color get fill => _fill ?? Tokens.surface;
  final Color? _fill;

  /// Gets the picked day at noon, so a move between time zones keeps it.
  final ValueChanged<DateTime?> onChanged;

  /// The last day that can be picked. Null allows any day.
  final DateTime? latest;

  @override
  Widget build(BuildContext context) {
    return AppPopover(
      gap: Tokens.space1,
      builder: (context, handle) => Pressable(
        onPressed: handle.open,
        expanded: handle.isOpen,
        builder: (context, state) => HoverMark(
          on: state.hovered || state.focused || handle.isOpen,
          corners: Tokens.wellCorners,
          child: Container(
            width: Tokens.findFieldWidth,
            height: TouchTarget.keyHeight,
            padding: const EdgeInsets.only(left: Tokens.space3),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: Tokens.wellCorners,
            ),
            child: Row(
              children: [
                Expanded(
                  child: CapCenteredText(
                    value == null ? 'Not set' : formatDate(value!),
                    style: AppText.label(
                      value == null ? Tokens.inkSoft : Tokens.ink,
                    ),
                  ),
                ),
                MenuChevron(color: Tokens.inkMuted, open: handle.isOpen),
                const SizedBox(width: Tokens.space2),
              ],
            ),
          ),
        ),
      ),
      popoverBuilder: (context, handle) => _CalendarPanel(
        builder: (days) => _MonthGrid(
          days: days,
          selected: value,
          latest: latest,
          onPicked: (date) {
            onChanged(date);
            handle.close();
          },
        ),
      ),
    );
  }
}

/// The room of one day in the calendar, and what is left at the panel's sides.
typedef _DayRoom = ({double width, double height, double side});

/// The calendar's panel, given how big a day is in the window's room: as tall
/// as a finger needs on a touch screen, and as wide where seven fit, else a
/// seventh of the room.
class _CalendarPanel extends StatelessWidget {
  const _CalendarPanel({required this.builder});

  final Widget Function(_DayRoom days) builder;

  @override
  Widget build(BuildContext context) {
    final height = TouchTarget.active
        ? Tokens.touchTarget
        : TouchTarget.keyHeight;
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth;
        final width = min(height, room / DateTime.daysPerWeek);
        final week = width * DateTime.daysPerWeek;
        final side = min(Tokens.space2, (room - week) / 2);
        return SizedBox(
          width: week + side * 2,
          child: FloatingPanel(
            child: builder((width: width, height: height, side: side)),
          ),
        );
      },
    );
  }
}

/// One month of days, Monday first, with arrows to move between months, and
/// Clear under it. In a window too low for all of it the weeks and Clear
/// scroll under the month's name.
class _MonthGrid extends StatefulWidget {
  const _MonthGrid({
    required this.days,
    required this.selected,
    required this.onPicked,
    this.latest,
  });

  final _DayRoom days;
  final DateTime? selected;
  final DateTime? latest;
  final ValueChanged<DateTime?> onPicked;

  @override
  State<_MonthGrid> createState() => _MonthGridState();
}

class _MonthGridState extends State<_MonthGrid> {
  late DateTime _month = _firstOf(
    widget.selected ?? widget.latest ?? DateTime.now(),
  );

  // the day it opens on: the one set, else the last that can be picked
  final _openedOn = GlobalKey();

  static DateTime _firstOf(DateTime d) => DateTime(d.year, d.month);

  @override
  void initState() {
    super.initState();
    // on a phone's side the last weeks start under the panel's foot
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final day = _openedOn.currentContext;
      if (day == null) return;
      Scrollable.of(day).position.ensureVisible(
        day.findRenderObject()!,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  void _move(int by) =>
      setState(() => _month = DateTime(_month.year, _month.month + by));

  @override
  Widget build(BuildContext context) {
    final cell = widget.days.width;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    // DateTime.weekday is 1 for Monday
    final lead = _month.weekday - 1;
    final today = DateTime.now();
    final selected = widget.selected;
    final latest = widget.latest;
    final isLastMonth = latest != null && !_month.isBefore(_firstOf(latest));
    bool same(DateTime a, DateTime b) =>
        a.year == b.year && a.month == b.month && a.day == b.day;
    final sides = EdgeInsets.symmetric(horizontal: widget.days.side);
    final head = Padding(
      padding: sides.copyWith(top: Tokens.space2),
      child: Column(
        children: [
          Row(
            children: [
              IconSquareButton(
                icon: AppIcons.chevronLeft,
                label: 'Previous month',
                onPressed: () => _move(-1),
              ),
              Expanded(
                // smaller rather than on two lines when the text is large
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${formatMonth(_month.month)} ${_month.year}',
                    style: AppText.label(Tokens.ink, bold: true),
                  ),
                ),
              ),
              IconSquareButton(
                icon: AppIcons.chevronRight,
                label: 'Next month',
                onPressed: isLastMonth ? null : () => _move(1),
              ),
            ],
          ),
          Row(
            children: [
              for (final day in _weekdays)
                SizedBox(
                  width: cell,
                  height: TouchTarget.keyHeight,
                  child: Center(
                    child: Text(day, style: AppText.caption(Tokens.inkSoft)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
    final weeks = Padding(
      padding: sides.copyWith(bottom: Tokens.space2),
      child: Column(
        children: [
          for (var week = 0; week < _weeks; week++)
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  _cellFor(
                    week * 7 + col - lead + 1,
                    days,
                    today,
                    selected,
                    same,
                  ),
              ],
            ),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        head,
        Flexible(
          child: ScrollConfiguration(
            // still while all of it fits
            behavior: ScrollConfiguration.of(context)
                .copyWith(scrollbars: false, physics: AppScrollBehavior.bounce),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  weeks,
                  const Hairline.inPanel(),
                  Container(
                    padding: const EdgeInsets.all(Tokens.space2),
                    alignment: Alignment.centerLeft,
                    child: IntrinsicWidth(
                      child: TextAction(
                        label: 'Clear',
                        onPressed: selected == null
                            ? null
                            : () => widget.onPicked(null),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _cellFor(
    int day,
    int days,
    DateTime today,
    DateTime? selected,
    bool Function(DateTime, DateTime) same,
  ) {
    final width = widget.days.width;
    final height = widget.days.height;
    if (day < 1 || day > days) return SizedBox(width: width, height: height);
    final date = DateTime(_month.year, _month.month, day);
    final isSelected = selected != null && same(date, selected);
    final isToday = same(date, today);
    final latest = widget.latest;
    final allowed = latest == null || !date.isAfter(latest);
    final openedOn = selected ?? latest ?? today;
    final cell = Pressable(
      label: formatDate(date),
      selected: isSelected,
      // the day already set keeps the time it was saved with
      onPressed: allowed
          ? () => widget.onPicked(
              isSelected
                  ? selected
                  : DateTime(_month.year, _month.month, day, 12),
            )
          : null,
      builder: (context, state) => HoverMark(
        on: state.hovered && !isSelected,
        corners: Tokens.keyCorners,
        child: Container(
          width: TouchTarget.keyHeight,
          height: TouchTarget.keyHeight,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? Tokens.popFill : null,
            borderRadius: Tokens.keyCorners,
          ),
          // the date says it
          child: ExcludeSemantics(
            child: Text(
              '$day',
              style: AppText.tally(
                isSelected
                    ? Tokens.onPop
                    : !allowed
                    ? Tokens.inkMuted
                    : (isToday ? Tokens.pop : Tokens.ink),
              ),
            ),
          ),
        ),
      ),
    );
    return SizedBox(
      key: same(date, openedOn) ? _openedOn : null,
      width: width,
      height: height,
      child: cell,
    );
  }
}
