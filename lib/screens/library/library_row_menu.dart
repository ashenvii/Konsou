import 'dart:math' show min;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/detail_providers.dart';
import '../../app/entry_actions.dart';
import '../../app/library_providers.dart';
import '../../app/quick_search_providers.dart';
import '../../components/row_glide.dart';
import '../../components/app_popover.dart';
import '../../components/cover_image.dart';
import '../../components/floating_panel.dart';
import '../../components/layer_fade.dart';
import '../../components/page_dim.dart';
import '../../components/popover_placement.dart';
import '../../components/presence.dart';
import '../../design/tokens.dart';
import '../../library/entry_status.dart';
import '../../library/library_row.dart';
import 'card_details.dart';
import 'edit_entry.dart';
import 'list_columns.dart';
import 'quick_panel.dart';
import 'row_marker.dart';

/// Whether the quick panel is a sheet up from the bottom, full width, as on
/// a phone (DECISIONS "Franchise panel look, round 1", P2, for every quick
/// panel): a window narrower than [Tokens.phoneWidth].
bool _quickPanelIsSheet(BuildContext context) =>
    MediaQuery.sizeOf(context).width < Tokens.phoneWidth;

/// Opens a title's quick panel against the card or row [context] draws: in
/// the grid beside the cover (`placeBesideCover`), in the list under the row
/// with its left edge on the name column, above it with no room under. A row
/// that gives [coverOf] (where its cover lies in it) opens it beside the
/// cover as a card does; one that gives [endOf] (where the control at its
/// end lies) opens it under the row from that control, the right edges
/// lined up. On a phone it is a sheet that grows up from the window's foot
/// (narrower than [Tokens.phoneWidth]), the card or row still risen in its
/// place. Never where the pointer was.
void openQuickPanel(
  BuildContext context,
  PopoverHandle handle, {
  required bool grid,
  ListColumns columns = const ListColumns(),
  Rect Function(Rect item)? coverOf,
  Rect Function(Rect item)? endOf,
}) {
  final box = context.findRenderObject()! as RenderBox;
  final item = box.localToGlobal(Offset.zero) & box.size;
  if (_quickPanelIsSheet(context)) {
    final window = MediaQuery.sizeOf(context);
    handle.openOver(
      Rect.fromLTWH(0, window.height, window.width, 0),
      lift: item,
    );
  } else if (endOf != null) {
    handle.openOver(endOf(item), lift: item);
  } else if (coverOf != null) {
    handle.openOver(coverOf(item), lift: item);
  } else if (grid) {
    final cover =
        item.topLeft & Size(item.width, CoverImage.heightFor(item.width));
    handle.openOver(cover, lift: item);
  } else {
    handle.openOver(
      Rect.fromLTRB(
        item.left + columns.lead,
        item.top,
        item.right,
        item.bottom,
      ),
      lift: item,
    );
  }
}

/// A Library card or row with its quick panel. While the panel is open the
/// page under it is dimmed, as under Quick search, and the card or row is
/// drawn again above the dim in full colour, risen a little toward you, so
/// only it and the panel stand out. The dim, the rise and the panel come and
/// go on the panel's one spring. The card or row under the dim is hidden
/// while its copy is up, and the copy rides on it, so the two never show a
/// step apart, even while the page scrolls under the closing panel. The
/// copy fades only at the very start and end of the rise, so where it lies
/// over the top it goes softly as it settles, not cut off at once.
class LibraryRowMenu extends StatefulWidget {
  const LibraryRowMenu({
    super.key,
    required this.row,
    required this.onOpen,
    required this.grid,
    required this.builder,
    this.columns = const ListColumns(),
    this.insideRegion,
    this.onOpenChanged,
    this.coverOf,
    this.endOf,
    this.onAdd,
    this.menuKey,
    this.onWrongTitle,
  });

  /// Set on the page's own title: the panel's Wrong title
  /// (QuickPanel.onWrongTitle).
  final VoidCallback? onWrongTitle;

