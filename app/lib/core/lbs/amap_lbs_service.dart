import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_env.dart';
import 'geo_models.dart';

abstract interface class LbsService {
  void initialize(BuildContext context, {required bool privacyAgreed});

  Future<GcjPoint?> getCurrentPosition();

  Future<List<NearbyPoi>> searchAroundPois(
    GcjPoint center, {
    String? keyword,
    int radiusMeters = 300,
  });

  Future<List<NearbyPoi>> searchKeywordPois(
    String keyword, {
    GcjPoint? center,
    String? city,
  });
}

/// Uses `geolocator` (with WGS-84 -> GCJ-02 conversion) + AMap Web Service REST API.
class AmapWebLbsService implements LbsService {
  AmapWebLbsService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://restapi.amap.com/v3',
                connectTimeout: const Duration(seconds: 6),
                receiveTimeout: const Duration(seconds: 8),
              ),
            );

  final Dio _dio;
  bool _privacyAgreed = true;

  @override
  void initialize(BuildContext context, {required bool privacyAgreed}) {
    _privacyAgreed = privacyAgreed;
  }

  Future<bool> _ensureLocationPermission() async {
    try {
      final bool enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return false;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      return permission == LocationPermission.always ||
          permission == LocationPermission.whileInUse;
    } on Object {
      return false;
    }
  }

  @override
  Future<GcjPoint?> getCurrentPosition() async {
    if (!_privacyAgreed) return null;
    final bool granted = await _ensureLocationPermission();
    if (!granted) return null;

    try {
      final Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 8),
        ),
      );
      return CoordTransform.wgs84ToGcj02(pos.latitude, pos.longitude);
    } on Object catch (e) {
      debugPrint('AmapWebLbsService.getCurrentPosition fallback: $e');
      return null;
    }
  }

  @override
  Future<List<NearbyPoi>> searchAroundPois(
    GcjPoint center, {
    String? keyword,
    int radiusMeters = 300,
  }) async {
    if (!_privacyAgreed || !AppEnv.hasAmapKey) {
      return const <NearbyPoi>[];
    }
    try {
      final Response<dynamic> res = await _dio.get<dynamic>(
        '/place/around',
        queryParameters: <String, dynamic>{
          'key': AppEnv.amapWebKey,
          'location': '${center.longitude},${center.latitude}',
          if (keyword != null && keyword.trim().isNotEmpty)
            'keywords': keyword.trim(),
          'types': '050000',
          'radius': radiusMeters.clamp(1, 50000),
          'offset': 12,
          'page': 1,
          'extensions': 'all',
        },
      );
      return _parsePoiResponse(res.data);
    } on Object catch (e) {
      debugPrint('AmapWebLbsService.searchAroundPois fallback: $e');
      return const <NearbyPoi>[];
    }
  }

  @override
  Future<List<NearbyPoi>> searchKeywordPois(
    String keyword, {
    GcjPoint? center,
    String? city,
  }) async {
    if (!_privacyAgreed || !AppEnv.hasAmapKey || keyword.trim().isEmpty) {
      return const <NearbyPoi>[];
    }
    try {
      final Response<dynamic> res = await _dio.get<dynamic>(
        '/place/text',
        queryParameters: <String, dynamic>{
          'key': AppEnv.amapWebKey,
          'keywords': keyword.trim(),
          if (city != null && city.trim().isNotEmpty) 'city': city.trim(),
          if (center != null)
            'location': '${center.longitude},${center.latitude}',
          'types': '050000',
          'offset': 12,
          'page': 1,
          'extensions': 'all',
        },
      );
      return _parsePoiResponse(res.data);
    } on Object catch (e) {
      debugPrint('AmapWebLbsService.searchKeywordPois fallback: $e');
      return const <NearbyPoi>[];
    }
  }

  List<NearbyPoi> _parsePoiResponse(dynamic data) {
    if (data is! Map<String, dynamic> || data['status'] != '1') {
      return const <NearbyPoi>[];
    }
    final dynamic poisRaw = data['pois'];
    if (poisRaw is! List) return const <NearbyPoi>[];

    final List<NearbyPoi> items = <NearbyPoi>[];
    for (final dynamic raw in poisRaw) {
      if (raw is! Map) continue;
      final GcjPoint? pt = _parseLocation(raw['location']);
      if (pt == null) continue;

      final String rawType = _asString(raw['type']) ?? '';
      final String category = rawType.contains(';')
          ? rawType.split(';').last
          : rawType;
      final dynamic bizExt = raw['biz_ext'];
      final String? costStr = bizExt is Map ? _asString(bizExt['cost']) : null;

      items.add(
        NearbyPoi(
          id: _asString(raw['id']) ?? '',
          name: _asString(raw['name']) ?? '',
          point: pt,
          address: _asString(raw['address']) ?? '',
          businessArea:
              _asString(raw['business_area']) ?? _asString(raw['adname']) ?? '',
          category: category,
          price: double.tryParse(costStr ?? '')?.round(),
          distanceMeters: double.tryParse(_asString(raw['distance']) ?? ''),
        ),
      );
    }
    return items;
  }

  static GcjPoint? _parseLocation(dynamic raw) {
    final String? text = _asString(raw);
    if (text == null) return null;
    final List<String> parts = text.split(',');
    if (parts.length != 2) return null;
    final double? lng = double.tryParse(parts[0].trim());
    final double? lat = double.tryParse(parts[1].trim());
    if (lat == null || lng == null) return null;
    return GcjPoint(lat, lng);
  }

  static String? _asString(dynamic value) {
    if (value is String) {
      final String trimmed = value.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    if (value is num) return value.toString();
    return null;
  }
}

