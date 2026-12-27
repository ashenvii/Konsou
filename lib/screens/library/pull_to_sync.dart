import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/sync_account.dart';
import '../../components/lamp.dart';
import '../../components/motion.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../settings/sync_words.dart' show isSignedIn;

/// Lets a finger pull the rows down past their top to sync. The room under the
/// page's top says so, and stays open until the sync is done. Only by touch,
/// and only while signed in.
class PullToSync extends ConsumerStatefulWidget {
  const PullToSync({super.key, required this.top, required this.builder});

  /// How tall the page's top is, which the rows start under.
  final double top;

  /// The page, with the [room] held open between its top and the first row,
  /// and the [sign] that goes in it.
  final Widget Function(BuildContext context, double room, Widget sign) builder;

  /// How far a pull goes before letting go syncs.
  static const reach = Tokens.touchTarget * 1.5;

  @override
  ConsumerState<PullToSync> createState() => _PullToSyncState();
}

class _PullToSyncState extends ConsumerState<PullToSync> {
  // where the rows stand, below 0 when pulled past their top. It stops
  // changing once they are well under the page's top
  final _pixels = ValueNotifier<double>(0);
  final _armed = ValueNotifier<bool>(false);
  var _syncing = false;

  @override
  void dispose() {
    _pixels.dispose();
    _armed.dispose();
    super.dispose();
  }

  bool get _canSync =>
      TouchTarget.active && isSignedIn(ref.read(syncAccountProvider));

  bool _onScroll(ScrollNotification notification) {
    final metrics = notification.metrics;
    if (notification.depth != 0 || metrics.axis != Axis.vertical) return false;
    _pixels.value = metrics.pixels.clamp(double.negativeInfinity, widget.top);
    if (_syncing || notification is! ScrollUpdateNotification) return false;
    if (notification.dragDetails != null) {
      final armed = metrics.pixels <= -PullToSync.reach && _canSync;
      if (armed && !_armed.value) HapticFeedback.selectionClick();
      _armed.value = armed;
    } else if (_armed.value) {
      _sync();
    }
    return false;
  }

  Future<void> _sync() async {
    setState(() => _syncing = true);
    try {
      await ref.read(syncAccountProvider.notifier).syncNow();
    } finally {
      _armed.value = false;
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPull =
        TouchTarget.active && ref.watch(syncAccountProvider.select(isSignedIn));
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _syncing ? Tokens.touchTarget : 0),
        duration: chooseMotionDuration(context, Tokens.motionSlide),
        curve: Curves.easeOut,
        builder: (context, room, _) => widget.builder(
          context,
          room,
          canPull
              ? _Sign(
                  room: room,
                  pixels: _pixels,
                  armed: _armed,
                  syncing: _syncing,
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// What the open room says: how to sync by it, then that it does. It fills
/// the room and comes in with it.
class _Sign extends StatelessWidget {
  const _Sign({
    required this.room,
    required this.pixels,
    required this.armed,
    required this.syncing,
  });

  final double room;
  final ValueListenable<double> pixels;
  final ValueListenable<bool> armed;
  final bool syncing;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([pixels, armed]),
    builder: (context, _) {
      final open = room - pixels.value;
      if (open <= 0) return const SizedBox.shrink();
      final ready = syncing || armed.value;
      return IgnorePointer(
        child: SizedBox(
          height: open,
          child: ClipRect(
            child: OverflowBox(
              maxHeight: double.infinity,
              child: FadeTransition(
                opacity: AlwaysStoppedAnimation(
                  (open / Tokens.touchTarget).clamp(0.0, 1.0),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: Tokens.space2,
                  children: [
                    Lamp(lit: ready ? Tokens.live : null, pulse: syncing),
                    Flexible(
                      child: Text(
                        syncing
                            ? 'Syncing with Google Drive'
                            : ready
                            ? 'Let go to sync'
                            : 'Pull down to sync',
                        style: AppText.caption(
                          ready ? Tokens.ink : Tokens.inkMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
