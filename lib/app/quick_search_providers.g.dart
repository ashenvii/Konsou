// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'quick_search_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Quick search, and the whole search on a phone.

@ProviderFor(QuickSearch)
final quickSearchProvider = QuickSearchProvider._();

/// Quick search, and the whole search on a phone.
final class QuickSearchProvider
    extends $NotifierProvider<QuickSearch, QuickState> {
  /// Quick search, and the whole search on a phone.
  QuickSearchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'quickSearchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$quickSearchHash();

  @$internal
  @override
  QuickSearch create() => QuickSearch();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(QuickState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<QuickState>(value),
    );
  }
}

String _$quickSearchHash() => r'0755205b642be230ceaac4a4fcf90de5b8466a7c';

/// Quick search, and the whole search on a phone.

abstract class _$QuickSearch extends $Notifier<QuickState> {
  QuickState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<QuickState, QuickState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<QuickState, QuickState>,
              QuickState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The search that Discover's page is. With nothing asked for it shows all of
/// MAL's titles that are not on the list, and it keeps what was asked while
/// another page is up.

@ProviderFor(DiscoverSearch)
final discoverSearchProvider = DiscoverSearchProvider._();

/// The search that Discover's page is. With nothing asked for it shows all of
/// MAL's titles that are not on the list, and it keeps what was asked while
/// another page is up.
final class DiscoverSearchProvider
    extends $NotifierProvider<DiscoverSearch, QuickState> {
  /// The search that Discover's page is. With nothing asked for it shows all of
  /// MAL's titles that are not on the list, and it keeps what was asked while
  /// another page is up.
  DiscoverSearchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'discoverSearchProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$discoverSearchHash();

  @$internal
  @override
  DiscoverSearch create() => DiscoverSearch();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(QuickState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<QuickState>(value),
    );
  }
}

String _$discoverSearchHash() => r'f112a3eb51c95f9da1d4b97b68bc168467c79d1d';

/// The search that Discover's page is. With nothing asked for it shows all of
/// MAL's titles that are not on the list, and it keeps what was asked while
/// another page is up.

abstract class _$DiscoverSearch extends $Notifier<QuickState> {
  QuickState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<QuickState, QuickState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<QuickState, QuickState>,
              QuickState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether Discover's filters stand beside its results.

@ProviderFor(DiscoverFilterOpen)
final discoverFilterOpenProvider = DiscoverFilterOpenProvider._();

/// Whether Discover's filters stand beside its results.
final class DiscoverFilterOpenProvider
    extends $NotifierProvider<DiscoverFilterOpen, bool> {
  /// Whether Discover's filters stand beside its results.
  DiscoverFilterOpenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'discoverFilterOpenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$discoverFilterOpenHash();

  @$internal
  @override
  DiscoverFilterOpen create() => DiscoverFilterOpen();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$discoverFilterOpenHash() =>
    r'3bf8abccc12f6a201e9a01d5de5d178003bd297b';

/// Whether Discover's filters stand beside its results.

abstract class _$DiscoverFilterOpen extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
