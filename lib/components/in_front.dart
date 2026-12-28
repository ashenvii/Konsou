import 'package:flutter/widgets.dart';

/// Tells a picture that moves by itself whether the app is in front, so it
/// rests while the user is in another window.
mixin InFront<T extends StatefulWidget> on State<T> {
  late final AppLifecycleListener _life;
  var _front = true;

  bool get isInFront => _front;

  /// The app came to the front, or another window did.
  void onFrontChange();

  @override
  void initState() {
    super.initState();
    final now = WidgetsBinding.instance.lifecycleState;
    _front = now == null || now == AppLifecycleState.resumed;
    _life = AppLifecycleListener(
      onStateChange: (state) {
        _front = state == AppLifecycleState.resumed;
        onFrontChange();
      },
    );
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }
}
