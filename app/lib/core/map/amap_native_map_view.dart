import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../lbs/geo_models.dart';
import '../theme/taste_trail_theme.dart';
import '../widgets/taste_card.dart';
import 'amap_map_controller.dart';

typedef AmapMapCreatedCallback = void Function(AmapMapController controller);

/// Optional builder hook used by widget tests to replace the native PlatformView.
typedef AmapDebugMapBuilder = Widget Function(
  BuildContext context, {
  required bool isDark,
  required bool showMyLocation,
  required ValueChanged<String> onMarkerTap,
  required VoidCallback onMapTap,
});

/// Cross-platform native AMap 3D view backed by `AndroidViewSurface` (Android)
/// and `UiKitView` (iOS), with a graceful themed fallback when no key is set
/// or when running on desktop/web.
class AmapNativeMapView extends StatefulWidget {
  const AmapNativeMapView({
    super.key,
    required this.apiKey,
    required this.isDark,
    this.showMyLocation = true,
    this.initialCenter,
    this.initialZoom = 14,
    this.onMapCreated,
    this.onMapReady,
    this.onMarkerTap,
    this.onMapTap,
    this.debugMapBuilder,
  });

  static const String viewType = 'com.tastetrail.app/amap_map';

  final String apiKey;
  final bool isDark;
  final bool showMyLocation;
  final GcjPoint? initialCenter;
  final double initialZoom;
  final AmapMapCreatedCallback? onMapCreated;
  final VoidCallback? onMapReady;
  final ValueChanged<String>? onMarkerTap;
  final VoidCallback? onMapTap;
  final AmapDebugMapBuilder? debugMapBuilder;

  @override
  State<AmapNativeMapView> createState() => _AmapNativeMapViewState();
}

class _AmapNativeMapViewState extends State<AmapNativeMapView> {
  AmapMapController? _controller;

  bool get _supportsNativeView {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  Map<String, Object?> _creationParams() {
    return <String, Object?>{
      'apiKey': widget.apiKey.trim(),
      'isDark': widget.isDark,
      'showMyLocation': widget.showMyLocation,
      if (widget.initialCenter != null)
        'initialLat': widget.initialCenter!.latitude,
      if (widget.initialCenter != null)
        'initialLng': widget.initialCenter!.longitude,
      'initialZoom': widget.initialZoom,
    };
  }

  void _onPlatformViewCreated(int viewId) {
    _controller?.dispose();
    final AmapMapController controller = AmapMapController.forViewId(
      viewId,
      onMapReady: () => widget.onMapReady?.call(),
      onMarkerTap: (String id) => widget.onMarkerTap?.call(id),
      onMapTap: () => widget.onMapTap?.call(),
    );
    _controller = controller;
    widget.onMapCreated?.call(controller);
  }

  @override
  void didUpdateWidget(covariant AmapNativeMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final AmapMapController? controller = _controller;
    if (controller == null) return;
    if (oldWidget.isDark != widget.isDark) {
      controller.setDarkMode(widget.isDark);
    }
    if (oldWidget.showMyLocation != widget.showMyLocation) {
      controller.setShowMyLocation(widget.showMyLocation);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.debugMapBuilder != null) {
      return widget.debugMapBuilder!(
        context,
        isDark: widget.isDark,
        showMyLocation: widget.showMyLocation,
        onMarkerTap: (String id) => widget.onMarkerTap?.call(id),
        onMapTap: () => widget.onMapTap?.call(),
      );
    }

    if (!_supportsNativeView || widget.apiKey.trim().isEmpty) {
      return _AmapFallbackCanvas(
        missingKey: _supportsNativeView && widget.apiKey.trim().isEmpty,
      );
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return PlatformViewLink(
        viewType: AmapNativeMapView.viewType,
        surfaceFactory: (
          BuildContext context,
          PlatformViewController controller,
        ) {
          return AndroidViewSurface(
            controller: controller as AndroidViewController,
            gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{
              Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
            },
            hitTestBehavior: PlatformViewHitTestBehavior.opaque,
          );
        },
        onCreatePlatformView: (PlatformViewCreationParams params) {
          return PlatformViewsService.initSurfaceAndroidView(
            id: params.id,
            viewType: AmapNativeMapView.viewType,
            layoutDirection: TextDirection.ltr,
            creationParams: _creationParams(),
            creationParamsCodec: const StandardMessageCodec(),
            onFocus: () => params.onFocusChanged(true),
          )
            ..addOnPlatformViewCreatedListener(params.onPlatformViewCreated)
            ..addOnPlatformViewCreatedListener(_onPlatformViewCreated)
            ..create();
        },
      );
    }

    return UiKitView(
      viewType: AmapNativeMapView.viewType,
      layoutDirection: TextDirection.ltr,
      creationParams: _creationParams(),
      creationParamsCodec: const StandardMessageCodec(),
      gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{
        Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
      },
      onPlatformViewCreated: _onPlatformViewCreated,
    );
  }
}

class _AmapFallbackCanvas extends StatelessWidget {
  const _AmapFallbackCanvas({required this.missingKey});

  final bool missingKey;

  @override
  Widget build(BuildContext context) {
    final TasteTrailColors c = context.ttColors;
    final String envName = defaultTargetPlatform == TargetPlatform.iOS
        ? 'AMAP_IOS_KEY'
        : 'AMAP_ANDROID_KEY';

    return Container(
      key: const Key('amap_fallback_canvas'),
      color: c.bgCanvas,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: TasteTrailSpacing.xl),
      child: TasteCard(
        dashed: true,
        padding: const EdgeInsets.all(TasteTrailSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.map_outlined, size: 36, color: c.brandPrimary),
            const SizedBox(height: TasteTrailSpacing.md),
            Text(
              missingKey ? '尚未配置高德地图 SDK Key' : '当前平台暂不支持原生高德地图',
              textAlign: TextAlign.center,
              style: TasteTrailTypography.serif(
                color: c.textPrimary,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: TasteTrailSpacing.sm),
            Text(
              missingKey
                  ? '请在项目根目录 .env 中补充 $envName 后使用 just run 重新运行，即可加载原生高德地图与店铺标点。'
                  : '请在 Android 或 iOS 真机/模拟器上打开食迹地图以体验高德原生标点。',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: c.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
