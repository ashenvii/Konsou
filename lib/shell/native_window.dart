import 'dart:ffi';
import 'dart:io';
import 'dart:math';

import 'package:ffi/ffi.dart';

import 'placement.dart';
import 'window_memory.dart';

final class _Point extends Struct {
  @Int32()
  external int x;
  @Int32()
  external int y;
}

final class _Rect extends Struct {
  @Int32()
  external int left;
  @Int32()
  external int top;
  @Int32()
  external int right;
  @Int32()
  external int bottom;
}

/// WINDOWPLACEMENT from the Win32 API.
final class _Placement extends Struct {
  @Uint32()
  external int length;
  @Uint32()
  external int flags;
  @Uint32()
  external int showCmd;
  external _Point minPosition;
  external _Point maxPosition;
  external _Rect normalPosition;
}

final class _MonitorInfo extends Struct {
  @Uint32()
  external int size;
  external _Rect monitor;
  external _Rect work;
  @Uint32()
  external int flags;
}

const _nearestMonitor = 2;
const _runnerClass = 'FLUTTER_RUNNER_WIN32_WINDOW';
const _hidden = 0;
const _minimized = 2;
const _maximized = 3;
const _restoresToMaximized = 2;
const _styleIndex = -16;
const _maximizeStyle = 0x01000000;
const _plainDpi = 96;

final _user32 = DynamicLibrary.open('user32.dll');

final _findWindowEx = _user32
    .lookupFunction<
      IntPtr Function(IntPtr, IntPtr, Pointer<Utf16>, Pointer<Utf16>),
      int Function(int, int, Pointer<Utf16>, Pointer<Utf16>)
    >('FindWindowExW');
final _windowProcess = _user32
    .lookupFunction<
      Uint32 Function(IntPtr, Pointer<Uint32>),
      int Function(int, Pointer<Uint32>)
    >('GetWindowThreadProcessId');
final _getPlacement = _user32
    .lookupFunction<
      Int32 Function(IntPtr, Pointer<_Placement>),
      int Function(int, Pointer<_Placement>)
    >('GetWindowPlacement');
final _setPlacement = _user32
    .lookupFunction<
      Int32 Function(IntPtr, Pointer<_Placement>),
      int Function(int, Pointer<_Placement>)
    >('SetWindowPlacement');
final _getWindowRect = _user32
    .lookupFunction<
      Int32 Function(IntPtr, Pointer<_Rect>),
      int Function(int, Pointer<_Rect>)
    >('GetWindowRect');
final _getStyle = _user32
    .lookupFunction<IntPtr Function(IntPtr, Int32), int Function(int, int)>(
      'GetWindowLongPtrW',
    );
final _setStyle = _user32
    .lookupFunction<
      IntPtr Function(IntPtr, Int32, IntPtr),
      int Function(int, int, int)
    >('SetWindowLongPtrW');
final _monitorFromWindow = _user32
    .lookupFunction<IntPtr Function(IntPtr, Uint32), int Function(int, int)>(
      'MonitorFromWindow',
    );
final _monitorFromRect = _user32
    .lookupFunction<
      IntPtr Function(Pointer<_Rect>, Uint32),
      int Function(Pointer<_Rect>, int)
    >('MonitorFromRect');
final _getMonitorInfo = _user32
    .lookupFunction<
      Int32 Function(IntPtr, Pointer<_MonitorInfo>),
      int Function(int, Pointer<_MonitorInfo>)
    >('GetMonitorInfoW');
final _getMonitorDpi = DynamicLibrary.open('shcore.dll')
    .lookupFunction<
      Int32 Function(IntPtr, Int32, Pointer<Uint32>, Pointer<Uint32>),
      int Function(int, int, Pointer<Uint32>, Pointer<Uint32>)
    >('GetDpiForMonitor');

// [work] is the part no taskbar covers. A placement counts from its corner and
// not from the screen's, which is [inset] away
typedef _Screen = ({PixelRect work, Point<int> inset, double scale});

PixelRect _read(_Rect rect) =>
    PixelRect(rect.left, rect.top, rect.right, rect.bottom);

void _write(_Rect target, PixelRect rect) => target
  ..left = rect.left
  ..top = rect.top
  ..right = rect.right
  ..bottom = rect.bottom;

