import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'touch_target.dart';

/// Whether the window is a phone's, whichever way it is held: a touch screen
/// with a side shorter than [Tokens.phoneWidth]. A narrow window on a desktop
/// is not one.
bool isPhone(BuildContext context) =>
    TouchTarget.active && _screen(context).shortestSide < Tokens.phoneWidth;

/// Whether it is a phone held on its side, with room across and little down.
bool isPhoneOnSide(BuildContext context) {
  final screen = _screen(context);
  return isPhone(context) && screen.width > screen.height;
}

// the screen with its bars: less them, a small tablet would pass for a phone
Size _screen(BuildContext context) {
  // a view does not tell when it changes
  MediaQuery.sizeOf(context);
  final view = View.of(context);
  return view.physicalSize / view.devicePixelRatio;
}
