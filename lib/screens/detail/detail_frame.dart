import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../components/bar_glass.dart';
import '../../components/dithered_gradient.dart';

import '../../components/motion.dart';
import '../../components/page_frame.dart';
import '../../components/scroll_through_popovers.dart';
import '../../components/smooth_scroll.dart';
import '../../design/tokens.dart';
import 'jump_bar.dart';
import 'detail_back_button.dart';

/// One part of the Detail page: its name in the jump bar, and what it shows.
class DetailPart {
  const DetailPart(this.label, this.child);

  final String label;
  final Widget child;
}

/// The Detail page as one scroll: the [top], then the jump bar, which sticks
/// to the top once it gets there and takes over the back button, then the
/// [parts]. Until the bar is at the top, the back button floats over the top
/// on its own. With one part or none there is no bar, only the floating back
/// button: a bar of one name jumps nowhere.
class DetailFrame extends StatefulWidget {
  const DetailFrame({
    super.key,
    required this.title,
    required this.onBack,
    required this.top,
    this.parts = const [],
    this.malId,
    this.hideCover = false,
    this.status,
    this.more,
    this.footer,
  });

  final String title;
  final VoidCallback onBack;
  final Widget top;
  final List<DetailPart> parts;

  /// The title whose cover shows small in the bar once it is at the top.
  final int? malId;
  final bool hideCover;

  /// The user's status button, in the bar once it is at the top.
  final Widget? status;

  /// ⋯ for a title on the list. On a phone width it sits in the bar at the
  /// top, opposite Back, so the status key stands alone and centred under
  /// the title.
  final Widget? more;

  /// A last line after the parts, such as where the data came from.
  final Widget? footer;

  /// Whether the page is narrower than [Tokens.phoneWidth], for the parts of
  /// it that take a phone layout. False outside a Detail page.
  static bool isPhone(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PhoneScope>()?.phone ?? false;

  @override
  State<DetailFrame> createState() => _DetailFrameState();
}

class _DetailFrameState extends State<DetailFrame> {
  final _controller = SmoothScrollController();
  final _topKey = GlobalKey();
  final _viewportKey = GlobalKey();
  var _keys = <String, GlobalKey>{};
  var _stuck = false;
  var _covered = false;
  var _active = 0;
  var _phone = false;
  var _hasBar = false;

  // the bar's height at the top, which is where it is when a part is in
  // view or a jump lands
  double get _stuckHeight => JumpBar.extentFor(stuck: true, twoRows: _phone);

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // keyed by name, so a part coming or going never remounts the others
  List<GlobalKey> _keysFor(List<DetailPart> parts) {
    _keys = {
      for (final part in parts) part.label: _keys[part.label] ?? GlobalKey(),
    };
    return _keys.values.toList();
  }

  double? _topOf(GlobalKey key) {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (box == null || !box.attached || viewport == null) return null;
    return box.localToGlobal(Offset.zero, ancestor: viewport).dy;
  }

  var _readPending = false;

