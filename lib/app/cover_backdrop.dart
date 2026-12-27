import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../covers/cover_size.dart';
import '../design/tokens.dart';
import 'providers.dart';

/// A title's own cover as a faint picture behind words about it. It is decoded
/// a few pixels wide and drawn large, which blurs it with no filter to pay
/// for. Nothing shows for a title Streamer mode hides.
class CoverBackdrop extends ConsumerWidget {
  const CoverBackdrop({super.key, required this.malId, this.pictureUrl});

  final int malId;
  final String? pictureUrl;

  static const _decodeWidth = 12;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (HiddenTitles.watchFor(ref, malId) ?? true) {
      return const SizedBox.shrink();
    }
    final file = ref
        .watch(
          coverFileProvider(
            malId,
            CoverSize.medium,
            pictureUrl: pictureUrl,
            lane: Lane.page,
          ),
        )
        .value;
    if (file == null) return const SizedBox.shrink();
    return Image.file(
      file,
      cacheWidth: _decodeWidth,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.high,
      opacity: const AlwaysStoppedAnimation(Tokens.leadPictureAlpha),
      excludeFromSemantics: true,
      gaplessPlayback: true,
      errorBuilder: (context, error, stack) => const SizedBox.shrink(),
    );
  }
}
