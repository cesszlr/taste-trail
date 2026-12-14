// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lbs_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(lbsService)
final lbsServiceProvider = LbsServiceProvider._();

final class LbsServiceProvider
    extends $FunctionalProvider<LbsService, LbsService, LbsService>
    with $Provider<LbsService> {
  LbsServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'lbsServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$lbsServiceHash();

  @$internal
  @override
  $ProviderElement<LbsService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LbsService create(Ref ref) {
    return lbsService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LbsService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LbsService>(value),
    );
  }
}

String _$lbsServiceHash() => r'fe89e99c57d372873c43b430b862104b0e80311c';
