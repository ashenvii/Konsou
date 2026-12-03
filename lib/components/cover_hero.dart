import 'package:flutter/widgets.dart';

/// A cover that flies between the Library and a title's page: a card's or a
/// row's cover and the poster on the page it opens, matched by [entryId]. It
/// flies out as the page fades in and home as it fades out. With no entry it
/// is the cover alone.
class CoverHero extends StatelessWidget {
  const CoverHero({super.key, required this.entryId, required this.child});

  final String? entryId;
  final Widget child;

  @override
  Widget build(BuildContext context) => switch (entryId) {
    final id? => Hero(tag: (#cover, id), child: child),
    null => child,
  };
}
