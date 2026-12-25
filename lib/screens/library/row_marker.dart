import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';

/// Marks a row as hovered and lets the menu key find the focused one.
class RowMarker extends ConsumerStatefulWidget {
  const RowMarker({
    super.key,
    required this.entryId,
    required this.openMenu,
    required this.child,
  });

  final String entryId;
  final VoidCallback openMenu;
  final Widget child;

  /// Marks [child] as inside the row [marker] stands for, so the menu key
  /// and the status keys find it from the focus. For what a row draws outside
  /// its own tree, such as its quick panel in an overlay entry.
  static Widget scope(RowMarker marker, Widget child) =>
      _RowScope(marker: marker, child: child);

  static RowMarker? ofFocus() {
    final context = FocusManager.instance.primaryFocus?.context;
    return context?.getInheritedWidgetOfExactType<_RowScope>()?.marker;
  }

  @override
  ConsumerState<RowMarker> createState() => _RowMarkerState();
}

class _RowMarkerState extends ConsumerState<RowMarker> {
  late final LibraryHoveredRow _hovered;

  @override
  void initState() {
    super.initState();
    _hovered = ref.read(libraryHoveredRowProvider.notifier);
  }

  // a row taken away under the pointer is never told the pointer left it.
  // Flutter looks for what is under the pointer now after this, so the same
  // row drawn anew there is marked again
  @override
  void dispose() {
    final entryId = widget.entryId;
    SchedulerBinding.instance.addPostFrameCallback(
      (_) => _hovered.clear(entryId),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => _hovered.set(widget.entryId),
    onExit: (_) => _hovered.clear(widget.entryId),
    child: _RowScope(marker: widget, child: widget.child),
  );
}

class _RowScope extends InheritedWidget {
  const _RowScope({required this.marker, required super.child});

  final RowMarker marker;

  @override
  bool updateShouldNotify(_RowScope oldWidget) =>
      oldWidget.marker.entryId != marker.entryId;
}
