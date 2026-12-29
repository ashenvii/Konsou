// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'library_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The Library's rows, reloaded at most once per gap after data changes.

@ProviderFor(libraryRows)
final libraryRowsProvider = LibraryRowsProvider._();

/// The Library's rows, reloaded at most once per gap after data changes.

final class LibraryRowsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<LibraryRow>>,
          List<LibraryRow>,
          FutureOr<List<LibraryRow>>
        >
    with $FutureModifier<List<LibraryRow>>, $FutureProvider<List<LibraryRow>> {
  /// The Library's rows, reloaded at most once per gap after data changes.
  LibraryRowsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryRowsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryRowsHash();

  @$internal
  @override
  $FutureProviderElement<List<LibraryRow>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<LibraryRow>> create(Ref ref) {
    return libraryRows(ref);
  }
}

String _$libraryRowsHash() => r'07af6da859482dee813e78bb2f1bc47a3939bd96';

/// The shared [EntryEdits], telling sync about each change.

@ProviderFor(entryEdits)
final entryEditsProvider = EntryEditsProvider._();

/// The shared [EntryEdits], telling sync about each change.

final class EntryEditsProvider
    extends $FunctionalProvider<EntryEdits, EntryEdits, EntryEdits>
    with $Provider<EntryEdits> {
  /// The shared [EntryEdits], telling sync about each change.
  EntryEditsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'entryEditsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$entryEditsHash();

  @$internal
  @override
  $ProviderElement<EntryEdits> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  EntryEdits create(Ref ref) {
    return entryEdits(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EntryEdits value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EntryEdits>(value),
    );
  }
}

String _$entryEditsHash() => r'd4e22babeb247de727d6fa7a463b4446518ac353';

/// The shared [EntryActions], wired to the toast host.

@ProviderFor(entryActions)
final entryActionsProvider = EntryActionsProvider._();

/// The shared [EntryActions], wired to the toast host.

final class EntryActionsProvider
    extends $FunctionalProvider<EntryActions, EntryActions, EntryActions>
    with $Provider<EntryActions> {
  /// The shared [EntryActions], wired to the toast host.
  EntryActionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'entryActionsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$entryActionsHash();

  @$internal
  @override
  $ProviderElement<EntryActions> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  EntryActions create(Ref ref) {
    return entryActions(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(EntryActions value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<EntryActions>(value),
    );
  }
}

String _$entryActionsHash() => r'eb246063dca81d4b80d36693fc8aa1a3909787ce';

/// The entries whose rows are lit, just after Undo or Redo changed them; the
/// count makes a repeat fire. Null once their time is up.

@ProviderFor(LibraryLit)
final libraryLitProvider = LibraryLitProvider._();

/// The entries whose rows are lit, just after Undo or Redo changed them; the
/// count makes a repeat fire. Null once their time is up.
final class LibraryLitProvider
    extends
        $NotifierProvider<LibraryLit, ({int count, Set<String> entryIds})?> {
  /// The entries whose rows are lit, just after Undo or Redo changed them; the
  /// count makes a repeat fire. Null once their time is up.
  LibraryLitProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryLitProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryLitHash();

  @$internal
  @override
  LibraryLit create() => LibraryLit();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({int count, Set<String> entryIds})? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride:
          $SyncValueProvider<({int count, Set<String> entryIds})?>(value),
    );
  }
}

String _$libraryLitHash() => r'12dec2eb076867789e5e8ff02af1eba052356886';

/// The entries whose rows are lit, just after Undo or Redo changed them; the
/// count makes a repeat fire. Null once their time is up.

