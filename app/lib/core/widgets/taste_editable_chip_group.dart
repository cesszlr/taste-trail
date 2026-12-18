import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/taste_trail_theme.dart';
import 'taste_chip.dart';

/// Fixed-height header row for an editable chip section.
///
/// Keeps the right-side action hidden in normal mode and smoothly reveals a
/// "完成" button when [isEditing] becomes `true`, without shifting vertical layout.
class TasteEditableSectionHeader extends StatelessWidget {
  const TasteEditableSectionHeader({
    super.key,
    required this.title,
    required this.isEditing,
    required this.onDone,
    this.doneButtonKey,
    this.doneLabel = '完成',
  });

  final String title;
  final bool isEditing;
  final VoidCallback onDone;
  final Key? doneButtonKey;
  final String doneLabel;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final Duration duration = TasteTrailMotion.resolve(
      context,
      TasteTrailMotion.fast,
    );

    return SizedBox(
      height: 28,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(title, style: TextStyle(fontSize: 12, color: c.textMuted)),
          AnimatedSwitcher(
            duration: duration,
            switchInCurve: TasteTrailMotion.easeOut,
            switchOutCurve: TasteTrailMotion.easeOut,
            transitionBuilder: (Widget child, Animation<double> animation) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.9, end: 1.0).animate(animation),
                  child: child,
                ),
              );
            },
            child: isEditing
                ? GestureDetector(
                    key: doneButtonKey ?? const ValueKey<String>('done_btn'),
                    onTap: onDone,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      child: Text(
                        doneLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.brandTextOnTint,
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey<String>('empty_done')),
          ),
        ],
      ),
    );
  }
}

/// Reusable editable & sortable chip wrap with iOS-style jiggle and floating
/// top-right delete badges.
///
/// Key interaction guarantees:
/// - Long-press any chip in normal mode to enter edit mode with haptic feedback
///   and seamlessly drag it without lifting the finger.
/// - Once in edit mode, drag any chip directly to reorder while whitespace still
///   scrolls parent scrollables.
/// - Zero layout shift between normal and edit modes: every chip (including
///   [trailing]) keeps identical dimensions, with reserved gutter space for the
///   floating delete badge.
/// - 360ms continuous sine-wave jiggle (`sin(2πt + phase)`, ±0.015 rad / ±0.85°)
///   with smooth enter/exit amplitude envelope and per-item natural phase offset.
class TasteEditableChipGroup extends StatefulWidget {
  const TasteEditableChipGroup({
    super.key,
    required this.items,
    required this.selectedItems,
    required this.isEditing,
    required this.onEnterEditMode,
    required this.onTapItem,
    required this.onDeleteItem,
    required this.onReorder,
    this.trailing,
    this.tone = TasteChipTone.tinted,
    this.chipPadding = const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    this.fontSize = 12,
    this.spacing = TasteTrailSpacing.md,
    this.runSpacing = TasteTrailSpacing.md,
    this.longPressDelay = const Duration(milliseconds: 350),
  });

  final List<String> items;
  final Set<String> selectedItems;
  final bool isEditing;
  final VoidCallback onEnterEditMode;
  final ValueChanged<String> onTapItem;
  final ValueChanged<String> onDeleteItem;
  final void Function(int oldIndex, int newIndex) onReorder;
  final Widget? trailing;
  final TasteChipTone tone;
  final EdgeInsetsGeometry chipPadding;
  final double fontSize;
  final double spacing;
  final double runSpacing;
  final Duration longPressDelay;

  /// Exposed for deterministic animation verification in tests.
  static const Duration jigglePeriod = Duration(milliseconds: 360);
  static const double maxJiggleRadians = 0.015; // ≈ 0.859° (±0.85°)
  static const double phaseStepRadians = 1.37;

  @override
  State<TasteEditableChipGroup> createState() => _TasteEditableChipGroupState();
}

