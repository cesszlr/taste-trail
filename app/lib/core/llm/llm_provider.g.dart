// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'llm_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(intentParserService)
final intentParserServiceProvider = IntentParserServiceProvider._();

final class IntentParserServiceProvider
    extends
        $FunctionalProvider<
          IntentParserService,
          IntentParserService,
          IntentParserService
        >
    with $Provider<IntentParserService> {
  IntentParserServiceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'intentParserServiceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$intentParserServiceHash();

  @$internal
  @override
  $ProviderElement<IntentParserService> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  IntentParserService create(Ref ref) {
    return intentParserService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(IntentParserService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<IntentParserService>(value),
    );
  }
}

String _$intentParserServiceHash() =>
    r'a72d9d953d3bcf733ed65a53de30d705be7dcaeb';
