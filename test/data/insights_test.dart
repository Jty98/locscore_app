import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/core/error/failure.dart';
import 'package:locscore_app/data/api/locscore_api.dart';
import 'package:locscore_app/data/dto/locscore_dto.dart';
import 'package:locscore_app/data/mappers/score_mapper.dart';
import 'package:locscore_app/data/repositories/map_repository_impl.dart';
import 'package:locscore_app/data/repositories/score_repository_impl.dart';
import 'package:locscore_app/domain/entities/biz_flow.dart';
import 'package:locscore_app/domain/entities/large_store.dart';
import 'package:locscore_app/domain/entities/map_layer.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/domain/usecases/get_map_circles.dart';
import 'package:locscore_app/presentation/common/score_texts.dart';
import 'package:locscore_app/util/lat_lng.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../support/fake_repository.dart';
import '../support/fixtures.dart';

const noryangView = MapViewport(
  bounds: MapBounds(minLat: 37.63, minLon: 127.03, maxLat: 37.68, maxLon: 127.09),
  zoom: 14.3,
);

void main() {
  group('비교 응답의 새 필드(노원역9번 출구, 실제 응답)', () {
    final p = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_delivery.json')));

    test('배달 상권 안', () {
      expect(p.deliveryZone!.inside, isTrue);
      expect(p.deliveryZone!.name, '노원역9번 출구');
      expect(p.deliveryZone!.basis, contains('2024-01'));
    });

    test('자리 이력: 최근 것부터, 개업·폐업 구분', () {
      final ev = p.siteTimeline!.events;
      expect(ev, isNotEmpty);
      expect(ev.length, lessThanOrEqualTo(12));
      expect(ev.first.ym.compareTo(ev.last.ym), greaterThanOrEqualTo(0));
      expect(ev.first.bizName, '제과점');
      expect(ev.first.isOpen, isTrue);
      expect(ev[1].isOpen, isFalse);
    });

    test('같은 업종 흐름: 3년 전 → 최근 1년 순서', () {
      final f = p.results.first.flow!;
      expect(f.years.map((y) => y.yearsAgo), [3, 2, 1]);
      expect(f.activeNow, greaterThan(0));
    });

    test('가게 크기별 폐업률: 띠 5개, 시·도 행', () {
      final cafe = p.byCode('cafe')!;
      final b = cafe.base!.bySize!;
      expect(b.national.map((r) => r.band).first, '20㎡ 미만');
      expect(b.national.length, 5);
      expect(b.usesSido, isTrue);
      expect(b.national.last.maxM2, isNull); // "100㎡ 이상"
    });
  });

  test('옛 응답(새 필드 없음)도 읽는다 — 모두 null', () {
    final old = fixtureMap('compare_sparse.json')
      ..remove('delivery_zone')
      ..remove('site_timeline');
    final p = ScoreMapper.place(CompareOutDto.fromJson(old));
    expect(p.deliveryZone, isNull);
    expect(p.siteTimeline, isNull);
  });

  test('흐름 판단: 모두 닫음이 많으면 줄어드는 중', () {
    const f = BizFlow(activeNow: 10, basis: '', years: [
      FlowYear(yearsAgo: 3, opened: 1, closed: 3),
      FlowYear(yearsAgo: 2, opened: 0, closed: 2),
      FlowYear(yearsAgo: 1, opened: 2, closed: 4),
    ]);
    expect(f.trend, FlowTrend.shrinking);
    expect(f.maxCount, 4);
  });

  test('근처 더 나은 자리·빈 결과', () {
    final n = ScoreMapper.nearby(NearbyBetterDto.fromJson(fixtureMap('nearby_better.json')));
    expect(n.items, isNotEmpty);
    expect(n.items.first.gainPp, greaterThan(n.items.last.gainPp - 0.0001));
    expect(n.items.first.address, '서울특별시 노원구 동일로214길 32');
    final e = ScoreMapper.nearby(NearbyBetterDto.fromJson(fixtureMap('nearby_better_empty.json')));
    expect(e.items, isEmpty);
    expect(e.radiusM, 200);
  });

  test('레이어 목록·원 목록', () {
    final layers = (fixture('map_layers.json') as List).map((e) => ScoreMapper.layer(MapLayerDto.fromJson(e))).toList();
    expect(layers.map((l) => l.id), ['favorable', 'delivery_zones', 'region_rates']);
    expect(layers.firstWhere((l) => l.id == 'favorable').needsBiz, isTrue);
    final fav = ScoreMapper.circles(MapCirclesDto.fromJson(fixtureMap('map_favorable.json')));
    expect(fav.blockM, 500);
    expect(fav.items.first.value, isNotNull);
    expect(fav.items.length, lessThanOrEqualTo(800));
  });

  group('GetMapCircles', () {
    final repo = FakeMapRepository();
    final get = GetMapCircles(repo);
    const fav = MapLayerInfo(
        id: 'favorable', name: '', kind: '예측', needsBiz: true, legend: '', basis: '', available: true);
    const dz = MapLayerInfo(
        id: 'delivery_zones', name: '', kind: '참고', needsBiz: false, legend: '', basis: '', available: true);

    test('업종이 필요한 레이어는 업종 없이 부르지 않는다', () async {
      final r = await get(fav, viewport: noryangView);
      expect(r.items, isEmpty);
      expect(repo.circleCalls, isEmpty);
    });

    test('배달 상권은 화면 범위(조금 넓혀)만 남긴다', () async {
      final r = await get(dz, viewport: noryangView);
      expect(r.items.map((c) => c.label), contains('노원역9번 출구'));
      final all = await repo.deliveryZones();
      expect(r.items.length, lessThan(all.items.length));
    });
  });

  group('MapRepositoryImpl', () {
    setUp(() => SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty());

    (MapRepositoryImpl, FakeAdapter) make({DateTime Function()? now, Duration delay = Duration.zero}) {
      final dio = Dio(BaseOptions(baseUrl: 'http://test'));
      final a = FakeAdapter((o) => switch (o.path) {
            '/v1/map/delivery_zones' => (200, fixtureText('map_delivery_zones.json')),
            '/v1/map/favorable' => (200, fixtureText('map_favorable.json')),
            '/v1/map/layers' => (200, fixtureText('map_layers.json')),
            _ => (404, '{"detail":"x"}'),
          }, delay: delay);
      dio.httpClientAdapter = a;
      return (MapRepositoryImpl(LocscoreApi(dio), SharedPreferencesAsync(), now: now), a);
    }

    List<Uri> fav(FakeAdapter a) => a.calls.where((c) => c.path == '/v1/map/favorable').toList();

    test('배달 상권: 하루 한 번만 받고 기기에 저장', () async {
      var t = DateTime(2026, 12, 14, 9);
      final (r1, a1) = make(now: () => t);
      expect((await r1.deliveryZones()).items, isNotEmpty);
      expect(a1.calls.length, 1);

      final (r2, a2) = make(now: () => t.add(const Duration(hours: 5))); // 앱 다시 켬
      expect((await r2.deliveryZones()).items.length, 60);
      expect(a2.calls, isEmpty);

      t = t.add(const Duration(days: 1, minutes: 1));
      final (r3, a3) = make(now: () => t);
      await r3.deliveryZones();
      expect(a3.calls.length, 1);
    });

    test('같은 레이어 새 요청이 오면 이전 요청은 끊긴다', () async {
      final (r, _) = make(delay: const Duration(milliseconds: 200));
      final first = r.circles('favorable', bizCode: 'cafe', viewport: noryangView);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final second = r.circles('favorable',
          bizCode: 'cafe',
          viewport: const MapViewport(bounds: MapBounds(minLat: 37.6, minLon: 127.0, maxLat: 37.7, maxLon: 127.1), zoom: 13));
      await expectLater(first, throwsA(isA<CancelledFailure>()));
      expect((await second).items, isNotEmpty);
    });

    test('같은 보기는 캐시', () async {
      final (r, a) = make();
      await r.circles('favorable', bizCode: 'cafe', viewport: noryangView);
      await r.circles('favorable', bizCode: 'cafe', viewport: noryangView);
      expect(fav(a).length, 1);
      expect(fav(a).single.queryParameters['zoom'], '14');
    });

    test('화면보다 넓게 받아 두고, 조금 움직인 화면은 다시 묻지 않는다', () async {
      final (r, a) = make();
      await r.circles('favorable', bizCode: 'cafe', viewport: noryangView);
      final q = fav(a).single.queryParameters;
      final b = noryangView.bounds;
      expect(double.parse(q['min_lat'] as String), lessThan(b.minLat));
      expect(double.parse(q['max_lon'] as String), greaterThan(b.maxLon));

      const d = 0.004; // 화면의 약 8%
      await r.circles('favorable',
          bizCode: 'cafe',
          viewport: MapViewport(
              bounds: MapBounds(minLat: b.minLat + d, minLon: b.minLon - d, maxLat: b.maxLat + d, maxLon: b.maxLon - d),
              zoom: noryangView.zoom + 0.4));
      expect(fav(a).length, 1);

      await r.circles('favorable', bizCode: 'chicken', viewport: noryangView); // 업종이 다르면 새로
      await r.circles('favorable', bizCode: 'cafe', viewport: MapViewport(bounds: b, zoom: 11)); // 묶음 단계가 달라도
      expect(fav(a).length, 3);
    });

    test('넓게 받다가 서버가 원을 더 크게 묶으면 화면 범위만 다시 받는다', () async {
      final (r, a) = make(); // 응답 block_m 500 → 확대 16에서는 100이어야 함
      final v = MapViewport(bounds: noryangView.bounds, zoom: 16);
      await r.circles('favorable', bizCode: 'cafe', viewport: v);
      expect(fav(a).length, 2);
      expect(fav(a).last.queryParameters['min_lat'], v.bounds.minLat.toStringAsFixed(5));
      await r.circles('favorable', bizCode: 'cafe', viewport: v);
      expect(fav(a).length, 2);
    });

    test('받는 범위는 격자에 맞춰진다', () {
      final b = noryangView.bounds;
      final w = MapRepositoryImpl.requestBounds(b);
      final w2 = MapRepositoryImpl.requestBounds(
          MapBounds(minLat: b.minLat + 0.0001, minLon: b.minLon + 0.0001, maxLat: b.maxLat + 0.0001, maxLon: b.maxLon + 0.0001));
      expect(w, w2);
      expect(w!.maxLat - w.minLat, lessThan((b.maxLat - b.minLat) * 2.1));
    });

    test('서버가 받는 범위(한국) 밖으로는 넓히지 않는다', () async {
      // 제주 남쪽 끝을 넓게 보는 화면
      final w = MapRepositoryImpl.requestBounds(const MapBounds(minLat: 32.6, minLon: 125.5, maxLat: 34.0, maxLon: 127.5))!;
      expect(w.minLat, 32.5);
      expect(MapRepositoryImpl.requestBounds(const MapBounds(minLat: 10, minLon: 100, maxLat: 11, maxLon: 101)), isNull);

      final (r, a) = make();
      final out = await r.circles('favorable',
          bizCode: 'cafe', viewport: const MapViewport(bounds: MapBounds(minLat: 10, minLon: 100, maxLat: 11, maxLon: 101), zoom: 12));
      expect(out.items, isEmpty);
      expect(a.calls, isEmpty);
    });

    test('묶음 크기 표는 서버 값: 같은 단계 안 확대는 다시 묻지 않는다', () async {
      final (r, a) = make();
      final l = (await r.layers()).firstWhere((l) => l.id == 'favorable');
      expect(l.blockFor(13.2), 500);
      expect(l.blockFor(16), 100);
      expect(l.blockFor(4), 10000);
      await r.circles('favorable', bizCode: 'cafe', viewport: MapViewport(bounds: noryangView.bounds, zoom: 13.1));
      await r.circles('favorable', bizCode: 'cafe', viewport: MapViewport(bounds: noryangView.bounds, zoom: 14.6));
      expect(fav(a).length, 1);
    });

    test('레이어 목록을 받지 못하면 마지막으로 받은 것을 쓴다', () async {
      final (r1, _) = make();
      expect(await r1.layers(), hasLength(3));
      final dio = Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = FakeAdapter((_) => (503, '{"detail":"x"}'));
      final r2 = MapRepositoryImpl(LocscoreApi(dio), SharedPreferencesAsync());
      final again = await r2.layers();
      expect(again.first.blockByZoom, isNotNull);
    });
  });

  test('근처 더 나은 자리 API 질의', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'));
    final a = FakeAdapter((o) => (200, fixtureText('nearby_better.json')));
    dio.httpClientAdapter = a;
    final repo = ScoreRepositoryImpl(LocscoreApi(dio));
    const q = CoordQuery(LatLng(37.657136, 127.062513));
    await repo.nearbyBetter(q, 'cafe');
    await repo.nearbyBetter(q, 'cafe'); // 캐시
    expect(a.calls.length, 1);
    expect(a.calls.single.path, '/v1/nearby_better');
    expect(a.calls.single.queryParameters, containsPair('biz_type', 'cafe'));
    expect(a.calls.single.queryParameters, containsPair('lat', '37.657136'));
  });

  test('점수 근거 약함(evidence): 자리 기준·업종별(옆 칸 값)·근거 충분·옛 서버', () {
    // 강화군 한적한 곳: 300m 안 3곳 → 근거 약함, 점수는 그대로(97.1)
    final sparse = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_evidence_sparse.json')));
    expect(sparse.evidence!.weak, isTrue);
    expect(sparse.evidence!.nearbyStores300m, 3);
    expect(sparse.evidence!.nearbyLevel, '적음');
    expect(sparse.evidence!.siteNoRecords, isTrue);
    expect(sparse.evidence!.notes, hasLength(2));
    expect(sparse.evidence!.basis, contains('300m'));
    expect(sparse.byCode('cafe')!.score, 97.1);
    expect(sparse.byCode('cafe')!.weakEvidence, isTrue);
    // 건물 없는 핀 + 옆 칸 값(업종별에서만)
    final nb = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_evidence_neighbor.json')));
    expect(nb.evidence!.buildingUnknown, isTrue);
    expect(nb.evidence!.neighborCellsOnly, isFalse);
    expect(nb.evidence!.siteNoRecords, isNull);
    expect(nb.results.first.evidence!.neighborCellsOnly, isTrue);
    expect(nb.results.first.evidence!.notes.last, contains('옆 칸'));
    // 근거 충분(소공로 63, 616곳 '보통')
    final ok = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_evidence_normal.json')));
    expect(ok.evidence!.weak, isFalse);
    expect(ok.evidence!.nearbyLevel, '보통');
    expect(ok.evidence!.notes, isEmpty);
    expect(ok.results.any((r) => r.weakEvidence), isFalse);
    // evidence 를 보내지 않는 옛 서버
    final old = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_delivery.json')));
    expect(old.evidence, isNull);
    expect(old.byCode('cafe')!.weakEvidence, isFalse);
  });

  test('대형점포 거리: 건물 테두리 기준 · 넓이 추정은 "약" · 0m 는 "바로 앞" · 가운데 거리는 자세히에만', () {
    // 신세계백화점 바로 앞 건물(서버: 0m 넓이 추정, 가운데 85m, same_building 없음)
    final front = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_large_front.json'))).byCode('cafe')!.largeStore!;
    expect(front.nearest!.distanceM, 0);
    expect(front.nearest!.approx, isTrue);
    expect(front.nearest!.centerDistanceM, 85);
    expect(ScoreTexts.largeDistance(front), '바로 앞');
    expect(ScoreTexts.largeShort(front), '바로 앞 · 가까운 편');
    expect(ScoreTexts.largeDistanceNote(front.nearest!), '거리는 건물 테두리까지(건물 넓이로 어림) · 건물 가운데까지 85m');
    // 롯데백화점 동탄점 남쪽 155m 핀(테두리 77m, 가운데 168m)
    final south = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_large_south.json'))).byCode('cafe')!.largeStore!;
    expect(ScoreTexts.largeDistance(south), '약 77m');
    expect(ScoreTexts.largeNearest(south), '롯데백화점 동탄점 · 약 77m');
    // 동탄 안 핀: 넓이 추정 같은 건물 → 거리 대신 '건물 안일 수 있음', 거리로 쓸 때는 '바로 앞'
    final inside = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_large_inside.json'))).byCode('cafe')!.largeStore!;
    expect(ScoreTexts.largeShort(inside), '이 건물 안일 수 있음');
    expect(ScoreTexts.largeDistance(inside), '바로 앞');
    // 옛 서버(distance_basis·center_distance_m 없음): 그대로 숫자, 자세히 문장 없음
    final old = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_delivery.json'))).byCode('cafe')!.largeStore!;
    expect(old.nearest!.approx, isFalse);
    expect(ScoreTexts.largeDistanceNote(old.nearest!), isNull);
    expect(ScoreTexts.largeDistance(old), '255m');
  });

  test('대형점포 같은 건물(same_building): 판정·추정 표시·주의', () {
    final j = fixtureMap('compare_same_building.json');
    final p = ScoreMapper.place(CompareOutDto.fromJson(j));
    final cafe = p.byCode('cafe')!.largeStore!;
    expect(cafe.inBuilding, isTrue);
    expect(cafe.sameBuilding!.name, '롯데백화점 노원점');
    expect(cafe.sameBuilding!.estimated, isFalse);
    expect(cafe.sameBuilding!.effect!.verdict, LargeStoreVerdict.worse);
    expect(cafe.sameBuilding!.effect!.diffPp, 5.7);
    expect(cafe.caution, isTrue);
    expect(ScoreTexts.largeShort(cafe), '이 건물 안');
    // 거리로는 '가까우면 유리'여도 같은 건물 판정이 불리면 주의
    final pharm = p.byCode('pharmacies')!.largeStore!;
    expect(pharm.verdict, LargeStoreVerdict.better);
    expect(pharm.caution, isTrue);
    // 표본 없음 · 차이 뚜렷하지 않음 → 문장·주의 없음
    final karaoke = p.byCode('karaoke_rooms')!.largeStore!;
    expect(karaoke.sameBuilding!.effect, isNull);
    expect(karaoke.caution, isFalse);
    final snack = p.byCode('snack')!.largeStore!;
    expect(snack.sameBuilding!.shownEffect, isNull);
    expect(ScoreTexts.sameBuildingHeadline('분식', snack.sameBuilding!), isNull);
    // 대지 넓이 추정
    final r = (j['results'] as List).cast<Map<String, dynamic>>().first;
    ((r['large_store'] as Map)['same_building'] as Map)['method'] = '대지 넓이 추정';
    final est = ScoreMapper.place(CompareOutDto.fromJson(j)).results.firstWhere((s) => s.code == r['biz_type']).largeStore!;
    expect(ScoreTexts.largeShort(est), '이 건물 안일 수 있음');
    expect(est.inBuilding, isFalse); // 추정은 '건물 안'으로 치지 않는다
    ((r['large_store'] as Map)['same_building'] as Map)['method'] = '넓이 추정'; // 지금 서버 이름
    expect(ScoreMapper.place(CompareOutDto.fromJson(j)).results.firstWhere((s) => s.code == r['biz_type']).largeStore!.inBuilding, isFalse);
    ((r['large_store'] as Map)['same_building'] as Map)['method'] = '건물 외곽선';
    expect(ScoreMapper.place(CompareOutDto.fromJson(j)).results.firstWhere((s) => s.code == r['biz_type']).largeStore!.inBuilding, isTrue);
    // same_building 이 없는 기존 응답
    final old = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_delivery.json'))).byCode('cafe')!.largeStore!;
    expect(old.inBuilding, isFalse);
    expect(old.caution, isTrue);
  });
}
