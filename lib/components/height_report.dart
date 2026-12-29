import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Tells [onHeight] how tall [child] is, just after the frame that first shows
/// it so, for a part of the page that is not around it.
class HeightReport extends SingleChildRenderObjectWidget {
  const HeightReport({super.key, required this.onHeight, required super.child});

  final ValueSetter<double> onHeight;

  @override
  RenderHeightReport createRenderObject(BuildContext context) =>
      RenderHeightReport(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderHeightReport renderObject,
  ) => renderObject.onHeight = onHeight;
}

/// Tells [onHeight] once its child is laid out.
class RenderHeightReport extends RenderProxyBox {
  RenderHeightReport(this.onHeight);

  ValueSetter<double> onHeight;
  double? _told;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _told) return;
    _told = height;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached && height == _told) onHeight(height);
    });
  }
}
