import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../components/page_frame.dart';
import '../../design/tokens.dart';
import 'filters_on_line.dart';

/// The Library's top: the heading row, and in list view the header bar under
/// it. In grid view it never folds: the rows scroll up under it. In list view
/// it folds with them: the whole top slides up as one piece, so nothing in it
/// changes size; the heading fades as it goes, the chassis fill fades in, and
/// the title in short ([title], "All 3357") fades in at the left of the header
/// bar. Under the heading, the filters that are on ([line], [lineHeight]
/// tall, which slides) go with it. The filter bar is not part of it: it lies
/// over the rows.
class LibraryTop extends StatelessWidget {
  const LibraryTop({
    super.key,
    required this.fold,
    required this.covering,
    required this.heading,
    required this.title,
    this.folds = false,
    this.captions,
    this.line,
    this.lineHeight = 0,
  });

  /// The filters that are on, under the heading; null when there are none.
  final Widget? line;
  final double lineHeight;

  /// 0 at the top of the page and 1 once folded.
  final ValueListenable<double> fold;

  /// Off while it has to stay open, as when Find is open: [fold] counts as 0.
  final bool folds;

  /// Rows lie under it (the page is scrolled), so its fill is solid even
  /// while it is open, as when Find unfolds it mid-page.
  final ValueListenable<bool> covering;
  final Widget heading;
  final Widget title;

  /// List view's header bar, given what goes in its lead.
  final Widget Function(Widget lead)? captions;

  static const headingHeight =
      Tokens.space2 + Tokens.controlHeight + Tokens.space4;

  /// How tall it is at the top of the page, with a [line] of filters.
  static double restHeight({required bool list, double line = 0}) =>
      headingHeight + line + (list ? Tokens.controlHeight : 0);

  /// How tall it stays once folded.
  static double pinnedHeight({required bool list, double line = 0}) =>
      list ? Tokens.controlHeight : headingHeight + line;

  /// How far the list's top slides up as it folds: the heading and the line
  /// of filters.
  static double foldTravel({double line = 0}) => headingHeight + line;

  @override
  Widget build(BuildContext context) {
    final captions = this.captions;
    final list = captions != null;
    // the parts are built once here, and a scroll only moves and fades them,
    // so no frame of the fold rebuilds, lays out or repaints what is in them
    final heading = RepaintBoundary(child: this.heading);
    final travel = foldTravel(line: lineHeight);
    final line = this.line == null ? null : RepaintBoundary(child: this.line);
    final bar = captions == null
        ? null
        : RepaintBoundary(
            child: captions(
              ValueListenableBuilder(
                valueListenable: fold,
                child: title,
                builder: (context, fold, title) => Offstage(
                  // at the top of the page there is one sort key and one
                  // status switcher
                  offstage: !folds || fold == 0,
                  child: IgnorePointer(
                    ignoring: fold <= 0.5,
                    child: Opacity(opacity: fold, child: title),
                  ),
                ),
              ),
            ),
          );
    return SizedBox(
      height: restHeight(list: list, line: lineHeight),
      child: ClipRect(
        child: ListenableBuilder(
          listenable: Listenable.merge([fold, covering]),
          builder: (context, _) {
            final at = folds ? fold.value : 0.0;
            return Transform.translate(
              offset: Offset(0, -travel * at),
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    bottom: 0,
                    left: 0,
                    // the scrollbar's track starts under the folded bar, so in
                    // list view its thumb runs beside the open top: the fill
                    // leaves its strip, and a click there reaches the thumb.
                    // No row reaches the strip, so nothing shows through
                    right: list ? Tokens.scrollbarWidth : 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        // while it folds no row is under it yet, so the fill
                        // comes in with the fold instead of all at once. The
                        // alpha is in the colour: no layer is made per frame
                        color: Tokens.chassisTop.withValues(
                          alpha: folds ? at : (covering.value ? 1 : 0),
                        ),
                        border: list
                            ? null
                            : Border(
                                bottom: BorderSide(
                                  color: Tokens.line.withValues(
                                    alpha: folds
                                        ? at
                                        : (covering.value ? 1 : 0),
                                  ),
                                ),
                              ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: headingHeight,
                    child: IgnorePointer(
                      ignoring: at > 0.5,
                      child: Opacity(opacity: 1 - at, child: heading),
                    ),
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
                          child: IgnorePointer(
                            ignoring: at > 0.5,
                            child: Opacity(opacity: 1 - at, child: line),
                          ),
                        ),
                      ),
                    ),
                  if (bar != null)
                    Positioned(
                      left: PageFrame.content.left,
                      right: PageFrame.content.right,
                      top: travel,
                      height: Tokens.controlHeight,
                      child: bar,
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
