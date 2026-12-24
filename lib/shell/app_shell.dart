import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

import '../components/countdown.dart';
import '../design/timings.dart';
import '../components/touch_target.dart';
import '../design/tokens.dart';
import 'maximize_button_link.dart';
import 'shell_scene.dart';
import 'window_config.dart';
import 'title_bar.dart';
import 'window_memory.dart';

/// The window frame around every page: title bar, rail, page and overlays. On
/// a phone only the page and the overlays.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.child,
    this.rail,
    this.overlay,
    this.beforeClose,
    this.onFocus,
    this.openSupport,
    this.search,
    this.wordmark,
    this.cloud,
    this.scene,
  });

  final Widget child;

  final Widget? rail;

  /// Drawn over the page, told how wide the rail beside it is.
  final Widget Function(double leftInset)? overlay;

  final Future<void> Function()? beforeClose;

  /// Runs each time the window comes to the front.
  final VoidCallback? onFocus;

  /// Opens the support page from the heart. Null leaves the heart inert.
  final Future<void> Function()? openSupport;

  /// The title bar's search field; the closed one when null.
  final Widget? search;

  /// The wordmark in the title bar; plain Konsou when null.
  final Widget? wordmark;

  /// The sync cloud beside the wordmark.
  final Widget? cloud;

  /// The picture behind the title bar and the rail; the lit one when null.
  final Widget? scene;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WindowListener {
  // trust window events for maximized: asking during restore wipes the save
  bool _maximized = false;
  bool _restoring = true;
  bool _closing = false;
  bool _fullScreen = false;
  bool _switchingFullScreen = false;
  var _maximizeButton = MaximizeButtonState.none;
  // saving the window's place waits for it to stop moving
  late final Countdown _saveWait = Countdown(onDone: _save);
  late final Countdown _restoreWait = Countdown(
    onDone: () => _restoring = false,
  );

  @override
  void initState() {
    super.initState();
    if (!Platform.isWindows) return;
    windowManager.addListener(this);
    HardwareKeyboard.instance.addHandler(_onKey);
    listenToMaximizeButton((state) {
      if (mounted) setState(() => _maximizeButton = state);
    });
    WindowMemory.load().then((saved) {
      if (!mounted) return;
      setState(() => _maximized = saved?.maximized ?? false);
      // first run: save the real size so restoring from maximized has one
      if (saved == null) _save();
    });
    // ignore the resize and move events caused by restoring the window.
    _restoreWait.start(Timings.windowRestoreSettle);
  }

  @override
  void dispose() {
    _saveWait.dispose();
    _restoreWait.dispose();
    if (Platform.isWindows) {
      windowManager.removeListener(this);
      HardwareKeyboard.instance.removeHandler(_onKey);
      listenToMaximizeButton(null);
    }
    super.dispose();
  }

  // alt f4, the taskbar and the window menu close here too
  @override
  void onWindowClose() => _close();

  @override
  void onWindowFocus() => widget.onFocus?.call();

  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    // the window goes at once; the last save and sync finish out of sight
    try {
      await windowManager.hide();
    } catch (_) {
      // a window that will not hide still has to close
    }
    // save a change made in the last moments before quitting.
    if (_saveWait.running) {
      _saveWait.cancel();
      try {
        await _save();
      } catch (_) {
        // losing the last window position must never stop the app closing.
      }
    }
    try {
      await widget.beforeClose?.call();
    } catch (_) {
      // a failed shutdown step must never stop the app closing
    }
    await windowManager.destroy();
  }

  @override
  void onWindowMaximize() {
    setState(() => _maximized = true);
    _scheduleSave();
  }

  @override
  void onWindowUnmaximize() {
    setState(() => _maximized = false);
    _scheduleSave();
  }

  // the window package keeps quiet when full screen goes back to maximized,
  // then reports the next restore as leaving full screen
  @override
  void onWindowLeaveFullScreen() => onWindowUnmaximize();

  @override
  void onWindowResized() => _scheduleSave();

  @override
  void onWindowMoved() => _scheduleSave();

  void _scheduleSave() {
    if (_restoring || _fullScreen) return;
    _saveWait.start(Timings.windowSaveDelay);
  }

  Future<void> _save() async {
    // the window comes back to its place from before full screen, so that is
    // the one to keep
    if (_fullScreen) return;
    final old = await WindowMemory.load();
    if (_maximized) {
      // keep the last normal size and position, only flip the flag.
      await WindowMemory(
        size: old?.size ?? WindowConfig.startSize,
        position: old?.position ?? WindowConfig.startPosition,
        maximized: true,
      ).save();
      return;
    }
    await WindowMemory(
      size: await windowManager.getSize(),
      position: await windowManager.getPosition(),
      maximized: false,
    ).save();
  }

  // F11 is heard here and not with the app's other keys: it moves the window,
  // which only Windows has
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.f11) {
      return false;
    }
    _toggleFullScreen();
    return true;
  }

  Future<void> _toggleFullScreen() async {
    if (_switchingFullScreen) return;
    _switchingFullScreen = true;
    try {
      final full = !_fullScreen;
      // a move or resize still waiting to be saved
      if (full && _saveWait.running) {
        _saveWait.cancel();
        await _save();
      }
      if (full && mounted) setState(() => _fullScreen = true);
      // Windows would maximize or restore the full screen window itself, so
      // the button is Flutter's until it is back
      await linkMaximizeButton(on: !full);
      await windowManager.setFullScreen(full);
      if (!full && mounted) setState(() => _fullScreen = false);
    } finally {
      _switchingFullScreen = false;
    }
  }

  // a full screen window ignores a minimize, so it goes back first
  Future<void> _minimize() async {
    if (_fullScreen) await _toggleFullScreen();
    await windowManager.minimize();
  }

  Future<void> _toggleMaximize() async {
    if (_fullScreen) {
      await _toggleFullScreen();
    } else if (_maximized) {
      await windowManager.unmaximize();
    } else {
      await windowManager.maximize();
    }
  }

  @override
  Widget build(BuildContext context) {
    // the own title bar and window controls are a PC's. A phone's frame belongs
    // to each page (PhoneFrame), so a panel up from the foot covers it
    if (TouchTarget.active) {
      return ColoredBox(
        color: Tokens.ground,
        child: Stack(
          children: [
            Positioned.fill(child: widget.child),
            if (widget.overlay != null)
              Positioned.fill(child: widget.overlay!(0)),
          ],
        ),
      );
    }
    return DragToResizeArea(
      resizeEdgeSize: Tokens.resizeEdge,
      // Windows gives the other three sides an invisible border outside the
      // drawn window, so only the top, which has none, is a strip in here and
      // the scrollbars can sit flush. A maximized or full screen window has no
      // edges to drag, and its top right corner has to reach the close button.
      enableResizeEdges: _maximized || _fullScreen
          ? const []
          : const [ResizeEdge.top, ResizeEdge.topLeft, ResizeEdge.topRight],
      child: ColoredBox(
        color: Tokens.ground,
        child: Stack(
          children: [
            Positioned.fill(child: widget.scene ?? const ShellScene()),
            Column(
              children: [
                TitleBar(
                  maximized: _maximized || _fullScreen,
                  maximizeButton: _maximizeButton,
                  onMinimize: _minimize,
                  onToggleMaximize: _toggleMaximize,
                  onClose: _close,
                  onSupport: widget.openSupport,
                  search: widget.search,
                  wordmark: widget.wordmark,
                  cloud: widget.cloud,
                ),
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Row(
                          children: [
                            SizedBox(
                              width: Tokens.railWidth,
                              child: widget.rail,
                            ),
                            // its own tap surface, so a click on the title
                            // bar or the rail never closes the page's popovers
                            Expanded(
                              child: TapRegionSurface(child: widget.child),
                            ),
                          ],
                        ),
                      ),
                      if (widget.overlay != null)
                        Positioned.fill(
                          child: widget.overlay!(Tokens.railWidth),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
