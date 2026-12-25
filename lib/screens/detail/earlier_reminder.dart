import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../app/providers.dart';
import '../../app/toast_host.dart';
import '../../app/toast_words.dart';
import '../../components/app_button.dart';
import '../../components/icon_square_button.dart';
import '../../components/one_line_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/earlier_titles.dart';

/// The line on a title's page for the earlier [titles] whose review was put
/// off: how many and which, Review to open it again, and a key that drops the
/// reminder.
class EarlierReminder extends ConsumerWidget {
  const EarlierReminder({
    super.key,
    required this.entryId,
    required this.titles,
  });

  final String entryId;
  final List<EarlierTitle> titles;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Tokens.panelFill,
        border: Border.all(color: Tokens.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Tokens.space3)
            .copyWith(left: Tokens.space4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatReminder(titles.length),
                    style: AppText.label(Tokens.ink, bold: true).wrapped,
                  ),
                  OneLineText(
                    [
                      for (final title in titles)
                        HiddenTitles.nameFor(ref, title.malId, title.name),
                    ].join(', '),
                    style: AppText.caption(Tokens.inkSoft),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Tokens.space3),
            AppButton(
              label: reviewLabel,
              kind: ButtonKind.secondary,
              onPressed: () => ref
                  .read(toastHostProvider.notifier)
                  .show(
                    ToastMessage(
                      '',
                      review: ReviewOffer(
                        entryId: entryId,
                        titles: titles,
                        isReminder: true,
                      ),
                    ),
                  ),
            ),
            const SizedBox(width: Tokens.space1),
            IconSquareButton(
              icon: AppIcons.close,
              label: removeReminderLabel,
              onPressed: () =>
                  ref.read(entryActionsProvider).dropReminder(entryId),
              flat: true,
            ),
          ],
        ),
      ),
    );
  }
}
