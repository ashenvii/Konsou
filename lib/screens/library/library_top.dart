import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../components/page_frame.dart';
import '../../design/tokens.dart';
import 'filters_on_line.dart';

/// The Library's top: the heading row, and in list view the header bar under
/// it. It stays where it is in both layouts; the rows scroll up under it. At
/// the top of the page they sit on the page with no box; once the rows lie
/// under it ([covering]) a solid chassis fill goes in behind. Under the heading,
/// the filters that are on ([line], [lineHeight] tall, which slides) show in
/// a line of their own. The filter bar is not part of it: it lies over the
/// rows.
class LibraryTop extends StatelessWidget {
  const LibraryTop({
    super.key,
    required this.covering,
    required this.heading,
    this.captions,
    this.line,
    this.lineHeight = 0,
  });

  /// The filters that are on, under the heading; null when there are none.
  final Widget? line;
  final double lineHeight;

  /// Rows lie under it (the page is scrolled), so its fill is solid.
  final ValueListenable<bool> covering;
  final Widget heading;

  /// List view's header bar.
  final Widget? captions;

  static const headingHeight =
      Tokens.space2 + Tokens.controlHeight + Tokens.space4;

  /// How tall it is, with a [line] of filters.
  static double height({required bool list, double line = 0}) =>
      headingHeight + line + (list ? Tokens.controlHeight : 0);

  @override
  Widget build(BuildContext context) {
    final list = captions != null;
    return SizedBox(
      height: height(list: list, line: lineHeight),
      child: ClipRect(
        child: Stack(
          children: [
            Positioned.fill(
              child: ValueListenableBuilder(
                valueListenable: covering,
                // solid the moment the first row slides under it: a fill that
                // came in over a fraction of a second would let rows show
                // through the heading and captions while it did. At the top
                // of the page it is the page's own colour, so nothing jumps
                builder: (context, covered, _) => DecoratedBox(
                  decoration: BoxDecoration(
                    color: covered ? Tokens.chassisTop : null,
                    border: covered && !list
                        ? const Border(bottom: BorderSide(color: Tokens.line))
                        : null,
                  ),
                ),
              ),
            ),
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
    );
  }
}