  // the parts are read once the frame that scrolled them is laid out, so a
  // long jump in one step does not read where they were before it
  void _onScroll() {
    if (_readPending) return;
    _readPending = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _readPending = false;
      if (mounted && _controller.hasClients) _readScroll();
    });
  }

  void _readScroll() {
    final topHeight = _topKey.currentContext?.size?.height ?? 0;
    final offset = _controller.hasClients ? _controller.offset : 0.0;
    final stuck = _hasBar && offset >= topHeight;
    // the floating keys go as the bar's top reaches them, not once it is
    // stuck, so the two are never drawn over each other
    final covered =
        _hasBar && offset >= topHeight - PageFrame.edge - Tokens.controlHeight;
    var active = 0;
    final position = _controller.position;
    if (position.pixels >= position.maxScrollExtent - 1) {
      // at the very end the last part is the one in view, short or not
      active = _keys.length - 1;
    } else {
      for (final (i, key) in _keys.values.indexed) {
        final top = _topOf(key);
        // a part counts as the one in view once its top is this far under
        // the bar
        if (top != null && top <= _stuckHeight + Tokens.space5) active = i;
      }
    }
    if (stuck != _stuck || covered != _covered || active != _active) {
      setState(() {
        _stuck = stuck;
        _covered = covered;
        _active = active;
      });
    }
  }

  void _scrollTo(double offset) {
    final position = _controller.position;
    final to = offset.clamp(0.0, position.maxScrollExtent);
    final duration = chooseMotionDuration(context, Tokens.motionSlide);
    if (duration == Duration.zero) return _controller.jumpTo(to);
    _controller.animateTo(to, duration: duration, curve: Curves.easeInOut);
  }

  void _jump(int index) {
    final top = _topOf(_keys.values.elementAt(index));
    if (top == null) return;
    setState(() => _active = index);
    _scrollTo(_controller.offset + top - _stuckHeight);
  }

  @override
  Widget build(BuildContext context) {
    final parts = widget.parts;
    final keys = _keysFor(parts);
    _hasBar = parts.length > 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        _phone = constraints.maxWidth < Tokens.phoneWidth;
        return _PhoneScope(
          phone: _phone,
          // a menu open on the page leaves it scrolling under the wheel, as
          // the Library's do, and closes as the page moves; a click outside
          // one closes it
          child: ScrollThroughPopovers(
            group: DetailFrame,
            onOpen: (_) {},
            closeOnScroll: true,
            child: _page(parts, keys),
          ),
        );
      },
    );
  }

  Widget _page(List<DetailPart> parts, List<GlobalKey> keys) {
    return Stack(
      children: [
        // the console's chassis, fixed behind the page as it scrolls
        const Positioned.fill(
          child: DitheredGradient(
            top: Tokens.chassisTop,
            bottom: Tokens.chassisBottom,
          ),
        ),
        Positioned.fill(
          child: CustomScrollView(
            key: _viewportKey,
            controller: _controller,
            slivers: [
              SliverToBoxAdapter(
                child: KeyedSubtree(key: _topKey, child: widget.top),
              ),
              if (parts.isNotEmpty) ...[
                if (_hasBar)
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _BarDelegate(
                      JumpBar(
                        title: widget.title,
                        labels: [for (final part in parts) part.label],
                        active: _active.clamp(0, parts.length - 1),
                        stuck: _stuck,
                        onJump: _jump,
                        onBack: widget.onBack,
                        onTop: () => _scrollTo(0),
                        malId: widget.malId,
                        hideCover: widget.hideCover,
                        status: widget.status,
                        twoRows: _phone,
                        more: widget.more,
                      ),
                    ),
                  ),
                // built whole, not as it scrolls in, so every part has a place
                // the bar can jump to; a page has only a handful of them
                SliverToBoxAdapter(
                  child: Padding(
                    padding: PageFrame.content.copyWith(top: Tokens.space5),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (i, part) in parts.indexed)
                          KeyedSubtree(key: keys[i], child: part.child),
                        ?widget.footer,
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        // the back button on its own until the bar coming up takes it
        if (!_stuck)
          Positioned(
            left: PageFrame.edge,
            top: PageFrame.edge,
            child: _Floating(
              shown: !_covered,
              child: DetailBackButton(onBack: widget.onBack),
            ),
          ),
        if (!_stuck && _phone && widget.more != null)
          Positioned(
            right: PageFrame.edge,
            top: PageFrame.edge,
            child: _Floating(shown: !_covered, child: widget.more!),
          ),
      ],
    );
  }
}

/// A key floating over the page's top on the stuck bar's glass, so it reads
/// over any cover, faded out with no clicks or focus while the bar passes
/// under it.
class _Floating extends StatelessWidget {
  const _Floating({required this.shown, required this.child});

  final bool shown;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: shown ? 1 : 0,
    duration: chooseMotionDuration(context, Tokens.motionQuick),
    child: IgnorePointer(
      ignoring: !shown,
      child: ExcludeFocus(
        excluding: !shown,
        child: GlassKeyGround(child: child),
      ),
    ),
  );
}

class _PhoneScope extends InheritedWidget {
  const _PhoneScope({required this.phone, required super.child});

  final bool phone;

  @override
  bool updateShouldNotify(_PhoneScope old) => phone != old.phone;
}

class _BarDelegate extends SliverPersistentHeaderDelegate {
  _BarDelegate(this.bar);

  final JumpBar bar;

  @override
  double get minExtent =>
      JumpBar.extentFor(stuck: bar.stuck, twoRows: bar.twoRows);

  @override
  double get maxExtent => minExtent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => bar;

  @override
  bool shouldRebuild(_BarDelegate old) => true;
}
