import 'package:flutter/widgets.dart';

import '../../components/app_button.dart';
import '../../components/cap_centered_text.dart';
import '../../components/panel_frame.dart';
import '../../components/close_on_escape.dart';
import '../../components/panel_group.dart';
import '../../components/panel_head.dart';
import '../../components/motion.dart';
import '../../components/presence.dart';
import '../../components/section_frame.dart';
import '../../components/link_row.dart';
import '../../icons/app_icon.dart';
import '../../components/hairline.dart';
import '../../components/text_action.dart';
import '../../design/text_styles.dart';
import '../../components/touch_target.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/count_format.dart';
import '../../library/filter_presets.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import 'filter_field_control.dart';
import 'filter_value_page.dart';
import 'preset_name_editor.dart';
import 'preset_row.dart';

/// The saved presets and what can be done with them. `apply` puts one's
/// filters in place of the ones on, or takes them off when it is the one on;
/// `save` keeps the filters that are on under a name.
typedef PresetCalls = ({
  List<FilterPreset> saved,
  ValueChanged<FilterPreset> apply,
  void Function(String id, String name) rename,
  ValueChanged<String> remove,
  ValueChanged<String> save,
});

/// The filters in framed parts, as Settings is: the presets, then every field
/// with its control, kept together by what it asks. Genre and Studio, which
/// have values without end, say what they are set to and open a page of their
/// own over the rest. In the head Clear all, in the foot how many titles
/// match and Save preset. It stands beside the page while filters are set, or
/// on a phone ([sheet]) is a sheet up from the foot with Done in its head.
/// Nothing in it moves as filters are set: a name being typed and a delete
/// being asked lie over its foot. A search has no presets: the [lead] stands
/// in their place, and its own [tally] in the foot.
class FilterPanel extends StatefulWidget {
  const FilterPanel({
    super.key,
    required this.rows,
    required this.filter,
    required this.presets,
    required this.onToggle,
    required this.onRange,
    required this.onClear,
    required this.onClearAll,
    required this.onDone,
    this.offer = libraryOffer,
    this.lead,
    this.tally,
    this.sheet = false,
    this.jump,
  });

  /// The tab's rows after Find, before the filters.
  final List<LibraryRow> rows;
  final LibraryFilter filter;
  final FilterOffer offer;

  /// Null for none.
  final PresetCalls? presets;

  /// A part over the filters, under its name. When it `isSet` Clear all takes
  /// that back too.
  final ({String name, bool isSet, Widget child})? lead;

  /// What the foot says in place of how many of [rows] match.
  final String? tally;
  final void Function(FilterField field, String value) onToggle;
  final void Function(FilterField field, FilterRange range) onRange;
  final ValueChanged<FilterField> onClear;
  final VoidCallback onClearAll;

  /// Closes it, as Done on a phone does.
  final VoidCallback onDone;

  /// A sheet up from the foot of a phone.
  final bool sheet;

  /// The filter to show, as when one that is on was pressed; a new count
  /// shows it again.
  final ({FilterField field, int count})? jump;

  @override
  State<FilterPanel> createState() => _FilterPanelState();
}

/// What lies over the panel's foot: nothing, a preset's name or a new one
/// being typed, or a delete being asked.
sealed class _Mode {
  const _Mode();
}

class _Listing extends _Mode {
  const _Listing();
}

class _Renaming extends _Mode {
  const _Renaming(this.preset);
  final FilterPreset preset;
}

class _Deleting extends _Mode {
  const _Deleting(this.preset);
  final FilterPreset preset;
}

class _Saving extends _Mode {
  const _Saving();
}

class _FilterPanelState extends State<FilterPanel> {
  _Mode _mode = const _Listing();

  // the field whose page lies over the rest
  FilterField? _page;

  final _places = {for (final field in FilterField.values) field: GlobalKey()};

  @override
  void initState() {
    super.initState();
    _follow(slide: false);
  }

