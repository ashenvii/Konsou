import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings_providers.dart';
import '../../app/toast_host.dart';
import '../../app/toast_words.dart';
import '../../components/app_button.dart';
import '../../library/count_format.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// How much room the downloaded covers take, and Clear.
class CoversRow extends ConsumerWidget {
  const CoversRow({super.key});

  static const text = SettingText(
    'Downloaded covers',
    description:
        'They download again as you see them, and the rest the next time '
        'Konsou starts.',
    words: 'storage space cache images pictures clear',
  );

  static String _format(int bytes) =>
      '${formatCount((bytes / (1024 * 1024)).round())} MB';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = ref.watch(coversSizeProvider).value ?? 0;
    final host = ref.read(toastHostProvider.notifier);
    return SettingsRow(
      text: text,
      value: _format(size),
      keys: [
        AppButton(
          label: 'Clear',
          kind: ButtonKind.secondary,
          onPressed: size == 0
              ? null
              : () async {
                  await ref.read(clearCoversProvider)();
                  host.show(
                    ToastMessage.of(formatCoversCleared(_format(size))),
                  );
                },
        ),
      ],
    );
  }
}
