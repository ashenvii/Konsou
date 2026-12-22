import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings_providers.dart';
import '../../app/toast_host.dart';
import '../../app/toast_words.dart';
import '../../components/app_button.dart';
import '../../design/tokens.dart';
import '../../library/count_format.dart';
import 'settings_group.dart';
import 'settings_row.dart';

/// How much room the covers take, and Clear. Nothing in a build that keeps
/// no covers.
class CoversGroup extends ConsumerWidget {
  const CoversGroup({super.key});

  static String _format(int bytes) =>
      '${formatCount((bytes / (1024 * 1024)).round())} MB';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = ref.watch(coversSizeProvider).value;
    if (size == null) return const SizedBox.shrink();
    final host = ref.read(toastHostProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(top: Tokens.space5),
      child: SettingsGroup(
        note:
            'They download again as you see them, and the rest the next time '
            'Konsou starts.',
        rows: [
          SettingsRow(
            name: 'Covers',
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
                          ToastMessage(formatCoversCleared(_format(size))),
                        );
                      },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
