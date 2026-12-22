import 'package:flutter/widgets.dart';

/// Whether the keyboard is in a text field, which then has its own Undo,
/// letters and arrows.
bool isTyping() =>
    FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<EditableText>() !=
    null;
