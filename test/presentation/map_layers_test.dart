import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/core/di/providers.dart';
import 'package:locscore_app/domain/entities/delivery_zone.dart';
import 'package:locscore_app/domain/entities/map_layer.dart';
import 'package:locscore_app/presentation/common/score_texts.dart';
import 'package:locscore_app/presentation/map/map_layers_notifier.dart';
import 'package:locscore_app/presentation/search/search_notifier.dart';

import '../support/fake_repository.dart';

MapViewport view(double zoom) => MapViewport(
      bounds: const MapBounds(minLat: 37.63, minLon: 127.03, maxLat: 37.68, maxLon: 127.09),
      zoom: zoom,
    );

Future<void> settle() => Future<void>.delayed(MapCirclesNotifier.debounce + const Duration(milliseconds: 80));

void main() {
  late ProviderContainer k;
  late FakeMapRepository maps;

  setUp(() {
    maps = FakeMapRepository();
    k = ProviderContainer(overrides: [
      mapRepositoryProvider.overrideWithValue(maps),
      scoreRepositoryProvider.overrideWithValue(FakeScoreRepository()),
      recentSearchStoreProvider.overrideWithValue(FakeRecentStore()),
    ]);
    k.listen(mapCirclesProvider, (_, _) {});
  });
  tearDown(() => k.dispose());

  test('처음엔 배달 상권만 켜져 있고, 지도가 멈추면 받는다', () async {
    k.read(mapCirclesProvider.notifier).onViewport(view(14.2));
    expect(k.read(mapCirclesProvider).byLayer, isEmpty); // 300ms 기다림
    await settle();
    final s = k.read(mapCirclesProvider);
    expect(s.statusOf(MapLayerInfo.deliveryZones), LayerStatus.ready);
    expect(s.byLayer[MapLayerInfo.deliveryZones]!.items, isNotEmpty);
  });

  test('지도를 빠르게 여러 번 움직이면 마지막 한 번만', () async {
    final n = k.read(mapCirclesProvider.notifier);
    k.read(layerFilterProvider.notifier).toggle(MapLayerInfo.favorable, true);
    k.read(searchProvider.notifier).selectBiz('cafe');
    for (final z in [12.0, 13.0, 14.0, 15.0]) {
      n.onViewport(view(z));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    await settle();
    expect(maps.circleCalls.where((c) => c.startsWith('favorable')).toList(), ['favorable|cafe|15|true']);
  });

  test('유리한 구역은 업종이 있어야, 지역 폐업률은 멀리 볼 때만', () async {
    final f = k.read(layerFilterProvider.notifier)
      ..toggle(MapLayerInfo.favorable, true)
      ..toggle(MapLayerInfo.regionRates, true);
    k.read(mapCirclesProvider.notifier).onViewport(view(14));
    await settle();
    var s = k.read(mapCirclesProvider);
    expect(s.statusOf(MapLayerInfo.favorable), LayerStatus.needsBiz);
    expect(s.statusOf(MapLayerInfo.regionRates), LayerStatus.needsBiz);

    k.read(searchProvider.notifier).selectBiz('cafe');
    await settle();
    s = k.read(mapCirclesProvider);
    expect(s.statusOf(MapLayerInfo.favorable), LayerStatus.ready);
    expect(s.statusOf(MapLayerInfo.regionRates), LayerStatus.zoomOut);

    k.read(mapCirclesProvider.notifier).onViewport(view(10.4));
    await settle();
    expect(k.read(mapCirclesProvider).statusOf(MapLayerInfo.regionRates), LayerStatus.ready);

    f.toggle(MapLayerInfo.deliveryZones, false);
    await settle();
    expect(k.read(mapCirclesProvider).byLayer.containsKey(MapLayerInfo.deliveryZones), isFalse);
  });

  test('같은 시·도 스위치는 favorable 요청에 실린다', () async {
    k.read(layerFilterProvider.notifier)
      ..toggle(MapLayerInfo.favorable, true)
      ..setWithinSido(false);
    k.read(searchProvider.notifier).selectBiz('cafe');
    k.read(mapCirclesProvider.notifier).onViewport(view(13));
    await settle();
    expect(maps.circleCalls.last, 'favorable|cafe|13|false');
  });

  group('표시 문구', () {
    test('배달 상권 배지는 안일 때만', () {
      expect(ScoreTexts.deliveryBadge(const DeliveryZone(inside: false, basis: '')), isNull);
      expect(ScoreTexts.deliveryBadge(null), isNull);
      expect(ScoreTexts.deliveryBadge(const DeliveryZone(inside: true, name: '노원역9번 출구', basis: '')),
          '배달 많은 상권 · 노원역9번 출구');
    });

    test('근처에 없을 때', () {
      expect(ScoreTexts.nearbyEmpty(1000), '반경 1km 안에서는 이 자리가 가장 좋은 편이에요');
      expect(ScoreTexts.nearbyEmpty(200), '반경 200m 안에서는 이 자리가 가장 좋은 편이에요');
    });
  });
}
