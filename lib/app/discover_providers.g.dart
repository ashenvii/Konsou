// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'discover_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The list Top 10 is on.

@ProviderFor(TopListChoice)
final topListChoiceProvider = TopListChoiceProvider._();

/// The list Top 10 is on.
final class TopListChoiceProvider
    extends $NotifierProvider<TopListChoice, TopList> {
  /// The list Top 10 is on.
  TopListChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'topListChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$topListChoiceHash();

  @$internal
  @override
  TopListChoice create() => TopListChoice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TopList value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TopList>(value),
    );
  }
}

String _$topListChoiceHash() => r'd2851fdd3232599da207b95488805511bfc2b6d8';

/// The list Top 10 is on.

abstract class _$TopListChoice extends $Notifier<TopList> {
  TopList build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TopList, TopList>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TopList, TopList>,
              TopList,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// MAL's words for the titles in Discover's lists that are not saved each on
/// its own. One that is added has its page saved first, so its entry has its
/// type and cover from the start.

@ProviderFor(FoundTitles)
final foundTitlesProvider = FoundTitlesProvider._();

/// MAL's words for the titles in Discover's lists that are not saved each on
/// its own. One that is added has its page saved first, so its entry has its
/// type and cover from the start.
final class FoundTitlesProvider extends $NotifierProvider<FoundTitles, void> {
  /// MAL's words for the titles in Discover's lists that are not saved each on
  /// its own. One that is added has its page saved first, so its entry has its
  /// type and cover from the start.
  FoundTitlesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'foundTitlesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$foundTitlesHash();

  @$internal
  @override
  FoundTitles create() => FoundTitles();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$foundTitlesHash() => r'5047c0ff71cee949e3ccf9179b04d467059a8d9d';

/// MAL's words for the titles in Discover's lists that are not saved each on
/// its own. One that is added has its page saved first, so its entry has its
/// type and cover from the start.

abstract class _$FoundTitles extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// One of MAL's lists for Discover's tabs, by where it comes from: a ranked
/// list or a season. Adult titles are left out; a search still finds them.

@ProviderFor(MalList)
final malListProvider = MalListFamily._();

/// One of MAL's lists for Discover's tabs, by where it comes from: a ranked
/// list or a season. Adult titles are left out; a search still finds them.
final class MalListProvider extends $NotifierProvider<MalList, MalListState> {
  /// One of MAL's lists for Discover's tabs, by where it comes from: a ranked
  /// list or a season. Adult titles are left out; a search still finds them.
  MalListProvider._({
    required MalListFamily super.from,
    required SearchSource super.argument,
  }) : super(
         retry: null,
         name: r'malListProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$malListHash();

  @override
  String toString() {
    return r'malListProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  MalList create() => MalList();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MalListState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MalListState>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is MalListProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$malListHash() => r'94dacb460f471a4bcefd32e7746d1bcddb334509';

/// One of MAL's lists for Discover's tabs, by where it comes from: a ranked
/// list or a season. Adult titles are left out; a search still finds them.

final class MalListFamily extends $Family
    with
        $ClassFamilyOverride<
          MalList,
          MalListState,
          MalListState,
          MalListState,
          SearchSource
        > {
  MalListFamily._()
    : super(
        retry: null,
        name: r'malListProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// One of MAL's lists for Discover's tabs, by where it comes from: a ranked
  /// list or a season. Adult titles are left out; a search still finds them.

  MalListProvider call(SearchSource source) =>
      MalListProvider._(argument: source, from: this);

  @override
  String toString() => r'malListProvider';
}

/// One of MAL's lists for Discover's tabs, by where it comes from: a ranked
/// list or a season. Adult titles are left out; a search still finds them.

abstract class _$MalList extends $Notifier<MalListState> {
  late final _$args = ref.$arg as SearchSource;
  SearchSource get source => _$args;

  MalListState build(SearchSource source);
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<MalListState, MalListState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<MalListState, MalListState>,
              MalListState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, () => build(_$args));
  }
}

/// The shelves of For you. They are laid out as the page comes up and stay
/// until it does again, so a title added from one keeps its place.

@ProviderFor(ForYou)
final forYouProvider = ForYouProvider._();

/// The shelves of For you. They are laid out as the page comes up and stay
/// until it does again, so a title added from one keeps its place.
final class ForYouProvider extends $NotifierProvider<ForYou, ForYouState> {
  /// The shelves of For you. They are laid out as the page comes up and stay
  /// until it does again, so a title added from one keeps its place.
  ForYouProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'forYouProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$forYouHash();

  @$internal
  @override
  ForYou create() => ForYou();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ForYouState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ForYouState>(value),
    );
  }
}

String _$forYouHash() => r'a0f65bf8a303ea317951a28816e57625cf44e19c';

/// The shelves of For you. They are laid out as the page comes up and stay
/// until it does again, so a title added from one keeps its place.

abstract class _$ForYou extends $Notifier<ForYouState> {
  ForYouState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ForYouState, ForYouState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ForYouState, ForYouState>,
              ForYouState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
