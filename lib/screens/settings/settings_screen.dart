import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/sync_account.dart';
import '../../components/motion.dart';
import '../../components/smooth_scroll.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../icons/icon_def.dart';
import 'about_part.dart';
import 'data_part.dart';
import 'library_part.dart';
import 'settings_heading.dart';
import 'settings_list.dart';
import 'shortcuts_part.dart';
import 'sync_part.dart';
import 'sync_words.dart';

/// The Settings page: every part in one scroll, with the list of parts beside
/// it, which goes to a part and follows the page. A phone has no list, and no
/// Shortcuts.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key, this.foot});

  /// Under the last part: the gallery's key in a debug build.
  final Widget? foot;

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

typedef _Part = ({String label, IconDef icon, Widget child});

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

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  List<_Part> _parts({required bool phone}) => [
    (label: 'Sync', icon: AppIcons.sync, child: SyncPart(phone: phone)),
    (label: 'Library', icon: AppIcons.library, child: const LibraryPart()),
    (label: 'Your data', icon: AppIcons.data, child: DataPart(phone: phone)),
    if (!phone)
      (
        label: 'Shortcuts',
        icon: AppIcons.keyboard,
        child: const ShortcutsPart(),
      ),
    (label: 'About', icon: AppIcons.about, child: const AboutPart()),
  ];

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
    if (_picked != null) {
      final rest = _restsAt;
      if (rest == null || (_scroll.offset - rest).abs() < 1) return;
      _picked = null;
    }
    var active = 0;
    if (_scroll.offset >= _scroll.position.maxScrollExtent - 1) {
      active = _places.length - 1;
    } else {
      for (final (index, place) in _places.values.indexed) {
        final top = _topOf(place);
        if (top != null && top <= _top + Tokens.space5) active = index;
      }
    }
    if (active != _active) setState(() => _active = active);
  }

  Future<void> _goTo(int index) async {
    final top = _topOf(_places.values.elementAt(index));
    if (top == null) return;
    setState(() => _active = index);
    _picked = index;
    _restsAt = null;
    final to = (_scroll.offset + top - _top).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    final duration = chooseMotionDuration(context, Tokens.motionSlide);
    if (duration == Duration.zero) {
      _scroll.jumpTo(to);
    } else {
      await _scroll.animateTo(to, duration: duration, curve: Curves.easeInOut);
    }
    // a newer pick has its own resting place
    if (mounted && _picked == index) _restsAt = _scroll.offset;
  }

  Widget _column(List<_Part> parts, {required bool phone}) {
    _places.removeWhere(
      (label, _) => !parts.any((part) => part.label == label),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (phone) ...[
          const SettingsHeading(),
          const SizedBox(height: Tokens.space5),
        ],
        for (final (index, part) in parts.indexed) ...[
          if (index > 0) const SizedBox(height: Tokens.space5 + Tokens.space3),
          Semantics(
            key: _places.putIfAbsent(part.label, GlobalKey.new),
            header: true,
            child: Text(part.label, style: AppText.heading),
          ),
          const SizedBox(height: Tokens.space3),
          part.child,
        ],
        if (widget.foot case final foot?) ...[
          const SizedBox(height: Tokens.space5),
          Align(alignment: Alignment.centerLeft, child: foot),
        ],
      ],
    );
  }

  Widget _list(List<_Part> parts) {
    final phase = ref.watch(
      syncAccountProvider.select((account) => account?.status.phase),
    );
    return SettingsList(
      active: _active.clamp(0, parts.length - 1),
      onPick: _goTo,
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
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final phone = constraints.maxWidth < Tokens.phoneWidth;
      final parts = _parts(phone: phone);
      final column = _column(parts, phone: phone);
      return SingleChildScrollView(
        key: _page,
        controller: _scroll,
        padding: EdgeInsets.symmetric(
          horizontal: phone ? Tokens.space4 : Tokens.space5,
          vertical: phone ? Tokens.space5 : _top,
        ),
        child: phone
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
                    child: _list(parts),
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
  );
}
