import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/data/api/locscore_api.dart';
import 'package:locscore_app/data/dto/locscore_dto.dart';
import 'package:locscore_app/data/mappers/score_mapper.dart';
import 'package:locscore_app/data/repositories/score_repository_impl.dart';
import 'package:locscore_app/domain/entities/area_hint.dart';
import 'package:locscore_app/domain/entities/cluster.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/presentation/common/score_texts.dart';
import 'package:locscore_app/util/lat_lng.dart';

import '../support/fixtures.dart';

void main() {
  const nowon = CoordQuery(LatLng(37.657136, 127.062513));

  test('면적 반영 응답: size · cluster 매핑', () {
    final p = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_area.json')));
    final cafe = p.byCode('cafe')!;
    expect(cafe.sizeApplied, isTrue);
    expect(cafe.size!.areaM2, 45);
    expect(cafe.size!.band, '33~50㎡');
    expect(cafe.size!.bandIndex, 2);
    expect(cafe.size!.bands.map((b) => b.band), ['20㎡ 미만', '20~33㎡', '33~50㎡', '50~100㎡', '100㎡ 이상']);
    expect(cafe.pSurvive3y, cafe.size!.bands[2].pSurvive3y); // 맨 위 값이 이미 면적 반영 값
    expect(cafe.typicalP, closeTo(0.6736, 1e-9)); // 같은 기준(전체 모델)의 평균
    expect(cafe.basis, '가게 크기(45㎡) + 같은 자리 이력 반영');
    expect(ScoreTexts.sizeShort(cafe.size), '45㎡ 기준 · 크기 반영 전보다 +5.2%p');

    expect(cafe.cluster!.verdict, ClusterVerdict.worse);
    expect(cafe.cluster!.bands.length, 5);
    expect(cafe.cluster!.bandIndex, 4);
    expect(ScoreTexts.clusterHere('카페', cafe.cluster!), '이 자리 반경 500m 안 카페 78곳 · 많은 편');

    // 서비스 업종: 면적을 받지 않는다 — 점수는 그대로, 안내만.
    final pharm = p.byCode('pharmacies')!;
    expect(pharm.sizeApplied, isFalse);
    expect(pharm.size!.note, contains('보통 크기'));
    expect(ScoreTexts.sizeShort(pharm.size), '평균 크기 기준으로만 계산돼요');
    expect(pharm.cluster!.verdict, ClusterVerdict.better);
    expect(ScoreTexts.clusterHeadline('약국', pharm.cluster!), '약국은 같은 업종이 모여 있는 곳에서 폐업이 적었어요');
    expect(ScoreTexts.clusterHeadline('한식', p.byCode('korean')!.cluster!), isNull);
  });

  test('옛 응답(size·cluster 없음)도 그대로', () {
    final p = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_address.json')));
    expect(p.results.every((r) => r.size == null && !r.sizeApplied), isTrue);
    expect(ScoreTexts.sizeShort(null), isNull);
  });

  test('면적 기본값(/v1/area_hint): 자리마다 한 번만 부르고, 안내 두 줄', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'));
    final adapter = FakeAdapter((o) => (200, fixtureText('area_hint_floor.json')));
    dio.httpClientAdapter = adapter;
    final repo = ScoreRepositoryImpl(LocscoreApi(dio));
    const place = AddressQuery('서울특별시 노원구 상계로3길 21, 1층');
    final h = await repo.areaHint(place);
    await repo.areaHint(place); // 캐시
    expect(adapter.calls.length, 1);
    expect(adapter.calls.single.path, '/v1/area_hint');
    expect(adapter.calls.single.queryParameters['address'], '서울특별시 노원구 상계로3길 21, 1층'); // 층·호 그대로
    await repo.areaHint(nowon);
    expect(adapter.calls.last.queryParameters.keys, containsAll(['lat', 'lon']));

    expect(h.found, isTrue);
    expect(h.level, AreaHintLevel.floor);
    expect(h.areaM2, 42.0);
    expect(ScoreTexts.areaHintLine(h), '이 건물 1층 가게들의 면적(8곳, 41.2~64㎡)을 넣었어요. 지금 상태와 다를 수 있으니 실제 면적을 알면 고쳐 주세요.');
    expect(ScoreTexts.areaHintDates(h), '인허가 자료 기준 2026-12-10 · 가장 최근 기록 2026-07');

    final b = ScoreMapper.areaHint(AreaHintDto.fromJson(fixtureMap('area_hint_building.json')));
    expect(ScoreTexts.areaHintLine(b), startsWith('이 건물 가게들의 면적(18곳, 42~143.5㎡)을 넣었어요.'));
    expect(ScoreTexts.areaHintLine(const AreaHint(found: true, level: AreaHintLevel.floor, floor: -1, areaM2: 30, n: 1)),
        startsWith('이 건물 지하 1층 가게들의 면적(기록 1곳뿐)을 넣었어요.'));
    expect(ScoreTexts.areaHintLine(const AreaHint(found: true, level: AreaHintLevel.unit, unit: '201', areaM2: 30, n: 1)),
        startsWith('이 호실(201호)에 있던 가게의 면적을 넣었어요.'));
    // 기록 없음 / 면적이 빠진 응답은 기본값으로 쓰지 않는다
    expect(ScoreMapper.areaHint(AreaHintDto.fromJson({'found': false, 'note': '면적을 직접 넣어 주세요'})).found, isFalse);
    expect(ScoreMapper.areaHint(AreaHintDto.fromJson({'found': true})).found, isFalse);
  });

  test('area_m2 를 보내고, 면적 넣은 결과와 안 넣은 결과를 따로 캐시', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'));
    final adapter = FakeAdapter((o) => (200, fixtureText(o.uri.queryParameters.containsKey('area_m2') ? 'compare_area.json' : 'compare_delivery.json')));
    dio.httpClientAdapter = adapter;
    final repo = ScoreRepositoryImpl(LocscoreApi(dio));

    final plain = await repo.compare(nowon);
    final sized = await repo.compare(nowon, areaM2: 45);
    await repo.compare(nowon, areaM2: 45); // 캐시
    await repo.compare(nowon, areaM2: 26.4);
    expect(adapter.calls.map((u) => u.queryParameters['area_m2']), [null, '45', '26.4']);
    expect(plain.byCode('cafe')!.sizeApplied, isFalse);
    expect(sized.byCode('cafe')!.sizeApplied, isTrue);
    // 상세는 같은 면적의 비교 결과를 다시 쓴다
    expect((await repo.score(nowon, 'cafe', areaM2: 45)).sizeApplied, isTrue);
    expect(adapter.calls.length, 3);
  });

  test('여러 곳 비교: 본문에 area_m2', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://test'));
    Object? body;
    final adapter = FakeAdapter((o) {
      body = o.data;
      return (200, '{"items":[{"index":0,"ok":true,"status":200,"detail":null,"result":${fixtureText('compare_area.json')}}]}');
    });
    dio.httpClientAdapter = adapter;
    final r = await ScoreRepositoryImpl(LocscoreApi(dio)).compareMany([nowon], areaM2: 45);
    expect((body as Map)['area_m2'], 45);
    expect(r.single.result!.byCode('cafe')!.sizeApplied, isTrue);
  });

  test('반경 뽑기 · 점수 보는 법', () {
    final p = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_area.json')));
    expect(ScoreTexts.radiusOf(p.area!.landuse!.basis), '반경 500m');
    expect(ScoreTexts.radiusOf(p.area!.age!.basis), '반경 1.5km');
    expect(ScoreTexts.radiusOf(p.area!.covid!.basis), '반경 1km');
    expect(ScoreTexts.radiusOf('건축물대장 2026'), isNull);

    final plain = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_delivery.json'))).byCode('cafe')!;
    final g = ScoreTexts.scoreGuide(plain);
    expect(g.map((r) => r.title), ['3년 생존 58%', '카페 평균보다 −6.6%p', '생존 확률이 카페 자리 중 매우 낮은 편', '서울 안에서는 높은 편']);
    expect(g[0].text, startsWith('이 자리에 카페를 열었을 때'));
    expect(g[1].text, contains('6.6%p 낮아요'));
    expect(g[2].text, contains('5단계'));
  });

  test('등급 표시: 5단계 · 평균과 2%p 이내는 평균 수준 · 폐업이 드문 업종 안내', () {
    final p = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_delivery.json')));
    final cafe = p.byCode('cafe')!; // 매우 불리 19.6, −6.6%p
    expect(ScoreTexts.gradeView(cafe), (label: '매우 낮은 편', grade: '매우 불리', level: 1, average: false));
    final pharm = p.byCode('pharmacies')!; // 매우 유리 84.7, +3.4%p
    expect(ScoreTexts.gradeView(pharm), (label: '매우 높은 편', grade: '매우 유리', level: 5, average: false));
    expect(ScoreTexts.rareCloseNote(cafe), isNull);

    final karaoke = p.byCode('karaoke_rooms')!; // 서버 등급은 불리(25.0)지만 평균과 −1.4%p
    expect(karaoke.grade, '불리');
    expect(ScoreTexts.gradeView(karaoke), (label: '평균 수준', grade: '보통', level: 3, average: true));
    expect(ScoreTexts.rareCloseNote(karaoke), startsWith('노래연습장은 폐업이 드문 업종이에요(3년 안 전국 8%)'));
    final g = ScoreTexts.scoreGuide(karaoke);
    expect(g.map((r) => r.title), containsAll(['생존 확률이 노래연습장 자리 중 평균 수준', '폐업이 드문 업종']));

    expect(ScoreTexts.gradeOf(80), '매우 유리');
    expect(ScoreTexts.gradeOf(59.9), '보통');
    expect(ScoreTexts.gradeOf(0), '매우 불리');
  });
}
