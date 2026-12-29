import 'package:flutter/painting.dart';

/// Colours [by] times as strong, as CSS's saturate() does it; 1 leaves them.
ColorFilter buildSaturation(double by) => ColorFilter.matrix([
  0.213 + 0.787 * by, 0.715 - 0.715 * by, 0.072 - 0.072 * by, 0, 0, //
  0.213 - 0.213 * by, 0.715 + 0.285 * by, 0.072 - 0.072 * by, 0, 0, //
  0.213 - 0.213 * by, 0.715 - 0.715 * by, 0.072 + 0.928 * by, 0, 0, //
  0, 0, 0, 1, 0,
]);
