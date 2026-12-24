import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/quick_search_providers.dart';
import '../../components/app_popover.dart';
import '../../components/page_dim.dart';
import '../../components/presence.dart';

/// The dimmed page behind one of the Library's sheets, coming and going with
/// it. A tap on it closes the sheet, and so does Quick search as it opens.
Widget buildSheetDim(BuildContext context, PopoverHandle handle, Rect _) =>
    Consumer(
      builder: (context, ref, dim) {
        ref.listen(quickSearchProvider.select((search) => search.open), (
          _,
          open,
        ) {
          if (open) handle.close();
        });
        return dim!;
      },
      child: FadeTransition(
        opacity: Presence.heldOf(context)!,
        child: PageDim(onClose: handle.close, blocksSemantics: true),
      ),
    );
