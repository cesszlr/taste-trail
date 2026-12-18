import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_env.dart';
import '../../../core/database/shop_status.dart';
import '../../../core/lbs/amap_lbs_service.dart';
import '../../../core/lbs/geo_models.dart';
import '../../../core/lbs/lbs_provider.dart';
import '../../../core/map/amap_map_controller.dart';
import '../../../core/map/amap_map_models.dart';
import '../../../core/map/amap_native_map_view.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../library/data/shop_repository_provider.dart';
import '../../library/domain/shop_aggregate.dart';
import '../domain/shop_map_filter.dart';
import 'unmapped_shops_sheet.dart';

class ShopMapScreen extends ConsumerStatefulWidget {
  const ShopMapScreen({
    super.key,
    this.initialArgs = const ShopMapInitialArgs(),
    this.debugMapBuilder,
  });

  final ShopMapInitialArgs initialArgs;
  final AmapDebugMapBuilder? debugMapBuilder;

  @override
  ConsumerState<ShopMapScreen> createState() => _ShopMapScreenState();
}

class _ShopMapScreenState extends ConsumerState<ShopMapScreen> {
  static const List<(String, ShopStatus?)> _statusTabs =
      <(String, ShopStatus?)>[
        ('全部', null),
        ('心头好', ShopStatus.mustRevisit),
        ('可再去', ShopStatus.casual),
        ('想去', ShopStatus.wishlist),
        ('止于一刷', ShopStatus.triedOnce),
        ('不再去', ShopStatus.avoided),
      ];

  late String _selectedCollectionId;
  ShopStatus? _statusFilter;
  late String _searchQuery;

  AmapMapController? _mapController;
  bool _mapReady = false;
  bool _hasFittedInitialBounds = false;
  bool _locating = false;
  bool _syncingPageController = false;

  GcjPoint? _userLocation;
  String? _selectedShopId;
  String _lastMarkerSignature = '';

  PageController? _pageController;
  List<ShopAggregate> _latestMappedShops = const <ShopAggregate>[];

