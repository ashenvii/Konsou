import 'package:flutter/widgets.dart';

import '../../components/app_button.dart';
import '../../components/message.dart';
import '../../components/page_frame.dart';
import '../../design/tokens.dart';
import '../../library/when_format.dart';

/// Says that MAL could not be reached, how old what stands under it is, and
/// offers to ask again.
class ListNote extends StatelessWidget {
  const ListNote({super.key, this.fetchedAt, required this.onRetry});

  /// Null with nothing saved to show in its place.
  final DateTime? fetchedAt;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Message(
    [
      'MyAnimeList could not be reached.',
      if (fetchedAt case final at?)
        'This is from ${formatWhen(at, DateTime.now())}.',
    ].join(' '),
    padding: const EdgeInsets.fromLTRB(
      PageFrame.edge,
      0,
      PageFrame.edge,
      Tokens.space5,
    ),
    action: AppButton(
      label: 'Try again',
      kind: ButtonKind.secondary,
      onPressed: onRetry,
    ),
  );
}
