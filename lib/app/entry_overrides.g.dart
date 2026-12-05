// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'entry_overrides.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The edits made and not yet saved and reloaded, by entry. Screens read an
/// entry through its patch, so a press shows at once and the saved copy
/// replaces it when it arrives.

@ProviderFor(EntryOverrides)
final entryOverridesProvider = EntryOverridesProvider._();

/// The edits made and not yet saved and reloaded, by entry. Screens read an
/// entry through its patch, so a press shows at once and the saved copy
/// replaces it when it arrives.
final class EntryOverridesProvider
    extends $NotifierProvider<EntryOverrides, Map<String, EntryPatch>> {
  /// The edits made and not yet saved and reloaded, by entry. Screens read an
  /// entry through its patch, so a press shows at once and the saved copy
  /// replaces it when it arrives.
  EntryOverridesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'entryOverridesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$entryOverridesHash();

  @$internal
  @override
  EntryOverrides create() => EntryOverrides();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Map<String, EntryPatch> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Map<String, EntryPatch>>(value),
    );
  }
}

String _$entryOverridesHash() => r'723bcd9b27f65e2bdfcd230fa32843d984feece8';

/// The edits made and not yet saved and reloaded, by entry. Screens read an
/// entry through its patch, so a press shows at once and the saved copy
/// replaces it when it arrives.

abstract class _$EntryOverrides extends $Notifier<Map<String, EntryPatch>> {
  Map<String, EntryPatch> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<Map<String, EntryPatch>, Map<String, EntryPatch>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<Map<String, EntryPatch>, Map<String, EntryPatch>>,
              Map<String, EntryPatch>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
