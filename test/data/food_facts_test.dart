import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/data/dto/locscore_dto.dart';
import 'package:locscore_app/data/mappers/score_mapper.dart';
import 'package:locscore_app/domain/entities/place_score.dart';
import 'package:locscore_app/ui/widgets/rent_card.dart';

void main() {
  Map<String, dynamic> base() => jsonDecode(File('test/fixtures/compare_address.json').readAsStringSync()) as Map<String, dynamic>;

  test('food_facts: 점수 없는 음식점 업종과 전체 합계를 읽는다', () {
    final j = base()
      ..['food_facts'] = {
        'available': true,
        'radius_m': 500,
        'data_date': '2026-12-10',
        'grid_id': '9643_19125',
        'total': {'n_active': 166, 'opened_1y': 21, 'closed_1y': 49},
        'items': [
          {'biz_type': 'other', 'biz_name': '기타 음식점', 'n_active': 51, 'opened_1y': 13, 'closed_1y': 21},
          {'biz_type': 'korean_bbq', 'biz_name': '고깃집', 'n_active': 7, 'opened_1y': 0, 'closed_1y': 1},
        ],
        'basis': '',
      };
    final f = ScoreMapper.place(CompareOutDto.fromJson(j)).foodFacts!;
    expect(f.available, isTrue);
    expect(f.total!.nActive, 166);
    expect(f.items.map((i) => '${i.name} ${i.nActive}'), ['기타 음식점 51', '고깃집 7']);
  });

  test('food_facts: 옛 서버(필드 없음)와 범위 밖(total null)', () {
    expect(ScoreMapper.place(CompareOutDto.fromJson(base())).foodFacts, isNull);
    final j = base()..['food_facts'] = {'available': false, 'radius_m': 500, 'data_date': '', 'total': null, 'items': []};
    final f = ScoreMapper.place(CompareOutDto.fromJson(j)).foodFacts!;
    expect(f.available, isFalse);
    expect(f.total, isNull);
  });

  test('실제 서버 응답(동탄대로 646-2): 전체 166곳 · 고깃집 7곳 · 이 자리 영업 중 3곳', () {
    final j = jsonDecode(File('test/fixtures/compare_food_facts.json').readAsStringSync()) as Map<String, dynamic>;
    final p = ScoreMapper.place(CompareOutDto.fromJson(j));
    expect(p.foodFacts!.total!.nActive, 166);
    expect(p.foodFacts!.items.firstWhere((i) => i.code == 'korean_bbq').nActive, 7);
    expect(p.site!.activeNow, 3);
    expect(p.site!.closed5y, 7);
    expect(p.siteTimeline!.events.length, 12);
  });

  test('실제 서버 응답: 임대료(가까운 상권 · 상권 안)와 이 자리 영업 중 업종', () {
    PlaceScore read(String f) =>
        ScoreMapper.place(CompareOutDto.fromJson(jsonDecode(File('test/fixtures/$f').readAsStringSync()) as Map<String, dynamic>));
    final near = read('compare_food_facts.json');
    expect(near.site!.activeBiz, '고깃집 1, 기타 1, 중식 1');
    expect(near.rent!.near, isTrue);
    expect(RentCard.summary(near.rent!), '가까운 조사 상권 동탄2신도시(764m) · 1층');
    expect(RentCard.value(near.rent!), '평당 월 11.7만원');
    final inside = read('compare_rent_inside.json');
    expect(RentCard.summary(inside.rent!), '명동 상권 평균 · 1층');
    expect(RentCard.value(inside.rent!), '평당 월 52.5만원');
    expect(RentCard.primary(inside.rent!)!.recent.length, 8);
    // 옛 서버(필드 없음)
    expect(read('compare_address.json').rent, isNull);
  });

  test('이 자리 업종 이력 없음: 영업 중·최근 5년 폐업 어디에도 없을 때만', () {
    final j = jsonDecode(File('test/fixtures/compare_food_facts.json').readAsStringSync()) as Map<String, dynamic>;
    final site = ScoreMapper.place(CompareOutDto.fromJson(j)).site!; // 영업 중 고깃집·기타·중식, 폐업 카페·기타·횟집
    expect(site.noHistoryOf('한식'), isTrue);
    expect(site.noHistoryOf('카페'), isFalse);
    expect(site.noHistoryOf('중식'), isFalse);
    // 옛 서버(active_biz 없음)는 알 수 없으므로 말하지 않는다
    final old = jsonDecode(File('test/fixtures/compare_address.json').readAsStringSync()) as Map<String, dynamic>;
    expect(ScoreMapper.place(CompareOutDto.fromJson(old)).site?.noHistoryOf('한식') ?? false, isFalse);
  });
}
