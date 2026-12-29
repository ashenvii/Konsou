import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../components/bar_glass.dart';
import '../../components/height_report.dart';
import '../../components/motion.dart';
import '../../components/page_frame.dart';
import '../../components/phone_window.dart';
import '../../components/scroll_through_popovers.dart';
import '../../components/slide_to.dart';
import '../../components/smooth_scroll.dart';
import '../../components/spring_to.dart';
import '../../design/tokens.dart';
import 'detail_back_button.dart';
import 'hero_ground.dart';
import 'jump_bar.dart';
import 'phone_heading.dart';
import '../../components/touch_target.dart';

/// One part of the Detail page: its name in the jump bar, and what it shows.
class DetailPart {
  const DetailPart(this.label, this.child, {this.beforeFacts = false});

  final String label;
  final Widget child;

  /// On a phone width, where all is one column, it stands before the title's
  /// facts, as what the title is about does.
  final bool beforeFacts;
}

/// The Detail page as one scroll over the title's picture, which stays behind
/// it ([HeroGround]): the [top], then the jump bar, which sticks
/// to the top once it gets there and takes over the back button, then the
/// [parts]. On a wide window the [facts] stand in a column at the right of
/// the parts and stay in view under the bar as the parts scroll by, until
/// the parts end; on a phone width they come after what the title is about
/// ([DetailPart.beforeFacts]). Until the bar is at the
/// top, the back button floats over the top on its own. With one part or
/// none there is no bar, only the floating back button: a bar of one name
/// jumps nowhere. On a phone width the bar sticks under a [PhoneHeading], and
/// the top fades out as it goes under the two. A phone on its side has the wide page, with its top fitted
/// to the low screen ([lowHeightOf]) and one column when two have no room.
class DetailFrame extends StatefulWidget {
  const DetailFrame({
    super.key,
    required this.title,
    required this.onBack,
    required this.top,
    this.parts = const [],
    this.facts,
    this.lead,
    this.malId,
    this.hideCover = false,
    this.bannerUrls = const [],
    this.status,
    this.more,
    this.footer,
    this.bodyRead = true,
  });

  final String title;
  final VoidCallback onBack;
  final Widget top;
  final List<DetailPart> parts;

  /// The title's facts, beside the parts.
  final Widget? facts;

  /// A word before the parts, such as that the rest could not load.
  final Widget? lead;

  /// The title whose picture is behind the page, and whose cover shows small
  /// in the bar once that is at the top.
  final int? malId;

  /// Streamer mode on an adult title: neither.
  final bool hideCover;

  /// See [HeroGround.bannerUrls].
  final List<String>? bannerUrls;

  /// The user's status button, in the bar once it is at the top.
  final Widget? status;

  /// ⋯ for a title on the list. On a phone it sits at the page's top,
  /// opposite Back, and in the bar once that is there.
  final Widget? more;

  /// A last line after the parts, such as where the data came from.
  final Widget? footer;

  /// False while something under the top is still being read from disk, which
  /// takes a few frames. The top stands alone until then, so no part comes in
  /// late and pushes down the ones under it.
  final bool bodyRead;

