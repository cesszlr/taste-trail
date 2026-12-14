// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'shop_repository_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(shopRepository)
final shopRepositoryProvider = ShopRepositoryProvider._();

final class ShopRepositoryProvider
    extends $FunctionalProvider<ShopRepository, ShopRepository, ShopRepository>
    with $Provider<ShopRepository> {
  ShopRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'shopRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$shopRepositoryHash();

  @$internal
  @override
  $ProviderElement<ShopRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ShopRepository create(Ref ref) {
    return shopRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ShopRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ShopRepository>(value),
    );
  }
}

String _$shopRepositoryHash() => r'ee0906102e08c50ed2ea1dca83db7a6560202268';

@ProviderFor(allShops)
final allShopsProvider = AllShopsProvider._();

final class AllShopsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ShopAggregate>>,
          List<ShopAggregate>,
          Stream<List<ShopAggregate>>
        >
    with
        $FutureModifier<List<ShopAggregate>>,
        $StreamProvider<List<ShopAggregate>> {
  AllShopsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'allShopsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$allShopsHash();

  @$internal
  @override
  $StreamProviderElement<List<ShopAggregate>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<ShopAggregate>> create(Ref ref) {
    return allShops(ref);
  }
}

String _$allShopsHash() => r'5b2e8420aa790e4ce0c6464293bfd2a46acd7a21';

@ProviderFor(shopDetail)
final shopDetailProvider = ShopDetailFamily._();

final class ShopDetailProvider
    extends
        $FunctionalProvider<
          AsyncValue<ShopAggregate?>,
          ShopAggregate?,
          Stream<ShopAggregate?>
        >
    with $FutureModifier<ShopAggregate?>, $StreamProvider<ShopAggregate?> {
  ShopDetailProvider._({
    required ShopDetailFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'shopDetailProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$shopDetailHash();

  @override
  String toString() {
    return r'shopDetailProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<ShopAggregate?> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<ShopAggregate?> create(Ref ref) {
    final argument = this.argument as String;
    return shopDetail(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ShopDetailProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$shopDetailHash() => r'98eabf00eac005df2b079be0d46727a04a9982f9';

final class ShopDetailFamily extends $Family
    with $FunctionalFamilyOverride<Stream<ShopAggregate?>, String> {
  ShopDetailFamily._()
    : super(
        retry: null,
        name: r'shopDetailProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ShopDetailProvider call(String shopId) =>
      ShopDetailProvider._(argument: shopId, from: this);

  @override
  String toString() => r'shopDetailProvider';
}

@ProviderFor(allCollections)
final allCollectionsProvider = AllCollectionsProvider._();

final class AllCollectionsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<TasteCollection>>,
          List<TasteCollection>,
          Stream<List<TasteCollection>>
        >
    with
        $FutureModifier<List<TasteCollection>>,
        $StreamProvider<List<TasteCollection>> {
  AllCollectionsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'allCollectionsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$allCollectionsHash();

  @$internal
  @override
  $StreamProviderElement<List<TasteCollection>> $createElement(
    $ProviderPointer pointer,
  ) => $StreamProviderElement(pointer);

  @override
  Stream<List<TasteCollection>> create(Ref ref) {
    return allCollections(ref);
  }
}

String _$allCollectionsHash() => r'f2b3b1267762d9642a198298b6822477f3d57618';
