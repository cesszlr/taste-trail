import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/lbs/amap_lbs_service.dart';
import '../../../core/llm/decision_query.dart';
import '../../../core/llm/llm_intent_parser.dart';
import '../../../core/llm/llm_provider.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../library/data/shop_repository_provider.dart';
import '../../library/domain/shop_aggregate.dart';
import '../domain/decision_engine.dart';
import 'decide_preset_provider.dart';

class DecideScreen extends ConsumerStatefulWidget {
  const DecideScreen({super.key});

  @override
  ConsumerState<DecideScreen> createState() => _DecideScreenState();
}

class _DecideScreenState extends ConsumerState<DecideScreen> {
  static const List<String> _quickChips = <String>[
    '热乎',
    '不辣',
    '¥60内',
    '2人',
    '30天+未去',
  ];

  final TextEditingController _queryController = TextEditingController();
  final Random _random = Random();
  final Set<String> _activeChips = <String>{'热乎', '不辣', '¥60内'};

  String? _selectedCollectionId;
  DecisionQuery? _llmParsedQuery;
  String? _llmNotice;
  bool _parsing = false;
  bool _previewZeroMatch = false;
  int _pickedIdx = 0;
  bool _isDrawing = false;
  bool _blindBoxLocked = false;
  Timer? _drawTimer;

