import 'dart:math' as math;

/// Runtime location permission and service availability status.
enum LocationAccessStatus {
  granted,
  serviceDisabled,
  denied,
  deniedForever,
}

/// Coordinate pair explicitly normalized to GCJ-02 (AMap standard in China).
class GcjPoint {
  const GcjPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;
}

class NearbyPoi {
  const NearbyPoi({
    required this.id,
    required this.name,
    required this.point,
    this.address = '',
    this.businessArea = '',
    this.category = '',
    this.price,
    this.distanceMeters,
    this.photoUrls = const <String>[],
  });

  final String id;
  final String name;
  final GcjPoint point;
  final String address;
  final String businessArea;
  final String category;
  final int? price;
  final double? distanceMeters;
  final List<String> photoUrls;
}

class CoordTransform {
  CoordTransform._();

  static const double _pi = math.pi;
  static const double _a = 6378245.0;
  static const double _ee = 0.00669342162296594323;

  static bool isOutOfChina(double lat, double lng) {
    return lng < 72.004 || lng > 137.8347 || lat < 0.8293 || lat > 55.8271;
  }

  /// Converts WGS-84 GPS coordinates into GCJ-02 for AMap alignment.
  static GcjPoint wgs84ToGcj02(double lat, double lng) {
    if (isOutOfChina(lat, lng)) {
      return GcjPoint(lat, lng);
    }
    var dLat = _transformLat(lng - 105.0, lat - 35.0);
    var dLng = _transformLng(lng - 105.0, lat - 35.0);
    final double radLat = lat / 180.0 * _pi;
    var magic = math.sin(radLat);
    magic = 1 - _ee * magic * magic;
    final double sqrtMagic = math.sqrt(magic);
    dLat = (dLat * 180.0) / ((_a * (1 - _ee)) / (magic * sqrtMagic) * _pi);
    dLng = (dLng * 180.0) / (_a / sqrtMagic * math.cos(radLat) * _pi);
    return GcjPoint(lat + dLat, lng + dLng);
  }

  /// Haversine straight-line distance in meters.
  static double distanceMeters(GcjPoint a, GcjPoint b) {
    const double earthRadius = 6371000.0;
    final double dLat = (b.latitude - a.latitude) * _pi / 180.0;
    final double dLng = (b.longitude - a.longitude) * _pi / 180.0;
    final double lat1 = a.latitude * _pi / 180.0;
    final double lat2 = b.latitude * _pi / 180.0;

    final double sinLat = math.sin(dLat / 2);
    final double sinLng = math.sin(dLng / 2);
    final double h = sinLat * sinLat +
        math.cos(lat1) * math.cos(lat2) * sinLng * sinLng;
    return 2 * earthRadius * math.asin(math.sqrt(h));
  }

  static double _transformLat(double x, double y) {
    var ret = -100.0 +
        2.0 * x +
        3.0 * y +
        0.2 * y * y +
        0.1 * x * y +
        0.2 * math.sqrt(x.abs());
    ret += (20.0 * math.sin(6.0 * x * _pi) + 20.0 * math.sin(2.0 * x * _pi)) *
        2.0 /
        3.0;
    ret += (20.0 * math.sin(y * _pi) + 40.0 * math.sin(y / 3.0 * _pi)) *
        2.0 /
        3.0;
    ret += (160.0 * math.sin(y / 12.0 * _pi) +
            320 * math.sin(y * _pi / 30.0)) *
        2.0 /
        3.0;
    return ret;
  }

  static double _transformLng(double x, double y) {
    var ret = 300.0 +
        x +
        2.0 * y +
        0.1 * x * x +
        0.1 * x * y +
        0.1 * math.sqrt(x.abs());
    ret += (20.0 * math.sin(6.0 * x * _pi) + 20.0 * math.sin(2.0 * x * _pi)) *
        2.0 /
        3.0;
    ret += (20.0 * math.sin(x * _pi) + 40.0 * math.sin(x / 3.0 * _pi)) *
        2.0 /
        3.0;
    ret += (150.0 * math.sin(x / 12.0 * _pi) +
            300.0 * math.sin(x / 30.0 * _pi)) *
        2.0 /
        3.0;
    return ret;
  }
}
