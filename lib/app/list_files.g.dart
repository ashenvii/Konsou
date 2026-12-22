// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'list_files.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Brings lists in, writes them out, and goes back to a saved copy.

@ProviderFor(ListFiles)
final listFilesProvider = ListFilesProvider._();

/// Brings lists in, writes them out, and goes back to a saved copy.
final class ListFilesProvider
    extends $NotifierProvider<ListFiles, ListFilesState> {
  /// Brings lists in, writes them out, and goes back to a saved copy.
  ListFilesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'listFilesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$listFilesHash();

  @$internal
  @override
  ListFiles create() => ListFiles();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ListFilesState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ListFilesState>(value),
    );
  }
}

String _$listFilesHash() => r'df2b7a50daa4cb9aab12e49ced8c1d12e91ea80f';

/// Brings lists in, writes them out, and goes back to a saved copy.

abstract class _$ListFiles extends $Notifier<ListFilesState> {
  ListFilesState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ListFilesState, ListFilesState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ListFilesState, ListFilesState>,
              ListFilesState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