class _TasteEditableChipGroupState extends State<TasteEditableChipGroup>
    with TickerProviderStateMixin {
  static const double _badgeOverhang = 6;
  static const double _badgeVisualSize = 18;
  static const double _badgeHitSize = 24;
  static const Duration _envelopeDuration = Duration(milliseconds: 180);
  static const Duration _swapCooldown = Duration(milliseconds: 140);

  late final AnimationController _jiggleController;
  late final AnimationController _envelopeController;
  late final Animation<double> _envelopeAnimation;

  String? _draggingItem;
  bool _activeDragUsesLongPress = false;
  String? _lastSwappedTarget;
  DateTime? _lastSwapAt;

  @override
  void initState() {
    super.initState();
    _jiggleController = AnimationController(
      vsync: this,
      duration: TasteEditableChipGroup.jigglePeriod,
    );
    _envelopeController = AnimationController(
      vsync: this,
      duration: _envelopeDuration,
    );
    _envelopeAnimation = CurvedAnimation(
      parent: _envelopeController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    if (widget.isEditing) {
      _envelopeController.value = 1.0;
      _jiggleController.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant TasteEditableChipGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isEditing && widget.isEditing) {
      if (!_jiggleController.isAnimating) {
        _jiggleController.repeat();
      }
      _envelopeController.forward();
    } else if (oldWidget.isEditing && !widget.isEditing) {
      _draggingItem = null;
      _activeDragUsesLongPress = false;
      _lastSwappedTarget = null;
      _envelopeController.reverse().whenComplete(() {
        if (mounted && !widget.isEditing) {
          _jiggleController.stop();
        }
      });
    }
  }

  @override
  void dispose() {
    _jiggleController.dispose();
    _envelopeController.dispose();
    super.dispose();
  }

  void _handleDragStarted(String item, {required bool fromLongPress}) {
    if (fromLongPress) {
      HapticFeedback.mediumImpact();
    } else {
      HapticFeedback.selectionClick();
    }
    setState(() {
      _draggingItem = item;
      _activeDragUsesLongPress = fromLongPress;
      _lastSwappedTarget = null;
    });
    if (!widget.isEditing) {
      widget.onEnterEditMode();
    }
  }

  void _handleDragFinished() {
    if (!mounted) return;
    setState(() {
      _draggingItem = null;
      _activeDragUsesLongPress = false;
      _lastSwappedTarget = null;
    });
  }

  bool _handleWillAccept(String dragged, String target) {
    if (dragged == target) return false;
    final int oldIndex = widget.items.indexOf(dragged);
    final int newIndex = widget.items.indexOf(target);
    if (oldIndex == -1 || newIndex == -1 || oldIndex == newIndex) {
      return false;
    }
    final DateTime now = DateTime.now();
    if (_lastSwappedTarget == target &&
        _lastSwapAt != null &&
        now.difference(_lastSwapAt!) < _swapCooldown) {
      return true;
    }
    _lastSwappedTarget = target;
    _lastSwapAt = now;
    HapticFeedback.selectionClick();
    widget.onReorder(oldIndex, newIndex);
    return true;
  }

  double _jiggleAngleForIndex(int index, bool disableAnimations) {
    if (disableAnimations) return 0.0;
    final double envelope = _envelopeAnimation.value;
    if (envelope <= 0.0) return 0.0;
    final double phase = index * TasteEditableChipGroup.phaseStepRadians;
    return math.sin(2 * math.pi * _jiggleController.value + phase) *
        TasteEditableChipGroup.maxJiggleRadians *
        envelope;
  }

  Widget _buildChipContent(String item, {required bool interactive}) {
    return TasteChip(
      label: item,
      selected: widget.selectedItems.contains(item),
      tone: widget.tone,
      padding: widget.chipPadding,
      fontSize: widget.fontSize,
      onTap: interactive ? () => widget.onTapItem(item) : null,
    );
  }

  Widget _buildDraggingFeedback(BuildContext context, String item) {
    final TasteTrailColors c = context.ttColors;
    return Material(
      type: MaterialType.transparency,
      child: Transform.scale(
        scale: 1.04,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: c.scrim.withValues(alpha: 0.24),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: _buildChipContent(item, interactive: false),
        ),
      ),
    );
  }

  Widget _buildPlaceholder(BuildContext context, String item) {
    final TasteTrailColors c = context.ttColors;
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.brandTint.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: c.brandPrimary.withValues(alpha: 0.45),
            width: 1,
          ),
        ),
        child: Opacity(
          opacity: 0.0,
          child: _buildChipContent(item, interactive: false),
        ),
      ),
    );
  }

  Widget _buildDeleteBadge(BuildContext context, String item, bool visible) {
    final TasteTrailColors c = context.ttColors;
    final Duration duration = TasteTrailMotion.resolve(
      context,
      TasteTrailMotion.fast,
    );

    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedOpacity(
        opacity: visible ? 1.0 : 0.0,
        duration: duration,
        curve: TasteTrailMotion.easeOut,
        child: AnimatedScale(
          scale: visible ? 1.0 : 0.4,
          duration: duration,
          curve: visible ? Curves.easeOutBack : TasteTrailMotion.easeOut,
          child: GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              widget.onDeleteItem(item);
            },
            behavior: HitTestBehavior.opaque,
            child: Semantics(
              label: '删除$item',
              button: true,
              child: SizedBox(
                width: _badgeHitSize,
                height: _badgeHitSize,
                child: Align(
                  alignment: Alignment.topRight,
                  child: Container(
                    width: _badgeVisualSize,
                    height: _badgeVisualSize,
                    decoration: BoxDecoration(
                      color: c.textSecondary,
                      shape: BoxShape.circle,
                      border: Border.all(color: c.bgSurface, width: 1.5),
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 11,
                      color: c.bgSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItemSlot(
    BuildContext context,
    String item,
    int index,
    bool disableAnimations,
  ) {
    final bool isBeingDragged = _draggingItem == item;
    final bool useLongPress =
        !widget.isEditing || (isBeingDragged && _activeDragUsesLongPress);

    final Widget chipChild = _buildChipContent(
      item,
      interactive: !widget.isEditing,
    );
    final Widget feedback = _buildDraggingFeedback(context, item);
    final Widget placeholder = _buildPlaceholder(context, item);

    final Widget draggableChip = useLongPress
        ? LongPressDraggable<String>(
            key: ValueKey<String>('editable_chip_drag_$item'),
            data: item,
            delay: widget.longPressDelay,
            feedback: feedback,
            childWhenDragging: placeholder,
            onDragStarted: () => _handleDragStarted(item, fromLongPress: true),
            onDragEnd: (_) => _handleDragFinished(),
            onDraggableCanceled: (_, _) => _handleDragFinished(),
            onDragCompleted: _handleDragFinished,
            child: chipChild,
          )
        : Draggable<String>(
            key: ValueKey<String>('editable_chip_drag_$item'),
            data: item,
            feedback: feedback,
            childWhenDragging: placeholder,
            onDragStarted: () => _handleDragStarted(item, fromLongPress: false),
            onDragEnd: (_) => _handleDragFinished(),
            onDraggableCanceled: (_, _) => _handleDragFinished(),
            onDragCompleted: _handleDragFinished,
            child: chipChild,
          );

    final bool showBadge = widget.isEditing && !isBeingDragged;

    return DragTarget<String>(
      key: ValueKey<String>('editable_chip_target_$item'),
      onWillAcceptWithDetails: (DragTargetDetails<String> details) =>
          _handleWillAccept(details.data, item),
      builder:
          (
            BuildContext context,
            List<String?> candidateData,
            List<dynamic> rejectedData,
          ) {
            return AnimatedBuilder(
              animation: Listenable.merge(<Listenable>[
                _jiggleController,
                _envelopeAnimation,
              ]),
              builder: (BuildContext context, Widget? child) {
                final double angle = isBeingDragged
                    ? 0.0
                    : _jiggleAngleForIndex(index, disableAnimations);
                return Transform.rotate(
                  angle: angle,
                  alignment: Alignment.center,
                  child: child,
                );
              },
              child: Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(
                      top: _badgeOverhang,
                      right: _badgeOverhang,
                    ),
                    child: draggableChip,
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: _buildDeleteBadge(context, item, showBadge),
                  ),
                ],
              ),
            );
          },
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final double effectiveSpacing = math.max(0, widget.spacing - _badgeOverhang);
    final double effectiveRunSpacing = math.max(
      0,
      widget.runSpacing - _badgeOverhang,
    );

    return Wrap(
      spacing: effectiveSpacing,
      runSpacing: effectiveRunSpacing,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        for (int i = 0; i < widget.items.length; i++)
          _buildItemSlot(context, widget.items[i], i, disableAnimations),
        if (widget.trailing != null)
          Padding(
            padding: const EdgeInsets.only(
              top: _badgeOverhang,
              right: _badgeOverhang,
            ),
            child: widget.trailing!,
          ),
      ],
    );
  }
}
