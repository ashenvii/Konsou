import 'dart:async';

import 'package:flutter/widgets.dart';

import '../design/timings.dart';

/// Builds again now and then, for words such as "2 minutes ago" that move on
/// while they are on screen.
mixin AgoRefresh<T extends StatefulWidget> on State<T> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(Timings.agoRefresh, (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }
}
