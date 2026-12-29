import 'dart:math' show min;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/detail_providers.dart';
import '../../app/entry_actions.dart';
import '../../app/library_providers.dart';
import '../../app/providers.dart';
import '../../app/cover_view.dart';
import '../../app/lit_cover.dart';
import '../../app/quick_search_providers.dart';
import '../../app/toast_host.dart';
import '../../components/row_glide.dart';
import '../../components/app_popover.dart';
import '../../components/close_only_guard.dart';
import '../../components/cover_image.dart';
import '../../components/floating_panel.dart';
import '../../components/foot_sheet.dart';
import '../../components/layer_fade.dart';
import '../../components/page_dim.dart';
import '../../components/phone_window.dart';
import '../../components/popover_placement.dart';
import '../../components/presence.dart';
import '../../components/touch_target.dart';
import '../../design/tokens.dart';
import '../../library/entry_status.dart';
import '../../library/library_row.dart';
import 'card_details.dart';
import 'edit_entry.dart';
import 'list_columns.dart';
import 'phone_panel_top.dart';
import 'quick_panel.dart';
import 'row_marker.dart';
import 'where_you_are.dart';

/// A row's own quick panel, as what the row draws has it.
class RowPanel {
  const RowPanel({
    required this.isOpen,
    required this.held,
    required this._open,
  });

  final bool isOpen;

  /// Open, or its copy not yet settled back: the row stays lit through the
  /// close and never goes dark for the frame before the pointer is found on it
  /// again.
  final bool held;
  final void Function(Rect Function(Rect item)? endOf) _open;

  /// Opens it. With [endOf], where the control at the row's end lies in it, it
  /// opens under the row from that control, the right edges lined up.
  void open({Rect Function(Rect item)? endOf}) => _open(endOf);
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
///
/// It opens against the card or row: in the grid beside the cover
/// (`placeBesideCover`), and in a row that gives [coverOf] alike, else under
/// the row with its left edge on the name column, above it with no room under.
/// On a phone, either way it is held, and in a window narrower than
/// [Tokens.phoneWidth] it is a sheet that grows up from the window's foot, the
/// card or row still risen in its place. Never where the pointer was.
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
    this.onAdd,
    this.menuKey,
    this.onWrongTitle,
  });

  /// Set on the page's own title: the panel's Wrong title
  /// (QuickPanel.onWrongTitle).
  final VoidCallback? onWrongTitle;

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

  /// The card or row.
  final Widget Function(BuildContext context, RowPanel panel) builder;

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

  void _open(PopoverHandle handle, Rect Function(Rect item)? endOf) {
    final box = context.findRenderObject()! as RenderBox;
    final item = box.localToGlobal(Offset.zero) & box.size;
    if (isPhoneSized(context)) {
      openAtFoot(context, handle, lift: item);
    } else if (endOf != null) {
      handle.openOver(endOf(item), lift: item, place: placeUnderEnd);
    } else if (widget.coverOf case final coverOf?) {
      handle.openOver(coverOf(item), lift: item);
    } else if (widget.grid) {
      final cover =
          item.topLeft & Size(item.width, CoverImage.heightFor(item.width));
      handle.openOver(cover, lift: item);
    } else {
      final Rect(:left, :top, :right, :bottom) = item;
      final names = left + widget.columns.lead;
      handle.openOver(Rect.fromLTRB(names, top, right, bottom), lift: item);
    }
  }

  RowPanel _panelOf(PopoverHandle handle, {bool risen = false}) => RowPanel(
    isOpen: handle.isOpen,
    held: handle.isOpen || risen,
    open: (endOf) => _open(handle, endOf),
  );

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final builder = widget.builder;
    final onOpen = widget.onOpen;
    final sheet = isPhoneSized(context);
    final beside = widget.grid || widget.coverOf != null;
    final region = widget.insideRegion;
    Widget inside(Widget child) =>
        region == null ? child : TapRegion(groupId: region, child: child);
    final marker = RowMarker(
      entryId: row.entryId,
      openMenu: () {},
      onAdd: widget.onAdd,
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
                              child: builder(
                                context,
                                _panelOf(handle, risen: true),
                              ),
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
              onAdd: widget.onAdd,
              openMenu: () => _open(handle, null),
              // a press meant to close a menu opens no title. The page's own
              // title opens nothing, and its keys do their job
              child: CloseOnlyGuard.when(
                onOpen != null,
                child: builder(context, _panelOf(handle, risen: shown != null)),
              ),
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
              details: _Details(
                row,
                listed: widget.onAdd == null,
                onClose: handle.close,
              ),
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

/// The quick panel's top: the title's cover and its details, fetched in the
/// page lane while the panel is open, so Open details has them ready.
class _Details extends ConsumerWidget {
  const _Details(this.row, {required this.listed, required this.onClose});

  final LibraryRow row;
  final bool listed;
  final VoidCallback onClose;

  // from above a name of two lines, so both read over a bright picture
  static const _footFade = 0.8;

  // a phone's picture has the panel's fill under it, not a page, and is going
  // from its top on, so the words beside the cover read
  static const _phoneFootFade = 1.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final malId = row.malId;
    final phone = isPhone(context);
    final page = malId == null
        ? null
        : ref
              .watch(
                detailPageProvider(malId, entryId: listed ? row.entryId : null),
              )
              .value;
    final hidden = malId == null ? false : HiddenTitles.watchFor(ref, malId);
    return CardDetails(
      row,
      details: page?.details,
      hidden: hidden,
      picture: malId == null || (phone && hidden == true)
          ? null
          : LitCover(
              malId: malId,
              // a square of it, as tall as the top
              artWidth: phone
                  ? PhonePanelTop.artWidth
                  : CardDetails.heightOf(context),
              footFade: phone ? _phoneFootFade : _footFade,
              foot: phone ? Tokens.panelFill : null,
            ),
      phone: phone
          ? (
              cover: CoverView(
                malId: malId,
                width: PhonePanelTop.coverWidthOf(context),
                lane: Lane.page,
              ),
              where: WhereYouAre(row: row, listed: listed),
              onClose: onClose,
            )
          : null,
    );
  }
}

