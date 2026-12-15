import 'package:flutter/foundation.dart';

import '../database/shop_status.dart';
import '../lbs/geo_models.dart';

/// Immutable marker descriptor sent to the native AMap PlatformView.
@immutable
class AmapMarkerItem {
  const AmapMarkerItem({
    required this.id,
    required this.name,
    required this.point,
    required this.status,
    this.selected = false,
  });

  final String id;
  final String name;
  final GcjPoint point;
  final ShopStatus status;
  final bool selected;

  Map<String, Object?> toChannelMap() {
    return <String, Object?>{
      'id': id,
      'name': name,
      'lat': point.latitude,
      'lng': point.longitude,
      'status': status.storageKey,
      'selected': selected,
    };
  }
}

/// Camera target position in GCJ-02 coordinates.
@immutable
class AmapCameraTarget {
  const AmapCameraTarget({
    required this.point,
    this.zoom,
    this.animated = true,
  });

  final GcjPoint point;
  final double? zoom;
  final bool animated;

  Map<String, Object?> toChannelMap() {
    return <String, Object?>{
      'lat': point.latitude,
      'lng': point.longitude,
      if (zoom != null) 'zoom': zoom,
      'animated': animated,
    };
  }
}