abstract class _$LibraryLit
    extends $Notifier<({int count, Set<String> entryIds})?> {
  ({int count, Set<String> entryIds})? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              ({int count, Set<String> entryIds})?,
              ({int count, Set<String> entryIds})?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({int count, Set<String> entryIds})?,
                ({int count, Set<String> entryIds})?
              >,
              ({int count, Set<String> entryIds})?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The entries another device added or changed that have not been on screen
/// since. Their row lights as it is first seen, and nothing scrolls to it.

@ProviderFor(UnseenNews)
final unseenNewsProvider = UnseenNewsProvider._();

/// The entries another device added or changed that have not been on screen
/// since. Their row lights as it is first seen, and nothing scrolls to it.
final class UnseenNewsProvider
    extends $NotifierProvider<UnseenNews, Set<String>> {
  /// The entries another device added or changed that have not been on screen
  /// since. Their row lights as it is first seen, and nothing scrolls to it.
  UnseenNewsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'unseenNewsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$unseenNewsHash();

  @$internal
  @override
  UnseenNews create() => UnseenNews();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$unseenNewsHash() => r'4724ae8267bec24318cb1b95dd437a90c7f09606';

/// The entries another device added or changed that have not been on screen
/// since. Their row lights as it is first seen, and nothing scrolls to it.

abstract class _$UnseenNews extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Entries removed from the Library whose toast is still up: hidden at once,
/// and gone from the rows once the removal is finished.

@ProviderFor(LibraryRemoving)
final libraryRemovingProvider = LibraryRemovingProvider._();

/// Entries removed from the Library whose toast is still up: hidden at once,
/// and gone from the rows once the removal is finished.
final class LibraryRemovingProvider
    extends $NotifierProvider<LibraryRemoving, Set<String>> {
  /// Entries removed from the Library whose toast is still up: hidden at once,
  /// and gone from the rows once the removal is finished.
  LibraryRemovingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryRemovingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryRemovingHash();

  @$internal
  @override
  LibraryRemoving create() => LibraryRemoving();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$libraryRemovingHash() => r'2cc7502892d7426e5841ee542e8514d7f2087873';

/// Entries removed from the Library whose toast is still up: hidden at once,
/// and gone from the rows once the removal is finished.

abstract class _$LibraryRemoving extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The rows the Library shows: the saved ones as the shown entry map has
/// them, worked out again only when either changes. A reload that found
/// nothing new is not a change. Until the map is first read, the saved rows.

@ProviderFor(libraryShownRows)
final libraryShownRowsProvider = LibraryShownRowsProvider._();

/// The rows the Library shows: the saved ones as the shown entry map has
/// them, worked out again only when either changes. A reload that found
/// nothing new is not a change. Until the map is first read, the saved rows.

final class LibraryShownRowsProvider
    extends
        $FunctionalProvider<
          List<LibraryRow>?,
          List<LibraryRow>?,
          List<LibraryRow>?
        >
    with $Provider<List<LibraryRow>?> {
  /// The rows the Library shows: the saved ones as the shown entry map has
  /// them, worked out again only when either changes. A reload that found
  /// nothing new is not a change. Until the map is first read, the saved rows.
  LibraryShownRowsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryShownRowsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryShownRowsHash();

  @$internal
  @override
  $ProviderElement<List<LibraryRow>?> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  List<LibraryRow>? create(Ref ref) {
    return libraryShownRows(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(List<LibraryRow>? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<List<LibraryRow>?>(value),
    );
  }
}

String _$libraryShownRowsHash() => r'ccfd743639cc724fa2d30241227d4e4220737125';

/// What [readLibraryTab] gave `main` before anything is drawn, so the Library
/// does not open on All first.

@ProviderFor(savedLibraryTab)
final savedLibraryTabProvider = SavedLibraryTabProvider._();

/// What [readLibraryTab] gave `main` before anything is drawn, so the Library
/// does not open on All first.

final class SavedLibraryTabProvider
    extends $FunctionalProvider<LibraryTab, LibraryTab, LibraryTab>
    with $Provider<LibraryTab> {
  /// What [readLibraryTab] gave `main` before anything is drawn, so the Library
  /// does not open on All first.
  SavedLibraryTabProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'savedLibraryTabProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$savedLibraryTabHash();

  @$internal
  @override
  $ProviderElement<LibraryTab> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LibraryTab create(Ref ref) {
    return savedLibraryTab(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LibraryTab value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LibraryTab>(value),
    );
  }
}

String _$savedLibraryTabHash() => r'ecda2ac4a72edcec59b0aa029251c8505aad1c2d';

/// The status tab the Library shows, saved between runs.

@ProviderFor(LibraryTabChoice)
final libraryTabChoiceProvider = LibraryTabChoiceProvider._();

/// The status tab the Library shows, saved between runs.
final class LibraryTabChoiceProvider
    extends $NotifierProvider<LibraryTabChoice, LibraryTab> {
  /// The status tab the Library shows, saved between runs.
  LibraryTabChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryTabChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryTabChoiceHash();

  @$internal
  @override
  LibraryTabChoice create() => LibraryTabChoice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LibraryTab value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LibraryTab>(value),
    );
  }
}

String _$libraryTabChoiceHash() => r'71ae7311f196950dce7f527ddfcce742274c1bcd';

/// The status tab the Library shows, saved between runs.

abstract class _$LibraryTabChoice extends $Notifier<LibraryTab> {
  LibraryTab build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LibraryTab, LibraryTab>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LibraryTab, LibraryTab>,
              LibraryTab,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Rows an edit moved out of the tab, kept in view until the tab changes.

@ProviderFor(LibraryKept)
final libraryKeptProvider = LibraryKeptProvider._();

/// Rows an edit moved out of the tab, kept in view until the tab changes.
final class LibraryKeptProvider
    extends $NotifierProvider<LibraryKept, Set<String>> {
  /// Rows an edit moved out of the tab, kept in view until the tab changes.
  LibraryKeptProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryKeptProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryKeptHash();

  @$internal
  @override
  LibraryKept create() => LibraryKept();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<String> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<String>>(value),
    );
  }
}

String _$libraryKeptHash() => r'f023d053fbfd5f5d282c9a21a7ef79165249b97a';

/// Rows an edit moved out of the tab, kept in view until the tab changes.

abstract class _$LibraryKept extends $Notifier<Set<String>> {
  Set<String> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<Set<String>, Set<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Set<String>, Set<String>>,
              Set<String>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The Find field's text, or null while Find is closed.

@ProviderFor(LibraryFindChoice)
final libraryFindChoiceProvider = LibraryFindChoiceProvider._();

/// The Find field's text, or null while Find is closed.
final class LibraryFindChoiceProvider
    extends $NotifierProvider<LibraryFindChoice, String?> {
  /// The Find field's text, or null while Find is closed.
  LibraryFindChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryFindChoiceProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryFindChoiceHash();

  @$internal
  @override
  LibraryFindChoice create() => LibraryFindChoice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$libraryFindChoiceHash() => r'49e6c3fdb83d17a0f6a251c180ff702c1e0e668b';

/// The Find field's text, or null while Find is closed.

abstract class _$LibraryFindChoice extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The title index over the user's entries, rebuilt when the rows change.

@ProviderFor(entrySearch)
final entrySearchProvider = EntrySearchProvider._();

/// The title index over the user's entries, rebuilt when the rows change.

final class EntrySearchProvider
    extends
        $FunctionalProvider<
          AsyncValue<EntrySearch>,
          EntrySearch,
          FutureOr<EntrySearch>
        >
    with $FutureModifier<EntrySearch>, $FutureProvider<EntrySearch> {
  /// The title index over the user's entries, rebuilt when the rows change.
  EntrySearchProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'entrySearchProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$entrySearchHash();

  @$internal
  @override
  $FutureProviderElement<EntrySearch> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<EntrySearch> create(Ref ref) {
    return entrySearch(ref);
  }
}

String _$entrySearchHash() => r'72b59e93eb4651b7c09f48999e641133fe064653';

/// The entry ids Find matches, or null when Find is empty.

@ProviderFor(libraryFindMatches)
final libraryFindMatchesProvider = LibraryFindMatchesProvider._();

/// The entry ids Find matches, or null when Find is empty.

final class LibraryFindMatchesProvider
    extends
        $FunctionalProvider<
          AsyncValue<Set<String>?>,
          Set<String>?,
          FutureOr<Set<String>?>
        >
    with $FutureModifier<Set<String>?>, $FutureProvider<Set<String>?> {
  /// The entry ids Find matches, or null when Find is empty.
  LibraryFindMatchesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryFindMatchesProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryFindMatchesHash();

  @$internal
  @override
  $FutureProviderElement<Set<String>?> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Set<String>?> create(Ref ref) {
    return libraryFindMatches(ref);
  }
}

String _$libraryFindMatchesHash() =>
    r'b48d061a07b8434dfd3b605b01d33df9822b4855';

/// The entry the pointer is over, for the keys that act on a row.

@ProviderFor(LibraryHoveredRow)
final libraryHoveredRowProvider = LibraryHoveredRowProvider._();

/// The entry the pointer is over, for the keys that act on a row.
final class LibraryHoveredRowProvider
    extends $NotifierProvider<LibraryHoveredRow, String?> {
  /// The entry the pointer is over, for the keys that act on a row.
  LibraryHoveredRowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryHoveredRowProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryHoveredRowHash();

  @$internal
  @override
  LibraryHoveredRow create() => LibraryHoveredRow();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(String? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<String?>(value),
    );
  }
}

String _$libraryHoveredRowHash() => r'd4cd3aae8b9b90dfd16fcb08e9d51194cb14dfb3';

/// The entry the pointer is over, for the keys that act on a row.

abstract class _$LibraryHoveredRow extends $Notifier<String?> {
  String? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<String?, String?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<String?, String?>,
              String?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The letter the A to Z strip last jumped to; the count makes a repeat fire.

@ProviderFor(LibraryLetterJump)
final libraryLetterJumpProvider = LibraryLetterJumpProvider._();

/// The letter the A to Z strip last jumped to; the count makes a repeat fire.
final class LibraryLetterJumpProvider
    extends
        $NotifierProvider<LibraryLetterJump, ({int count, String letter})?> {
  /// The letter the A to Z strip last jumped to; the count makes a repeat fire.
  LibraryLetterJumpProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryLetterJumpProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryLetterJumpHash();

  @$internal
  @override
  LibraryLetterJump create() => LibraryLetterJump();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({int count, String letter})? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<({int count, String letter})?>(
        value,
      ),
    );
  }
}

String _$libraryLetterJumpHash() => r'cad6df7729f4438ee156e4bfca02f354d6e9142c';

/// The letter the A to Z strip last jumped to; the count makes a repeat fire.

abstract class _$LibraryLetterJump
    extends $Notifier<({int count, String letter})?> {
  ({int count, String letter})? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              ({int count, String letter})?,
              ({int count, String letter})?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({int count, String letter})?,
                ({int count, String letter})?
              >,
              ({int count, String letter})?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// A request to open the Display panel, as Shift V makes; the count makes a
/// repeat fire.

@ProviderFor(LibraryDisplayRequest)
final libraryDisplayRequestProvider = LibraryDisplayRequestProvider._();

/// A request to open the Display panel, as Shift V makes; the count makes a
/// repeat fire.
final class LibraryDisplayRequestProvider
    extends $NotifierProvider<LibraryDisplayRequest, int> {
  /// A request to open the Display panel, as Shift V makes; the count makes a
  /// repeat fire.
  LibraryDisplayRequestProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryDisplayRequestProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryDisplayRequestHash();

  @$internal
  @override
  LibraryDisplayRequest create() => LibraryDisplayRequest();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(int value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<int>(value),
    );
  }
}

String _$libraryDisplayRequestHash() =>
    r'66cdd6ea026a813df4bdeeb4da7f7097f80522cf';

/// A request to open the Display panel, as Shift V makes; the count makes a
/// repeat fire.

abstract class _$LibraryDisplayRequest extends $Notifier<int> {
  int build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<int, int>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<int, int>,
              int,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The filters set on the Library. Like Find, they last while the app runs
/// and are not saved.

@ProviderFor(LibraryFilterChoice)
final libraryFilterChoiceProvider = LibraryFilterChoiceProvider._();

/// The filters set on the Library. Like Find, they last while the app runs
/// and are not saved.
final class LibraryFilterChoiceProvider
    extends $NotifierProvider<LibraryFilterChoice, LibraryFilter> {
  /// The filters set on the Library. Like Find, they last while the app runs
  /// and are not saved.
  LibraryFilterChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryFilterChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryFilterChoiceHash();

  @$internal
  @override
  LibraryFilterChoice create() => LibraryFilterChoice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LibraryFilter value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LibraryFilter>(value),
    );
  }
}

