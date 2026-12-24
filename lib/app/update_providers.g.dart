// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'update_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Where updates stand, null when this Konsou does not update itself. Says
/// once when a version is ready.

@ProviderFor(AppUpdate)
final appUpdateProvider = AppUpdateProvider._();

/// Where updates stand, null when this Konsou does not update itself. Says
/// once when a version is ready.
final class AppUpdateProvider
    extends $NotifierProvider<AppUpdate, UpdateStatus?> {
  /// Where updates stand, null when this Konsou does not update itself. Says
  /// once when a version is ready.
  AppUpdateProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appUpdateProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appUpdateHash();

  @$internal
  @override
  AppUpdate create() => AppUpdate();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(UpdateStatus? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<UpdateStatus?>(value),
    );
  }
}

String _$appUpdateHash() => r'7f281241d242d61168e313f6678dd5e1a2b355f4';

/// Where updates stand, null when this Konsou does not update itself. Says
/// once when a version is ready.

abstract class _$AppUpdate extends $Notifier<UpdateStatus?> {
  UpdateStatus? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<UpdateStatus?, UpdateStatus?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<UpdateStatus?, UpdateStatus?>,
              UpdateStatus?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Closes the window as its close button does.

@ProviderFor(closeWindow)
final closeWindowProvider = CloseWindowProvider._();

/// Closes the window as its close button does.

final class CloseWindowProvider
    extends
        $FunctionalProvider<
          Future<void> Function(),
          Future<void> Function(),
          Future<void> Function()
        >
    with $Provider<Future<void> Function()> {
  /// Closes the window as its close button does.
  CloseWindowProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'closeWindowProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$closeWindowHash();

  @$internal
  @override
  $ProviderElement<Future<void> Function()> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  Future<void> Function() create(Ref ref) {
    return closeWindow(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Future<void> Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Future<void> Function()>(value),
    );
  }
}

String _$closeWindowHash() => r'23708f66af3ccd5ba983c1f50f9ba012615b0603';
