import 'dart:math';

import 'package:flutter/widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/find_field.dart';
import '../../components/icon_square_button.dart';
import '../../components/spring_to.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../components/touch_target.dart';

// how near shut the slide counts as shut
const _shut = 0.02;

/// The Library's Find field, wired to the find choice. Open, it is
/// [width] wide, or [room] when that is less, as in the
/// smallest window, so the keys beside it never have to shrink.
class LibraryFind extends ConsumerWidget {
  const LibraryFind({
    super.key,
    this.room = double.infinity,
    this.width = Tokens.findFieldWidth,
  });

  final double width;

  /// The most it may take.
  final double room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final choice = ref.read(libraryFindChoiceProvider.notifier);
    final find = ref.watch(libraryFindChoiceProvider);
    final open = find != null;
    final openWidth = min(width, room);
    // sliding shut on a phone the row is shared again and there is little
    // room: the field keeps its width and is clipped, never squeezed
    final fieldWidth = open ? openWidth : max(width, openWidth);
    // a click opens it, as a toolbar's search button does; an empty field
    // closes when it loses focus or on Escape
    // the slide open and shut is a spring, so a click while it moves turns
    // it round; a new room from a resize is not animated
    return SpringTo(
      value: open ? 1 : 0,
      builder: (context, at, _) => SizedBox(
        width:
            TouchTarget.keyHeight +
            (openWidth - TouchTarget.keyHeight) * at.clamp(0.0, 1.0),
        height: TouchTarget.keyHeight,
        // the field stays drawn while it slides shut, and the magnifier comes
        // back once it is all but shut, not after the spring's long tail
        child: open || at > _shut
            ? ClipRect(
                child: OverflowBox(
                  alignment: Alignment.centerRight,
                  minWidth: fieldWidth,
                  maxWidth: fieldWidth,
                  child: FindField(
                    initial: find ?? '',
                    width: fieldWidth,
                    hint: 'Search your library',
                    onChanged: choice.change,
                    onClose: choice.close,
                  ),
                ),
              )
            : IconSquareButton(
                icon: AppIcons.search,
                label: 'Find',
                flat: true,
                onPressed: choice.open,
              ),
      ),
    );
  }
}
