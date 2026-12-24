import 'package:flutter/widgets.dart';

import '../components/icon_square_button.dart';
import '../components/safe_room.dart';
import '../design/tokens.dart';
import '../icons/app_icons.dart';

/// A phone's page that is not in its bar, clear of the system bars. With
/// [title] it has a heading of its own with a key back; one that has its own
/// way back gives none.
class PhoneOpenedPage extends StatelessWidget {
  const PhoneOpenedPage({
    super.key,
    this.title,
    required this.onBack,
    required this.child,
  });

  final Widget? title;
  final VoidCallback onBack;
  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Tokens.ground,
    child: SafeRoom(
      child: Column(
        children: [
          if (title case final title?)
            SizedBox(
              height: Tokens.phoneHeadingHeight,
              child: Row(
                children: [
                  const SizedBox(width: Tokens.space1),
                  IconSquareButton(
                    icon: AppIcons.arrowLeft,
                    label: 'Back',
                    flat: true,
                    onPressed: onBack,
                  ),
                  const SizedBox(width: Tokens.space1),
                  Expanded(
                    child: Align(alignment: Alignment.centerLeft, child: title),
                  ),
                  const SizedBox(width: Tokens.space4),
                ],
              ),
            ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}
