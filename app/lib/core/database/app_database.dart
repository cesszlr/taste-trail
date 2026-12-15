import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'shop_status.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: <Type>[
    Shops,
    Collections,
    ShopCollections,
    CheckinLogs,
    ShopPhotos,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'taste_trail_db'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.addColumn(shops, shops.tags);
      }
    },
  );

  /// Ensures the built-in personal collection (`col-private`) always exists,
  /// even in release builds where prototype demo data is not seeded.
  Future<void> ensureDefaultCollection({DateTime? now}) async {
    final DateTime anchor = now ?? DateTime.now();
    await into(collections).insert(
      CollectionsCompanion.insert(
        id: 'col-private',
        name: '我的私藏',
        isWiki: const Value<bool>(false),
        members: const Value<List<String>>(<String>['我']),
        createdAt: anchor,
        updatedAt: anchor,
      ),
      mode: InsertMode.insertOrIgnore,
    );
  }

  /// Seeds initial collections and prototype sample shops on first launch
  /// (intended for debug builds and automated tests only).
  Future<void> seedIfEmpty({DateTime? now}) async {
    final int count = await (select(shops)..limit(1)).get().then((List<Shop> r) => r.length);
    if (count > 0) return;

    final DateTime anchor = now ?? DateTime.now();

    await transaction(() async {
      await batch((Batch b) {
        b.insertAll(
          collections,
          <CollectionsCompanion>[
          CollectionsCompanion.insert(
            id: 'col-private',
            name: '我的私藏',
            isWiki: const Value<bool>(false),
            members: const Value<List<String>>(<String>['我']),
            createdAt: anchor.subtract(const Duration(days: 90)),
            updatedAt: anchor.subtract(const Duration(days: 1)),
          ),
          CollectionsCompanion.insert(
            id: 'col-weekend',
            name: '和阿宁的周末饭局',
            isWiki: const Value<bool>(true),
            inviteCode: const Value<String>('TT-WEEKEND-82'),
            members: const Value<List<String>>(<String>['我', '阿宁']),
            createdAt: anchor.subtract(const Duration(days: 80)),
            updatedAt: anchor.subtract(const Duration(days: 2)),
          ),
          CollectionsCompanion.insert(
            id: 'col-lunch',
            name: '公司附近午饭',
            isWiki: const Value<bool>(true),
            inviteCode: const Value<String>('TT-LUNCH-09'),
            members: const Value<List<String>>(<String>['我', '林舟', '小夏']),
            createdAt: anchor.subtract(const Duration(days: 70)),
            updatedAt: anchor.subtract(const Duration(days: 5)),
          ),
        ],
          mode: InsertMode.insertOrIgnore,
        );

        b.insertAll(shops, <ShopsCompanion>[
          ShopsCompanion.insert(
            id: 'shop-brisket',
            name: '阿婆老灶牛腩煲',
            area: const Value<String>('静安寺'),
            category: const Value<String>('粤菜砂锅'),
            price: const Value<int>(58),
            status: ShopStatus.mustRevisit,
            latitude: const Value<double>(31.22352),
            longitude: const Value<double>(121.44581),
            address: const Value<String>('静安区愚园路68号'),
            mustOrder: const Value<List<String>>(<String>['柱侯萝卜牛腩煲', '腊味煲仔饭']),
            avoid: const Value<List<String>>(<String>['冰镇芥兰（偏老）']),
            tags: const Value<List<String>>(<String>['热乎', '不辣', '性价比高']),
            note: const Value<String>('降温天必冲！牛腩炖到一抿就化，汤汁拌饭能干两碗。'),
            visits: const Value<int>(3),
            lastVisitedAt: Value<DateTime>(anchor.subtract(const Duration(days: 42))),
            createdAt: anchor.subtract(const Duration(days: 90)),
            updatedAt: anchor.subtract(const Duration(days: 2)),
            updatedBy: const Value<String>('阿宁 · 2天前更新了必点菜'),
          ),
          ShopsCompanion.insert(
            id: 'shop-hotpot',
            name: '老陈记潮汕鲜牛肉',
            area: const Value<String>('虹桥路'),
            category: const Value<String>('潮汕火锅'),
            price: const Value<int>(88),
            status: ShopStatus.mustRevisit,
            latitude: const Value<double>(31.19724),
            longitude: const Value<double>(121.42162),
            address: const Value<String>('长宁区虹桥路1438号'),
            mustOrder: const Value<List<String>>(<String>['吊龙', '胸口油', '手打生牛肉丸']),
            avoid: const Value<List<String>>(<String>['炸腐皮（吸油太腻）']),
            tags: const Value<List<String>>(<String>['热乎', '不辣', '聚餐适合', '需排队']),
            note: const Value<String>('清汤牛骨锅底很鲜，不辣星人救星，6 点半后要排队。'),
            visits: const Value<int>(4),
            lastVisitedAt: Value<DateTime>(anchor.subtract(const Duration(days: 65))),
            createdAt: anchor.subtract(const Duration(days: 120)),
            updatedAt: anchor.subtract(const Duration(days: 65)),
            updatedBy: const Value<String>('我 · 65天前更新'),
          ),
          ShopsCompanion.insert(
            id: 'shop-yakitori',
            name: '炭火屋·鸟金',
            area: const Value<String>('巨鹿路'),
            category: const Value<String>('日式烧鸟'),
            price: const Value<int>(135),
            status: ShopStatus.mustRevisit,
            latitude: const Value<double>(31.21942),
            longitude: const Value<double>(121.45485),
            address: const Value<String>('静安区巨鹿路758号'),
            mustOrder: const Value<List<String>>(<String>['提灯', '紫苏鸡肉棒', '炭烤鸡皮']),
            avoid: const Value<List<String>>(<String>['明太子西葫芦（偏咸）']),
            tags: const Value<List<String>>(<String>['适合约会', '深夜食堂']),
            note: const Value<String>('吧台看师傅炭烤很治愈，提灯爆浆完全不腥，记得提前订位。'),
            visits: const Value<int>(2),
            lastVisitedAt: Value<DateTime>(anchor.subtract(const Duration(days: 28))),
            createdAt: anchor.subtract(const Duration(days: 60)),
            updatedAt: anchor.subtract(const Duration(days: 27)),
            updatedBy: const Value<String>('阿宁 · 27天前更新'),
          ),
          ShopsCompanion.insert(
            id: 'shop-nanmen',
            name: '南门小馆',
            area: const Value<String>('襄阳南路'),
            category: const Value<String>('本帮家常'),
            price: const Value<int>(65),
            status: ShopStatus.wishlist,
            latitude: const Value<double>(31.21215),
            longitude: const Value<double>(121.45610),
            address: const Value<String>('徐汇区襄阳南路218号'),
            mustOrder: const Value<List<String>>(<String>['响油鳝丝', '草头圈子']),
            avoid: const Value<List<String>>(<String>[]),
            tags: const Value<List<String>>(<String>['聚餐适合']),
            note: const Value<String>('阿宁收藏的社区老牌本帮菜，听说响油鳝丝很绝，周末去试试。'),
            visits: const Value<int>(0),
            createdAt: anchor.subtract(const Duration(days: 6)),
            updatedAt: anchor.subtract(const Duration(days: 6)),
            updatedBy: const Value<String>('阿宁 · 6天前加入想去'),
          ),
          ShopsCompanion.insert(
            id: 'shop-croissant',
            name: '山雀烘焙所',
            area: const Value<String>('愚园路'),
            category: const Value<String>('社区咖啡'),
            price: const Value<int>(42),
            status: ShopStatus.casual,
            latitude: const Value<double>(31.22184),
            longitude: const Value<double>(121.43421),
            address: const Value<String>('长宁区愚园路1088号'),
            mustOrder: const Value<List<String>>(<String>['焦糖海盐可颂', 'Dirty']),
            avoid: const Value<List<String>>(<String>['抹茶巴斯克（偏甜）']),
            tags: const Value<List<String>>(<String>['一人食']),
            note: const Value<String>('周末下午顺路买个可颂配咖啡很舒服，堂食座位少。'),
            visits: const Value<int>(2),
            lastVisitedAt: Value<DateTime>(anchor.subtract(const Duration(days: 11))),
            createdAt: anchor.subtract(const Duration(days: 35)),
            updatedAt: anchor.subtract(const Duration(days: 11)),
            updatedBy: const Value<String>('我 · 11天前更新'),
          ),
          ShopsCompanion.insert(
            id: 'shop-fish',
            name: '渝味江湖·老坛酸菜鱼',
            area: const Value<String>('南京西路'),
            category: const Value<String>('川渝菜'),
            price: const Value<int>(76),
            status: ShopStatus.avoided,
            latitude: const Value<double>(31.22984),
            longitude: const Value<double>(121.45931),
            address: const Value<String>('静安区南京西路1601号'),
            mustOrder: const Value<List<String>>(<String>['红糖糍粑']),
            avoid: const Value<List<String>>(<String>['招牌酸菜鱼（偏腥油重）']),
            tags: const Value<List<String>>(<String>['需排队']),
            note: const Value<String>('营销太猛实际一般，吃完口很干，下次别被排队骗了。'),
            visits: const Value<int>(1),
            lastVisitedAt: Value<DateTime>(anchor.subtract(const Duration(days: 19))),
            createdAt: anchor.subtract(const Duration(days: 19)),
            updatedAt: anchor.subtract(const Duration(days: 19)),
            updatedBy: const Value<String>('林舟 · 19天前更新'),
          ),
        ]);

        b.insertAll(shopCollections, <ShopCollectionsCompanion>[
          ShopCollectionsCompanion.insert(shopId: 'shop-brisket', collectionId: 'col-private', updatedAt: anchor),
          ShopCollectionsCompanion.insert(shopId: 'shop-brisket', collectionId: 'col-weekend', updatedAt: anchor),
          ShopCollectionsCompanion.insert(shopId: 'shop-hotpot', collectionId: 'col-lunch', updatedAt: anchor),
          ShopCollectionsCompanion.insert(shopId: 'shop-hotpot', collectionId: 'col-weekend', updatedAt: anchor),
          ShopCollectionsCompanion.insert(shopId: 'shop-yakitori', collectionId: 'col-weekend', updatedAt: anchor),
          ShopCollectionsCompanion.insert(shopId: 'shop-nanmen', collectionId: 'col-weekend', updatedAt: anchor),
          ShopCollectionsCompanion.insert(shopId: 'shop-croissant', collectionId: 'col-private', updatedAt: anchor),
          ShopCollectionsCompanion.insert(shopId: 'shop-fish', collectionId: 'col-lunch', updatedAt: anchor),
        ]);

        b.insertAll(checkinLogs, <CheckinLogsCompanion>[
          CheckinLogsCompanion.insert(
            id: 'log-brisket-1',
            shopId: 'shop-brisket',
            visitedAt: anchor.subtract(const Duration(days: 42)),
            note: const Value<String>('降温夜和阿宁来吃，加了腊味煲仔饭，锅巴很香。'),
            author: const Value<String>('我'),
            createdAt: anchor.subtract(const Duration(days: 42)),
          ),
          CheckinLogsCompanion.insert(
            id: 'log-brisket-2',
            shopId: 'shop-brisket',
            visitedAt: anchor.subtract(const Duration(days: 80)),
            note: const Value<String>('牛腩依旧稳，冰镇芥兰偏老下次别点。'),
            author: const Value<String>('阿宁'),
            createdAt: anchor.subtract(const Duration(days: 80)),
          ),
          CheckinLogsCompanion.insert(
            id: 'log-hotpot-1',
            shopId: 'shop-hotpot',
            visitedAt: anchor.subtract(const Duration(days: 65)),
            note: const Value<String>('四刷，吊龙涮 8 秒最嫩，沙茶酱多加蒜蓉。'),
            author: const Value<String>('我'),
            createdAt: anchor.subtract(const Duration(days: 65)),
          ),
          CheckinLogsCompanion.insert(
            id: 'log-yakitori-1',
            shopId: 'shop-yakitori',
            visitedAt: anchor.subtract(const Duration(days: 28)),
            note: const Value<String>('坐吧台位氛围最好，紫苏鸡肉棒配生蛋液绝配。'),
            author: const Value<String>('阿宁'),
            createdAt: anchor.subtract(const Duration(days: 28)),
          ),
          CheckinLogsCompanion.insert(
            id: 'log-croissant-1',
            shopId: 'shop-croissant',
            visitedAt: anchor.subtract(const Duration(days: 11)),
            note: const Value<String>('下午顺路外带，刚出炉的可颂酥脆。'),
            author: const Value<String>('我'),
            createdAt: anchor.subtract(const Duration(days: 11)),
          ),
          CheckinLogsCompanion.insert(
            id: 'log-fish-1',
            shopId: 'shop-fish',
            visitedAt: anchor.subtract(const Duration(days: 19)),
            note: const Value<String>('部门聚餐拔草，决策引擎已自动屏蔽。'),
            author: const Value<String>('林舟'),
            createdAt: anchor.subtract(const Duration(days: 19)),
          ),
        ]);

        b.insertAll(shopPhotos, <ShopPhotosCompanion>[
          ShopPhotosCompanion.insert(
            id: 'photo-brisket',
            shopId: 'shop-brisket',
            uri: 'assets/seed/brisket.jpg',
            createdAt: anchor,
          ),
          ShopPhotosCompanion.insert(
            id: 'photo-hotpot',
            shopId: 'shop-hotpot',
            uri: 'assets/seed/hotpot.jpg',
            createdAt: anchor,
          ),
          ShopPhotosCompanion.insert(
            id: 'photo-yakitori',
            shopId: 'shop-yakitori',
            uri: 'assets/seed/yakitori.jpg',
            createdAt: anchor,
          ),
          ShopPhotosCompanion.insert(
            id: 'photo-croissant',
            shopId: 'shop-croissant',
            uri: 'assets/seed/croissant.jpg',
            createdAt: anchor,
          ),
          ShopPhotosCompanion.insert(
            id: 'photo-fish',
            shopId: 'shop-fish',
            uri: 'assets/seed/fish.jpg',
            createdAt: anchor,
          ),
        ]);
      });
    });
  }
}
