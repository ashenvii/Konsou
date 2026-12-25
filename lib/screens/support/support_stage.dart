import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/support_actions.dart';
import '../../design/tokens.dart';
import 'nekomimi_stage.dart';

/// The page or panel as the Nekomimi's stage, on the night's dark ground.
/// [builder] is given what the donate key does: Ko-fi opens, and he holds
/// still until Konsou is in front again.
class SupportStage extends ConsumerStatefulWidget {
  const SupportStage({super.key, required this.builder});

  final Widget Function(BuildContext context, VoidCallback donate) builder;

  @override
  ConsumerState<SupportStage> createState() => _SupportStageState();
}

class _SupportStageState extends ConsumerState<SupportStage> {
  late final AppLifecycleListener _life;
  var _away = false;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: _back);
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  void _back() {
    if (mounted && _away) setState(() => _away = false);
  }

  Future<void> _donate() async {
    setState(() => _away = true);
    final opened = await ref.read(supportActionsProvider).donate();
    if (!opened) _back();
  }

  @override
  Widget build(BuildContext context) => NekomimiStage(
    away: _away,
    child: ColoredBox(
      color: Tokens.supportGround,
      // under the stage, so what is built can ask how much room he takes
      child: Builder(builder: (context) => widget.builder(context, _donate)),
    ),
  );
}
