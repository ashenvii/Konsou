import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/detail_providers.dart';
import '../../components/message.dart';
import '../../design/tokens.dart';
import '../../detail/title_entry.dart';
import 'detail_frame.dart';
import 'detail_header.dart';
import 'detail_top.dart';
import 'entry_more_key.dart';
import 'live_entry_controls.dart';
import 'page_picker.dart';
import 'picker_skeleton.dart';
import 'readable_width.dart';

/// The Detail page of an entry with no MAL page yet: its saved name, a blank
/// cover, its controls, and the page picker where MAL's details would be.
/// Once a page is picked the screen swaps this for the normal page.
class NotLinkedDetail extends ConsumerWidget {
  const NotLinkedDetail({super.key, required this.entry, required this.onBack});

  final TitleEntry entry;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = entry.entryId;
    final suggestions =
        ref.watch(notLinkedPageProvider(id)).value?.suggestions ?? const [];
    final search = ref.watch(pickerSearchProvider(id));
    final linking = ref.watch(pageLinkingProvider);
    final looking = ref.watch(
      lookingForPageProvider.select((entries) => entries.contains(id)),
    );
    final name = entry.name ?? '';
    // there is no page to take the entry off, so nothing follows an unlink
    void stay() {}
    return DetailFrame(
      title: name,
      onBack: onBack,
      more: EntryMoreKey(entry: entry, onUnlinked: stay),
      top: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DetailTop(
            malId: null,
            header: DetailHeader(
              name: name.isEmpty ? 'Untitled entry' : name,
              otherNames: 'Not linked to a MyAnimeList page yet',
            ),
            controls: LiveEntryControls(entry: entry, onUnlinked: stay),
          ),
          DetailInset(
            top: Tokens.space5,
            bottom: Tokens.space5,
            child: ReadableWidth(
              child: looking && suggestions.isEmpty
                  ? const _Looking()
                  : PagePicker(
                      suggestions: suggestions,
                      results: search.results,
                      searching: search.searching,
                      note: _note(search, canSearch: linking != null),
                      onPick: linking == null
                          ? null
                          : (page) => linking.pick(id, page.malId),
                      onNone: linking == null
                          ? null
                          : () => linking.declineAll(id),
                      onSearch: ref
                          .read(pickerSearchProvider(id).notifier)
                          .setQuery,
                    ),
            ),
          ),
        ],
      ),
    );
  }

  static String? _note(PickerSearchState search, {required bool canSearch}) {
    if (search.query.isEmpty) return null;
    if (!canSearch || search.failed) return "Can't reach MyAnimeList.";
    if (search.foundNothing) return 'Nothing found for that.';
    final corrected = search.corrected;
    return corrected == null ? null : 'Showing results for "$corrected"';
  }
}

class _Looking extends StatelessWidget {
  const _Looking();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [Message('Looking for the page'), PickerSkeleton()],
    );
  }
}
