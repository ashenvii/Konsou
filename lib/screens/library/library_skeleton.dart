import 'package:flutter/widgets.dart';

import '../../components/cover_image.dart';
import '../../components/edged_plate.dart';
import '../../components/hairline.dart';
import '../../components/page_frame.dart';
import '../../components/skeleton.dart';
import '../../components/skeleton_lines.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_view.dart';
import 'grid_layout.dart';
import 'lettered_rows.dart';
import 'library_grid_card.dart';
import 'list_columns.dart';
import '../../components/touch_target.dart';

/// Placeholder rows while the Library loads, in cards or rows, sized as each
/// layout's Display sets.
class LibrarySkeleton extends StatelessWidget {
  const LibrarySkeleton({
    super.key,
    required this.layout,
    this.columns = const ListColumns(),
    this.gridDisplay = const GridDisplay(),
    this.lettered = false,
  });

  final LibraryLayout layout;
  final ListColumns columns;
  final GridDisplay gridDisplay;

  /// Sorted by name: room for the letter strip and over the rows for the first
  /// letter.
  final bool lettered;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: lettered ? TouchTarget.keyHeight : 0,
        right: lettered ? LetteredRows.stripGutter : 0,
      ),
      child: layout.isGrid
          ? _GridSkeleton(gridDisplay)
          : _ListSkeleton(columns),
    );
  }
}

class _GridSkeleton extends StatelessWidget {
  const _GridSkeleton(this.display);

  final GridDisplay display;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = GridLayout.of(
          context,
          pageWidth: constraints.maxWidth,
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
          itemBuilder: (context, index) => EdgedPlate(
            fill: Tokens.surface,
            child: Flex(
              direction: display.wide ? Axis.horizontal : Axis.vertical,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Skeleton(width: cover.width, height: cover.height, radius: 0),
                if (!display.wide) const Hairline.inPanel(),
                if (!LibraryGridCard.isCoverOnly(layout.cardWidth, display))
                  Flexible(
                    child: Padding(
                      padding: LibraryGridCard.paddingFor(
                        layout.cardWidth,
                        display,
                      ),
                      child: const SkeletonLines(),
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

  double _roomBeside(BuildContext context, double width) {
    final textScaler = MediaQuery.textScalerOf(context);
    final kept = columns.columnsFor(width, textScaler);
    return columns.besideName(textScaler, columns: kept) -
        columns.lead +
        columns.spareFor(width, textScaler, kept) * (kept.length + 1);
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: columns.pagePadding,
      physics: const NeverScrollableScrollPhysics(),
      itemExtent: columns.rowExtent,
      itemCount: 8,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: ListColumns.rowGap),
        child: LayoutBuilder(
          builder: (context, room) => Row(
            children: [
              SizedBox(
                width: Tokens.touchTarget,
                child: Align(
                  alignment: columns.checkAlignment,
                  child: const Skeleton(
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
              // the columns' room, so the name ends where a real one does
              SizedBox(width: _roomBeside(context, room.maxWidth)),
            ],
          ),
        ),
      ),
    );
  }
}
