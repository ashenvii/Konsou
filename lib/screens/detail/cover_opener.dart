import 'package:flutter/widgets.dart';

import '../../components/fading_portal.dart';
import '../../components/pressable.dart';
import 'cover_viewer.dart';
import 'expand_mark.dart';

/// A title's cover, or the place it is drawn in: a click opens it full size
/// once it is [ready].
class CoverOpener extends StatefulWidget {
  const CoverOpener({
    super.key,
    required this.malId,
    required this.ready,
    required this.child,
  });

  final int malId;
  final bool ready;
  final Widget child;

  @override
  State<CoverOpener> createState() => _CoverOpenerState();
}

class _CoverOpenerState extends State<CoverOpener>
    with FadingPortalOwner<CoverOpener> {
  @override
  Widget build(BuildContext context) => FadingPortal(
    controller: portal,
    visible: portalOpen,
    ownLayer: true,
    overlay: (context) =>
        CoverViewer(malId: widget.malId, onClose: closePortal),
    child: !widget.ready
        ? widget.child
        : Pressable(
            label: 'Open the cover full size',
            onPressed: openPortal,
            builder: (context, state) => ExpandMark(
              lit: state.hovered || state.focused,
              child: widget.child,
            ),
          ),
  );
}