  /// Where the control at a row's end lies in it (Franchise's status well),
  /// so its panel opens under the row from that control.
  final Rect Function(Rect item)? endOf;

  /// Set for a title not on the list: a status picked in the panel adds the
  /// title with it, and the rest waits for the title to be added.
  final ValueChanged<EntryStatus>? onAdd;

  /// What tells this menu from the others in its list, when the row's entry
  /// id is not stable: a title added from the panel gets an entry id then.
  final Key? menuKey;

  /// Where the cover lies in a row, so its panel opens beside it as a
  /// card's does.
  final Rect Function(Rect item)? coverOf;

  /// A [TapRegion] group the panel and its dim count as part of, so a click
  /// in them is not a click outside whatever holds the row (Quick search).
  final Object? insideRegion;

  /// Told when the panel opens and closes, with its handle.
  final void Function(bool open, PopoverHandle handle)? onOpenChanged;

  /// The list's columns, so a row's panel starts at its name.
  final ListColumns columns;

  final LibraryRow row;

  /// Opens the title's page; null on the page itself (QuickPanel.onOpen).
  final ValueChanged<LibraryRow>? onOpen;

  /// A grid card; else a list row.
  final bool grid;

  /// The card or row; [held] while its panel is open and until its copy has
  /// settled back, so it stays lit through the close and never goes dark
  /// for the frame before the pointer is found on it again.
  final Widget Function(BuildContext context, PopoverHandle handle, bool held)
  builder;

  @override
  State<LibraryRowMenu> createState() => _LibraryRowMenuState();
}

class _LibraryRowMenuState extends State<LibraryRowMenu> {
  // the copy's spring while it is up, told to the card or row under it. Not
  // disposed: the copy lets go of it a frame after this may be gone, and it
  // holds nothing that needs freeing
  final _risen = ValueNotifier<Animation<double>?>(null);

