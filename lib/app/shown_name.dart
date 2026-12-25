import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Builds with a title's name as it may be shown, so a card or a row stays a
/// plain widget: Streamer mode has another word for an adult title.
class ShownName extends ConsumerWidget {
  const ShownName({
    super.key,
    required this.malId,
    required this.name,
    required this.builder,
  });

  final int? malId;
  final String name;
  final Widget Function(String name) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      builder(HiddenTitles.nameFor(ref, malId, name));
}
