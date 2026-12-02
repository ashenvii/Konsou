import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A row of three: [end] at the right at its own width, [start] at the left
/// in what [end] leaves, and [middle] against [end] in whatever is left
/// after both, [gap] apart. [end] never gives way to the others; [start]
/// gives way only when [end] leaves it too little; [middle] takes only what
/// is left. Each is told how much it may take, so one that must fit wraps
/// itself in a FittedBox. [end] may take at most [endShare] of the width,
/// so a narrow screen shares it out. As tall as the tallest, each centred
/// down it.
class RoomBetween extends MultiChildRenderObjectWidget {
  RoomBetween({
    super.key,
    required Widget start,
    required Widget middle,
    required Widget end,
    this.gap = 0,
    this.endShare = 1,
  }) : super(children: [start, middle, end]);

  final double gap;
  final double endShare;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderRoomBetween(gap, endShare);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderRoomBetween)
        ..gap = gap
        ..endShare = endShare;
}

class _RoomParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderRoomBetween extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _RoomParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _RoomParentData> {
  _RenderRoomBetween(this._gap, this._endShare);

  double _gap;
  set gap(double value) {
    if (value == _gap) return;
    _gap = value;
    markNeedsLayout();
  }

  double _endShare;
  set endShare(double value) {
    if (value == _endShare) return;
    _endShare = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RoomParentData) {
      child.parentData = _RoomParentData();
    }
  }

  List<RenderBox> get _children => getChildrenAsList();

  // the three sizes for a row [width] wide, laid out or only measured
  List<Size> _sizes(
    double width,
    double maxHeight,
    Size Function(RenderBox child, BoxConstraints constraints) size,
  ) {
    final [start, middle, end] = _children;
    BoxConstraints within(double room) =>
        BoxConstraints(maxWidth: max(0, room), maxHeight: maxHeight);
    final endSize = size(end, within(width * _endShare));
    final startSize = size(start, within(width - endSize.width - _gap));
    final middleSize = size(
      middle,
      within(width - endSize.width - startSize.width - _gap * 2),
    );
    return [startSize, middleSize, endSize];
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final sizes = _sizes(
      constraints.maxWidth,
      constraints.maxHeight,
      (child, box) => child.getDryLayout(box),
    );
    return constraints.constrain(
      Size(
        constraints.maxWidth,
        sizes.map((childSize) => childSize.height).reduce(max),
      ),
    );
  }

  @override
  void performLayout() {
    final sizes = _sizes(constraints.maxWidth, constraints.maxHeight, (
      child,
      box,
    ) {
      child.layout(box, parentUsesSize: true);
      return child.size;
    });
    final height = sizes.map((childSize) => childSize.height).reduce(max);
    size = constraints.constrain(Size(constraints.maxWidth, height));
    final [start, middle, end] = _children;
    final [startSize, middleSize, endSize] = sizes;
    double down(Size child) => (size.height - child.height) / 2;
    (start.parentData! as _RoomParentData).offset = Offset(0, down(startSize));
    (end.parentData! as _RoomParentData).offset = Offset(
      size.width - endSize.width,
      down(endSize),
    );
    (middle.parentData! as _RoomParentData).offset = Offset(
      size.width - endSize.width - _gap - middleSize.width,
      down(middleSize),
    );
  }

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _children.fold(
        0.0,
        (sum, child) => sum + child.getMaxIntrinsicWidth(height),
      ) +
      _gap * 2;

  @override
  double computeMinIntrinsicHeight(double width) =>
      _children.map((child) => child.getMinIntrinsicHeight(width)).reduce(max);

  @override
  double computeMaxIntrinsicHeight(double width) =>
      _children.map((child) => child.getMaxIntrinsicHeight(width)).reduce(max);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
