import 'package:flutter/services.dart';

import '../design/tokens.dart';

/// Channel to the Windows runner about the maximize button.
const maximizeButtonChannel = MethodChannel('konsou/window');

/// What Windows says the pointer is doing to the maximize button.
enum MaximizeButtonState { none, hovered, pressed }

/// Tells the runner where the maximize button is. Windows then treats it as
/// the window's own maximize button and shows Snap Layouts over it. From then
/// on its hover and click come from Windows, not from Flutter. With [on] false
/// they are Flutter's again.
Future<void> linkMaximizeButton({bool on = true}) =>
    maximizeButtonChannel.invokeMethod('setMaximizeButton', {
      // no width, no button
      'width': on ? Tokens.windowButtonWidth : 0.0,
      'height': Tokens.barHeight,
      // the close button sits between it and the window's edge
      'rightInset': Tokens.windowButtonWidth,
      'resizeEdge': Tokens.resizeEdge,
    });

/// Calls [onChange] when the maximize button's state changes; null stops.
void listenToMaximizeButton(ValueChanged<MaximizeButtonState>? onChange) {
  maximizeButtonChannel.setMethodCallHandler(
    onChange == null
        ? null
        : (call) async {
            if (call.method != 'maximizeButtonState') return;
            onChange(MaximizeButtonState.values[call.arguments as int]);
          },
  );
}