  /// Whether the page stands up and is narrower than [Tokens.phoneWidth], for
  /// the parts of it that take a phone layout. False outside a Detail page.
  static bool isPhone(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PhoneScope>()?.phone ?? false;

  /// How tall the page is on a phone held on its side, where the top has to fit
  /// the little height there is; null on any other page.
  static double? lowHeightOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PhoneScope>()?.lowHeight;

  /// Told how tall the picture's place at the top is, by what stands on it.
  static ValueSetter<double>? pictureHeightOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_PhoneScope>()
      ?.onPictureHeight;

  /// The space at the page's sides: a wide window has a step more, so the text
  /// starts under the first name in the jump bar.
  static double sideOf(BuildContext context) =>
      isPhone(context) ? PageFrame.edge : PageFrame.edge + Tokens.space4;

  @override
  State<DetailFrame> createState() => _DetailFrameState();
}

class _DetailFrameState extends State<DetailFrame>
    with SingleTickerProviderStateMixin {
  final _controller = SmoothScrollController();
  final _viewportKey = GlobalKey();

  // ⋯ floats or sits in the bar, one and the same: the sheet it opened, with
  // what is typed in it, stays as it moves
  final _moreKey = GlobalKey();

  // how far the picture is let go of as the page's own, straight from the
  // scroll
  final _held = ValueNotifier<double>(0);
  double? _pictureHeight;

  // how far a phone's heading is in. It follows the scroll on a spring, so a
  // hard flick past it still shows it come
  late final _rise = AnimationController(vsync: this);
  var _riseTo = 0.0;

  // the top's own keys are gone before the heading's are in their place
  late final Animation<double> _topGoes = _rise
      .drive(CurveTween(curve: const Interval(0, 0.5)))
      .drive(Tween(begin: 1, end: 0));
  var _keys = <String, GlobalKey>{};
  var _stuck = false;
  var _covered = false;
  var _active = 0;

  // on a phone, the part whose name was tapped: it stays lit on the way there
  // and where the page then rests, as a short part near the end cannot reach
  // the bar
  int? _picked;
  double? _restsAt;
  var _jumps = 0;
  var _phone = false;
  var _onSide = false;
  var _oneColumn = false;
  Size? _size;
  var _hasBar = false;

  // the bar's height at the top, which is where it is when a part is in
  // view or a jump lands
  double get _stuckHeight => _barTop + JumpBar.height;

  // where the bar sticks: on a phone width, under the heading's row
  double get _barTop => _phone ? JumpBar.height : 0;

  // what is over the bar when the page has not scrolled
  var _topHeight = 0.0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onScroll);
  }

  @override
  void dispose() {
    _controller.dispose();
    _held.dispose();
    _rise.dispose();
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
    _follow();
    _readSoon();
  }

  void _readSoon() {
    if (_readPending) return;
    _readPending = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _readPending = false;
      if (mounted && _controller.hasClients) _readScroll();
    });
  }

  // how much of the top scrolls by before the picture is held. A phone's names
  // are under it and soon over it
  static const _heldRun = 0.62;
  static const _phoneHeldRun = 0.2;

  // what moves with the scroll itself, in the frame it moves
  void _follow() {
    if (!_controller.hasClients || _topHeight == 0) return;
    final offset = _controller.offset;
    final heldAt = _topHeight * (_phone ? _phoneHeldRun : _heldRun);
    final run = (offset / heldAt).clamp(0.0, 1.0);
    _held.value = run * run * (3 - 2 * run);
    final left = _topHeight - _barTop - offset;
    final to = _phone && _hasBar
        ? (1 - left / Tokens.headingRun).clamp(0.0, 1.0)
        : 0.0;
    if (to == _riseTo) return;
    _riseTo = to;
    if (MediaQuery.disableAnimationsOf(context)) {
      _rise.value = to;
    } else {
      _rise.springTo(to, buildSpring(response: Tokens.touchOpenResponse));
    }
  }

  void _readScroll() {
    _follow();
    final offset = _controller.hasClients ? _controller.offset : 0.0;
    final stuck = _hasBar && offset >= _topHeight - _barTop;
    // the floating keys go as the bar's top reaches them, not once it is
    // stuck, so the two are never drawn over each other
    final covered =
        _hasBar &&
        offset >= _topHeight - PageFrame.edge - TouchTarget.keyHeight;
    var active = 0;
    final position = _controller.position;
    if (position.maxScrollExtent > 0 &&
        position.pixels >= position.maxScrollExtent - 1) {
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
    // the names passed on the way would pull the swiped row back and forth
    if (_restsAt case final rest? when (offset - rest).abs() >= 1) {
      _picked = _restsAt = null;
    }
    active = _picked ?? active;
    if (stuck != _stuck || covered != _covered || active != _active) {
      setState(() {
        _stuck = stuck;
        _covered = covered;
        _active = active;
      });
    }
  }

  Future<void> _jump(int index) async {
    final top = _topOf(_keys.values.elementAt(index));
    if (top == null) return;
    setState(() => _active = index);
    final jump = ++_jumps;
    _picked = isPhone(context) ? index : null;
    _restsAt = null;
    final to = (_controller.offset + top - _stuckHeight).clamp(
      0.0,
      _controller.position.maxScrollExtent,
    );
    await _controller.slideTo(context, to);
    // another name was tapped on the way
    if (!mounted || _picked == null || jump != _jumps) return;
    // a finger may have stopped it short, with no scroll left to read
    if ((_controller.offset - to).abs() < 1) {
      _restsAt = _controller.offset;
    } else {
      _picked = null;
    }
    _onScroll();
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final parts = widget.bodyRead ? widget.parts : const <DetailPart>[];
    final keys = _keysFor(parts);
    _hasBar = parts.length > 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // another shape, such as a phone turned, moves the bar with no scroll
        if (_size != null && _size != constraints.biggest) {
          _picked = _restsAt = null;
          _readSoon();
        }
        _size = constraints.biggest;
        _onSide = isPhoneOnSide(context);
        _phone = !_onSide && width < Tokens.phoneWidth;
        // on its side a phone may have no room for two columns
        _oneColumn = _phone || (_onSide && width < _twoColumnsWidth);
        return _PhoneScope(
          phone: _phone,
          lowHeight: _onSide ? constraints.maxHeight : null,
          onPictureHeight: _setPictureHeight,
          // a menu open on the page leaves it scrolling under the wheel, as
          // the Library's do, and closes as the page moves; a click outside
          // one closes it
          child: ScrollThroughPopovers(
            group: DetailFrame,
            closeOnScroll: true,
            child: _page(parts, keys),
          ),
        );
      },
    );
  }

  void _setTopHeight(double height) {
    if (!mounted) return;
    _topHeight = height;
    if (_controller.hasClients) _readScroll();
  }

  void _setPictureHeight(double height) {
    if (mounted && height != _pictureHeight) {
      setState(() => _pictureHeight = height);
    }
  }

  Widget _body(List<DetailPart> parts, List<GlobalKey> keys) {
    final facts = widget.facts;
    Widget shown(int i) => KeyedSubtree(key: keys[i], child: parts[i].child);
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (facts == null || !_oneColumn) ...[
          ?widget.lead,
          for (final (i, _) in parts.indexed) shown(i),
        ] else ...[
          for (final (i, part) in parts.indexed)
            if (part.beforeFacts) shown(i),
          facts,
          const SizedBox(height: _factsGap),
          ?widget.lead,
          for (final (i, part) in parts.indexed)
            if (!part.beforeFacts) shown(i),
        ],
        ?widget.footer,
      ],
    );
    if (facts == null || _oneColumn) return column;
    return _SideColumns(
      scroll: _controller,
      // under the stuck bar, a step down, where the parts start; with no
      // bar, a step under the page's top
      pinTop: (_hasBar ? _stuckHeight : PageFrame.edge) + Tokens.space5,
      foot: Tokens.space5,
      children: [
        SizedBox(width: Tokens.detailFactsWidth, child: facts),
        column,
      ],
    );
  }

  // between the facts and the parts, beside or above them
  static const _factsGap = 2 * Tokens.space5;

  // on a phone's side the parts are no narrower than the facts beside them
  static const _twoColumnsWidth =
      2 * (Tokens.detailFactsWidth + PageFrame.edge + Tokens.space4) +
      _factsGap;

  void _toTop() => _controller.slideTo(context, 0);

  Widget _page(List<DetailPart> parts, List<GlobalKey> keys) {
    final more = (_phone || _onSide) && widget.more != null
        ? KeyedSubtree(key: _moreKey, child: widget.more!)
        : null;
    return Stack(
      children: [
        // the ground, fixed behind the page as it scrolls
        Positioned.fill(child: ColoredBox(color: Tokens.ground)),
        if (widget.malId case final malId? when !widget.hideCover)
          Positioned.fill(
            child: HeroGround(
              malId: malId,
              bannerUrls: widget.bannerUrls,
              topHeight: _pictureHeight ?? Tokens.heroHeight,
              held: _held,
              phone: _phone,
              low: _onSide,
            ),
          ),
        Positioned.fill(
          child: CustomScrollView(
            key: _viewportKey,
            controller: _controller,
            slivers: [
              // first, so it is drawn over the rest; in here, so a drag that
              // starts on it scrolls the page
              if (_phone)
                SliverOverTop(
                  taken: JumpBar.height,
                  child: PhoneHeading(
                    title: widget.title,
                    rise: _rise,
                    onBack: widget.onBack,
                    onTop: _toTop,
                    status: widget.status,
                    more: more,
                  ),
                ),
              SliverToBoxAdapter(
                child: FadeTransition(
                  opacity: _phone ? _topGoes : kAlwaysCompleteAnimation,
                  alwaysIncludeSemantics: true,
                  child: HeightReport(
                    onHeight: _setTopHeight,
                    child: widget.top,
                  ),
                ),
              ),
              if (widget.bodyRead &&
                  (parts.isNotEmpty ||
                      widget.facts != null ||
                      widget.footer != null)) ...[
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
                        onTop: _toTop,
                        malId: widget.malId,
                        hideCover: widget.hideCover,
                        status: widget.status,
                        rise: _phone ? _rise : null,
                        keepsTitle: !_onSide,
                        more: _phone ? null : more,
                      ),
                    ),
                  ),
                // built whole, not as it scrolls in, so every part has a place
                // the bar can jump to; a page has only a handful of them
                SliverToBoxAdapter(
                  child: DetailInset(
                    top: Tokens.space5 + Tokens.space2,
                    bottom: Tokens.space5,
                    child: _body(parts, keys),
                  ),
                ),
              ],
            ],
          ),
        ),
        // the back button on its own until the bar coming up takes it
        if (!_phone && !_stuck)
          Positioned(
            left: PageFrame.edge,
            top: PageFrame.edge,
            child: _Floating(
              shown: !_covered,
              child: DetailBackButton(onBack: widget.onBack),
            ),
          ),
        if (!_phone && !_stuck && more != null)
          Positioned(
            right: PageFrame.edge,
            top: PageFrame.edge,
            child: _Floating(shown: !_covered, child: more),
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

/// What stands on the Detail page inside its side space ([DetailFrame.sideOf]).
class DetailInset extends StatelessWidget {
  const DetailInset({
    super.key,
    required this.top,
    this.bottom = 0,
    required this.child,
  });

  final double top;
  final double bottom;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final side = DetailFrame.sideOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(side, top, side, bottom),
      child: child,
    );
  }
}

