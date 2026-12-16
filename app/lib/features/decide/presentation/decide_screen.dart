import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/database/shop_status.dart';
import '../../../core/lbs/amap_lbs_service.dart';
import '../../../core/llm/ai_recommendation_models.dart';
import '../../../core/llm/llm_config.dart';
import '../../../core/llm/llm_config_provider.dart';
import '../../../core/llm/llm_provider.dart';
import '../../../core/theme/taste_trail_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../library/data/shop_repository_provider.dart';
import '../../library/domain/shop_aggregate.dart';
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
  final Set<String> _activeChips = <String>{};
  final Set<String> _sessionExcludedIds = <String>{};

  String? _selectedCollectionId;
  AiRecommendationResult? _result;
  AiRecommendException? _error;
  bool _loading = false;
  bool _pendingAutoRecommend = false;
  int _requestToken = 0;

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
      _pendingAutoRecommend = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(decidePresetControllerProvider.notifier).clear();
        _tryConsumePendingAutoRecommend();
      });
    }
  }

  void _tryConsumePendingAutoRecommend() {
    if (!_pendingAutoRecommend) return;
    if (!ref.read(llmConfigControllerProvider).isConfigured) return;
    _pendingAutoRecommend = false;
    _requestRecommendation(resetExcludes: true);
  }

  @override
  void dispose() {
    _drawTimer?.cancel();
    _queryController.dispose();
    super.dispose();
  }

  void _applyPreset(DecidePreset preset) {
    _error = null;
    _result = null;
    _sessionExcludedIds.clear();
    _blindBoxLocked = false;
    _pickedIdx = 0;

    if (preset.clearCollection) {
      _selectedCollectionId = null;
    } else if (preset.collectionId != null) {
      _selectedCollectionId = preset.collectionId;
    }

    _activeChips
      ..clear()
      ..addAll(preset.chips);

    if (preset.queryText != null) {
      _queryController.text = preset.queryText!;
    } else {
      _queryController.clear();
    }
  }

  static String _formatModelBadgeLabel(String model) {
    final String trimmed = model.trim();
    if (trimmed.isEmpty) return '配置 AI 模型';
    final int slashIdx = trimmed.lastIndexOf('/');
    if (slashIdx >= 0 && slashIdx < trimmed.length - 1) {
      return trimmed.substring(slashIdx + 1);
    }
    return trimmed;
  }

  List<ShopAggregate> _eligibleShopsInScope(
    List<ShopAggregate> allShops,
    String? collectionId,
  ) {
    return allShops.where((ShopAggregate agg) {
      if (agg.shop.status == ShopStatus.avoided) return false;
      if (collectionId == null || collectionId.isEmpty) return true;
      return agg.collections.any((TasteCollection c) => c.id == collectionId);
    }).toList(growable: false);
  }

  Future<void> _requestRecommendation({
    bool resetExcludes = false,
  }) async {
    final LlmConfig config = ref.read(llmConfigControllerProvider);
    if (!config.isConfigured) {
      setState(() {
        _error = const AiRecommendException(
          AiRecommendErrorType.notConfigured,
          '尚未配置 AI 模型，请先前往「我的 → AI 模型配置」填写接口与密钥',
        );
      });
      return;
    }

    final List<ShopAggregate> shops =
        ref.read(allShopsProvider).value ?? const <ShopAggregate>[];
    final List<TasteCollection> collections =
        ref.read(allCollectionsProvider).value ?? const <TasteCollection>[];

    final String? activeCollectionId =
        _selectedCollectionId == null ||
                collections.any(
                  (TasteCollection col) => col.id == _selectedCollectionId,
                )
            ? _selectedCollectionId
            : null;

    final String collectionName = activeCollectionId == null
        ? '全部集合'
        : collections
            .firstWhere(
              (TasteCollection col) => col.id == activeCollectionId,
            )
            .name;

    if (resetExcludes) {
      _sessionExcludedIds.clear();
    }

    final int token = ++_requestToken;
    _drawTimer?.cancel();
    setState(() {
      _loading = true;
      _error = null;
      _isDrawing = false;
      _blindBoxLocked = false;
    });

    try {
      final AiRecommendationResult response = await ref
          .read(aiRecommenderServiceProvider)
          .recommend(
            AiRecommendationRequest(
              allShops: shops,
              collectionId: activeCollectionId,
              collectionName: collectionName,
              userInput: _queryController.text.trim(),
              selectedTags: _activeChips.toList(growable: false),
              excludeShopIds: Set<String>.from(_sessionExcludedIds),
            ),
          );

      if (!mounted || token != _requestToken) return;
      setState(() {
        _result = response;
        _pickedIdx = 0;
        for (final AiRecommendedPick pick in response.picks) {
          _sessionExcludedIds.add(pick.aggregate.shop.id);
        }
      });
    } on AiRecommendException catch (e) {
      if (!mounted || token != _requestToken) return;
      setState(() => _error = e);
    } catch (e) {
      if (!mounted || token != _requestToken) return;
      setState(
        () => _error = AiRecommendException(
          AiRecommendErrorType.unknown,
          '推荐失败：$e',
        ),
      );
    } finally {
      if (mounted && token == _requestToken) {
        setState(() => _loading = false);
      }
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
    ref.listen<LlmConfig>(llmConfigControllerProvider, (
      LlmConfig? prev,
      LlmConfig next,
    ) {
      if (next.isConfigured && _pendingAutoRecommend) {
        Future<void>.microtask(() {
          if (mounted) _tryConsumePendingAutoRecommend();
        });
      }
    });

    ref.listen<DecidePreset?>(decidePresetControllerProvider, (
      DecidePreset? prev,
      DecidePreset? next,
    ) {
      if (next == null) return;
      setState(() {
        _applyPreset(next);
        _pendingAutoRecommend = true;
      });
      Future<void>.microtask(() {
        if (!mounted) return;
        ref.read(decidePresetControllerProvider.notifier).clear();
        _tryConsumePendingAutoRecommend();
      });
    });

    final TasteTrailColors c = context.ttColors;
    final LlmConfig llmConfig = ref.watch(llmConfigControllerProvider);
    final List<ShopAggregate> shops =
        ref.watch(allShopsProvider).value ?? const <ShopAggregate>[];
    final List<TasteCollection> collections =
        ref.watch(allCollectionsProvider).value ?? const <TasteCollection>[];

    final String? activeCollectionId =
        _selectedCollectionId == null ||
                collections.any(
                  (TasteCollection col) => col.id == _selectedCollectionId,
                )
            ? _selectedCollectionId
            : null;

    final List<ShopAggregate> eligibleShops = _eligibleShopsInScope(
      shops,
      activeCollectionId,
    );

    final List<AiRecommendedPick> picks =
        _result?.picks ?? const <AiRecommendedPick>[];
    final AiRecommendedPick? selected =
        picks.isEmpty ? null : picks[_pickedIdx % picks.length];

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
                const SizedBox(width: TasteTrailSpacing.md),
                Flexible(
                  child: TasteChip(
                    key: const Key('decide_ai_config_chip'),
                    label: llmConfig.isConfigured
                        ? _formatModelBadgeLabel(llmConfig.trimmedModel)
                        : '配置 AI 模型',
                    selected: llmConfig.isConfigured,
                    tone: TasteChipTone.softTint,
                    fontSize: 12,
                    maxWidth: 148,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    onTap: () => context.push('/settings/ai'),
                  ),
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
                      _result = null;
                      _error = null;
                      _sessionExcludedIds.clear();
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
                          _result = null;
                          _error = null;
                          _sessionExcludedIds.clear();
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
                          hintText: '想吃点热乎的、不辣、人均 60 以内…',
                          onSubmitted: (_) => _requestRecommendation(
                            resetExcludes: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: TasteTrailSpacing.sm),
                      TasteButton(
                        key: const Key('decide_recommend_button'),
                        label: _loading ? '推荐中' : 'AI 帮我选',
                        height: 40,
                        borderRadius: TasteTrailSpacing.radiusSm,
                        fontSize: 13,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        onTap: _loading || !llmConfig.isConfigured
                            ? null
                            : () => _requestRecommendation(resetExcludes: true),
                      ),
                    ],
                  ),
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
                            if (active) {
                              _activeChips.remove(tag);
                            } else {
                              _activeChips.add(tag);
                            }
                          });
                        },
                      );
                    }).toList(growable: false),
                  ),
                ],
              ),
            ),
            const SizedBox(height: TasteTrailSpacing.md),
            if (!llmConfig.isConfigured)
              _UnconfiguredCard(
                onConfigure: () => context.push('/settings/ai'),
              )
            else if (eligibleShops.isEmpty)
              _EmptyEligibleCard(
                collectionName: activeCollectionId == null
                    ? '当前记忆库'
                    : collections
                        .firstWhere(
                          (TasteCollection col) => col.id == activeCollectionId,
                        )
                        .name,
              )
            else if (_loading)
              _LoadingCard(eligibleCount: eligibleShops.length)
            else if (_error != null)
              _ErrorCard(
                error: _error!,
                onRetry: () => _requestRecommendation(resetExcludes: false),
                onConfigure: () => context.push('/settings/ai'),
              )
            else if (_result == null)
              _ReadyToRecommendCard(
                eligibleCount: eligibleShops.length,
                onRecommend: () => _requestRecommendation(resetExcludes: true),
              )
            else if (selected != null)
              _RecommendationResultCard(
                result: _result!,
                selected: selected,
                pickedIdx: _pickedIdx,
                isDrawing: _isDrawing,
                blindBoxLocked: _blindBoxLocked,
                onSelectIndex: (int i) => setState(() {
                  _pickedIdx = i;
                  _blindBoxLocked = false;
                }),
                onGoShop: () => context.push(
                  '/shop/${selected.aggregate.shop.id}',
                ),
                onSpinBlindBox: () => _spinBlindBox(picks.length),
                onRefreshBatch: () => _requestRecommendation(
                  resetExcludes: false,
                ),
              )
            else
              _ZeroMatchCard(result: _result!),
          ],
        ),
      ),
    );
  }
}

