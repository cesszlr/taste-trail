import '../../../core/database/app_database.dart';

class TasteCollection {
  const TasteCollection({
    required this.id,
    required this.name,
    required this.isWiki,
    this.inviteCode,
    required this.members,
  });

  factory TasteCollection.fromRow(Collection row) {
    return TasteCollection(
      id: row.id,
      name: row.name,
      isWiki: row.isWiki,
      inviteCode: row.inviteCode,
      members: row.members,
    );
  }

  final String id;
  final String name;
  final bool isWiki;
  final String? inviteCode;
  final List<String> members;
}

class ShopAggregate {
  const ShopAggregate({
    required this.shop,
    required this.collections,
    required this.logs,
    required this.photos,
  });

  final Shop shop;
  final List<TasteCollection> collections;
  final List<CheckinLog> logs;
  final List<ShopPhoto> photos;

  String? get coverPhotoUri => photos.isNotEmpty ? photos.first.uri : null;

  int daysSinceAnchor([DateTime? now]) {
    final DateTime current = now ?? DateTime.now();
    final DateTime base = shop.lastVisitedAt ?? shop.createdAt;
    final int diff = current.difference(base).inDays;
    return diff < 0 ? 0 : diff;
  }
}
