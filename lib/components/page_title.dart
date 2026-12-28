import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import 'touch_target.dart';

/// A page's name, as tall as a control so it lines up with the buttons beside
/// it, its text centred in that height. Larger text makes it taller.
class PageTitle extends StatelessWidget {
  const PageTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: TouchTarget.keyHeight),
      child: Center(
        widthFactor: 1,
        heightFactor: 1,
        child: Text(
          title,
          maxLines: 1,
          softWrap: false,
          style: AppText.heading,
        ),
      ),
    );
  }
}
