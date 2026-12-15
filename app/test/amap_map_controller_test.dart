import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taste_trail/core/database/shop_status.dart';
import 'package:taste_trail/core/lbs/geo_models.dart';
import 'package:taste_trail/core/map/amap_map_controller.dart';
import 'package:taste_trail/core/map/amap_map_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AmapMapController MethodChannel contract', () {
    const MethodChannel channel = MethodChannel(
      'com.tastetrail.app/amap_map_99',
    );
    final List<MethodCall> recordedCalls = <MethodCall>[];

    setUp(() {
      recordedCalls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            recordedCalls.add(call);
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('serializes setMarkers, selectMarker, moveCamera, fitBounds, setDarkMode', () async {
      final AmapMapController controller = AmapMapController(channel: channel);

      await controller.setMarkers(
        const <AmapMarkerItem>[
          AmapMarkerItem(
            id: 'shop_1',
            name: '阿婆老灶牛腩煲',
            point: GcjPoint(39.936, 116.454),
            status: ShopStatus.mustRevisit,
            selected: true,
          ),
        ],
        selectedId: 'shop_1',
      );
      await controller.selectMarker('shop_1');
      await controller.moveCamera(
        const AmapCameraTarget(point: GcjPoint(39.936, 116.454), zoom: 16),
      );
      await controller.fitBounds(
        const <GcjPoint>[GcjPoint(39.936, 116.454), GcjPoint(39.95, 116.47)],
        padding: 80,
      );
      await controller.setDarkMode(true);

      expect(
        recordedCalls.map((MethodCall c) => c.method).toList(),
        <String>[
          'setMarkers',
          'selectMarker',
          'moveCamera',
          'fitBounds',
          'setDarkMode',
        ],
      );

      final Map<Object?, Object?> setMarkersArgs =
          recordedCalls[0].arguments as Map<Object?, Object?>;
      expect(setMarkersArgs['selectedId'], 'shop_1');
      final List<Object?> markers = setMarkersArgs['markers'] as List<Object?>;
      expect(markers.length, 1);
      final Map<Object?, Object?> first = markers.first as Map<Object?, Object?>;
      expect(first['status'], 'mustRevisit');
      expect(first['lat'], 39.936);
      expect(first['lng'], 116.454);

      final Map<Object?, Object?> darkArgs =
          recordedCalls[4].arguments as Map<Object?, Object?>;
      expect(darkArgs['isDark'], isTrue);

      controller.dispose();
    });

    test('dispatches native callbacks for onMapReady, onMarkerTap, onMapTap', () async {
      bool readyCalled = false;
      String? tappedId;
      bool mapTapped = false;

      final AmapMapController controller = AmapMapController(
        channel: channel,
        onMapReady: () => readyCalled = true,
        onMarkerTap: (String id) => tappedId = id,
        onMapTap: () => mapTapped = true,
      );

      final ByteData readyData = const StandardMethodCodec().encodeMethodCall(
        const MethodCall('onMapReady'),
      );
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(channel.name, readyData, (_) {});

      final ByteData tapMarkerData =
          const StandardMethodCodec().encodeMethodCall(
            const MethodCall('onMarkerTap', <String, Object?>{'id': 'shop_42'}),
          );
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(channel.name, tapMarkerData, (_) {});

      final ByteData mapTapData = const StandardMethodCodec().encodeMethodCall(
        const MethodCall('onMapTap'),
      );
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(channel.name, mapTapData, (_) {});

      expect(readyCalled, isTrue);
      expect(tappedId, 'shop_42');
      expect(mapTapped, isTrue);

      controller.dispose();
    });
  });
}