  @override
  void initState() {
    super.initState();
    _selectedCollectionId = widget.initialArgs.collectionId;
    _statusFilter = widget.initialArgs.statusFilter;
    _searchQuery = widget.initialArgs.searchQuery;
    _selectedShopId = widget.initialArgs.initialShopId;
    _fetchUserLocation(moveCamera: false);
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  Future<void> _fetchUserLocation({required bool moveCamera}) async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final LbsService lbs = ref.read(lbsServiceProvider);
      final GcjPoint? pos = await lbs.getCurrentPosition();
      if (!mounted) return;
      if (pos != null) {
        setState(() => _userLocation = pos);
        if (moveCamera) {
          await _mapController?.moveCamera(
            AmapCameraTarget(point: pos, zoom: 15.5, animated: true),
          );
        }
      } else if (moveCamera) {
        final LocationAccessStatus status = await lbs.getLocationAccessStatus();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == LocationAccessStatus.serviceDisabled
                  ? '系统定位服务未开启，请开启后重试'
                  : '未获取定位权限，请前往系统设置开启',
            ),
            action: SnackBarAction(
              label: '去设置',
              onPressed: () => lbs.openLocationSettings(),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  void _handleMapCreated(AmapMapController controller) {
    _mapController = controller;
  }

  void _handleMapReady() {
    _mapReady = true;
    _syncMarkersIfNeeded(_latestMappedShops, force: true);
    if (!_hasFittedInitialBounds) {
      _fitAllPoints(animated: false);
      _hasFittedInitialBounds = true;
    }
  }

  void _handleMarkerTap(String shopId) {
    final int idx = _latestMappedShops.indexWhere(
      (ShopAggregate s) => s.shop.id == shopId,
    );
    if (idx < 0) return;

    setState(() => _selectedShopId = shopId);
    _mapController?.selectMarker(shopId);

    final GcjPoint? pt = shopPointOf(_latestMappedShops[idx]);
    if (pt != null) {
      _mapController?.moveCamera(AmapCameraTarget(point: pt, animated: true));
    }

    _ensurePageControllerAt(idx);
  }

  void _handleMapTap() {
    if (_selectedShopId == null) return;
    setState(() => _selectedShopId = null);
    _mapController?.selectMarker(null);
  }

  void _ensurePageControllerAt(int index) {
    final PageController? existing = _pageController;
    if (existing == null || !existing.hasClients) {
      _pageController?.dispose();
      _pageController = PageController(
        initialPage: index,
        viewportFraction: 0.92,
      );
      return;
    }
    if (existing.page?.round() == index) return;
    _syncingPageController = true;
    existing
        .animateToPage(
          index,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
        )
        .whenComplete(() {
          _syncingPageController = false;
        });
  }

  void _handlePageChanged(int index) {
    if (_syncingPageController) return;
    if (index < 0 || index >= _latestMappedShops.length) return;
    final ShopAggregate agg = _latestMappedShops[index];
    if (agg.shop.id == _selectedShopId) return;

    setState(() => _selectedShopId = agg.shop.id);
    _mapController?.selectMarker(agg.shop.id);
    final GcjPoint? pt = shopPointOf(agg);
    if (pt != null) {
      _mapController?.moveCamera(AmapCameraTarget(point: pt, animated: true));
    }
  }

  Future<void> _fitAllPoints({bool animated = true}) async {
    final List<GcjPoint> points = <GcjPoint>[
      for (final ShopAggregate agg in _latestMappedShops) ?shopPointOf(agg),
      ?_userLocation,
    ];
    if (points.isEmpty) return;
    await _mapController?.fitBounds(points, padding: 72, animated: animated);
  }

  void _syncMarkersIfNeeded(
    List<ShopAggregate> mappedShops, {
    bool force = false,
  }) {
    final AmapMapController? controller = _mapController;
    if (controller == null || !_mapReady) return;

    final String signature = mappedShops
        .map(
          (ShopAggregate a) =>
              '${a.shop.id}:${a.shop.status.storageKey}:${a.shop.latitude}:${a.shop.longitude}',
        )
        .join('|');
    if (!force && signature == _lastMarkerSignature) return;
    _lastMarkerSignature = signature;

    final List<AmapMarkerItem> items = <AmapMarkerItem>[];
    for (final ShopAggregate agg in mappedShops) {
      final GcjPoint? pt = shopPointOf(agg);
      if (pt == null) continue;
      items.add(
        AmapMarkerItem(
          id: agg.shop.id,
          name: agg.shop.name,
          point: pt,
          status: agg.shop.status,
          selected: agg.shop.id == _selectedShopId,
        ),
      );
    }
    controller.setMarkers(items, selectedId: _selectedShopId);
  }

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final List<ShopAggregate> allShops =
        ref.watch(allShopsProvider).value ?? const <ShopAggregate>[];
    final List<TasteCollection> collections =
        ref.watch(allCollectionsProvider).value ?? const <TasteCollection>[];

    final String activeCollectionId =
        _selectedCollectionId == 'all' ||
                collections.any(
                  (TasteCollection col) => col.id == _selectedCollectionId,
                )
            ? _selectedCollectionId
            : 'all';

    final ShopMapFilterResult filterResult = filterShopsForMap(
      allShops,
      collectionId: activeCollectionId,
      statusFilter: _statusFilter,
      searchQuery: _searchQuery,
      userLocation: _userLocation,
    );
    _latestMappedShops = filterResult.mappedShops;

    // Clear selection if filtered out.
    final int selectedIndex = _selectedShopId == null
        ? -1
        : filterResult.mappedShops.indexWhere(
            (ShopAggregate a) => a.shop.id == _selectedShopId,
          );
    if (_selectedShopId != null && selectedIndex < 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _selectedShopId = null);
        _mapController?.selectMarker(null);
      });
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _syncMarkersIfNeeded(filterResult.mappedShops);
    });

    final GcjPoint? initialCenter = filterResult.mappedShops.isNotEmpty
        ? shopPointOf(filterResult.mappedShops.first)
        : _userLocation;
    final bool hasPreviewCard = selectedIndex >= 0;

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: Stack(
        children: <Widget>[
          Positioned.fill(
            child: AmapNativeMapView(
              apiKey: AppEnv.amapNativeMapKey,
              isDark: c.isDark,
              showMyLocation: true,
              initialCenter: initialCenter,
              onMapCreated: _handleMapCreated,
              onMapReady: _handleMapReady,
              onMarkerTap: _handleMarkerTap,
              onMapTap: _handleMapTap,
              debugMapBuilder: widget.debugMapBuilder,
            ),
          ),

          // Top floating bar: semi-transparent backdrop + back, stats, unmapped badge, collection & status chips
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: DecoratedBox(
              key: const Key('shop_map_top_backdrop'),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    c.bgCanvas.withValues(alpha: c.isDark ? 0.88 : 0.92),
                    c.bgCanvas.withValues(alpha: c.isDark ? 0.78 : 0.82),
                  ],
                ),
                border: Border(
                  bottom: BorderSide(
                    color: c.borderSubtle.withValues(alpha: 0.75),
                  ),
                ),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: c.textPrimary.withValues(
                      alpha: c.isDark ? 0.18 : 0.06,
                    ),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TasteTrailSpacing.md,
                    TasteTrailSpacing.sm,
                    TasteTrailSpacing.md,
                    TasteTrailSpacing.sm,
                  ),
                  child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        _MapCircleIconButton(
                          key: const Key('shop_map_back_btn'),
                          icon: Icons.arrow_back_rounded,
                          tooltip: '返回',
                          onTap: () => context.pop(),
                        ),
                        const SizedBox(width: TasteTrailSpacing.sm),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: TasteTrailSpacing.md,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: c.bgSurface.withValues(alpha: 0.94),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: c.borderSubtle),
                              boxShadow: c.isDark
                                  ? null
                                  : <BoxShadow>[
                                      BoxShadow(
                                        color: c.textPrimary.withValues(
                                          alpha: 0.08,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                            ),
                            child: Row(
                              children: <Widget>[
                                Text(
                                  '食迹地图',
                                  style: TasteTrailTypography.serif(
                                    color: c.textPrimary,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(width: TasteTrailSpacing.sm),
                                Text(
                                  '${filterResult.mappedShops.length} 家在图',
                                  key: const Key('shop_map_count_label'),
                                  style: TasteTrailTypography.mono(
                                    color: c.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                                const Spacer(),
                                if (filterResult.unmappedShops.isNotEmpty)
                                  GestureDetector(
                                    key: const Key('shop_map_unmapped_pill'),
                                    onTap: () => showUnmappedShopsSheet(
                                      context,
                                      shops: filterResult.unmappedShops,
                                      onOpenShop: (String id) =>
                                          context.push('/shop/$id'),
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.brandTint,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        '${filterResult.unmappedShops.length} 家无坐标',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: c.brandTextOnTint,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: TasteTrailSpacing.sm),
                    // Collection filter bar
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: <Widget>[
                          TasteChip(
                            label: '全部食迹',
                            selected: activeCollectionId == 'all',
                            tone: TasteChipTone.solidPrimary,
                            onTap: () => setState(() {
                              _selectedCollectionId = 'all';
                              _hasFittedInitialBounds = false;
                            }),
                          ),
                          ...collections.map(
                            (TasteCollection col) => Padding(
                              padding: const EdgeInsets.only(
                                left: TasteTrailSpacing.xs,
                              ),
                              child: TasteChip(
                                label: col.members.length > 1
                                    ? '${col.name} · ${col.members.length}人'
                                    : col.name,
                                selected: activeCollectionId == col.id,
                                tone: TasteChipTone.solidPrimary,
                                onTap: () => setState(() {
                                  _selectedCollectionId = col.id;
                                  _hasFittedInitialBounds = false;
                                }),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: TasteTrailSpacing.xs),
                    // Four-state status filter bar
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _statusTabs.map(((String, ShopStatus?) tab) {
                          final bool active = _statusFilter == tab.$2;
                          return Padding(
                            padding: const EdgeInsets.only(
                              right: TasteTrailSpacing.xs,
                            ),
                            child: TasteChip(
                              key: Key('map_status_${tab.$2?.storageKey ?? 'all'}'),
                              label: tab.$1,
                              selected: active,
                              tone: TasteChipTone.tinted,
                              onTap: () => setState(() {
                                _statusFilter = tab.$2;
                                _hasFittedInitialBounds = false;
                              }),
                            ),
                          );
                        }).toList(growable: false),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ),
          ),

          // Right-side floating controls: locate me & fit all bounds
          AnimatedPositioned(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            right: TasteTrailSpacing.md,
            bottom: hasPreviewCard ? 236 : 32,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _MapCircleIconButton(
                    key: const Key('shop_map_locate_btn'),
                    icon: _locating
                        ? Icons.gps_not_fixed_rounded
                        : Icons.my_location_rounded,
                    tooltip: '回到我的位置',
                    onTap: () => _fetchUserLocation(moveCamera: true),
                  ),
                  const SizedBox(height: TasteTrailSpacing.sm),
                  _MapCircleIconButton(
                    key: const Key('shop_map_fit_all_btn'),
                    icon: Icons.fit_screen_rounded,
                    tooltip: '全览所有店铺',
                    onTap: () => _fitAllPoints(animated: true),
                  ),
                ],
              ),
            ),
          ),

          // Empty state banner when no mapped shops match current filters
          if (filterResult.mappedShops.isEmpty)
            Positioned(
              left: TasteTrailSpacing.lg,
              right: TasteTrailSpacing.lg,
              bottom: 32,
              child: SafeArea(
                top: false,
                child: TasteCard(
                  padding: const EdgeInsets.all(TasteTrailSpacing.md),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.location_off_outlined,
                        color: c.textMuted,
                        size: 20,
                      ),
                      const SizedBox(width: TasteTrailSpacing.sm),
                      Expanded(
                        child: Text(
                          filterResult.unmappedShops.isNotEmpty
                              ? '当前筛选的 ${filterResult.unmappedShops.length} 家店均暂无坐标，可点击顶部提示补充位置'
                              : '当前筛选暂无可标点店铺',
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Bottom swipeable shop preview card (reuses ShopSummaryCard)
          if (hasPreviewCard)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: TasteTrailSpacing.md),
                  child: SizedBox(
                    height: 212,
                    child: PageView.builder(
                      key: const Key('shop_map_preview_pager'),
                      controller: _pageController ??= PageController(
                        initialPage: selectedIndex,
                        viewportFraction: 0.92,
                      ),
                      itemCount: filterResult.mappedShops.length,
                      onPageChanged: _handlePageChanged,
                      itemBuilder: (BuildContext ctx, int index) {
                        final ShopAggregate agg =
                            filterResult.mappedShops[index];
                        final GcjPoint? pt = shopPointOf(agg);
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: SingleChildScrollView(
                              physics: const NeverScrollableScrollPhysics(),
                              child: ShopSummaryCard(
                                key: Key('shop_map_card_${agg.shop.id}'),
                                aggregate: agg,
                                distanceLabel: filterResult.distanceLabelFor(
                                  agg.shop.id,
                                ),
                                onTap: () => context.push('/shop/${agg.shop.id}'),
                                footerTrailing: pt == null
                                    ? null
                                    : GestureDetector(
                                        key: Key('shop_map_nav_${agg.shop.id}'),
                                        onTap: () => ExternalMapLauncher
                                            .openAmapNavigation(
                                          name: agg.shop.name,
                                          point: pt,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: c.brandCta,
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                          ),
                                          child: const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: <Widget>[
                                              Icon(
                                                Icons.navigation_rounded,
                                                size: 12,
                                                color: Colors.white,
                                              ),
                                              SizedBox(width: 4),
                                              Text(
                                                '高德导航',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MapCircleIconButton extends StatelessWidget {
  const _MapCircleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: c.bgSurface.withValues(alpha: 0.94),
              shape: BoxShape.circle,
              border: Border.all(color: c.borderSubtle),
              boxShadow: c.isDark
                  ? null
                  : <BoxShadow>[
                      BoxShadow(
                        color: c.textPrimary.withValues(alpha: 0.1),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
            ),
            child: Icon(icon, size: 20, color: c.textPrimary),
          ),
        ),
      ),
    );
  }
}
