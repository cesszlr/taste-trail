import 'dart:convert';

import 'package:drift/drift.dart';

import 'shop_status.dart';

class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) {
    if (fromDb.isEmpty) return const <String>[];
    final dynamic decoded = jsonDecode(fromDb);
    if (decoded is List) {
      return decoded.map((dynamic e) => e.toString()).toList(growable: false);
    }
    return const <String>[];
  }

  @override
  String toSql(List<String> value) => jsonEncode(value);
}

class ShopStatusConverter extends TypeConverter<ShopStatus, String> {
  const ShopStatusConverter();

  @override
  ShopStatus fromSql(String fromDb) => ShopStatus.fromStorageKey(fromDb);

  @override
  String toSql(ShopStatus value) => value.storageKey;
}

class Shops extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get area => text().withDefault(const Constant(''))();
  TextColumn get category => text().withDefault(const Constant(''))();
  IntColumn get price => integer().nullable()();
  TextColumn get status => text().map(const ShopStatusConverter())();

  // Geo fields fixed to GCJ-02 for AMap map-pinning & deduplication.
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  TextColumn get coordSystem => text().withDefault(const Constant('GCJ-02'))();
  TextColumn get poiId => text().nullable()();
  TextColumn get address => text().nullable()();

  TextColumn get mustOrder =>
      text().map(const StringListConverter()).withDefault(const Constant('[]'))();
  TextColumn get avoid =>
      text().map(const StringListConverter()).withDefault(const Constant('[]'))();
  TextColumn get tags =>
      text().map(const StringListConverter()).withDefault(const Constant('[]'))();
  TextColumn get note => text().withDefault(const Constant(''))();

  IntColumn get visits => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastVisitedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get updatedBy => text().withDefault(const Constant('我'))();
  TextColumn get syncStatus => text().withDefault(const Constant('local'))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class Collections extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get isWiki => boolean().withDefault(const Constant(false))();
  TextColumn get inviteCode => text().nullable()();
  TextColumn get members =>
      text().map(const StringListConverter()).withDefault(const Constant('["我"]'))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get syncStatus => text().withDefault(const Constant('local'))();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class ShopCollections extends Table {
  TextColumn get shopId => text().references(Shops, #id)();
  TextColumn get collectionId => text().references(Collections, #id)();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{shopId, collectionId};
}

class CheckinLogs extends Table {
  TextColumn get id => text()();
  TextColumn get shopId => text().references(Shops, #id)();
  DateTimeColumn get visitedAt => dateTime()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get author => text().withDefault(const Constant('我'))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class ShopPhotos extends Table {
  TextColumn get id => text()();
  TextColumn get shopId => text().references(Shops, #id)();
  TextColumn get uri => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
