import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/database_provider.dart';
import '../domain/shop_aggregate.dart';
import 'shop_repository.dart';

part 'shop_repository_provider.g.dart';

@Riverpod(keepAlive: true)
ShopRepository shopRepository(Ref ref) {
  return DriftShopRepository(ref.watch(appDatabaseProvider));
}

@riverpod
Stream<List<ShopAggregate>> allShops(Ref ref) {
  return ref.watch(shopRepositoryProvider).watchAllShops();
}

@riverpod
Stream<ShopAggregate?> shopDetail(Ref ref, String shopId) {
  return ref.watch(shopRepositoryProvider).watchShopById(shopId);
}

@riverpod
Stream<List<TasteCollection>> allCollections(Ref ref) {
  return ref.watch(shopRepositoryProvider).watchCollections();
}
