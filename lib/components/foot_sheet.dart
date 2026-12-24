import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'app_popover.dart';
import 'phone_window.dart';
import 'popover_placement.dart';

/// Whether what opens over the page is a sheet up from the window's foot, as
/// on a narrow page standing up.
bool hasFootSheets(BuildContext context) => isUpright(context);

/// The tallest a sheet stands, the page's top still showing over it.
double getFootSheetHeight(BuildContext context) =>
    MediaQuery.sizeOf(context).height -
    MediaQuery.paddingOf(context).top -
    Tokens.barHeight;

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