class _PhoneScope extends InheritedWidget {
  const _PhoneScope({
    required this.phone,
    required this.lowHeight,
    required this.onPictureHeight,
    required super.child,
  });

  final bool phone;
  final double? lowHeight;
  final ValueSetter<double> onPictureHeight;

  @override
  bool updateShouldNotify(_PhoneScope old) =>
      phone != old.phone || lowHeight != old.lowHeight;
}

class _BarDelegate extends SliverPersistentHeaderDelegate {
  _BarDelegate(this.bar);

  final JumpBar bar;

  @override
  double get minExtent => JumpBar.height;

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

/// The parts and the facts column at their right, [_SideColumns.gap]
/// apart, as tall as the taller. The facts are drawn held at [pinTop] under
/// the viewport's top while the parts scroll past, never above their own
/// place nor past the parts' foot. Facts too tall for the window are held by
/// their foot, [foot] above the window's.
class _SideColumns extends MultiChildRenderObjectWidget {
  const _SideColumns({
    required this.scroll,
    required this.pinTop,
    required this.foot,
    required super.children,
  });

  static const gap = _DetailFrameState._factsGap;

  final ScrollController scroll;
  final double pinTop;
  final double foot;

  @override
  _RenderSideColumns createRenderObject(BuildContext context) =>
      _RenderSideColumns(scroll: scroll, pinTop: pinTop, foot: foot);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderSideColumns renderObject,
  ) {
    renderObject
      ..scroll = scroll
      ..pinTop = pinTop
      ..foot = foot;
  }
}