String _$libraryFilterChoiceHash() =>
    r'89a062f10b4c5b9d4b608a49532011c11d590224';

/// The filters set on the Library. Like Find, they last while the app runs
/// and are not saved.

abstract class _$LibraryFilterChoice extends $Notifier<LibraryFilter> {
  LibraryFilter build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<LibraryFilter, LibraryFilter>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<LibraryFilter, LibraryFilter>,
              LibraryFilter,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The Library's saved filter presets, kept between runs, in the order they
/// were saved.

@ProviderFor(LibraryPresets)
final libraryPresetsProvider = LibraryPresetsProvider._();

/// The Library's saved filter presets, kept between runs, in the order they
/// were saved.
final class LibraryPresetsProvider
    extends $AsyncNotifierProvider<LibraryPresets, List<FilterPreset>> {
  /// The Library's saved filter presets, kept between runs, in the order they
  /// were saved.
  LibraryPresetsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryPresetsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryPresetsHash();

  @$internal
  @override
  LibraryPresets create() => LibraryPresets();
}

String _$libraryPresetsHash() => r'2d5d9b5142f88ff01e16a791c1231cc83f3cb6cb';

/// The Library's saved filter presets, kept between runs, in the order they
/// were saved.

abstract class _$LibraryPresets extends $AsyncNotifier<List<FilterPreset>> {
  FutureOr<List<FilterPreset>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<List<FilterPreset>>, List<FilterPreset>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<FilterPreset>>, List<FilterPreset>>,
              AsyncValue<List<FilterPreset>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Whether the Filter key's panel is open. Shift F and Escape ask through it,
/// and Display closes it; the key tells it when the panel opens or closes.
/// Filters still apply while it is shut; the Filter key counts them.

@ProviderFor(LibraryFilterOpen)
final libraryFilterOpenProvider = LibraryFilterOpenProvider._();

/// Whether the Filter key's panel is open. Shift F and Escape ask through it,
/// and Display closes it; the key tells it when the panel opens or closes.
/// Filters still apply while it is shut; the Filter key counts them.
final class LibraryFilterOpenProvider
    extends $NotifierProvider<LibraryFilterOpen, bool> {
  /// Whether the Filter key's panel is open. Shift F and Escape ask through it,
  /// and Display closes it; the key tells it when the panel opens or closes.
  /// Filters still apply while it is shut; the Filter key counts them.
  LibraryFilterOpenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryFilterOpenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryFilterOpenHash();

  @$internal
  @override
  LibraryFilterOpen create() => LibraryFilterOpen();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$libraryFilterOpenHash() => r'bf60eae43136f59984a4d7443c80cd201fdd9c26';

/// Whether the Filter key's panel is open. Shift F and Escape ask through it,
/// and Display closes it; the key tells it when the panel opens or closes.
/// Filters still apply while it is shut; the Filter key counts them.

abstract class _$LibraryFilterOpen extends $Notifier<bool> {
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

/// The filter the panel was last asked to show; the count makes a repeat
/// fire. Null once the panel shuts, so it opens at its top again.

@ProviderFor(LibraryFilterJump)
final libraryFilterJumpProvider = LibraryFilterJumpProvider._();

/// The filter the panel was last asked to show; the count makes a repeat
/// fire. Null once the panel shuts, so it opens at its top again.
final class LibraryFilterJumpProvider
    extends
        $NotifierProvider<
          LibraryFilterJump,
          ({int count, FilterField field})?
        > {
  /// The filter the panel was last asked to show; the count makes a repeat
  /// fire. Null once the panel shuts, so it opens at its top again.
  LibraryFilterJumpProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryFilterJumpProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryFilterJumpHash();

  @$internal
  @override
  LibraryFilterJump create() => LibraryFilterJump();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({int count, FilterField field})? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<({int count, FilterField field})?>(
        value,
      ),
    );
  }
}

String _$libraryFilterJumpHash() => r'26f20e2610c93d214084f6f896be3baadd7bcc8b';

/// The filter the panel was last asked to show; the count makes a repeat
/// fire. Null once the panel shuts, so it opens at its top again.

abstract class _$LibraryFilterJump
    extends $Notifier<({int count, FilterField field})?> {
  ({int count, FilterField field})? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              ({int count, FilterField field})?,
              ({int count, FilterField field})?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({int count, FilterField field})?,
                ({int count, FilterField field})?
              >,
              ({int count, FilterField field})?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The sort each status was given, saved between runs. The Sort key and the
/// list's column captions both change the one of the status that shows.

@ProviderFor(LibrarySortChoice)
final librarySortChoiceProvider = LibrarySortChoiceProvider._();

/// The sort each status was given, saved between runs. The Sort key and the
/// list's column captions both change the one of the status that shows.
final class LibrarySortChoiceProvider
    extends
        $AsyncNotifierProvider<
          LibrarySortChoice,
          Map<LibraryTab, LibrarySort>
        > {
  /// The sort each status was given, saved between runs. The Sort key and the
  /// list's column captions both change the one of the status that shows.
  LibrarySortChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'librarySortChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$librarySortChoiceHash();

  @$internal
  @override
  LibrarySortChoice create() => LibrarySortChoice();
}

String _$librarySortChoiceHash() => r'e329be138960f291d08f073a051cb1a6cadee28a';

/// The sort each status was given, saved between runs. The Sort key and the
/// list's column captions both change the one of the status that shows.

abstract class _$LibrarySortChoice
    extends $AsyncNotifier<Map<LibraryTab, LibrarySort>> {
  FutureOr<Map<LibraryTab, LibrarySort>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<Map<LibraryTab, LibrarySort>>,
              Map<LibraryTab, LibrarySort>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<Map<LibraryTab, LibrarySort>>,
                Map<LibraryTab, LibrarySort>
              >,
              AsyncValue<Map<LibraryTab, LibrarySort>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The sort of the status that shows.

@ProviderFor(librarySort)
final librarySortProvider = LibrarySortProvider._();

/// The sort of the status that shows.

final class LibrarySortProvider
    extends $FunctionalProvider<LibrarySort, LibrarySort, LibrarySort>
    with $Provider<LibrarySort> {
  /// The sort of the status that shows.
  LibrarySortProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'librarySortProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$librarySortHash();

  @$internal
  @override
  $ProviderElement<LibrarySort> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LibrarySort create(Ref ref) {
    return librarySort(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LibrarySort value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LibrarySort>(value),
    );
  }
}

String _$librarySortHash() => r'1b03636900e1b453f52cd440cfe1e78cef6865d9';

/// How many quick panels are up. While one is, the Library keeps its rows in
/// the order they had, so an edit made in the panel does not move the row out
/// from under it; while one is up and not leaving, the other covers are grey.

@ProviderFor(LibraryPanelOpen)
final libraryPanelOpenProvider = LibraryPanelOpenProvider._();

/// How many quick panels are up. While one is, the Library keeps its rows in
/// the order they had, so an edit made in the panel does not move the row out
/// from under it; while one is up and not leaving, the other covers are grey.
final class LibraryPanelOpenProvider
    extends $NotifierProvider<LibraryPanelOpen, PanelCount> {
  /// How many quick panels are up. While one is, the Library keeps its rows in
  /// the order they had, so an edit made in the panel does not move the row out
  /// from under it; while one is up and not leaving, the other covers are grey.
  LibraryPanelOpenProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryPanelOpenProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryPanelOpenHash();

  @$internal
  @override
  LibraryPanelOpen create() => LibraryPanelOpen();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PanelCount value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PanelCount>(value),
    );
  }
}

String _$libraryPanelOpenHash() => r'14cf671b441f7b33a4e24dc1d295244e18fd9027';

/// How many quick panels are up. While one is, the Library keeps its rows in
/// the order they had, so an edit made in the panel does not move the row out
/// from under it; while one is up and not leaving, the other covers are grey.

abstract class _$LibraryPanelOpen extends $Notifier<PanelCount> {
  PanelCount build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<PanelCount, PanelCount>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<PanelCount, PanelCount>,
              PanelCount,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The list's Display: its columns and row height, saved between runs.

@ProviderFor(LibraryListDisplayChoice)
final libraryListDisplayChoiceProvider = LibraryListDisplayChoiceProvider._();

/// The list's Display: its columns and row height, saved between runs.
final class LibraryListDisplayChoiceProvider
    extends $AsyncNotifierProvider<LibraryListDisplayChoice, ListDisplay> {
  /// The list's Display: its columns and row height, saved between runs.
  LibraryListDisplayChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryListDisplayChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryListDisplayChoiceHash();

  @$internal
  @override
  LibraryListDisplayChoice create() => LibraryListDisplayChoice();
}

String _$libraryListDisplayChoiceHash() =>
    r'05a63c940f3e244fd491b4f5a18a94ce70d51842';

/// The list's Display: its columns and row height, saved between runs.

abstract class _$LibraryListDisplayChoice extends $AsyncNotifier<ListDisplay> {
  FutureOr<ListDisplay> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ListDisplay>, ListDisplay>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ListDisplay>, ListDisplay>,
              AsyncValue<ListDisplay>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The Cards or the Wide view's Display: what a card shows and how many go
/// across, saved between runs, each view its own. A phone held on its side
/// ([onSide]) keeps a count of its own and shows the same.

@ProviderFor(LibraryGridDisplayChoice)
final libraryGridDisplayChoiceProvider = LibraryGridDisplayChoiceFamily._();

/// The Cards or the Wide view's Display: what a card shows and how many go
/// across, saved between runs, each view its own. A phone held on its side
/// ([onSide]) keeps a count of its own and shows the same.
final class LibraryGridDisplayChoiceProvider
    extends $AsyncNotifierProvider<LibraryGridDisplayChoice, GridDisplay> {
  /// The Cards or the Wide view's Display: what a card shows and how many go
  /// across, saved between runs, each view its own. A phone held on its side
  /// ([onSide]) keeps a count of its own and shows the same.
  LibraryGridDisplayChoiceProvider._({
    required LibraryGridDisplayChoiceFamily super.from,
    required ({bool wide, bool onSide}) super.argument,
  }) : super(
         retry: null,
         name: r'libraryGridDisplayChoiceProvider',
         isAutoDispose: false,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$libraryGridDisplayChoiceHash();

  @override
  String toString() {
    return r'libraryGridDisplayChoiceProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  LibraryGridDisplayChoice create() => LibraryGridDisplayChoice();

  @override
  bool operator ==(Object other) {
    return other is LibraryGridDisplayChoiceProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$libraryGridDisplayChoiceHash() =>
    r'c48d2b814ab8c4017067841e81618390b1cafe2f';

/// The Cards or the Wide view's Display: what a card shows and how many go
/// across, saved between runs, each view its own. A phone held on its side
/// ([onSide]) keeps a count of its own and shows the same.

final class LibraryGridDisplayChoiceFamily extends $Family
    with
        $ClassFamilyOverride<
          LibraryGridDisplayChoice,
          AsyncValue<GridDisplay>,
          GridDisplay,
          FutureOr<GridDisplay>,
          ({bool wide, bool onSide})
        > {
  LibraryGridDisplayChoiceFamily._()
    : super(
        retry: null,
        name: r'libraryGridDisplayChoiceProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: false,
      );

  /// The Cards or the Wide view's Display: what a card shows and how many go
  /// across, saved between runs, each view its own. A phone held on its side
  /// ([onSide]) keeps a count of its own and shows the same.

  LibraryGridDisplayChoiceProvider call({
    required bool wide,
    bool onSide = false,
  }) => LibraryGridDisplayChoiceProvider._(
    argument: (wide: wide, onSide: onSide),
    from: this,
  );

  @override
  String toString() => r'libraryGridDisplayChoiceProvider';
}

/// The Cards or the Wide view's Display: what a card shows and how many go
/// across, saved between runs, each view its own. A phone held on its side
/// ([onSide]) keeps a count of its own and shows the same.

abstract class _$LibraryGridDisplayChoice extends $AsyncNotifier<GridDisplay> {
  late final _$args = ref.$arg as ({bool wide, bool onSide});
  bool get wide => _$args.wide;
  bool get onSide => _$args.onSide;

  FutureOr<GridDisplay> build({required bool wide, bool onSide = false});
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<GridDisplay>, GridDisplay>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<GridDisplay>, GridDisplay>,
              AsyncValue<GridDisplay>,
              Object?,
              Object?
            >;
    return element.handleCreate(
      ref,
      () => build(wide: _$args.wide, onSide: _$args.onSide),
    );
  }
}

/// The view the Library is in, saved between runs.

@ProviderFor(LibraryLayoutChoice)
final libraryLayoutChoiceProvider = LibraryLayoutChoiceProvider._();

/// The view the Library is in, saved between runs.
final class LibraryLayoutChoiceProvider
    extends $AsyncNotifierProvider<LibraryLayoutChoice, LibraryLayout> {
  /// The view the Library is in, saved between runs.
  LibraryLayoutChoiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'libraryLayoutChoiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$libraryLayoutChoiceHash();

  @$internal
  @override
  LibraryLayoutChoice create() => LibraryLayoutChoice();
}

String _$libraryLayoutChoiceHash() =>
    r'272f5e5ccc2317c04e384284c1ceec60ccdb5ba7';

/// The view the Library is in, saved between runs.

abstract class _$LibraryLayoutChoice extends $AsyncNotifier<LibraryLayout> {
  FutureOr<LibraryLayout> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<LibraryLayout>, LibraryLayout>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<LibraryLayout>, LibraryLayout>,
              AsyncValue<LibraryLayout>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
