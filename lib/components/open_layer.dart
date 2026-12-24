import 'package:flutter/widgets.dart';

/// Something open over the page: a menu, a panel, a sheet, a large picture.
/// It takes the keyboard as it opens and gives it back as it closes, so keys
/// go to what is shown, and the page's own keys ask [isAnyOpen] and wait.
class OpenLayer extends StatefulWidget {
  const OpenLayer({super.key, this.open = true, required this.child});

  /// Off while it fades out.
  final bool open;
  final Widget child;

  static final _open = <_OpenLayerState>{};

  /// Whether anything is open over the page.
  /// One on a page with another page over it does not count.
  static bool get isAnyOpen =>
      _open.any((layer) => layer._page?.isCurrent ?? true);

  @override
  State<OpenLayer> createState() => _OpenLayerState();
}

class _OpenLayerState extends State<OpenLayer> {
  final _scope = FocusScopeNode();
  ModalRoute<void>? _page;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page = ModalRoute.of(context);
  }

  void _follow() {
    if (!widget.open) {
      OpenLayer._open.remove(this);
      return;
    }
    OpenLayer._open.add(this);
    // asked for: autofocus gives way to the page, which has the focus. A
    // field inside that wants it still gets it
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.open) _scope.requestFocus();
    });
  }

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(OpenLayer old) {
    super.didUpdateWidget(old);
    if (widget.open != old.open) _follow();
  }

  @override
  void dispose() {
    OpenLayer._open.remove(this);
    _scope.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeFocus(
    excluding: !widget.open,
    child: FocusScope(node: _scope, child: widget.child),
  );
}