// 0 when there is none. Only this process's window: another Konsou must never
// be touched
int _findOwnWindow(Arena arena) {
  final cls = _runnerClass.toNativeUtf16(allocator: arena);
  final process = arena<Uint32>();
  var window = 0;
  while (true) {
    window = _findWindowEx(0, window, cls, nullptr);
    if (window == 0) return 0;
    _windowProcess(window, process);
    if (process.value == pid) return window;
  }
}

_Screen? _readScreen(Arena arena, int monitor) {
  final info = arena<_MonitorInfo>()..ref.size = sizeOf<_MonitorInfo>();
  if (_getMonitorInfo(monitor, info) == 0) return null;
  final dpiX = arena<Uint32>()..value = _plainDpi;
  final dpiY = arena<Uint32>()..value = _plainDpi;
  _getMonitorDpi(monitor, 0, dpiX, dpiY);
  final work = _read(info.ref.work);
  return (
    work: work,
    inset: Point(
      work.left - info.ref.monitor.left,
      work.top - info.ref.monitor.top,
    ),
    scale: dpiX.value / _plainDpi,
  );
}

_Screen? _findScreen(Arena arena, PixelRect rect) {
  final native = arena<_Rect>();
  _write(native.ref, rect);
  return _readScreen(arena, _monitorFromRect(native, _nearestMonitor));
}

/// Where this window is, to be saved. A maximized or minimized one gives the
/// place it goes back to. Null when this process has no window.
WindowMemory? readWindowPlacement() {
  if (!Platform.isWindows) return null;
  return using((arena) {
    final window = _findOwnWindow(arena);
    if (window == 0) return null;
    final placement = arena<_Placement>()..ref.length = sizeOf<_Placement>();
    if (_getPlacement(window, placement) == 0) return null;
    final minimized = placement.ref.showCmd == _minimized;
    final maximized =
        placement.ref.showCmd == _maximized ||
        minimized && placement.ref.flags & _restoresToMaximized != 0;

    if (!minimized && !maximized) {
      // the placement of a snapped window is the one from before the snap
      final native = arena<_Rect>();
      if (_getWindowRect(window, native) == 0) return null;
      final rect = _read(native.ref);
      final screen = _findScreen(arena, rect);
      if (screen == null) return null;
      return WindowMemory.ofPixels(rect, screen.scale, maximized: false);
    }

    var rect = _read(placement.ref.normalPosition);
    var screen = _findScreen(arena, rect);
    if (screen == null) return null;
    rect = rect.shift(screen.inset.x, screen.inset.y);
    final here = _readScreen(
      arena,
      _monitorFromWindow(window, _nearestMonitor),
    );
    // maximized on another screen than it goes back to: it opens on this one
    if (here != null && here.work != screen.work) {
      rect = rect
          .shift(
            here.work.left - screen.work.left,
            here.work.top - screen.work.top,
          )
          .resize(here.scale / screen.scale);
      screen = here;
    }
    return WindowMemory.ofPixels(rect, screen.scale, maximized: maximized);
  });
}

/// Gives the still hidden window its [place], the way Windows does: moved onto
/// a connected screen if the spot is off screen, and as large as it looked
/// where the scaling is another. A maximized one is only marked so, and the
/// runner shows it maximized on its first frame. Nothing is shown here, so
/// nothing flashes.
///
/// [scale] is for a place saved without the scaling of its screen.
/// Returns false when this process has no window.
bool restoreWindowPlacement(WindowMemory place, {required double scale}) {
  if (!Platform.isWindows) return false;
  return using((arena) {
    final window = _findOwnWindow(arena);
    if (window == 0) return false;
    final saved = place.toPixels(scale);
    final screen = _findScreen(arena, saved);
    if (screen == null) return false;
    final fitted = fitIntoWorkArea(
      saved.resize(screen.scale / (place.scale ?? scale)),
      screen.work,
    );
    final placement = arena<_Placement>();
    placement.ref
      ..length = sizeOf<_Placement>()
      ..showCmd = _hidden;
    _write(
      placement.ref.normalPosition,
      fitted.shift(-screen.inset.x, -screen.inset.y),
    );
    // twice: Windows resizes a window that comes onto a screen with another
    // scaling, and leaves it alone when it is there already
    for (var i = 0; i < 2; i++) {
      if (_setPlacement(window, placement) == 0) return false;
    }
    if (place.maximized) {
      _setStyle(
        window,
        _styleIndex,
        _getStyle(window, _styleIndex) | _maximizeStyle,
      );
    }
    return true;
  });
}
