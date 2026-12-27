import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/quick_search_providers.dart';
import '../../app/sync_account.dart';
import '../../components/app_button.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../settings/sync_words.dart';

/// An empty Library, with every way to a first title: search for one, bring in
/// a list, or sign in to get the one kept on Google Drive.
class EmptyLibrary extends ConsumerWidget {
  const EmptyLibrary({
    super.key,
    required this.padding,
    this.onImport,
    this.onSignIn,
  });

  final EdgeInsets padding;

  /// Goes to where a list can be brought in.
  final VoidCallback? onImport;

  /// Goes to where Google Drive is signed in to.
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn =
        onSignIn == null || ref.watch(syncAccountProvider.select(isSignedIn));
    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Your library is empty.', style: AppText.label(Tokens.ink)),
          const SizedBox(height: Tokens.space1),
          Text(
            'No account is needed. Your list is a file on this '
            '${TouchTarget.active ? 'phone' : 'PC'}.',
            style: AppText.caption(Tokens.inkMuted).wrapped,
          ),
          const SizedBox(height: Tokens.space4),
          Wrap(
            spacing: Tokens.space2,
            runSpacing: Tokens.space2 - TouchTarget.overhang,
            children: [
              AppButton(
                label: 'Search for a title',
                onPressed: ref.read(quickSearchProvider.notifier).open,
              ),
              if (onImport != null)
                AppButton(
                  label: 'Import a list',
                  kind: ButtonKind.secondary,
                  onPressed: onImport,
                ),
              if (!signedIn)
                AppButton(
                  label: 'Sign in to Google Drive',
                  kind: ButtonKind.secondary,
                  onPressed: onSignIn,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