  @override
  void initState() {
    super.initState();
    final DecidePreset? initialPreset =
        ref.read(decidePresetControllerProvider);
    if (initialPreset != null) {
      _applyPreset(initialPreset);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(decidePresetControllerProvider.notifier).clear();
        }
      });
    }
  }

  @override
  void dispose() {
    _drawTimer?.cancel();
    _queryController.dispose();
    super.dispose();
  }

  void _applyPreset(DecidePreset preset) {
    _previewZeroMatch = false;
    _llmParsedQuery = null;
    _llmNotice = null;
    _blindBoxLocked = false;
    _pickedIdx = 0;

    if (preset.clearCollection) {
      _selectedCollectionId = null;
    } else if (preset.collectionId != null) {
      _selectedCollectionId = preset.collectionId;
    }

    if (preset.chips.isNotEmpty) {
      _activeChips
        ..clear()
        ..addAll(preset.chips);
    }
    if (preset.queryText != null) {
      _queryController.text = preset.queryText!;
    }
  }

  Future<void> _runLlmParse() async {
    final String text = _queryController.text.trim();
    if (text.isEmpty || _parsing) return;
    setState(() {
      _parsing = true;
      _llmNotice = null;
      _previewZeroMatch = false;
      _blindBoxLocked = false;
    });
    try {
      final DecisionQuery parsed = await ref
          .read(intentParserServiceProvider)
          .parse(text, activeChips: _activeChips.toList(growable: false));
      if (!mounted) return;
      setState(() {
        _llmParsedQuery = parsed;
        _pickedIdx = 0;
        if (parsed.usedLocalFallback) {
          _llmNotice = '已按本地规则筛选';
        }
      });
    } on IntentParseException catch (e) {
      if (!mounted) return;
      setState(() => _llmNotice = e.message);
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  void _spinBlindBox(int candidateCount) {
    if (candidateCount <= 0 || _isDrawing) return;
    _drawTimer?.cancel();

    if (candidateCount == 1) {
      setState(() {
        _pickedIdx = 0;
        _blindBoxLocked = true;
      });
      return;
    }

    final int current = _pickedIdx % candidateCount;
    int target = _random.nextInt(candidateCount);
    if (target == current) {
      target = (current + 1 + _random.nextInt(candidateCount - 1)) %
          candidateCount;
    }

    int tick = 0;
    const int totalTicks = 4;
    setState(() {
      _isDrawing = true;
      _blindBoxLocked = false;
    });

    _drawTimer = Timer.periodic(const Duration(milliseconds: 70), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      tick++;
      if (tick >= totalTicks) {
        timer.cancel();
        setState(() {
          _pickedIdx = target;
          _isDrawing = false;
          _blindBoxLocked = true;
        });
      } else {
        setState(() {
          _pickedIdx = (_pickedIdx + 1) % candidateCount;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<DecidePreset?>(decidePresetControllerProvider, (
      DecidePreset? prev,
      DecidePreset? next,
    ) {
      if (next == null) return;
      setState(() => _applyPreset(next));
      Future<void>.microtask(() {
        if (mounted) {
          ref.read(decidePresetControllerProvider.notifier).clear();
        }
      });
    });

    final TasteTrailColors c = context.ttColors;
    final List<ShopAggregate> shops =
        ref.watch(allShopsProvider).value ?? const <ShopAggregate>[];
    final List<TasteCollection> collections =
        ref.watch(allCollectionsProvider).value ?? const <TasteCollection>[];

    final DecisionQuery effectiveQuery = _previewZeroMatch
        ? const DecisionQuery(
            categories: <String>['云南野生菌火锅'],
            suggestedDirections: <String>['云南菌菇', '贵州酸汤小馆'],
          )
        : (_llmParsedQuery ?? const DecisionQuery())
            .mergeWithChips(_activeChips.toList(growable: false));

    final String? activeCollectionId =
        _selectedCollectionId == null ||
                collections.any(
                  (TasteCollection col) => col.id == _selectedCollectionId,
                )
            ? _selectedCollectionId
            : null;

    final DecisionResult result = DecisionEngine.recommend(
      allShops: shops,
      query: effectiveQuery,
      collectionId: activeCollectionId,
    );

    final List<DecisionCandidate> candidates = result.candidates;
    final DecisionCandidate? selected = candidates.isEmpty
        ? null
        : candidates[_pickedIdx % candidates.length];

    return Scaffold(
      backgroundColor: c.bgCanvas,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            TasteTrailSpacing.lg,
            TasteTrailSpacing.md,
            TasteTrailSpacing.lg,
            TasteTrailSpacing.xxl,
          ),
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  '今天吃什么',
                  style: TasteTrailTypography.serif(
                    color: c.textPrimary,
                    fontSize: 24,
                  ),
                ),
                if (kDebugMode)
                  TasteChip(
                    label: _previewZeroMatch ? '切回熟店召回' : '预览 0 匹配兜底',
                    selected: _previewZeroMatch,
                    fontSize: 12,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    onTap: () => setState(() {
                      _previewZeroMatch = !_previewZeroMatch;
                      _blindBoxLocked = false;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: TasteTrailSpacing.sm),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <Widget>[
                  _ScopePill(
                    label: '全部集合',
                    active: activeCollectionId == null,
                    onTap: () => setState(() {
                      _selectedCollectionId = null;
                      _blindBoxLocked = false;
                    }),
                  ),
                  ...collections.map(
                    (TasteCollection col) => Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _ScopePill(
                        label: col.name,
                        active: activeCollectionId == col.id,
                        onTap: () => setState(() {
                          _selectedCollectionId = col.id;
                          _blindBoxLocked = false;
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: TasteTrailSpacing.md),
            TasteCard(
              padding: const EdgeInsets.all(TasteTrailSpacing.md),
              borderRadius: TasteTrailSpacing.radiusMd,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: TasteTextField(
                          key: const Key('decide_query_input'),
                          controller: _queryController,
                          hintText: '想吃点热乎的、不辣、人均 60 以内',
                          onSubmitted: (_) => _runLlmParse(),
                        ),
                      ),
                      const SizedBox(width: TasteTrailSpacing.sm),
                      TasteButton(
                        key: const Key('decide_parse_button'),
                        label: _parsing ? '解析中' : '解析',
                        height: 40,
                        borderRadius: TasteTrailSpacing.radiusSm,
                        fontSize: 13,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        onTap: _parsing ? null : _runLlmParse,
                      ),
                    ],
                  ),
                  if (_llmNotice != null) ...<Widget>[
                    const SizedBox(height: TasteTrailSpacing.sm),
                    Text(
                      _llmNotice!,
                      style: TextStyle(fontSize: 12, color: c.brandSecondary),
                    ),
                  ],
                  const SizedBox(height: TasteTrailSpacing.sm),
                  Wrap(
                    spacing: TasteTrailSpacing.sm,
                    runSpacing: TasteTrailSpacing.sm,
                    children: _quickChips.map((String tag) {
                      final bool active = _activeChips.contains(tag);
                      return TasteChip(
                        label: tag,
                        selected: active,
                        fontSize: 12,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        onTap: () {
                          setState(() {
                            _previewZeroMatch = false;
                            _blindBoxLocked = false;
                            if (active) {
                              _activeChips.remove(tag);
                            } else {
                              _activeChips.add(tag);
                            }
                            _pickedIdx = 0;
                          });
                        },
                      );
                    }).toList(growable: false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: TasteTrailSpacing.md),
            if (selected != null) ...<Widget>[
              TasteCard(
                highlighted: true,
                borderRadius: TasteTrailSpacing.radiusLg,
                padding: const EdgeInsets.all(TasteTrailSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Expanded(
                          child: Wrap(
                            spacing: TasteTrailSpacing.sm,
                            runSpacing: TasteTrailSpacing.xs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                '熟店召回 · ${candidates.length} 选 1 对比',
                                style: TasteTrailTypography.serif(
                                  color: c.brandPrimary,
                                  fontSize: 16,
                                ),
                              ),
                              AnimatedSwitcher(
                                duration: TasteTrailMotion.resolve(
                                  context,
                                  TasteTrailMotion.normal,
                                ),
                                switchInCurve: TasteTrailMotion.easeOut,
                                switchOutCurve: TasteTrailMotion.easeOut,
                                transitionBuilder: (
                                  Widget child,
                                  Animation<double> animation,
                                ) {
                                  return FadeTransition(
                                    opacity: animation,
                                    child: ScaleTransition(
                                      scale: Tween<double>(
                                        begin: 0.90,
                                        end: 1.0,
                                      ).animate(animation),
                                      child: child,
                                    ),
                                  );
                                },
                                child: _blindBoxLocked
                                    ? const TasteChip(
                                        key: ValueKey<String>(
                                          'blind_box_locked',
                                        ),
                                        label: '盲盒已锁定',
                                        tone: TasteChipTone.softTint,
                                        fontSize: 12,
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                      )
                                    : const SizedBox.shrink(
                                        key: ValueKey<String>(
                                          'blind_box_unlocked',
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: TasteTrailSpacing.sm),
                        Text(
                          selected.tier == DecisionTier.tier2RelaxedRecall
                              ? '弹性放宽'
                              : '熟店优先',
                          style: TextStyle(
                            color: c.textMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: TasteTrailSpacing.sm),
                    Row(
                      children: List<Widget>.generate(candidates.length, (int i) {
                        final DecisionCandidate item = candidates[i];
                        final bool active = i == _pickedIdx % candidates.length;
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: i == 0 ? 0 : TasteTrailSpacing.sm,
                            ),
                            child: GestureDetector(
                              onTap: () => setState(() {
                                _pickedIdx = i;
                                _blindBoxLocked = false;
                              }),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                padding: const EdgeInsets.all(
                                  TasteTrailSpacing.sm,
                                ),
                                decoration: BoxDecoration(
                                  color: active ? c.brandTint : c.bgElevated,
                                  borderRadius: BorderRadius.circular(
                                    TasteTrailSpacing.radiusSm,
                                  ),
                                  border: Border.all(
                                    color: active
                                        ? c.brandPrimary
                                        : c.borderSubtle,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      item.aggregate.shop.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TasteTrailTypography.serif(
                                        color: active
                                            ? c.brandTextOnTint
                                            : c.textPrimary,
                                        fontSize: 13,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '¥${item.aggregate.shop.price ?? '-'} · ${item.aggregate.daysSinceAnchor()}d',
                                      style: TasteTrailTypography.mono(
                                        color: c.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    if (selected.tier == DecisionTier.tier2RelaxedRecall &&
                        selected.reason.isNotEmpty) ...<Widget>[
                      const SizedBox(height: TasteTrailSpacing.sm),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: TasteTrailSpacing.md,
                          vertical: TasteTrailSpacing.sm,
                        ),
                        decoration: BoxDecoration(
                          color: c.bgElevated,
                          borderRadius: BorderRadius.circular(
                            TasteTrailSpacing.radiusSm,
                          ),
                        ),
                        child: Text(
                          selected.reason,
                          style: TextStyle(fontSize: 12, color: c.brandSecondary),
                        ),
                      ),
                    ],
                    const SizedBox(height: TasteTrailSpacing.md),
                    AnimatedSwitcher(
                      duration: TasteTrailMotion.resolve(
                        context,
                        _isDrawing
                            ? const Duration(milliseconds: 60)
                            : const Duration(milliseconds: 180),
                      ),
                      switchInCurve: TasteTrailMotion.easeOut,
                      switchOutCurve: TasteTrailMotion.easeOut,
                      transitionBuilder: (
                        Widget child,
                        Animation<double> animation,
                      ) {
                        if (_isDrawing) {
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        }
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.03),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        );
                      },
                      child: Column(
                        key: ValueKey<String>(selected.aggregate.shop.id),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              TasteShopThumbnail(
                                uri: selected.aggregate.coverPhotoUri,
                                fallbackName: selected.aggregate.shop.name,
                                category: selected.aggregate.shop.category,
                                size: 80,
                                borderRadius: TasteTrailSpacing.radiusMd,
                              ),
                              const SizedBox(width: TasteTrailSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      selected.aggregate.shop.name,
                                      style: TasteTrailTypography.serif(
                                        color: c.textPrimary,
                                        fontSize: 17,
                                      ),
                                    ),
                                    const SizedBox(
                                      height: TasteTrailSpacing.xs,
                                    ),
                                    Text(
                                      <String>[
                                        if (selected
                                            .aggregate.shop.area.isNotEmpty)
                                          selected.aggregate.shop.area,
                                        if (selected.aggregate.shop.price !=
                                            null)
                                          '¥${selected.aggregate.shop.price}/人',
                                        '${selected.aggregate.daysSinceAnchor()}天未去',
                                      ].join(' · '),
                                      style: TasteTrailTypography.mono(
                                        color: c.brandTextOnTint,
                                        fontSize: 12,
                                      ),
                                    ),
                                    if (selected
                                        .aggregate.shop.note.isNotEmpty) ...<Widget>[
                                      const SizedBox(
                                        height: TasteTrailSpacing.xs,
                                      ),
                                      Text(
                                        '“${selected.aggregate.shop.note}”',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: c.textSecondary,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: TasteTrailSpacing.md),
                          DishBoardPair(
                            mustOrder: selected.aggregate.shop.mustOrder,
                            avoid: selected.aggregate.shop.avoid,
                            maxItems: 2,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: TasteTrailSpacing.md),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TasteButton(
                            label: '就去这家',
                            onTap: () => context.push(
                              '/shop/${selected.aggregate.shop.id}',
                            ),
                          ),
                        ),
                        const SizedBox(width: TasteTrailSpacing.sm),
                        TasteButton(
                          key: const Key('blind_box_draw_button'),
                          label: _isDrawing ? '抽签中…' : '盲盒抽签',
                          variant: TasteButtonVariant.tinted,
                          onTap: _isDrawing
                              ? null
                              : () => _spinBlindBox(candidates.length),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ] else ...<Widget>[
              TasteCard(
                padding: const EdgeInsets.all(TasteTrailSpacing.lg),
                borderRadius: TasteTrailSpacing.radiusLg,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '记忆库暂无匹配 · 为你推荐外部探索',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: c.brandTextOnTint,
                      ),
                    ),
                    const SizedBox(height: TasteTrailSpacing.sm),
                    Text(
                      '试试周边${result.suggestedDirections.join(' / ')}',
                      style: TasteTrailTypography.serif(
                        color: c.textPrimary,
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: TasteTrailSpacing.sm),
                    Text(
                      '你的记忆库与想吃清单里暂时没有符合条件的店铺。可以先去外部地图探新店，吃完回到味迹 3 秒入库。',
                      style: TextStyle(
                        fontSize: 13,
                        color: c.textSecondary,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: TasteTrailSpacing.md),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: TasteButton(
                            label: '去高德搜附近',
                            fontSize: 13,
                            height: 40,
                            onTap: () => ExternalMapLauncher.openAmapSearch(
                              result.suggestedDirections.first,
                            ),
                          ),
                        ),
                        const SizedBox(width: TasteTrailSpacing.sm),
                        Expanded(
                          child: TasteButton(
                            label: '去大众点评搜',
                            variant: TasteButtonVariant.subtle,
                            fontSize: 13,
                            height: 40,
                            onTap: () => ExternalMapLauncher.openDianpingSearch(
                              result.suggestedDirections.first,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: TasteTrailSpacing.md),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: TasteTrailSpacing.md,
                        vertical: TasteTrailSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: c.brandTint,
                        borderRadius: BorderRadius.circular(
                          TasteTrailSpacing.radiusSm,
                        ),
                      ),
                      child: Text(
                        '探店回来后，顶部将自动提醒「刚探了新店？顺手记进味迹」',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.brandTextOnTint,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (result.wishlistMatches.isNotEmpty) ...<Widget>[
              const SizedBox(height: TasteTrailSpacing.md),
              TasteCard(
                dashed: true,
                borderRadius: TasteTrailSpacing.radiusMd,
                padding: const EdgeInsets.symmetric(
                  horizontal: TasteTrailSpacing.md,
                  vertical: TasteTrailSpacing.md,
                ),
                onTap: () => context.push(
                  '/shop/${result.wishlistMatches.first.aggregate.shop.id}',
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '想吃清单新店补充',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: c.brandTextOnTint,
                            ),
                          ),
                          const SizedBox(height: TasteTrailSpacing.xs),
                          Text(
                            result.wishlistMatches.first.aggregate.shop.name,
                            style: TasteTrailTypography.serif(
                              color: c.textPrimary,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${result.wishlistMatches.first.aggregate.shop.category} · ¥${result.wishlistMatches.first.aggregate.shop.price ?? '-'}',
                            style: TasteTrailTypography.mono(
                              color: c.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '去看看',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: c.brandSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScopePill extends StatelessWidget {
  const _ScopePill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final Duration duration = TasteTrailMotion.resolve(
      context,
      TasteTrailMotion.fast,
    );
    return TastePressScale(
      pressedScale: 0.96,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: duration,
          curve: TasteTrailMotion.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: active ? c.brandTint : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: active ? c.brandPrimary : c.borderSubtle),
          ),
          child: AnimatedDefaultTextStyle(
            duration: duration,
            curve: TasteTrailMotion.easeOut,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: active ? c.brandTextOnTint : c.textMuted,
            ),
            child: Text(label),
          ),
        ),
      ),
    );
  }
}
