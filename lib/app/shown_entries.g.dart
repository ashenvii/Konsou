// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shown_entries.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The one shown entry of every entry, kept for the life of the app. Presses
/// lie over it until their save writes the saved values through; writes the
/// app did not make come in through the database's table updates.

@ProviderFor(ShownEntry)
final shownEntryProvider = ShownEntryProvider._();

/// The one shown entry of every entry, kept for the life of the app. Presses
/// lie over it until their save writes the saved values through; writes the
/// app did not make come in through the database's table updates.
final class ShownEntryProvider
    extends $AsyncNotifierProvider<ShownEntry, ShownEntries> {
  /// The one shown entry of every entry, kept for the life of the app. Presses
  /// lie over it until their save writes the saved values through; writes the
  /// app did not make come in through the database's table updates.
  ShownEntryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shownEntryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shownEntryHash();

  @$internal
  @override
  ShownEntry create() => ShownEntry();
}

String _$shownEntryHash() => r'3c8c6a9b1e5a9eb9018c581f5a939b7b7a5491da';

/// The one shown entry of every entry, kept for the life of the app. Presses
/// lie over it until their save writes the saved values through; writes the
/// app did not make come in through the database's table updates.

abstract class _$ShownEntry extends $AsyncNotifier<ShownEntries> {
  FutureOr<ShownEntries> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ShownEntries>, ShownEntries>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ShownEntries>, ShownEntries>,
              AsyncValue<ShownEntries>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
