import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// A setting that does nothing on this device: it looks as it does where it
/// works, [control] and all, but greyed. A tap says which kind of device it is
/// for, in the control's place, so nothing moves.
class OtherDeviceRow extends StatefulWidget {
  const OtherDeviceRow.mobile(this.text, {super.key, required this.control})
    : only = 'Mobile only';

  const OtherDeviceRow.desktop(this.text, {super.key, required this.control})
    : only = 'Desktop only';

  final SettingText text;
  final Widget control;
  final String only;

  @override
  State<OtherDeviceRow> createState() => _OtherDeviceRowState();
}

class _OtherDeviceRowState extends State<OtherDeviceRow> {
  Timer? _said;

  @override
  void dispose() {
    _said?.cancel();
    super.dispose();
  }

  void _say() {
    _said?.cancel();
    setState(
      () => _said = Timer(
        Tokens.toastMessageTime,
        () => setState(() => _said = null),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final says = _said != null;
    return Semantics(
      container: true,
      enabled: false,
      // a screen reader hears it without the tap
      value: widget.only,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: _say,
        child: SettingsRow(
          text: widget.text,
          off: true,
          keys: [
            ExcludeSemantics(
              child: Stack(
                alignment: Alignment.centerRight,
                children: [
                  FadeTransition(
                    opacity: AlwaysStoppedAnimation(says ? 0 : Tokens.offAlpha),
                    child: IgnorePointer(
                      child: ExcludeFocus(child: widget.control),
                    ),
                  ),
                  FadeTransition(
                    opacity: AlwaysStoppedAnimation(says ? 1 : 0),
                    child: CapCenteredText(
                      widget.only,
                      style: AppText.label(Tokens.ink, bold: true),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
