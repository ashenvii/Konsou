import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'app_popover.dart';
import 'popover_placement.dart';

/// Whether what opens over the page is a sheet up from the window's foot, as
/// on an upright phone: a window narrower than [Tokens.phoneWidth].
bool hasFootSheets(BuildContext context) =>
    MediaQuery.sizeOf(context).width < Tokens.phoneWidth;

/// The tallest a sheet stands, the page's top still showing over it.
double getFootSheetHeight(BuildContext context) =>
    MediaQuery.sizeOf(context).height - Tokens.barHeight;

/// Opens [handle]'s popover as a sheet up from the window's foot. [lift] goes
/// to its backdrop.
void openAtFoot(BuildContext context, PopoverHandle handle, {Rect? lift}) {
  final window = MediaQuery.sizeOf(context);
  handle.openOver(
    Rect.fromLTWH(0, window.height, window.width, 0),
    lift: lift,
    place: placeAtFoot,
  );
}
