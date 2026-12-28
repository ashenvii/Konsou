import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../components/cover_image.dart';

/// One of MAL's extra pictures of a title.
class TitlePicture extends ConsumerWidget {
  const TitlePicture({
    super.key,
    required this.malId,
    required this.url,
    required this.width,
    this.wholeHeight,
  });

  final int malId;
  final String url;
  final double width;

  /// Shows the picture whole in a box this tall; cropped as a cover when null.
  final double? wholeHeight;

  /// The first of [urls] that can still be had, the best first; loading while
  /// one before it may come.
  static AsyncValue<File?> watchFirst(
    WidgetRef ref,
    int malId,
    List<String> urls,
  ) {
    for (final url in urls) {
      final picture = ref.watch(titlePictureProvider(malId, url));
      if (picture.isLoading || picture.value != null) return picture;
    }
    return const AsyncData(null);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picture = ref.watch(titlePictureProvider(malId, url));
    final wholeHeight = this.wholeHeight;
    return wholeHeight == null
        ? CoverImage(
            width: width,
            file: picture.value,
            loading: picture.isLoading,
          )
        : CoverImage.whole(
            width: width,
            height: wholeHeight,
            file: picture.value,
            loading: picture.isLoading,
          );
  }
}
