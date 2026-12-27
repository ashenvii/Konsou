import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../library/library_view.dart';

/// Which way the sort runs, as the list's captions and the Sort key draw it:
/// down for descending.
class SortArrow extends StatelessWidget {
  const SortArrow({super.key, required this.sort, this._color});

  final LibrarySort sort;
  Color get color => _color ?? Tokens.pop;
  final Color? _color;

  @override
  Widget build(BuildContext context) {
    return RotatedBox(
      quarterTurns: sort.descending ? 0 : 2,
      child: AppIcon(AppIcons.chevronDown, size: Tokens.text1, color: color),
    );
  }
}
