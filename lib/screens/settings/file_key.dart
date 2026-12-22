import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/list_files.dart';
import '../../components/app_button.dart';

/// A key that works on the list's files or the whole library; it waits while
/// another such job runs.
class FileKey extends ConsumerWidget {
  const FileKey(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = ButtonKind.secondary,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(
      listFilesProvider.select((files) => files.job != null),
    );
    return AppButton(
      label: label,
      kind: kind,
      onPressed: busy ? null : onPressed,
    );
  }
}
