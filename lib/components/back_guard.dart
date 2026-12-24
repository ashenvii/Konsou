import 'package:flutter/widgets.dart';

/// Takes Back (Alt Left, the mouse's back button, a phone's Back) while
/// [child] shows, so something open over the page closes before the page
/// goes: a sheet asks first when it has changes. The newest guard shown takes
/// it; one on a page with another page over it waits.
class BackGuard extends StatefulWidget {
  const BackGuard({
    super.key,
    this.on = true,
    required this.onBack,
    required this.child,
  });

  /// Off while it leaves.
  final bool on;

  final VoidCallback onBack;
  final Widget child;

  static final _shown = <_BackGuardState>[];

  /// Whether any guard is shown.
  static bool get isAnyShown => _newest != null;

  static _BackGuardState? get _newest =>
      _shown.where((guard) => guard._takesBack).lastOrNull;

  /// Gives Back to the newest guard shown. False when none is shown, and the
  /// page should go back.
  static bool takeBack() {
    final newest = _newest;
    newest?.widget.onBack();
    return newest != null;
  }

  @override
  State<BackGuard> createState() => _BackGuardState();
}

class _BackGuardState extends State<BackGuard> {
  ModalRoute<void>? _page;

  bool get _takesBack => widget.on && (_page?.isCurrent ?? true);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page = ModalRoute.of(context);
  }

  @override
  void initState() {
    super.initState();
    BackGuard._shown.add(this);
  }

  @override
  void dispose() {
    BackGuard._shown.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