class _UnconfiguredCard extends StatelessWidget {
  const _UnconfiguredCard({required this.onConfigure});

  final VoidCallback onConfigure;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return TasteCard(
      key: const Key('decide_unconfigured_card'),
      padding: const EdgeInsets.all(TasteTrailSpacing.lg),
      borderRadius: TasteTrailSpacing.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '先配置你的 AI 模型',
            style: TasteTrailTypography.serif(
              color: c.textPrimary,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: TasteTrailSpacing.sm),
          Text(
            '「今天吃什么」会结合你的即时需求、标签、距上次打卡天数与店铺优先级，直接从你的美食记忆库里挑出最合适的 3 家店并给出理由。',
            style: TextStyle(
              fontSize: 13,
              color: c.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: TasteTrailSpacing.md),
          SizedBox(
            width: double.infinity,
            child: TasteButton(
              key: const Key('decide_go_configure_button'),
              label: '前往配置 AI 模型',
              onTap: onConfigure,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyEligibleCard extends StatelessWidget {
  const _EmptyEligibleCard({required this.collectionName});

  final String collectionName;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return TasteCard(
      padding: const EdgeInsets.all(TasteTrailSpacing.lg),
      borderRadius: TasteTrailSpacing.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '$collectionName 暂无可推荐的店铺',
            style: TasteTrailTypography.serif(
              color: c.textPrimary,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: TasteTrailSpacing.sm),
          Text(
            '已拔草店铺不会参与推荐。点底部「+ 记一家」存几家吃过的好店或想吃清单，再来让 AI 帮你挑。',
            style: TextStyle(
              fontSize: 13,
              color: c.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReadyToRecommendCard extends StatelessWidget {
  const _ReadyToRecommendCard({
    required this.eligibleCount,
    required this.onRecommend,
  });

  final int eligibleCount;
  final VoidCallback onRecommend;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return TasteCard(
      key: const Key('decide_ready_card'),
      padding: const EdgeInsets.all(TasteTrailSpacing.lg),
      borderRadius: TasteTrailSpacing.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '已就绪 · 当前范围有 $eligibleCount 家可选好店',
            style: TasteTrailTypography.serif(
              color: c.textPrimary,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: TasteTrailSpacing.sm),
          Text(
            '随便写句此刻的念头、点几个标签，或者直接点下方按钮，让 AI 综合你的回访周期、必二刷优先级和一点随机灵感来选店。',
            style: TextStyle(
              fontSize: 13,
              color: c.textSecondary,
              height: 1.5,
            ),
          ),
          const SizedBox(height: TasteTrailSpacing.md),
          SizedBox(
            width: double.infinity,
            child: TasteButton(
              label: '直接让 AI 帮我挑 3 家',
              onTap: onRecommend,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard({required this.eligibleCount});

  final int eligibleCount;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    return TasteCard(
      padding: const EdgeInsets.all(TasteTrailSpacing.lg),
      borderRadius: TasteTrailSpacing.radiusLg,
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: c.brandPrimary,
            ),
          ),
          const SizedBox(width: TasteTrailSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '正在翻看你的 $eligibleCount 家食迹…',
                  style: TasteTrailTypography.serif(
                    color: c.textPrimary,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '综合需求、标签、久未回访天数与优先级筛选中',
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({
    required this.error,
    required this.onRetry,
    required this.onConfigure,
  });

  final AiRecommendException error;
  final VoidCallback onRetry;
  final VoidCallback onConfigure;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final bool showConfigAction =
        error.type == AiRecommendErrorType.notConfigured ||
        error.type == AiRecommendErrorType.auth ||
        error.type == AiRecommendErrorType.badResponse;

    return TasteCard(
      key: const Key('decide_error_card'),
      padding: const EdgeInsets.all(TasteTrailSpacing.lg),
      borderRadius: TasteTrailSpacing.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'AI 推荐未能完成',
            style: TasteTrailTypography.serif(
              color: c.brandPrimary,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: TasteTrailSpacing.sm),
          Text(
            error.message,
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
                  label: '重试',
                  onTap: onRetry,
                ),
              ),
              if (showConfigAction) ...<Widget>[
                const SizedBox(width: TasteTrailSpacing.sm),
                Expanded(
                  child: TasteButton(
                    label: '检查模型配置',
                    variant: TasteButtonVariant.tinted,
                    onTap: onConfigure,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _RecommendationResultCard extends StatelessWidget {
  const _RecommendationResultCard({
    required this.result,
    required this.selected,
    required this.pickedIdx,
    required this.isDrawing,
    required this.blindBoxLocked,
    required this.onSelectIndex,
    required this.onGoShop,
    required this.onSpinBlindBox,
    required this.onRefreshBatch,
  });

  final AiRecommendationResult result;
  final AiRecommendedPick selected;
  final int pickedIdx;
  final bool isDrawing;
  final bool blindBoxLocked;
  final ValueChanged<int> onSelectIndex;
  final VoidCallback onGoShop;
  final VoidCallback onSpinBlindBox;
  final VoidCallback onRefreshBatch;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final List<AiRecommendedPick> picks = result.picks;

    return TasteCard(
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
                      'AI 精选 · ${picks.length} 选 1 对比',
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
                      child: blindBoxLocked
                          ? const TasteChip(
                              key: ValueKey<String>('blind_box_locked'),
                              label: '盲盒已锁定',
                              tone: TasteChipTone.softTint,
                              fontSize: 12,
                              padding: EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                            )
                          : const SizedBox.shrink(
                              key: ValueKey<String>('blind_box_unlocked'),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: TasteTrailSpacing.sm),
              GestureDetector(
                key: const Key('decide_refresh_batch_button'),
                onTap: onRefreshBatch,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Text(
                    '换一批',
                    style: TextStyle(
                      color: c.brandSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (result.summary.isNotEmpty) ...<Widget>[
            const SizedBox(height: TasteTrailSpacing.xs),
            Text(
              result.summary,
              style: TextStyle(
                fontSize: 12,
                color: c.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: TasteTrailSpacing.sm),
          Row(
            children: List<Widget>.generate(picks.length, (int i) {
              final AiRecommendedPick item = picks[i];
              final bool active = i == pickedIdx % picks.length;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: i == 0 ? 0 : TasteTrailSpacing.sm,
                  ),
                  child: GestureDetector(
                    onTap: () => onSelectIndex(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      padding: const EdgeInsets.all(TasteTrailSpacing.sm),
                      decoration: BoxDecoration(
                        color: active ? c.brandTint : c.bgElevated,
                        borderRadius: BorderRadius.circular(
                          TasteTrailSpacing.radiusSm,
                        ),
                        border: Border.all(
                          color: active ? c.brandPrimary : c.borderSubtle,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            item.roleLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: active
                                  ? c.brandPrimary
                                  : c.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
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
                              fontSize: 11,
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
          const SizedBox(height: TasteTrailSpacing.sm),
          Builder(
            builder: (BuildContext context) {
              final ValueKey<String> activeKey = ValueKey<String>(
                selected.aggregate.shop.id,
              );
              final Duration switchDuration = TasteTrailMotion.resolve(
                context,
                isDrawing
                    ? const Duration(milliseconds: 60)
                    : TasteTrailMotion.smooth,
              );
              final Duration reverseDuration = TasteTrailMotion.resolve(
                context,
                isDrawing
                    ? const Duration(milliseconds: 45)
                    : const Duration(milliseconds: 110),
              );
              return AnimatedSize(
                duration: TasteTrailMotion.resolve(
                  context,
                  TasteTrailMotion.normal,
                ),
                curve: TasteTrailMotion.easeOut,
                alignment: Alignment.topCenter,
                clipBehavior: Clip.hardEdge,
                child: AnimatedSwitcher(
                  duration: switchDuration,
                  reverseDuration: reverseDuration,
                  switchInCurve: isDrawing
                      ? TasteTrailMotion.easeOut
                      : const Interval(
                          0.18,
                          1.0,
                          curve: TasteTrailMotion.easeOut,
                        ),
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (
                    Widget? currentChild,
                    List<Widget> previousChildren,
                  ) {
                    return Stack(
                      alignment: Alignment.topCenter,
                      children: <Widget>[
                        ...previousChildren,
                        ?currentChild,
                      ],
                    );
                  },
                  transitionBuilder: (
                    Widget child,
                    Animation<double> animation,
                  ) {
                    final bool isIncoming = child.key == activeKey;
                    if (isDrawing || !isIncoming) {
                      return FadeTransition(opacity: animation, child: child);
                    }
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.035),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    key: activeKey,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (selected.reason.isNotEmpty) ...<Widget>[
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
                            '推荐理由：${selected.reason}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: c.brandTextOnTint,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: TasteTrailSpacing.md),
                      ] else
                        const SizedBox(height: TasteTrailSpacing.xs),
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
                                Row(
                                  children: <Widget>[
                                    Expanded(
                                      child: Text(
                                        selected.aggregate.shop.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TasteTrailTypography.serif(
                                          color: c.textPrimary,
                                          fontSize: 17,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: TasteTrailSpacing.xs),
                                    StatusStamp(
                                      status: selected.aggregate.shop.status,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: TasteTrailSpacing.xs),
                                Text(
                                  <String>[
                                    if (selected.aggregate.shop.area.isNotEmpty)
                                      selected.aggregate.shop.area,
                                    if (selected.aggregate.shop.price != null)
                                      '¥${selected.aggregate.shop.price}/人',
                                    selected.aggregate.shop.status.isCheckedIn
                                        ? '${selected.aggregate.daysSinceAnchor()}天未去'
                                        : '种草${selected.aggregate.daysSinceAnchor()}天',
                                  ].join(' · '),
                                  style: TasteTrailTypography.mono(
                                    color: c.brandTextOnTint,
                                    fontSize: 12,
                                  ),
                                ),
                                if (selected
                                    .aggregate
                                    .shop
                                    .note
                                    .isNotEmpty) ...<Widget>[
                                  const SizedBox(height: TasteTrailSpacing.xs),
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
              );
            },
          ),
          const SizedBox(height: TasteTrailSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: TasteButton(
                  label: '就去这家',
                  onTap: onGoShop,
                ),
              ),
              const SizedBox(width: TasteTrailSpacing.sm),
              TasteButton(
                key: const Key('blind_box_draw_button'),
                label: isDrawing ? '抽签中…' : '盲盒抽签',
                variant: TasteButtonVariant.tinted,
                onTap: isDrawing ? null : onSpinBlindBox,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ZeroMatchCard extends StatelessWidget {
  const _ZeroMatchCard({required this.result});

  final AiRecommendationResult result;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final List<String> dirs = result.suggestedDirections.isNotEmpty
        ? result.suggestedDirections
        : const <String>['热汤面馆', '社区口碑小馆'];

    return TasteCard(
      key: const Key('decide_zero_match_card'),
      padding: const EdgeInsets.all(TasteTrailSpacing.lg),
      borderRadius: TasteTrailSpacing.radiusLg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '记忆库暂无合适匹配 · AI 外部探索建议',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: c.brandTextOnTint,
            ),
          ),
          const SizedBox(height: TasteTrailSpacing.sm),
          Text(
            '试试周边${dirs.join(' / ')}',
            style: TasteTrailTypography.serif(
              color: c.textPrimary,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: TasteTrailSpacing.sm),
          Text(
            result.summary.isNotEmpty
                ? result.summary
                : '你的记忆库里暂时没有符合这次要求的店铺，可以先去外部地图探新店，吃完回到味迹 3 秒入库。',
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
                  onTap: () => ExternalMapLauncher.openAmapSearch(dirs.first),
                ),
              ),
              const SizedBox(width: TasteTrailSpacing.sm),
              Expanded(
                child: TasteButton(
                  label: '去大众点评搜',
                  variant: TasteButtonVariant.subtle,
                  fontSize: 13,
                  height: 40,
                  onTap: () =>
                      ExternalMapLauncher.openDianpingSearch(dirs.first),
                ),
              ),
            ],
          ),
        ],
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
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: duration,
          curve: TasteTrailMotion.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: active ? c.brandPrimary : c.bgSurface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active ? c.brandPrimary : c.borderSubtle,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? Colors.white : c.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
