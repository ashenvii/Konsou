import 'package:flutter/widgets.dart';

/// Takes Back (Alt Left, the mouse's back button) while [child] shows, so
/// something open over the page closes before the page goes: a sheet asks
/// first when it has changes. The newest guard shown takes it.
class BackGuard extends StatefulWidget {
  const BackGuard({super.key, required this.onBack, required this.child});

  final VoidCallback onBack;
  final Widget child;

  static final _shown = <_BackGuardState>[];

  /// Whether any guard is shown.
  static bool get isAnyShown => _shown.isNotEmpty;

  /// Gives Back to the newest guard shown. False when none is shown, and the
  /// page should go back.
  static bool takeBack() {
    if (_shown.isEmpty) return false;
    _shown.last.widget.onBack();
    return true;
  }

  @override
  State<BackGuard> createState() => _BackGuardState();
}

class _BackGuardState extends State<BackGuard> {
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
