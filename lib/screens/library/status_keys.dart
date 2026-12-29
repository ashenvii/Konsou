import 'package:flutter/services.dart';

import '../../library/entry_status.dart';

/// Keys 1 to 5, which set the [pickableStatuses] in their order.
const digitKeys = [
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
];

/// Numpad 1 to 5, the same as [digitKeys].
const numpadKeys = [
  LogicalKeyboardKey.numpad1,
  LogicalKeyboardKey.numpad2,
  LogicalKeyboardKey.numpad3,
  LogicalKeyboardKey.numpad4,
  LogicalKeyboardKey.numpad5,
];

/// The status [key] sets, null when it is none of them.
EntryStatus? findStatusFor(LogicalKeyboardKey key) {
  final digit = digitKeys.indexOf(key);
  final index = digit >= 0 ? digit : numpadKeys.indexOf(key);
  return index < 0 ? null : pickableStatuses[index];
}