class _SideParentData extends ContainerBoxParentData<RenderBox> {}

// laid out only by the page's sliver, never measured for its intrinsic size
class _RenderSideColumns extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _SideParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _SideParentData> {
  _RenderSideColumns({
    required this._scroll,
    required this._pinTop,
    required this._foot,
  });

  ScrollController _scroll;
  set scroll(ScrollController value) {
    if (value == _scroll) return;
    if (attached) _scroll.removeListener(_onScroll);
    _scroll = value;
    if (attached) _scroll.addListener(_onScroll);
  }

  double _pinTop;
  set pinTop(double value) {
    if (value == _pinTop) return;
    _pinTop = value;
    markNeedsPaint();
  }

  double _foot;
  set foot(double value) {
    if (value == _foot) return;
    _foot = value;
    markNeedsPaint();
  }

  RenderBox get _side => firstChild!;
  RenderBox get _main => lastChild!;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _SideParentData) {
      child.parentData = _SideParentData();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _scroll.addListener(_onScroll);
  }

  @override
  void detach() {
    _scroll.removeListener(_onScroll);
    super.detach();
  }

  // the facts move with the scroll, so their place is found again on paint
  void _onScroll() {
    if (!attached) return;
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  // where the facts are drawn: held at the pin while the parts pass under
  // it; facts too tall for the window scroll until their foot is in view
  // and are held by it there
  void _place() {
    final viewport = RenderAbstractViewport.maybeOf(this);
    if (viewport is! RenderBox) return;
    final top = localToGlobal(Offset.zero, ancestor: viewport).dy;
    final height = _side.size.height;
    final window = (viewport as RenderBox).size.height;
    final held = height <= window - _pinTop ? _pinTop : window - _foot - height;
    final room = math.max(0.0, size.height - height);
    (_side.parentData! as _SideParentData).offset = Offset(
      size.width - _side.size.width,
      (held - top).clamp(0.0, room),
    );
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    _side.layout(BoxConstraints(maxWidth: width), parentUsesSize: true);
    final taken = _side.size.width + _SideColumns.gap;
    _main.layout(
      BoxConstraints.tightFor(width: math.max(0.0, width - taken)),
      parentUsesSize: true,
    );
    size = constraints.constrain(
      Size(width, math.max(_side.size.height, _main.size.height)),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    _place();
    defaultPaint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
