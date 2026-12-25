import 'package:flutter/services.dart';

/// Channel to the Android side that opens the phone's share panel.
const shareChannel = MethodChannel('konsou/share');

/// Hands [text] to the phone's own share panel, and throws when there is none.
Future<void> shareText(String text) =>
    shareChannel.invokeMethod('shareText', text);
