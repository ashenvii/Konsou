import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/open_settings.dart';
import '../../app/settings_providers.dart';
import '../../app/sync_account.dart';
import '../../components/find_field.dart';
import '../../components/message.dart';
import '../../components/motion.dart';
import '../../components/phone_window.dart';
import '../../components/section_frame.dart';
import '../../components/smooth_scroll.dart';
import '../../components/touch_target.dart';
import '../../design/tokens.dart';
import 'found_text.dart';
import 'settings_heading.dart';
import 'settings_list.dart';
import 'settings_part_list.dart';
import 'settings_parts.dart';
import 'settings_section.dart';
import 'sync_words.dart';

/// The Settings page: every part in a frame of its own in one scroll, with the
/// search and the list of parts beside it, which goes to a part and follows
/// the page. While something is typed only the settings it finds are left. A
/// narrow window has the search over the parts and no list. On a phone the
/// page is only the search and the names of the parts, and [startAt] is a page
/// with that part alone.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.foot, this.startAt});

  /// The name of the part it opens at, or on a phone shows alone. The page's
  /// start when null or unknown.
  final String? startAt;

  /// Under the last part: the gallery's key in a debug build.
  final Widget? foot;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  static const _top = Tokens.space5 + Tokens.space2;

  final _scroll = SmoothScrollController();
  final _page = GlobalKey();
  final _places = <String, GlobalKey>{};
  var _active = 0;

  // the part last picked, which stays marked where the page rests: near the
  // end a short part cannot reach the top
  int? _picked;
  double? _restsAt;

  // every part's name, in the page's order
  var _labels = const <String>[];

  // what is typed in the search; a new field takes over when a pick empties
  // it, and when Ctrl F asks for one that takes the keyboard
  var _typed = '';
  var _fields = 0;
  var _takesKeys = false;

  bool get _searching => _typed.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    final startAt = widget.startAt;
    if (startAt == null) return;
    // there from the first frame seen, not slid to
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final index = _labels.indexOf(startAt);
      if (mounted && index > 0) _goTo(index, slides: false);
    });
  }

  // a part asked for while the page is open, as a message's key does
  @override
  void didUpdateWidget(SettingsScreen old) {
    super.didUpdateWidget(old);
    final startAt = widget.startAt;
    if (startAt == null || startAt == old.startAt) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final index = _labels.indexOf(startAt);
      if (mounted && index >= 0) _pick(index);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  double? _topOf(GlobalKey? place) {
    final box = place?.currentContext?.findRenderObject() as RenderBox?;
    final page = _page.currentContext?.findRenderObject();
    if (box == null || !box.attached || page == null) return null;
    return box.localToGlobal(Offset.zero, ancestor: page).dy;
  }

  var _reading = false;

  // read once the frame that scrolled the parts is laid out
  void _onScroll() {
    if (_reading) return;
    _reading = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _reading = false;
      if (mounted && _scroll.hasClients) _followScroll();
    });
  }

  void _followScroll() {
    if (_searching) return;
    if (_picked != null) {
      final rest = _restsAt;
      if (rest == null || (_scroll.offset - rest).abs() < 1) return;
      _picked = null;
    }
    var active = 0;
    if (_scroll.offset >= _scroll.position.maxScrollExtent - 1) {
      active = _labels.length - 1;
    } else {
      for (final (index, label) in _labels.indexed) {
        final top = _topOf(_places[label]);
        if (top != null && top <= _top + Tokens.space5) active = index;
      }
    }
    if (active != _active) setState(() => _active = active);
  }

  void _find(String typed) {
    setState(() {
      _typed = typed;
      _picked = null;
      _active = 0;
    });
    // what was found starts at the top, and so does the whole page after
    if (_scroll.hasClients && _scroll.offset > 0) _scroll.jumpTo(0);
  }

  // the part may be hidden by the search, so the page comes back first
  void _pick(int index) {
    if (!_searching) {
      _goTo(index);
      return;
    }
    setState(() {
      _typed = '';
      _fields++;
      _takesKeys = false;
    });
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted) _goTo(index);
    });
  }

  Widget _search() => FindField(
    key: ValueKey(_fields),
    initial: _typed,
    hint: 'Find a setting',
    width: double.infinity,
    closeWhenEmpty: false,
    autofocus: _takesKeys,
    onChanged: _find,
    onClose: () => FocusManager.instance.primaryFocus?.unfocus(),
  );

  Future<void> _goTo(int index, {bool slides = true}) async {
    final top = _topOf(_places[_labels[index]]);
    if (top == null) return;
    setState(() => _active = index);
    _picked = index;
    _restsAt = null;
    final to = (_scroll.offset + top - _top).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    final duration = slides
        ? chooseMotionDuration(context, Tokens.motionSlide)
        : Duration.zero;
    if (duration == Duration.zero) {
      _scroll.jumpTo(to);
    } else {
      await _scroll.animateTo(to, duration: duration, curve: Curves.easeInOut);
    }
    // a newer pick has its own resting place
    if (mounted && _picked == index) _restsAt = _scroll.offset;
  }

  Widget _column(
    List<SettingsPart> parts, {
    required bool narrow,
    required bool split,
    required SyncPhase? phase,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (narrow) ...[
        // the phone's own heading names the page
        if (!TouchTarget.active) ...[
          const SettingsHeading(),
          const SizedBox(height: Tokens.space4),
        ],
        _search(),
        const SizedBox(height: Tokens.space5),
      ],
      if (parts.isEmpty) Message('No setting matches "${_typed.trim()}".'),
      if (split && !_searching)
        SettingsPartList(
          parts: parts,
          phase: phase,
          onOpen: (part) {
            // else the search, and the keyboard with it, is back on return
            FocusManager.instance.primaryFocus?.unfocus();
            openSettings(context, part);
          },
        )
      else
        for (final (index, part) in parts.indexed) ...[
          if (index > 0) const SizedBox(height: Tokens.space5),
          SettingsSection(
            key: _places.putIfAbsent(part.label, GlobalKey.new),
            label: part.label,
            icon: part.icon,
            rows: [for (final entry in part.rows) entry.row],
          ),
        ],
      if (widget.foot case final foot? when !_searching) ...[
        const SizedBox(height: Tokens.space5),
        Align(alignment: Alignment.centerLeft, child: foot),
      ],
    ],
  );

  Widget _list(List<SettingsPart> parts, SyncPhase? phase) => SettingsList(
    active: _searching ? null : _active.clamp(0, parts.length - 1),
    picked: _picked != null,
    search: _search(),
    onPick: _pick,
    items: [
      for (final (index, part) in parts.indexed)
        (
          label: part.label,
          icon: part.icon,
          mark: index == 0 ? buildSyncLamp(phase) : null,
          says: index == 0 ? formatSyncPhase(phase) : null,
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    ref.listen(settingsFindRequestProvider, (_, _) {
      // the front under a part would take the keyboard unseen
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
      setState(() {
        _fields++;
        _takesKeys = true;
      });
    });
    // Sync is the first part
    ref.listen(settingsSyncRequestProvider, (_, _) => _pick(0));
    final phase = ref.watch(syncAccountProvider)?.status.phase;
    final listParts = readSettingsParts(ref);
    return SettingsSearch(
      typed: _typed,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final split = isPhone(context);
          final narrow =
              constraints.maxWidth < Tokens.phoneWidth ||
              // no height for the list of parts
              isPhoneOnSide(context);
          final parts = listParts(phone: narrow);
          _labels = [for (final part in parts) part.label];
          final opened = split ? findSettingsPart(parts, widget.startAt) : null;
          final column = opened == null
              ? _column(
                  filterSettings(parts, _typed),
                  narrow: narrow,
                  split: split,
                  phase: phase,
                )
              : SectionFrame(
                  rows: [for (final entry in opened.rows) entry.row],
                );
          return SingleChildScrollView(
            key: _page,
            controller: _scroll,
            padding:
                EdgeInsets.symmetric(
                  horizontal: narrow ? Tokens.space4 : Tokens.space5,
                  vertical: narrow
                      ? (TouchTarget.active ? Tokens.space4 : Tokens.space5)
                      : _top,
                ) +
                // the last setting found scrolls clear of the keyboard
                EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
            child: narrow
                ? column
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // held in place as the page scrolls under it, so the wheel
                      // works over the list too
                      AnimatedBuilder(
                        animation: _scroll,
                        builder: (context, list) => Transform.translate(
                          offset: Offset(
                            0,
                            _scroll.hasClients && _scroll.offset > 0
                                ? _scroll.offset
                                : 0,
                          ),
                          child: list,
                        ),
                        child: _list(parts, phase),
                      ),
                      const SizedBox(width: Tokens.space5 * 2),
                      Flexible(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: Tokens.settingsWidth,
                          ),
                          child: column,
                        ),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}
