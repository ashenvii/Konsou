import 'package:flutter/widgets.dart';

import '../../components/choice_key.dart';

/// A key for each of [choices] with its label, the [picked] one on.
List<Widget> buildChoiceKeys<T>(
  Iterable<(T, String)> choices, {
  required T? picked,
  required ValueChanged<T> onPick,
}) => [
  for (final (choice, label) in choices)
    ChoiceKey(
      // new keys once it is read, so the picked one is just there and does not
      // press itself in
      key: ValueKey((choice, picked == null)),
      label: label,
      on: choice == picked,
      hugs: true,
      onPressed: () => onPick(choice),
    ),
];
