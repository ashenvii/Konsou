// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'toast_host.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// What an open panel says in its own room, for as long as a toast would
/// stay: a toast would lie over its keys or under it.

@ProviderFor(PanelNotice)
final panelNoticeProvider = PanelNoticeProvider._();

/// What an open panel says in its own room, for as long as a toast would
/// stay: a toast would lie over its keys or under it.
final class PanelNoticeProvider
    extends $NotifierProvider<PanelNotice, ({bool failed, String text})?> {
  /// What an open panel says in its own room, for as long as a toast would
  /// stay: a toast would lie over its keys or under it.
  PanelNoticeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'panelNoticeProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$panelNoticeHash();

  @$internal
  @override
  PanelNotice create() => PanelNotice();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(({bool failed, String text})? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<({bool failed, String text})?>(
        value,
      ),
    );
  }
}

String _$panelNoticeHash() => r'9b128556c085afbc4b91a9f52543e7a659a67ec5';

/// What an open panel says in its own room, for as long as a toast would
/// stay: a toast would lie over its keys or under it.

abstract class _$PanelNotice extends $Notifier<({bool failed, String text})?> {
  ({bool failed, String text})? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              ({bool failed, String text})?,
              ({bool failed, String text})?
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                ({bool failed, String text})?,
                ({bool failed, String text})?
              >,
              ({bool failed, String text})?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Shows one toast at a time and runs its timer, undo, review and rating.

@ProviderFor(ToastHost)
final toastHostProvider = ToastHostProvider._();

/// Shows one toast at a time and runs its timer, undo, review and rating.
final class ToastHostProvider extends $NotifierProvider<ToastHost, ToastState> {
  /// Shows one toast at a time and runs its timer, undo, review and rating.
  ToastHostProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'toastHostProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$toastHostHash();

  @$internal
  @override
  ToastHost create() => ToastHost();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ToastState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ToastState>(value),
    );
  }
}

String _$toastHostHash() => r'2f20244638628bef41a1fcf30558dedbb873dbe7';

/// Shows one toast at a time and runs its timer, undo, review and rating.

abstract class _$ToastHost extends $Notifier<ToastState> {
  ToastState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ToastState, ToastState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ToastState, ToastState>,
              ToastState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
