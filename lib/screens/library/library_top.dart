import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../components/page_frame.dart';
import '../../design/tokens.dart';
import 'filters_on_line.dart';
import 'list_columns.dart';

/// The Library's top: the heading row, and in list view the header bar under
/// it. It stays where it is in both layouts; the rows scroll up under it. At
/// the top of the page they sit on the page with no box; as the rows go under
/// it ([lift]) a chassis scrim comes in behind, solid over the top and fading
/// out just below it, so no row shows through the heading. Under the heading,
/// the filters that are on ([line], [lineHeight] tall, which slides) show in
/// a line of their own.
class LibraryTop extends StatelessWidget {
  const LibraryTop({
    super.key,
    required this.lift,
    required this.heading,
    this.captions,
    this.line,
    this.lineHeight = 0,
  });

  /// The filters that are on, under the heading; null when there are none.
  final Widget? line;
  final double lineHeight;

  /// How far the scrim is in, 0 with the page at its top to 1.
  final ValueListenable<double> lift;
  final Widget heading;

  /// List view's header bar.
  final Widget? captions;

  static const headingHeight =
      Tokens.space2 + Tokens.controlHeight + Tokens.space4;

  /// How tall it is, with a [line] of filters. A list's first row stands
  /// as far under the captions as the rows do from each other.
  static double height({required bool list, double line = 0}) =>
      headingHeight +
      line +
      (list ? Tokens.controlHeight + ListColumns.rowGap : 0);

  @override
  Widget build(BuildContext context) {
    final list = captions != null;
    final total = height(list: list, line: lineHeight);
    return SizedBox(
      height: total,
      child: Stack(
        // the scrim's fade hangs below the top, over the first row
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: total + Tokens.topFadeHeight,
            child: ValueListenableBuilder(
              valueListenable: lift,
              builder: (context, lift, _) => DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Tokens.ground.withValues(alpha: lift),
                      Tokens.ground.withValues(alpha: lift),
                      Tokens.ground.withValues(alpha: 0),
                    ],
                    stops: [0, total / (total + Tokens.topFadeHeight), 1],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: ClipRect(
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: headingHeight,
                    child: RepaintBoundary(child: heading),
                  ),
                  if (line != null)
                    Positioned(
                      top: headingHeight,
                      left: PageFrame.content.left,
                      right: PageFrame.content.right,
                      height: lineHeight,
                      // it slides in from under the heading, cut at its edge
                      child: ClipRect(
                        child: OverflowBox(
                          alignment: Alignment.bottomLeft,
                          minHeight: FiltersOnLine.height,
                          maxHeight: FiltersOnLine.height,
                          child: RepaintBoundary(child: line),
                        ),
                      ),
                    ),
                  if (captions case final captions?)
                    Positioned(
                      left: PageFrame.content.left,
                      right: PageFrame.content.right,
                      top: headingHeight + lineHeight,
                      height: Tokens.controlHeight,
                      child: RepaintBoundary(child: captions),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
