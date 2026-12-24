import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings_providers.dart';
import '../../app/toast_host.dart';
import '../../app/toast_words.dart';
import '../../components/app_button.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// Copies the log, to paste into a report.
class LogRow extends ConsumerWidget {
  const LogRow({super.key});

  static const text = SettingText(
    'Copy the log',
    description:
        'What Konsou did lately, to paste into a report. It stays on this '
        'device until you do.',
    words: 'bug debug error clipboard',
  );

  Future<void> _copy(WidgetRef ref) async {
    final host = ref.read(toastHostProvider.notifier);
    final log = await ref.read(logReaderProvider)();
    if (log == null || log.isEmpty) {
      return host.show(ToastMessage.of(noLogToast));
    }
    await Clipboard.setData(ClipboardData(text: log));
    host.show(ToastMessage.of(logCopiedToast));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingsRow(
    text: text,
    keys: [
      AppButton(
        label: 'Copy',
        kind: ButtonKind.secondary,
        onPressed: () => _copy(ref),
      ),
    ],
  );
}
