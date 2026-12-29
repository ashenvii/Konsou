import 'package:flutter/widgets.dart';

import '../components/heading_ground.dart';
import '../components/heading_row.dart';
import '../components/page_frame.dart';
import '../components/page_title.dart';
import '../design/tokens.dart';

/// A page that shows only its name, for the places not built yet.
class TitlePage extends StatelessWidget {
  const TitlePage(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    if (HeadingGround.maybeOf(context) case final shared?) {
      return HeadingRow(
        shared: shared,
        child: Align(
          alignment: Alignment.centerLeft,
          // level with the wordmark beside it
          child: Padding(
            padding: const EdgeInsets.only(top: Tokens.wordmarkDrop),
            child: PageTitle(title),
          ),
        ),
      );
    }
    return Padding(
      padding: PageFrame.top,
      child: Align(alignment: Alignment.topLeft, child: PageTitle(title)),
    );
  }
}
