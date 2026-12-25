@TestOn('windows')
library;

import 'dart:ffi' hide Size;
import 'dart:io';
import 'dart:ui';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/shell/native_window.dart';
import 'package:konsou/shell/window_memory.dart';

/// WNDCLASSW from the Win32 API.
final class _WindowClass extends Struct {
  @Uint32()
  external int style;
  external Pointer<Void> procedure;
  @Int32()
  external int classExtra;
  @Int32()
  external int windowExtra;
  @IntPtr()
  external int instance;
  @IntPtr()
  external int icon;
  @IntPtr()
  external int cursor;
  @IntPtr()
  external int background;
  external Pointer<Utf16> menu;
  external Pointer<Utf16> name;
}

final _user32 = DynamicLibrary.open('user32.dll');
final _className = 'FLUTTER_RUNNER_WIN32_WINDOW'.toNativeUtf16();

void _registerClass() {
  final type = calloc<_WindowClass>();
  type.ref
    ..procedure = _user32.lookup('DefWindowProcW')
    ..name = _className;
  _user32.lookupFunction<
    Uint16 Function(Pointer<_WindowClass>),
    int Function(Pointer<_WindowClass>)
  >('RegisterClassW')(type);
  calloc.free(type);
}

// a window of the runner's kind that is never shown
int _makeWindow() =>
    _user32.lookupFunction<
      IntPtr Function(
        Uint32,
        Pointer<Utf16>,
        Pointer<Utf16>,
        Uint32,
        Int32,
        Int32,
        Int32,
        Int32,
        IntPtr,
        IntPtr,
        IntPtr,
        Pointer<Void>,
      ),
      int Function(
        int,
        Pointer<Utf16>,
        Pointer<Utf16>,
        int,
        int,
        int,
        int,
        int,
        int,
        int,
        int,
        Pointer<Void>,
      )
    >('CreateWindowExW')(
      0,
      _className,
      nullptr,
      0x00CF0000,
      10,
      10,
      400,
      300,
      0,
      0,
      0,
      nullptr,
    );

void _dropWindow(int window) =>
    _user32.lookupFunction<Int32 Function(IntPtr), int Function(int)>(
      'DestroyWindow',
    )(window);

// a real window each time, made and dropped in one go, as it belongs to the
// thread that made it
void main() {
  if (Platform.isWindows) _registerClass();

  T inWindow<T>(T Function() act) {
    final window = _makeWindow();
    expect(window, isNot(0));
    try {
      return act();
    } finally {
      _dropWindow(window);
    }
  }

  test('without a window there is nothing to read or place', () {
    expect(readWindowPlacement(), isNull);
    expect(
      restoreWindowPlacement(
        const WindowMemory(
          size: Size(400, 300),
          position: Offset(20, 20),
          maximized: false,
        ),
        scale: 1,
      ),
      isFalse,
    );
  });

  for (final maximized in [false, true]) {
    test('a window comes back to its place, maximized: $maximized', () {
      final back = inWindow(() {
        final scale = readWindowPlacement()!.scale!;
        restoreWindowPlacement(
          WindowMemory(
            size: const Size(500, 350),
            position: const Offset(60, 70),
            maximized: maximized,
            scale: scale,
          ),
          scale: 1,
        );
        return readWindowPlacement()!;
      });
      expect(back.position & back.size, const Rect.fromLTWH(60, 70, 500, 350));
      expect(back.maximized, maximized);
    });
  }

  test('a place saved without its scaling takes the one it is told', () {
    final back = inWindow(() {
      restoreWindowPlacement(
        const WindowMemory(
          size: Size(500, 350),
          position: Offset(60, 70),
          maximized: false,
        ),
        scale: readWindowPlacement()!.scale!,
      );
      return readWindowPlacement()!;
    });
    expect(back.position & back.size, const Rect.fromLTWH(60, 70, 500, 350));
  });

  test('from a screen with twice the scaling it comes back at the size it '
      'looked, at its own spot', () {
    late double scale;
    final back = inWindow(() {
      scale = readWindowPlacement()!.scale!;
      restoreWindowPlacement(
        WindowMemory(
          size: const Size(400, 300),
          position: const Offset(30, 40),
          maximized: false,
          scale: scale * 2,
        ),
        scale: 1,
      );
      return readWindowPlacement()!;
    });
    expect(back.size, const Size(400, 300));
    expect(back.position, const Offset(60, 80));
  });

  test('a window taller than the screen starts at its top', () {
    final back = inWindow(() {
      final scale = readWindowPlacement()!.scale!;
      restoreWindowPlacement(
        WindowMemory(
          size: const Size(500, 20000),
          position: const Offset(60, -9000),
          maximized: false,
          scale: scale,
        ),
        scale: 1,
      );
      return readWindowPlacement()!;
    });
    expect(back.position.dy, greaterThanOrEqualTo(0));
    expect(back.size.height, lessThan(20000));
  });
}
