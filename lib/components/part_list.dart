import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'foot_room.dart';
import 'smooth_scroll.dart';

/// The parts of a page under each other, headings and rows alike, each built
/// only once it is on screen.
class PartList extends StatelessWidget {
  const PartList(this.parts, {super.key});

  final List<Widget Function()> parts;

  @override
  Widget build(BuildContext context) => SmoothScroll(
    builder: (context, scroll) => ListView.builder(
      controller: scroll,
      padding: EdgeInsets.only(
        top: Tokens.space2,
        bottom: Tokens.space4 + FootRoom.of(context),
      ),
      itemCount: parts.length,
      itemBuilder: (context, index) => parts[index](),
    ),
  );
}
