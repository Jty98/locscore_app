import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/data/dto/locscore_dto.dart';
import 'package:locscore_app/data/mappers/score_mapper.dart';

import '../support/fixtures.dart';

void main() {
  group('compare — 주소, 큰 건물(서울 중구 세종대로 110)', () {
    final p = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_address.json')));

    test('서버가 준 순서 그대로(평균 대비 차이 높은 순)', () {
      final raw = (fixtureMap('compare_address.json')['results'] as List).map((e) => e['biz_type']).toList();
      expect(p.results.map((r) => r.code).toList(), raw);
      final vs = p.results.map((r) => r.vsTypicalPp!).toList();
      for (var i = 1; i < vs.length; i++) {
        expect(vs[i - 1] >= vs[i], isTrue);
      }
    });

    test('지역·위치·같은 자리(큰 건물)', () {
      expect(p.sido, '서울특별시');
      expect(p.sgg, '중구');
      expect(p.matchedAddress, '서울특별시 중구 세종대로 110');
      expect(p.site!.bigSite, isTrue);
      expect(p.site!.found, isTrue);
      expect(p.position.lat, closeTo(37.566, 0.01));
    });

    test('음식점은 site·biz_base·rank_in_sido 가 있고 서비스 업종은 site 가 없다', () {
      final cafe = p.byCode('cafe')!;
      expect(cafe.site, isNotNull);
      expect(cafe.base!.national.closed3y, greaterThan(0));
      expect(cafe.base!.sidoName, '서울특별시');
      expect(cafe.base!.regionalDiffBig, isTrue);
      expect(cafe.sidoRank!.sido, '서울특별시');
      expect(cafe.strengths.every((f) => f.effectPp > 0), isTrue);
      expect(cafe.weaknesses.every((f) => f.effectPp < 0), isTrue);
      expect(p.byCode('pharmacies')!.site, isNull);
      expect(p.byCode('pharmacies')!.basis, contains('보통 크기'));
    });

    test('facts 있음', () {
      expect(p.facts!.available, isTrue);
      expect(p.facts!.items, isNotEmpty);
      expect(p.facts!.radiusM, 300);
    });
  });

  test('compare — 위경도, 같은 자리 기록 없음(found=false)', () {
    final p = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_latlon.json')));
    expect(p.matchedAddress, isNull);
    expect(p.site!.found, isFalse);
    expect(p.site!.bigSite, isFalse);
    expect(p.results, hasLength(9));
  });

  test('compare — null 이 많은 경우(facts available=false, region·area·biz_base 없음)', () {
    final p = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_sparse.json')));
    expect(p.facts!.available, isFalse);
    expect(p.facts!.items, isEmpty);
    expect(p.regionLabel, isNull);
    expect(p.area, isNull);
    expect(p.results.every((r) => r.vsTypicalPp == null && r.base == null && r.sidoRank == null), isTrue);
  });

  for (final b in ['cafe', 'pharmacies', 'karaoke_rooms']) {
    test('score — $b', () {
      final s = ScoreMapper.biz(ScoreOutDto.fromJson(fixtureMap('score_$b.json')));
      expect(s.code, b);
      expect(s.pSurvive3y, inInclusiveRange(0, 1));
      expect(s.score, inInclusiveRange(0, 100));
      if (b == 'cafe') {
        expect(s.site, isNotNull);
      } else {
        expect(s.site, isNull);
      }
    });
  }

  test('biz_types · suggest', () {
    final types = (fixture('biz_types.json') as List).map((e) => ScoreMapper.bizType(BizTypeDto.fromJson(e))).toList();
    expect(types.map((t) => t.code), containsAll(['cafe', 'pharmacies', 'karaoke_rooms']));
    final s = SuggestOutDto.fromJson(fixtureMap('suggest.json')).items.map(ScoreMapper.suggestion).toList();
    expect(s.first.address, '서울특별시 중구 세종대로');
    expect(s.first.hasBuildingNumber, isFalse);
  });

  test('모르는 필드는 무시한다(서버는 필드를 더하기만 함)', () {
    final j = fixtureMap('score_cafe.json')..['new_field_from_future'] = {'x': 1};
    (j['headline'] as Map)['another'] = 'y';
    expect(() => ScoreOutDto.fromJson(j), returnsNormally);
  });
}
