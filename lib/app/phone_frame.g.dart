// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'phone_frame.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The side a phone's search key floats on, kept on this device.

@ProviderFor(SearchSideChoice)
final searchSideChoiceProvider = SearchSideChoiceProvider._();

/// The side a phone's search key floats on, kept on this device.
final class SearchSideChoiceProvider
    extends $AsyncNotifierProvider<SearchSideChoice, SearchSide> {
  /// The side a phone's search key floats on, kept on this device.
  SearchSideChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchSideChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchSideChoiceHash();

  @$internal
  @override
  SearchSideChoice create() => SearchSideChoice();
}

String _$searchSideChoiceHash() => r'816d0e74ded1cda2e69ccc749b82f47d4db7c551';

/// The side a phone's search key floats on, kept on this device.

abstract class _$SearchSideChoice extends $AsyncNotifier<SearchSide> {
  FutureOr<SearchSide> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<SearchSide>, SearchSide>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<SearchSide>, SearchSide>,
              AsyncValue<SearchSide>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
