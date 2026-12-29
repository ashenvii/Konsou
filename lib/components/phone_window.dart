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

/// Whether the page is a narrow one standing up: an upright phone, or a window
/// narrower than [Tokens.phoneWidth]. A phone on its side has no height for
/// what goes over and under such a page, however narrow it is.
bool isUpright(BuildContext context) =>
    MediaQuery.sizeOf(context).width < Tokens.phoneWidth &&
    !isPhoneOnSide(context);

/// Whether the page has only a phone's room: a phone whichever way it is held,
/// or a window as narrow as one.
bool isPhoneSized(BuildContext context) =>
    isUpright(context) || isPhone(context);

// the screen with its bars: less them, a small tablet would pass for a phone
Size _screen(BuildContext context) {
  // a view does not tell when it changes
  MediaQuery.sizeOf(context);
  final view = View.of(context);
  return view.physicalSize / view.devicePixelRatio;
}
