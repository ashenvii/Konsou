import 'package:flutter/widgets.dart';

/// The sizes a page is drawn at by name: a phone upright and on its side, and
/// the PC's window, with the system bars and whether a finger is used.
const renderSizes = {
  'up': (Size(360, 805), EdgeInsets.only(top: 28, bottom: 16), true),
  'side': (
    Size(805, 360),
    EdgeInsets.only(left: 28, top: 24, bottom: 16),
    true,
  ),
  'pc': (Size(1280, 800), EdgeInsets.zero, false),
  'narrow': (Size(500, 700), EdgeInsets.zero, false),
  'wide': (Size(1920, 1080), EdgeInsets.zero, false),
};
