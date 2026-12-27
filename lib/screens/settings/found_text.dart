import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import 'setting_text.dart';

/// Hands what is typed in Settings' search to the words on the page.
class SettingsSearch extends InheritedWidget {
  const SettingsSearch({super.key, required this.typed, required super.child});

  final String typed;

  static String read(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SettingsSearch>()?.typed ?? '';

  @override
  bool updateShouldNotify(SettingsSearch old) => old.typed != typed;
}

/// Text that may wrap, with what Settings' search found in it marked.
class FoundText extends StatelessWidget {
  const FoundText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  static TextStyle get _mark =>
      TextStyle(color: Tokens.ink, backgroundColor: Tokens.popWash);

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        for (final piece in splitFound(text, SettingsSearch.read(context)))
          TextSpan(text: piece.text, style: piece.found ? _mark : null),
      ],
    ),
    style: style,
  );
}
