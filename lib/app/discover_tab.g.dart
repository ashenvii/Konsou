// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'discover_tab.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The tab Discover is on, kept while another page is up.

@ProviderFor(DiscoverTabChoice)
final discoverTabChoiceProvider = DiscoverTabChoiceProvider._();

/// The tab Discover is on, kept while another page is up.
final class DiscoverTabChoiceProvider
    extends $NotifierProvider<DiscoverTabChoice, DiscoverTab> {
  /// The tab Discover is on, kept while another page is up.
  DiscoverTabChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'discoverTabChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$discoverTabChoiceHash();

  @$internal
  @override
  DiscoverTabChoice create() => DiscoverTabChoice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DiscoverTab value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DiscoverTab>(value),
    );
  }
}

String _$discoverTabChoiceHash() => r'0adfa8df92c7e7544cc3accc131c972b181fb626';

/// The tab Discover is on, kept while another page is up.

abstract class _$DiscoverTabChoice extends $Notifier<DiscoverTab> {
  DiscoverTab build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DiscoverTab, DiscoverTab>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DiscoverTab, DiscoverTab>,
              DiscoverTab,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
