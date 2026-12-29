import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../components/app_scroll_behavior.dart';
import '../../components/motion.dart';
import '../../components/picture_overlay.dart';
import '../../components/solid_icon_button.dart';
import '../../components/spring_to.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import 'title_picture.dart';
import '../../components/touch_target.dart';

/// The title's pictures full size, one at a time, from [start], with the count
/// above. Arrows at the sides and the arrow keys move through them; on a touch
/// screen they are swiped instead, and a screen reader turns them as it moves
/// a slider.
class PictureViewer extends StatefulWidget {
  const PictureViewer({
    super.key,
    required this.malId,
    required this.pictures,
    required this.start,
    required this.onClose,
  });

  final int malId;
  final List<String> pictures;
  final int start;
  final VoidCallback onClose;

  @override
  State<PictureViewer> createState() => _PictureViewerState();
}

class _PictureViewerState extends State<PictureViewer> {
  late var _index = widget.start;

  late final _pages = PageController(initialPage: widget.start);

  // the picture a key is sliding to, so quick presses add up
  int? _going;

  int get _count => widget.pictures.length;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _step(int by) {
    if (!TouchTarget.active) {
      setState(() => _index = (_index + by) % _count);
      return;
    }
    final from = _going ?? _index;
    final to = (from + by) % _count;
    final duration = chooseMotionDuration(context, Tokens.motionSlide);
    // round from the last to the first it does not run past all the others
    if (duration == Duration.zero || (to - from).abs() > 1) {
      _pages.jumpToPage(to);
      return;
    }
    _going = to;
    _pages.animateToPage(to, duration: duration, curve: Curves.easeOut);
  }

  bool _rested(ScrollEndNotification _) {
    _going = null;
    return false;
  }

  // it says which picture is up, and moves to the next as a slider does
  Widget _forReader(Widget pages) {
    String say(int index) => '${index + 1} of $_count';
    final before = _index > 0;
    final after = _index < _count - 1;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: 'Picture',
      value: say(_index),
      increasedValue: after ? say(_index + 1) : null,
      decreasedValue: before ? say(_index - 1) : null,
      onIncrease: after ? () => _step(1) : null,
      onDecrease: before ? () => _step(-1) : null,
      child: pages,
    );
  }

  KeyEventResult _key(KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _step(1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _step(_count - 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final touch = TouchTarget.active;
    final arrows = _count > 1 && !touch;
    return PictureOverlay(
      onClose: widget.onClose,
      onKey: _key,
      builder: (context, room) {
        final side = TouchTarget.keyHeight + Tokens.space4;
        const top = Tokens.text1 + Tokens.space4;
        final height = room.maxHeight - top;
        // no wider than tall, so a wide still is not blown up past a cover
        final width = math.min(room.maxWidth - (arrows ? 2 * side : 0), height);
        Widget picture(int index) => Center(
          child: TitlePicture(
            key: ValueKey(index),
            malId: widget.malId,
            url: widget.pictures[index],
            width: width,
            wholeHeight: height,
          ),
        );
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              top: top,
              child: touch
                  ? _forReader(
                      NotificationListener<ScrollEndNotification>(
                        onNotification: _rested,
                        child: PageView.builder(
                          controller: _pages,
                          physics: _TurnPhysics(
                            parent: AppScrollBehavior.bounce,
                          ),
                          // the ones beside it are ready before a finger moves
                          allowImplicitScrolling: true,
                          // to the edge of the glass, past a camera hole
                          clipBehavior: Clip.none,
                          itemCount: _count,
                          onPageChanged: (index) =>
                              setState(() => _index = index),
                          itemBuilder: (context, index) => picture(index),
                        ),
                      ),
                    )
                  : picture(_index),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: ExcludeSemantics(
                // the pictures say it themselves
                excluding: touch,
                child: Text(
                  '${_index + 1} / $_count',
                  textAlign: TextAlign.center,
                  style: AppText.tally(Tokens.onDim, size: Tokens.text1),
                ),
              ),
            ),
            if (arrows) ...[
              Positioned(
                left: 0,
                top: top,
                bottom: 0,
                child: Center(
                  child: SolidIconButton(
                    icon: AppIcons.chevronLeft,
                    label: 'Earlier picture',
                    onPressed: () => _step(_count - 1),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                top: top,
                bottom: 0,
                child: Center(
                  child: SolidIconButton(
                    icon: AppIcons.chevronRight,
                    label: 'Later picture',
                    onPressed: () => _step(1),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// Brings a turned picture to rest as soon as a swiped row of them.
class _TurnPhysics extends ScrollPhysics {
  const _TurnPhysics({super.parent});

  @override
  _TurnPhysics applyTo(ScrollPhysics? ancestor) =>
      _TurnPhysics(parent: buildParent(ancestor));

  @override
  SpringDescription get spring =>
      buildSpring(response: Tokens.touchSnapResponse);
}
