import 'package:flutter/widgets.dart';

import '../components/foot_room.dart';
import '../components/search_side.dart';
import '../components/spring_to.dart';
import '../design/tokens.dart';
import 'search_key.dart';

/// [child] with the search key floating at its foot on [side], and the room
/// the key takes told to it ([FootRoom]). The key goes down out of sight as
/// the page is scrolled down and comes back as it is scrolled up, so it never
/// lies over what is being read.
class FloatingSearch extends StatefulWidget {
  const FloatingSearch({
    super.key,
    required this.onPressed,
    required this.side,
    required this.child,
  });

  /// Null hides the key and keeps its room.
  final VoidCallback? onPressed;
  final SearchSide side;
  final Widget child;

  /// What the key, the Nekomimi over it and the gaps round them take.
  static const room =
      Tokens.space4 + Tokens.searchKeySize + Tokens.peekHeight + Tokens.space2;

  @override
  State<FloatingSearch> createState() => _FloatingSearchState();
}

class _FloatingSearchState extends State<FloatingSearch> {
  var _away = false;

  // how far the page went one way since it last turned, down is more than 0
  var _travel = 0.0;

  // less is a finger that rolls as it rests or lifts, not a scroll
  static const _least = Tokens.space5;

  void _setAway(bool away) {
    if (_away != away) setState(() => _away = away);
  }

  bool _onScroll(ScrollUpdateNotification scroll) {
    final place = scroll.metrics;
    final by = scroll.scrollDelta ?? 0;
    if (place.axis != Axis.vertical || by == 0) return false;
    _travel = _travel.sign == by.sign ? _travel + by : by;
    // at either end nothing lies under the key
    if (place.extentBefore <= 0 || place.extentAfter < 1) {
      _setAway(false);
    } else if (_travel <= -_least) {
      _setAway(false);
    } else if (_travel >= _least && place.extentAfter > FloatingSearch.room) {
      _setAway(true);
    }
    return false;
  }

  // another list, or one that got shorter, starts at its top without a scroll
  bool _onPlace(ScrollMetricsNotification change) {
    final place = change.metrics;
    if (_away && place.axis == Axis.vertical && place.extentBefore <= 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _setAway(false);
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    // a screen reader scrolls the page to read it, and has to find the key
    final away = _away && !MediaQuery.accessibleNavigationOf(context);
    return Stack(
      children: [
        Positioned.fill(
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: _onPlace,
            child: NotificationListener<ScrollUpdateNotification>(
              onNotification: _onScroll,
              child: FootRoom(height: FloatingSearch.room, child: widget.child),
            ),
          ),
        ),
        if (widget.onPressed case final onPressed?)
          Positioned.fill(
            // it goes under the page's edge, not over the bar below
            child: ClipRect(
              child: Align(
                alignment: widget.side == SearchSide.left
                    ? Alignment.bottomLeft
                    : Alignment.bottomRight,
                child: Padding(
                  padding: const EdgeInsets.all(Tokens.space4),
                  child: SpringTo(
                    value: away ? 1 : 0,
                    builder: (context, down, child) => Transform.translate(
                      offset: Offset(0, FloatingSearch.room * down),
                      child: child,
                    ),
                    child: IgnorePointer(
                      ignoring: away,
                      child: SearchKey(onPressed: onPressed),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
