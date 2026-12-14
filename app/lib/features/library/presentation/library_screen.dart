import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/database/shop_status.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../data/shop_repository_provider.dart';
import '../domain/shop_aggregate.dart';

enum _LibrarySort { recent, stalest, cheapest }

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  static const List<String> _scenarioChips = <String>[
    '降温喝热汤',
    '40天没去的老店',
    '和阿宁约饭',
  ];

  static const List<(String, ShopStatus?)> _statusTabs = <(String, ShopStatus?)>[
    ('全部', null),
    ('必二刷', ShopStatus.mustRevisit),
    ('顺路', ShopStatus.casual),
    ('想去', ShopStatus.wishlist),
    ('已拔草', ShopStatus.avoided),
  ];

  String _selectedCollectionId = 'all';
  ShopStatus? _statusFilter;
  _LibrarySort _sort = _LibrarySort.recent;

  void _cycleSort() {
    setState(() {
      _sort = switch (_sort) {
        _LibrarySort.recent => _LibrarySort.stalest,
        _LibrarySort.stalest => _LibrarySort.cheapest,
        _LibrarySort.cheapest => _LibrarySort.recent,
      };
    });
  }

  String get _sortLabel => switch (_sort) {
        _LibrarySort.recent => '按最近打卡',
        _LibrarySort.stalest => '最久未去',
        _LibrarySort.cheapest => '人均从低到高',
      };

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final AsyncValue<List<ShopAggregate>> shopsAsync =
        ref.watch(allShopsProvider);
    final List<TasteCollection> collections =
        ref.watch(allCollectionsProvider).value ?? const <TasteCollection>[];

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        child: shopsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (Object err, _) => Center(child: Text('加载失败：$err')),
          data: (List<ShopAggregate> shops) {
            final int checkedInCount = shops
                .where((ShopAggregate s) => s.shop.status.isCheckedIn)
                .length;
            final int wishlistCount = shops
                .where(
                  (ShopAggregate s) => s.shop.status == ShopStatus.wishlist,
                )
                .length;

            final List<ShopAggregate> filtered = shops.where((ShopAggregate agg) {
              final bool okCol = _selectedCollectionId == 'all' ||
                  agg.collections.any(
                    (TasteCollection col) => col.id == _selectedCollectionId,
                  );
              final bool okStatus =
                  _statusFilter == null || agg.shop.status == _statusFilter;
              return okCol && okStatus;
            }).toList();

            filtered.sort((ShopAggregate a, ShopAggregate b) {
              return switch (_sort) {
                _LibrarySort.recent =>
                  b.shop.updatedAt.compareTo(a.shop.updatedAt),
                _LibrarySort.stalest =>
                  b.daysSinceAnchor().compareTo(a.daysSinceAnchor()),
                _LibrarySort.cheapest =>
                  (a.shop.price ?? 9999).compareTo(b.shop.price ?? 9999),
              };
            });

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.asset(
                            c.iconAsset,
                            width: 32,
                            height: 32,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '味迹',
                              style: TasteTrailTypography.serif(
                                color: c.textPrimary,
                                fontSize: 21,
                                height: 1.1,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '已沉淀 $checkedInCount 家 · 想去 $wishlistCount 家',
                              style: TextStyle(fontSize: 11, color: c.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                    TasteChip(
                      label: _sortLabel,
                      onTap: _cycleSort,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      fontSize: 11,
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                TasteCard(
                  onTap: () => context.go('/decide'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            '今天这顿吃什么？',
                            style: TasteTrailTypography.serif(
                              color: c.textPrimary,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            '优先捞熟店',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: c.brandPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: c.bgElevated,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Text(
                          '“想吃点热乎的、不辣、人均 60 以内…”',
                          style: TextStyle(
                            fontSize: 12,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _scenarioChips.map((String chip) {
                          return TasteChip(
                            label: chip,
                            tone: TasteChipTone.softTint,
                            fontSize: 11,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            onTap: () => context.go('/decide'),
                          );
                        }).toList(growable: false),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 11),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: <Widget>[
                      TasteChip(
                        label: '全部食迹',
                        selected: _selectedCollectionId == 'all',
                        tone: TasteChipTone.solidPrimary,
                        onTap: () =>
                            setState(() => _selectedCollectionId = 'all'),
                      ),
                      ...collections.map((TasteCollection col) {
                        final String label = col.members.length > 1
                            ? '${col.name} (${col.members.length}人)'
                            : col.name;
                        return Padding(
                          padding: const EdgeInsets.only(left: 7),
                          child: TasteChip(
                            label: label,
                            selected: _selectedCollectionId == col.id,
                            tone: TasteChipTone.solidPrimary,
                            onTap: () => setState(
                              () => _selectedCollectionId = col.id,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _statusTabs.map(((String, ShopStatus?) tab) {
                      final bool active = _statusFilter == tab.$2;
                      return Padding(
                        padding: EdgeInsets.only(
                          left: tab.$2 == null ? 2 : 14,
                        ),
                        child: GestureDetector(
                          onTap: () => setState(() => _statusFilter = tab.$2),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  color: active
                                      ? c.brandPrimary
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                            ),
                            child: Text(
                              tab.$1,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight:
                                    active ? FontWeight.w700 : FontWeight.w500,
                                color: active ? c.textPrimary : c.textMuted,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(growable: false),
                  ),
                ),
                const SizedBox(height: 12),
                if (filtered.isEmpty)
                  TasteCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: <Widget>[
                        Text(
                          '当前筛选暂无店铺',
                          style: TextStyle(fontSize: 13, color: c.textMuted),
                        ),
                        const SizedBox(height: 10),
                        TasteButton(
                          label: '查看全部店铺',
                          variant: TasteButtonVariant.tinted,
                          height: 34,
                          onTap: () => setState(() {
                            _selectedCollectionId = 'all';
                            _statusFilter = null;
                          }),
                        ),
                      ],
                    ),
                  )
                else
                  ...filtered.map(
                    (ShopAggregate agg) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ShopSummaryCard(
                        aggregate: agg,
                        onTap: () => context.push('/shop/${agg.shop.id}'),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
