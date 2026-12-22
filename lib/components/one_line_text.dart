import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Text that stays on one line and ends in an ellipsis when it does not fit.
/// Text that is cut is clipped to its line, and a line as tall as the type
/// takes the dots off the i's, so it is laid out on a line twice as tall in a
/// box of the height it asked for.
class OneLineText extends StatelessWidget {
  OneLineText(String text, {super.key, required TextStyle style, this.align})
    : assert(style.height != null, 'the line needs a height to keep'),
      span = TextSpan(text: text, style: style);

  /// Runs of more than one style, each with a height of its own or its
  /// parent's.
  const OneLineText.rich(this.span, {super.key, this.align});

  final TextSpan span;
  final TextAlign? align;

  static TextStyle? _taller(TextStyle? style) => switch (style?.height) {
    null => style,
    final height => style!.copyWith(height: height * _LineBox.stretch),
  };

  static InlineSpan _onTallerLine(InlineSpan span) => span is! TextSpan
      ? span
      : TextSpan(
          text: span.text,
          style: _taller(span.style),
          children: span.children?.map(_onTallerLine).toList(),
        );

  @override
  Widget build(BuildContext context) {
    final text = span.text;
    return _LineBox(
      child: text != null && span.children == null
          ? Text(
              text,
              style: _taller(span.style),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              textAlign: align,
            )
          : Text.rich(
              _onTallerLine(span),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              textAlign: align,
            ),
    );
  }
}

/// As tall as its text would be without the stretch, the letters where they
/// would be then: a line's height and its baseline grow by the same share.
class _LineBox extends SingleChildRenderObjectWidget {
  const _LineBox({required super.child});

  /// A whole number: the engine rounds a line's height, and at 1.4 the
  /// letters land up to a pixel off.
  static const stretch = 2.0;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderLineBox();
}

class _RenderLineBox extends RenderShiftedBox {
  _RenderLineBox() : super(null);

  static const _share = 1 / _LineBox.stretch;

  // the text may be taller than the room; its box is not
  static BoxConstraints _forText(BoxConstraints constraints) => BoxConstraints(
    minWidth: constraints.minWidth,
    maxWidth: constraints.maxWidth,
  );

  static Size _boxOf(Size text, BoxConstraints constraints) =>
      constraints.constrain(Size(text.width, text.height * _share));

  @override
  double computeMinIntrinsicHeight(double width) =>
      super.computeMinIntrinsicHeight(width) * _share;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      super.computeMaxIntrinsicHeight(width) * _share;

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      _boxOf(child!.getDryLayout(_forText(constraints)), constraints);

  @override
  double? computeDryBaseline(
    BoxConstraints constraints,
    TextBaseline baseline,
  ) => switch (child!.getDryBaseline(_forText(constraints), baseline)) {
    null => null,
    final at => at * _share,
  };

  // the line's own, not the letters' whole pixel, so what stands on the same
  // baseline beside it stays where it was
  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      switch (child!.getDistanceToActualBaseline(baseline)) {
        null => null,
        final at => at * _share,
      };

  @override
  void performLayout() {
    final text = child!;
    text.layout(_forText(constraints), parentUsesSize: true);
    size = _boxOf(text.size, constraints);
    final baseline = text.getDistanceToBaseline(TextBaseline.alphabetic)!;
    (text.parentData! as BoxParentData).offset = Offset(
      0,
      // letters are drawn on whole pixels of their line
      (baseline * _share).roundToDouble() - baseline.roundToDouble(),
    );
  }
}
