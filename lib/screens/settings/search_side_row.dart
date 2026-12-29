import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/phone_frame.dart';
import '../../components/search_side.dart';
import 'build_choice_keys.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// Which side of a phone the search key floats on, for the left or the right
/// hand.
class SearchSideRow extends ConsumerWidget {
  const SearchSideRow({super.key});

  static const text = SettingText(
    'Search button',
    description: 'The side it sits on in Discover.',
    words: 'left right hand thumb floating',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked =
        ref.watch(searchSideChoiceProvider).value ?? SearchSide.right;
    return SettingsRow(
      text: text,
      keys: buildKeys(picked, ref.read(searchSideChoiceProvider.notifier).pick),
    );
  }

  /// A key for each side, the [picked] one on.
  static List<Widget> buildKeys(
    SearchSide picked,
    ValueChanged<SearchSide> onPick,
  ) => buildChoiceKeys(
    const [(SearchSide.left, 'Left'), (SearchSide.right, 'Right')],
    picked: picked,
    onPick: onPick,
  );
}
