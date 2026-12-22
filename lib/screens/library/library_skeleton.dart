import 'package:flutter/widgets.dart';

import '../../components/cover_image.dart';
import '../../components/page_frame.dart';
import '../../components/skeleton.dart';
import '../../components/skeleton_lines.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_view.dart';
import 'grid_layout.dart';
import 'library_grid_card.dart';
import 'list_columns.dart';

/// Placeholder rows while the Library loads, in cards or rows, sized as each
/// layout's Display sets.
class LibrarySkeleton extends StatelessWidget {
  const LibrarySkeleton({
    super.key,
    required this.layout,
    this.columns = const ListColumns(),
    this.gridDisplay = const GridDisplay(),
  });

  final LibraryLayout layout;
  final ListColumns columns;
  final GridDisplay gridDisplay;

  @override
  Widget build(BuildContext context) {
    return layout.isGrid ? _GridSkeleton(gridDisplay) : _ListSkeleton(columns);
  }
}

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton(this.display);

  final GridDisplay display;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = GridLayout.forWidth(
          constraints.maxWidth - PageFrame.content.horizontal,
          textScaler: MediaQuery.textScalerOf(context),
          windowWidth: MediaQuery.sizeOf(context).width,
          display: display,
        );
        final cover = display.wide
            ? LibraryGridCard.wideCoverSize(
                Size(layout.cardWidth, layout.cardHeight),
              )
            : Size(layout.cardWidth, CoverImage.heightFor(layout.cardWidth));
        return GridView.builder(
          padding: PageFrame.content,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: layout.delegate,
          itemCount: layout.columns * 3,
          itemBuilder: (context, index) => DecoratedBox(
            decoration: cardPlate,
            child: Flex(
              direction: display.wide ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: cover.width, height: cover.height, radius: 0),
                const Flexible(
                  child: Padding(
                    padding: EdgeInsets.all(Tokens.space3),
                    child: SkeletonLines(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton(this.columns);

  final ListColumns columns;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: PageFrame.content,
      physics: const NeverScrollableScrollPhysics(),
      itemExtent: columns.rowExtent,
      itemCount: 8,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(
          right: Tokens.space3,
          bottom: ListColumns.rowGap,
        ),
        child: Row(
          children: [
            const SizedBox(
              width: Tokens.touchTarget,
              child: Center(
                child: Skeleton(
                  width: Tokens.checkboxSize,
                  height: Tokens.checkboxSize,
                  radius: Tokens.checkboxRadius,
                ),
              ),
            ),
            Skeleton(
              width: columns.coverWidth,
              height: CoverImage.heightFor(columns.coverWidth),
              radius: 0,
            ),
            const SizedBox(width: Tokens.space3),
            const Expanded(child: SkeletonLines()),
          ],
        ),
      ),
    );
  }
}