/// The card or row above the dim, risen toward you as the panel arrives and
/// settled back as it leaves: a little larger, casting a shadow. Under a
/// finger only the shadow comes. Only layers move; the copy is not drawn again
/// per frame.
class _Risen extends StatefulWidget {
  const _Risen({required this.shown, required this.risen, required this.child});

  final Animation<double> shown;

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
    final child = widget.child;
    return LayoutBuilder(
      builder: (context, box) {
        // a wide row grows by a few pixels, not by a share of its width, and
        // under a finger nothing with words in it does
        final grow = TouchTarget.active
            ? 0.0
            : min(Tokens.panelRiseScale, Tokens.panelRiseMax / box.maxWidth);
        return ScaleTransition(
          scale: shown.drive(Tween(begin: 1, end: 1 + grow)),
          alignment: Tokens.panelRiseAbout,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: LayerFade(
                  opacity: shown,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      // a row has no fill of its own, and dark words on the
                      // dim cannot be read
                      color: Tokens.isLight ? Tokens.ground : null,
                      borderRadius: Tokens.isLight ? Tokens.wellCorners : null,
                      boxShadow: dropShadow,
                    ),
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
  late final ToastHost _toasts;

  @override
  void initState() {
    super.initState();
    _open = ref.read(libraryPanelOpenProvider.notifier);
    _toasts = ref.read(toastHostProvider.notifier);
    // a provider may not change while the tree builds
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _open.opened();
      _toasts.setPanelOpen(open: true);
    });
  }

  @override
  void didUpdateWidget(_OpenMark old) {
    super.didUpdateWidget(old);
    if (old.open == widget.open) return;
    final leaving = !widget.open;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _open.leave(leaving: leaving);
      _toasts.setPanelOpen(open: !leaving);
    });
  }

  @override
  void dispose() {
    final wasLeaving = !widget.open;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _open.closed(wasLeaving: wasLeaving);
      if (!wasLeaving) _toasts.setPanelOpen(open: false);
    });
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
