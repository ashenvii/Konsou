import 'package:flutter/widgets.dart';

/// [child] clear of a phone's status bar, camera and gesture bar, and told
/// that what is left is the whole window: SafeArea alone still reports the
/// bars as room, so a sheet or a card measured by the window came out too
/// tall.
class SafeRoom extends StatelessWidget {
  const SafeRoom({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final room = MediaQuery.paddingOf(context)
        .deflateSize(MediaQuery.sizeOf(context));
    return SafeArea(
      child: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(size: room),
          child: child,
        ),
      ),
    );
  }
}
