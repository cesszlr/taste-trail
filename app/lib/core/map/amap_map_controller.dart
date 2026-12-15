import 'package:flutter/services.dart';

import '../lbs/geo_models.dart';
import 'amap_map_models.dart';

/// Typed bridge over the per-view MethodChannel for the native AMap PlatformView.
class AmapMapController {
  AmapMapController({
    required this.channel,
    this.onMapReady,
    this.onMarkerTap,
    this.onMapTap,
  }) {
    channel.setMethodCallHandler(_handleNativeCall);
  }

  factory AmapMapController.forViewId(
    int viewId, {
    VoidCallback? onMapReady,
    ValueChanged<String>? onMarkerTap,
    VoidCallback? onMapTap,
  }) {
    return AmapMapController(
      channel: MethodChannel('com.tastetrail.app/amap_map_$viewId'),
      onMapReady: onMapReady,
      onMarkerTap: onMarkerTap,
      onMapTap: onMapTap,
    );
  }

  final MethodChannel channel;
  VoidCallback? onMapReady;
  ValueChanged<String>? onMarkerTap;
  VoidCallback? onMapTap;

  bool _disposed = false;

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (_disposed) return null;
    switch (call.method) {
      case 'onMapReady':
        onMapReady?.call();
      case 'onMarkerTap':
        final dynamic args = call.arguments;
        if (args is Map) {
          final Object? id = args['id'];
          if (id is String && id.isNotEmpty) {
            onMarkerTap?.call(id);
          }
        }
      case 'onMapTap':
        onMapTap?.call();
    }
    return null;
  }

  Future<void> setMarkers(
    List<AmapMarkerItem> markers, {
    String? selectedId,
  }) async {
    if (_disposed) return;
    await _invokeSafe('setMarkers', <String, Object?>{
      'markers': markers
          .map((AmapMarkerItem m) => m.toChannelMap())
          .toList(growable: false),
      'selectedId': selectedId,
    });
  }

  Future<void> selectMarker(String? id) async {
    if (_disposed) return;
    await _invokeSafe('selectMarker', <String, Object?>{'id': id});
  }

  Future<void> moveCamera(AmapCameraTarget target) async {
    if (_disposed) return;
    await _invokeSafe('moveCamera', target.toChannelMap());
  }

  Future<void> fitBounds(
    List<GcjPoint> points, {
    double padding = 64,
    bool animated = true,
  }) async {
    if (_disposed || points.isEmpty) return;
    await _invokeSafe('fitBounds', <String, Object?>{
      'points': points
          .map(
            (GcjPoint p) => <String, double>{
              'lat': p.latitude,
              'lng': p.longitude,
            },
          )
          .toList(growable: false),
      'padding': padding,
      'animated': animated,
    });
  }

  Future<void> setDarkMode(bool isDark) async {
    if (_disposed) return;
    await _invokeSafe('setDarkMode', <String, Object?>{'isDark': isDark});
  }

  Future<void> setShowMyLocation(bool enabled) async {
    if (_disposed) return;
    await _invokeSafe('setShowMyLocation', <String, Object?>{
      'enabled': enabled,
    });
  }

  Future<void> _invokeSafe(String method, Map<String, Object?> args) async {
    try {
      await channel.invokeMethod<void>(method, args);
    } on MissingPluginException {
      // Ignore in widget tests or unsupported platforms.
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    channel.setMethodCallHandler(null);
    onMapReady = null;
    onMarkerTap = null;
    onMapTap = null;
  }
}