/// Launches external map or review apps for Tier 4 exploration or store navigation.
class ExternalMapLauncher {
  ExternalMapLauncher._();

  static Future<bool> openAmapSearch(String keyword) async {
    final String q = Uri.encodeComponent(keyword);
    final bool isIos = defaultTargetPlatform == TargetPlatform.iOS;
    final Uri nativeUri = isIos
        ? Uri.parse('iosamap://poi?sourceApplication=TasteTrail&name=$q')
        : Uri.parse('androidamap://poi?sourceApplication=TasteTrail&keywords=$q');
    if (await canLaunchUrl(nativeUri)) {
      return launchUrl(nativeUri, mode: LaunchMode.externalApplication);
    }
    final Uri webUri = Uri.parse('https://uri.amap.com/search?keyword=$q');
    return launchUrl(webUri, mode: LaunchMode.externalApplication);
  }

  static Future<bool> openAmapNavigation({
    required String name,
    required GcjPoint point,
  }) async {
    final String encodedName = Uri.encodeComponent(name);
    final bool isIos = defaultTargetPlatform == TargetPlatform.iOS;
    final Uri nativeUri = isIos
        ? Uri.parse(
            'iosamap://navi?sourceApplication=TasteTrail&poiname=$encodedName&lat=${point.latitude}&lon=${point.longitude}&dev=0',
          )
        : Uri.parse(
            'androidamap://navi?sourceApplication=TasteTrail&poiname=$encodedName&lat=${point.latitude}&lon=${point.longitude}&dev=0',
          );
    if (await canLaunchUrl(nativeUri)) {
      return launchUrl(nativeUri, mode: LaunchMode.externalApplication);
    }
    final Uri webUri = Uri.parse(
      'https://uri.amap.com/marker?position=${point.longitude},${point.latitude}&name=$encodedName',
    );
    return launchUrl(webUri, mode: LaunchMode.externalApplication);
  }

  static Future<bool> openDianpingSearch(String keyword) async {
    final String q = Uri.encodeComponent(keyword);
    final Uri nativeUri = Uri.parse('dianping://searchshoplist?keyword=$q');
    if (await canLaunchUrl(nativeUri)) {
      return launchUrl(nativeUri, mode: LaunchMode.externalApplication);
    }
    final Uri webUri = Uri.parse('https://m.dianping.com/shoplist/1/search?keyword=$q');
    return launchUrl(webUri, mode: LaunchMode.externalApplication);
  }
}
