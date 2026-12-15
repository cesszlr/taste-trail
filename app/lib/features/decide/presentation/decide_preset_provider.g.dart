// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'decide_preset_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(DecidePresetController)
final decidePresetControllerProvider = DecidePresetControllerProvider._();

final class DecidePresetControllerProvider
    extends $NotifierProvider<DecidePresetController, DecidePreset?> {
  DecidePresetControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'decidePresetControllerProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$decidePresetControllerHash();

  @$internal
  @override
  DecidePresetController create() => DecidePresetController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DecidePreset? value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DecidePreset?>(value),
    );
  }
}

String _$decidePresetControllerHash() =>
    r'1c7cd7c0932b2a19f6d24c8ee4e10eb3aa6bb21e';

abstract class _$DecidePresetController extends $Notifier<DecidePreset?> {
  DecidePreset? build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DecidePreset?, DecidePreset?>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DecidePreset?, DecidePreset?>,
              DecidePreset?,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
