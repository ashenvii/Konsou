import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/appearance_choice.dart';
import '../../components/cap_centered_text.dart';
import '../../components/step_plate.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/when_format.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// The hour one of the two themes starts at, while Auto goes by time.
class ThemeHourRow extends ConsumerWidget {
  const ThemeHourRow.white({super.key}) : _white = true;

  const ThemeHourRow.dark({super.key}) : _white = false;

  final bool _white;

  static const whiteText = SettingText(
    'White from',
    words: 'theme auto time hour day morning',
  );
  static const darkText = SettingText(
    'Dark from',
    words: 'theme auto time hour night evening',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hour = ref.watch(
      appearanceChoiceProvider.select(
        (setting) => _white ? setting.whiteFrom : setting.darkFrom,
      ),
    );
    void move(int by) {
      final choice = ref.read(appearanceChoiceProvider.notifier);
      _white ? choice.moveWhite(by) : choice.moveDark(by);
    }

    return SettingsRow(
      text: _white ? whiteText : darkText,
      keys: [
        StepPlate(
          minusLabel: 'An hour earlier',
          plusLabel: 'An hour later',
          // one hour at a time however long it is held: a day has only 24
          onMinus: (_) => move(-1),
          onPlus: (_) => move(1),
          child: Container(
            height: TouchTarget.keyHeight,
            padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
            alignment: Alignment.center,
            child: CapCenteredText(
              formatClock(DateTime(0, 1, 1, hour)),
              style: AppText.tally(Tokens.ink),
            ),
          ),
        ),
      ],
    );
  }
}