  // where the card or row is drawn on the page, so its copy follows it
  final _link = LayerLink();

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final grid = widget.grid;
    final builder = widget.builder;
    final columns = widget.columns;
    final onOpen = widget.onOpen;
    final coverOf = widget.coverOf;
    final endOf = widget.endOf;
    final sheet = _quickPanelIsSheet(context);
    final beside = endOf == null && (grid || coverOf != null);
    final region = widget.insideRegion;
    Widget inside(Widget child) =>
        region == null ? child : TapRegion(groupId: region, child: child);
    final marker = RowMarker(
      entryId: row.entryId,
      openMenu: () {},
      child: const SizedBox.shrink(),
    );
    return AppPopover(
      key: widget.menuKey ?? ValueKey(row.entryId),
      // its own layer, so the page behind it is out of a screen reader's tree
      ownLayer: true,
      gap: sheet
          ? 0
          : beside
          ? Tokens.besideGap
          : Tokens.space1,
      place: sheet
          ? placeAtFoot
          : endOf != null
          ? placeUnderEnd
          : beside
          ? placeBesideCover
          : placePopover,
      onOpenChanged: widget.onOpenChanged,
      backdrop: (context, handle, lift) {
        final shown = Presence.heldOf(context)!;
        return inside(
          Stack(
            children: [
              Positioned.fill(
                child: FadeTransition(
                  opacity: shown,
                  child: Semantics(
                    button: true,
                    label: 'Close panel',
                    child: PageDim(
                      onClose: handle.close,
                      closeOnWheel: true,
                      blocksSemantics: true,
                    ),
                  ),
                ),
              ),
              // the same card or row, above the dim; a click on it closes too.
              // It follows the card, not the rect it opened at: the wheel
              // that closes the panel scrolls the page while the copy settles
              Positioned(
                left: 0,
                top: 0,
                width: lift.width,
                height: lift.height,
                child: CompositedTransformFollower(
                  link: _link,
                  showWhenUnlinked: false,
                  child: IgnorePointer(
                    child: _Risen(
                      shown: shown,
                      grid: grid,
                      risen: _risen,
                      // a copy: the cover's flight to Detail starts from the
                      // card, and a screen reader finds the row itself, not
                      // this picture of it
                      child: ExcludeSemantics(
                        child: HeroMode(
                          enabled: false,
                          // Tab stays in the panel
                          child: ExcludeFocus(
                            child: RowGlideOff(
                              child: builder(context, handle, true),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
      builder: (context, handle) => CompositedTransformTarget(
        link: _link,
        child: ValueListenableBuilder(
          valueListenable: _risen,
          // fades out as its copy rises and back as it settles, on the same
          // spring, so the two are never seen a step apart; only the paint's
          // opacity moves, built again only as the copy comes and goes
          builder: (context, shown, _) => LayerFade(
            opacity: shown == null
                ? kAlwaysCompleteAnimation
                : ReverseAnimation(shown),
            child: RowMarker(
              entryId: row.entryId,
              openMenu: () => openQuickPanel(
                context,
                handle,
                grid: grid,
                columns: columns,
                coverOf: coverOf,
                endOf: endOf,
              ),
              child: builder(context, handle, handle.isOpen || shown != null),
            ),
          ),
        ),
      ),
      popoverBuilder: (context, handle) => inside(
        // the panel is drawn in an overlay entry, outside the row's tree: the
        // row's scope is given again so the keys find the row from its focus
        RowMarker.scope(
          marker,
          _OpenMark(
            open: handle.isOpen,
            // a panel over the Library gives way when Quick search opens; one
            // inside Quick search is part of it
            onSearchOpened: region == null ? handle.close : null,
            child: QuickPanel(
              insideRegion: region,
              sheet: sheet,
              onWrongTitle: widget.onWrongTitle,
              row: row,
              listed: widget.onAdd == null,
              details: _Details(row, listed: widget.onAdd == null),
              onClose: handle.close,
              onStatus: (status) {
                final add = widget.onAdd;
                if (add != null) return add(status);
                editLibraryRow(
                  context,
                  row,
                  (actions) => actions.setStatus(row.entryId, status),
                );
              },
              onMinus: row.episodesWatched > 0
                  ? (by) => editLibraryRow(
                      context,
                      row,
                      (actions) => actions.stepEpisodes(row.entryId, -by),
                    )
                  : null,
              onPlus: (by) => editLibraryRow(
                context,
                row,
                (actions) => actions.stepEpisodes(row.entryId, by),
              ),
              onSetEpisodes: (count) => editLibraryRow(
                context,
                row,
                (actions) => actions.setEpisodes(row.entryId, count),
              ),
              onOpen: onOpen == null ? null : () => onOpen(row),
              // gone from the Library at once, with Undo on the toast
              onRemove: () => ProviderScope.containerOf(
                context,
                listen: false,
              ).read(entryActionsProvider).removeWithUndo(row.entryIds),
            ),
          ),
        ),
      ),
    );
  }
}

/// Runs an edit on a row from the list, keeping the row in view.
Future<void> editLibraryRow(
  BuildContext context,
  LibraryRow row,
  Future<Object?> Function(EntryActions actions) action,
) => editEntry(ProviderScope.containerOf(context).read, row.entryId, action);

/// The quick panel's top: the title's details, fetched in the page lane while
/// the panel is open; a title with no MAL page has its saved name and says it
/// is not linked.
class _Details extends ConsumerWidget {
  const _Details(this.row, {required this.listed});

  final LibraryRow row;
  final bool listed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final malId = row.malId;
    final page = malId == null
        ? null
        : ref
              .watch(
                detailPageProvider(malId, entryId: listed ? row.entryId : null),
              )
              .value;
    return CardDetails.forRow(
      row,
      listed: listed,
      details: page?.details,
      fetch: malId == null
          ? DetailFetch.idle
          : page?.fetch ?? DetailFetch.running,
    );
  }
}

/// The card or row above the dim, risen toward you as the panel arrives and
/// settled back as it leaves: a little larger, its cover casting a shadow.
/// Only layers move; the copy is not drawn again per frame.
class _Risen extends StatefulWidget {
  const _Risen({
    required this.shown,
    required this.grid,
    required this.risen,
    required this.child,
  });

  final Animation<double> shown;
  final bool grid;

  /// Told [shown] for as long as the copy is up.
  final ValueNotifier<Animation<double>?> risen;
  final Widget child;

  @override
  State<_Risen> createState() => _RisenState();
}

class _RisenState extends State<_Risen> {
  // the share of the rise over which the copy fades in, and of the settle
  // over which it fades out: a part of it over the top then goes softly
  static const _handOff = Interval(0, 0.3);

  // the spring this copy told the card, so it takes back only its own: a
  // rebuild hands the copy a new wrapper of the same spring
  late final Animation<double> _told = widget.shown;

  @override
  void initState() {
    super.initState();
    // between frames, not while the tree builds; the first frame of the
    // rise is the card itself, so nothing shows for it
    final risen = widget.risen;
    final told = _told;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) risen.value = told;
    });
  }

  @override
  void dispose() {
    final risen = widget.risen;
    final told = _told;
    // settled back by now: the card or row is whole again
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (risen.value == told) risen.value = null;
    });
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = widget.shown;
    final grid = widget.grid;
    final child = widget.child;
    return LayoutBuilder(
      builder: (context, box) {
        // a wide row grows by a few pixels, not by a share of its width
        final grow = min(
          Tokens.panelRiseScale,
          Tokens.panelRiseMax / box.maxWidth,
        );
        return ScaleTransition(
          scale: shown.drive(Tween(begin: 1, end: 1 + grow)),
          alignment: Tokens.panelRiseAbout,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // the shadow falls from the cover, not from the name under it
              Positioned(
                left: 0,
                top: 0,
                right: 0,
                height: grid
                    ? CoverImage.heightFor(box.maxWidth)
                    : box.maxHeight,
                child: LayerFade(
                  opacity: shown,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(boxShadow: dropShadow),
                  ),
                ),
              ),
              LayerFade(
                opacity: shown.drive(CurveTween(curve: _handOff)),
                child: child,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Tells the Library a quick panel is up, for as long as this is shown, and
/// when it starts to leave, so the grey goes with the dim.
class _OpenMark extends ConsumerStatefulWidget {
  const _OpenMark({
    required this.open,
    required this.child,
    this.onSearchOpened,
  });

  /// False from the moment the panel starts to close.
  final bool open;

  /// Called when Quick search opens.
  final VoidCallback? onSearchOpened;
  final Widget child;

  @override
  ConsumerState<_OpenMark> createState() => _OpenMarkState();
}

class _OpenMarkState extends ConsumerState<_OpenMark> {
  late final LibraryPanelOpen _open;

  @override
  void initState() {
    super.initState();
    _open = ref.read(libraryPanelOpenProvider.notifier);
    // a provider may not change while the tree builds
    SchedulerBinding.instance.addPostFrameCallback((_) => _open.opened());
  }

  @override
  void didUpdateWidget(_OpenMark old) {
    super.didUpdateWidget(old);
    if (old.open == widget.open) return;
    final leaving = !widget.open;
    SchedulerBinding.instance.addPostFrameCallback(
      (_) => _open.leave(leaving: leaving),
    );
  }

  @override
  void dispose() {
    final wasLeaving = !widget.open;
    SchedulerBinding.instance.addPostFrameCallback(
      (_) => _open.closed(wasLeaving: wasLeaving),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(quickSearchProvider.select((search) => search.open), (_, open) {
      if (open) widget.onSearchOpened?.call();
    });
    return widget.child;
  }
}