  // opens the field's page, or brings its control into view
  void _follow({required bool slide}) {
    final field = widget.jump?.field;
    if (field == null) return;
    _page = hasManyValues(field) ? field : null;
    if (_page != null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final place = _places[field]!.currentContext;
      if (place == null) return;
      Scrollable.ensureVisible(
        place,
        alignment: 0.5,
        duration: slide
            ? chooseMotionDuration(place, Tokens.motionSlide)
            : Duration.zero,
        curve: Curves.easeOut,
      );
    });
  }

  List<FilterPreset> get _saved => widget.presets?.saved ?? const [];

  void _openPage(FilterField field) => setState(() => _page = field);
  void _closePage() => setState(() => _page = null);

  void _list() => setState(() => _mode = const _Listing());

  // a change from outside can leave nothing to save, or the preset being
  // renamed or asked about gone
  @override
  void didUpdateWidget(FilterPanel old) {
    super.didUpdateWidget(old);
    if (widget.jump != old.jump) _follow(slide: true);
    final stale = switch (_mode) {
      _Saving() =>
        widget.filter.isEmpty || findLitPreset(_saved, widget.filter) != null,
      _Renaming(:final preset) ||
      _Deleting(:final preset) => !_saved.any((each) => each.id == preset.id),
      _Listing() => false,
    };
    if (stale) _mode = const _Listing();
  }

  // on a phone's side the keyboard leaves less than this, and the values
  // take all of it
  static const _least = Tokens.touchTarget * 3;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) => _build(isLow: room.maxHeight < _least),
  );

  Widget _build({required bool isLow}) {
    return Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // what a page covers takes no key and is not read out
                    ExcludeFocus(
                      excluding: _page != null,
                      child: ExcludeSemantics(
                        excluding: _page != null,
                        // clipped where it is low, never squeezed
                        child: OverflowBox(
                          alignment: Alignment.topCenter,
                          maxHeight: isLow ? _least : null,
                          child: _all(),
                        ),
                      ),
                    ),
                    Presence(
                      visible: _page != null,
                      openTime: Tokens.motionSlide,
                      child: switch (_page) {
                        final field? => _SlideOver(child: _pageOf(field)),
                        null => null,
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (!isLow) ...[const Hairline.inPanel(), _foot()],
          ],
        ),
        if (_overFoot() case final over?)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(Tokens.space4),
              decoration: const BoxDecoration(
                color: Tokens.panelFill,
                border: Border(top: BorderSide(color: Tokens.panelEdge)),
              ),
              child: over,
            ),
          ),
      ],
    );
  }

  // beside a phone's page too, where nothing shows how to close it
  Widget? get _done => widget.sheet || TouchTarget.active
      ? TextAction(label: 'Done', onPressed: widget.onDone)
      : null;

  Widget _all() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      PanelHead(
        title: 'Filters',
        action: 'Clear all',
        onAction: widget.filter.isEmpty && !(widget.lead?.isSet ?? false)
            ? null
            : widget.onClearAll,
        trailing: _done,
      ),
      Expanded(
        // the ground, so the frames stand on it as they do in Settings
        child: ColoredBox(
          color: Tokens.ground,
          child: PanelScroll(
            padding: const EdgeInsets.all(Tokens.space3),
            children: [
              if (widget.lead case (:final name, isSet: _, :final child)?) ...[
                SectionFrame(
                  head: _head(name),
                  rows: [
                    Padding(
                      padding: const EdgeInsets.all(Tokens.space4),
                      child: child,
                    ),
                  ],
                ),
                const SizedBox(height: Tokens.space3),
              ],
              if (widget.presets case final presets?) ...[
                _presets(presets),
                const SizedBox(height: Tokens.space3),
              ],
              for (final (index, (:name, :fields))
                  in widget.offer.groups.indexed) ...[
                if (index > 0) const SizedBox(height: Tokens.space3),
                SectionFrame(
                  head: _head(name),
                  rows: [
                    for (final field in fields)
                      KeyedSubtree(key: _places[field], child: _field(field)),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    ],
  );

  Widget _pageOf(FilterField field) => FilterValuePage(
    key: ValueKey(field),
    field: field,
    rows: widget.rows,
    filter: widget.filter,
    offer: widget.offer,
    onToggle: (value) => widget.onToggle(field, value),
    onClear: () => widget.onClear(field),
    onBack: _closePage,
    // a phone's keyboard would cover the values
    autofocus: !widget.sheet && !TouchTarget.active,
    trailing: _done,
  );

  Widget _head(String name) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: Tokens.space4,
      vertical: Tokens.space3,
    ),
    child: Semantics(
      header: true,
      child: CapCenteredText(name, style: AppText.heading),
    ),
  );

  Widget _presets(PresetCalls calls) {
    final presets = calls.saved;
    final lit = findLitPreset(presets, widget.filter);
    return SectionFrame(
      head: _head('Presets'),
      rows: [
        if (presets.isEmpty)
          Padding(
            padding: const EdgeInsets.all(Tokens.space4),
            child: Text(
              'None yet. Set filters, then save them as one.',
              style: AppText.caption(Tokens.inkSoft).wrapped,
            ),
          ),
        for (final preset in presets)
          PresetRow(
            preset: preset,
            on: preset == lit,
            onApply: () => calls.apply(preset),
            onRename: () => setState(() => _mode = _Renaming(preset)),
            onRemove: () => setState(() => _mode = _Deleting(preset)),
          ),
      ],
    );
  }

  Widget _field(FilterField field) {
    if (hasManyValues(field)) {
      return _PageRow(
        name: formatFilterField(field),
        set: widget.filter.isOn(field)
            ? formatFilterSummary(widget.filter, field)
            : null,
        onPressed: () => _openPage(field),
      );
    }
    final name = formatFilterField(field);
    final isOn = widget.filter.isOn(field);
    return PanelGroup(
      title: name,
      // only while there is something to clear, in a place that is always kept
      trailing: Visibility(
        visible: isOn,
        maintainSize: true,
        maintainAnimation: true,
        maintainState: true,
        child: ExcludeFocus(
          excluding: !isOn,
          child: Semantics(
            label: isOn ? 'Clear $name' : null,
            excludeSemantics: true,
            button: true,
            onTap: () => widget.onClear(field),
            child: TextAction(
              label: 'Clear',
              quiet: true,
              onPressed: () => widget.onClear(field),
            ),
          ),
        ),
      ),
      child: FilterFieldControl(
        field: field,
        rows: widget.rows,
        filter: widget.filter,
        offer: widget.offer,
        onToggle: widget.onToggle,
        onRange: widget.onRange,
      ),
    );
  }

  Widget? _overFoot() {
    final suggested = suggestPresetName(widget.filter);
    return switch (_mode) {
      _Listing() => null,
      _Saving() => PresetNameEditor(
        initial: suggested,
        action: 'Save',
        fallback: suggested,
        taken: {for (final preset in _saved) preset.name},
        onDone: (name) {
          widget.presets?.save(name);
          _list();
        },
        onCancel: _list,
      ),
      _Renaming(:final preset) => PresetNameEditor(
        key: ValueKey(preset.id),
        initial: preset.name,
        action: 'Rename',
        taken: {
          for (final other in _saved)
            if (other.id != preset.id) other.name,
        },
        onDone: (name) {
          if (name.isNotEmpty) widget.presets?.rename(preset.id, name);
          _list();
        },
        onCancel: _list,
      ),
      _Deleting(:final preset) => _asking(preset),
    };
  }

  Widget _asking(FilterPreset preset) {
    return CloseOnEscape(
      onClose: _list,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SizedBox(
            width: double.infinity,
            child: Text(
              'Delete “${preset.name}”? The filters that are on stay on.',
              style: AppText.label(Tokens.ink).wrapped,
            ),
          ),
          const SizedBox(height: Tokens.space3),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Tokens.space3,
            children: [
              TextAction(label: 'Keep it', quiet: true, onPressed: _list),
              AppButton(
                icon: AppIcons.bin,
                label: 'Delete',
                kind: ButtonKind.secondary,
                onPressed: () {
                  widget.presets?.remove(preset.id);
                  _list();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _foot() {
    final filter = widget.filter;
    final can = !filter.isEmpty && findLitPreset(_saved, filter) == null;
    return Padding(
      padding: const EdgeInsets.all(Tokens.space1),
      // the keys go under the count when they cannot fit beside it, as at a
      // larger text size
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Container(
            height: Tokens.controlHeight,
            // level with the key's words when they are under it
            padding: const EdgeInsets.only(left: Tokens.space3),
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              child: CapCenteredText(
                widget.tally ??
                    '${formatCount(filterRows(widget.rows, filter).length)}'
                        ' of ${formatCountOf(widget.rows.length, 'title')}',
                style: AppText.label(Tokens.inkSoft),
              ),
            ),
          ),
          if (widget.presets != null)
            Wrap(
              children: [
                TextAction(
                  label: 'Save preset...',
                  onPressed: can
                      ? () => setState(() => _mode = const _Saving())
                      : null,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A field that opens a page of its own: its name, what it is set to, and a
/// chevron the way the page comes from.
class _PageRow extends StatelessWidget {
  const _PageRow({
    required this.name,
    required this.set,
    required this.onPressed,
  });

  final String name;

  /// Null while it is not set.
  final String? set;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final set = this.set;
    return LinkRow(
      label: '$name, ${set ?? 'any'}',
      onPressed: onPressed,
      children: (lit) => [
        const SizedBox(width: Tokens.space4, height: Tokens.controlHeight),
        // the label has both, so they are read once
        ExcludeSemantics(
          child: CapCenteredText(
            name,
            style: AppText.label(Tokens.ink, bold: true),
          ),
        ),
        const SizedBox(width: Tokens.space3),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: ExcludeSemantics(
              child: CapCenteredText(
                set ?? 'Any',
                style: AppText.label(
                  set == null ? Tokens.inkMuted : Tokens.ink,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: Tokens.space2),
        AppIcon(
          AppIcons.chevronRight,
          size: Tokens.iconSize,
          color: lit ? Tokens.ink : Tokens.inkMuted,
        ),
        const SizedBox(width: Tokens.space3),
      ],
    );
  }
}

/// A page of the panel that comes in from the right over the rest, and goes
/// back the way it came.
class _SlideOver extends StatelessWidget {
  const _SlideOver({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SlideTransition(
    position: Presence.heldOf(context)!
        .drive(Tween(begin: const Offset(1, 0), end: Offset.zero)),
    child: ColoredBox(color: Tokens.panelFill, child: child),
  );
}
