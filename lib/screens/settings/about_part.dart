import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/links.dart';
import '../../app/providers.dart';
import '../../app/settings_providers.dart';
import '../../app/toast_host.dart';
import '../../app/toast_words.dart';
import '../../components/app_button.dart';
import 'settings_group.dart';
import 'settings_row.dart';

/// About in Settings: the version, a report, the log to put in it, and the
/// privacy policy.
class AboutPart extends ConsumerWidget {
  const AboutPart({super.key});

  Future<void> _copyLog(WidgetRef ref) async {
    final host = ref.read(toastHostProvider.notifier);
    final text = await ref.read(logReaderProvider)();
    if (text == null || text.isEmpty) return host.show(ToastMessage(noLogText));
    await Clipboard.setData(ClipboardData(text: text));
    host.show(ToastMessage(logCopiedText));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    AppButton button(String label, VoidCallback run) =>
        AppButton(label: label, kind: ButtonKind.secondary, onPressed: run);
    AppButton link(String label, Uri page) =>
        button(label, () => ref.read(openLinkProvider)(page));
    return SettingsGroup(
      note:
          'The log is what the app did lately, to paste into a report. It '
          'stays on this device until you do. Data from MyAnimeList.',
      rows: [
        SettingsRow(
          name: 'Version',
          value: ref.watch(appVersionProvider).value,
          keys: [link('Release notes', Links.releases)],
        ),
        SettingsRow(
          name: 'Report a problem',
          keys: [link('Report', Links.report)],
        ),
        SettingsRow(name: 'Log', keys: [button('Copy', () => _copyLog(ref))]),
        SettingsRow(
          name: 'Privacy policy',
          keys: [link('Read', Links.privacy)],
        ),
      ],
    );
  }
}
