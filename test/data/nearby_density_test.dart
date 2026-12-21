import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/data/dto/locscore_dto.dart';
import 'package:locscore_app/data/mappers/score_mapper.dart';
import 'package:locscore_app/domain/entities/cluster.dart';
import 'package:locscore_app/presentation/common/score_texts.dart';

void main() {
  Map<String, dynamic> base() => jsonDecode(File('test/fixtures/nearby_better.json').readAsStringSync()) as Map<String, dynamic>;

  test('근처 자리: 후보 둘레 같은 업종 수를 읽고, 기준 자리보다 몰린 후보를 가린다', () {
    final j = base();
    final items = (j['items'] as List).cast<Map<String, dynamic>>();
    items[0]['same_biz'] = {'active_now': 48, 'opened_1y': 6, 'closed_1y': 9, 'band_index': 4, 'position': '많은 편'};
    items[1]['same_biz'] = {'active_now': 12, 'opened_1y': 0, 'closed_1y': 0, 'band_index': 1, 'position': '적은 편'};
    items[2]['crowded'] = true; // 서버가 직접 표시하면 그 값이 먼저
    final n = ScoreMapper.nearby(NearbyBetterDto.fromJson(j));
    expect(n.items[0].crowdedThan(2), isTrue);
    expect(n.items[1].crowdedThan(2), isFalse);
    expect(n.items[2].crowdedThan(2), isTrue);
    expect(n.items[3].sameBiz, isNull); // 옛 서버: 정보 없으면 가리지 않는다
    expect(n.items[3].crowdedThan(2), isFalse);
    expect(n.items[0].crowdedThan(null), isFalse); // 기준 자리 구간을 모르면 가리지 않는다
    expect(ScoreTexts.spotDensity('카페', n.items[0].sameBiz!), '주변 카페 48곳 · 많은 편 · 1년 +6 −9');
    expect(ScoreTexts.spotDensity('카페', n.items[1].sameBiz!), '주변 카페 12곳 · 적은 편');
  });

  test('업종 구분 문구: 몰리면 불리 · 모이면 유리 · 뚜렷하지 않음', () {
    expect(ScoreTexts.clusterTag(ClusterVerdict.worse), '몰리면 불리');
    expect(ScoreTexts.clusterTag(ClusterVerdict.better), '모이면 유리');
    expect(ScoreTexts.clusterTag(ClusterVerdict.unclear), isNull);
    expect(ScoreTexts.nearbyCluster('카페', ClusterVerdict.worse, hidden: 2), contains('카페가 몰린 곳 2곳은 추천에서 뺐어요'));
    expect(ScoreTexts.nearbyCluster('한식', ClusterVerdict.better), contains('모여 있는 곳에서 폐업이 적었던'));
    expect(ScoreTexts.nearbyCluster('약국', null), isNull);
  });

  test('실제 서버 응답(동탄대로 646-2 카페): 후보 8곳 중 더 몰린 3곳이 가려지고 5곳이 남는다', () {
    final j = jsonDecode(File('test/fixtures/nearby_better_density.json').readAsStringSync()) as Map<String, dynamic>;
    final n = ScoreMapper.nearby(NearbyBetterDto.fromJson(j));
    final crowded = n.items.where((s) => s.crowdedThan(2)).toList();
    expect(n.items.length, 8);
    expect(crowded.map((s) => s.sameBiz!.activeNow), [33, 24, 36]);
    expect(ScoreTexts.spotDensity('카페', crowded.first.sameBiz!, crowded: true), '주변 카페 33곳 · 이 자리보다 많음 · 1년 +2 −4');
    expect(ScoreTexts.spotDensity('카페', n.items.first.sameBiz!), '주변 카페 3곳 · 적은 편');
  });

  test('밀집 판정 확장: 서버 crowded·이유, 자리 자체의 crowd 경고', () {
    final j = base();
    final items = (j['items'] as List).cast<Map<String, dynamic>>();
    items[0]['crowded'] = true;
    items[0]['crowded_reasons'] = ['100m 안 카페 4곳', '저가커피 3곳'];
    items[0]['same_biz'] = {'active_now': 20, 'band_index': 2, 'position': '보통', 'r100': 4, 'lowcost_r100': 3};
    final n = ScoreMapper.nearby(NearbyBetterDto.fromJson(j));
    expect(n.items[0].crowded, isTrue);
    expect(n.items[0].crowdedReasons, ['100m 안 카페 4곳', '저가커피 3곳']);
    expect(n.items[1].crowdedReasons, isEmpty);

    final c = jsonDecode(File('test/fixtures/compare_address.json').readAsStringSync()) as Map<String, dynamic>;
    final rs = (c['results'] as List).cast<Map<String, dynamic>>();
    rs[0]['crowd'] = {'crowded': true, 'reasons': ['가장 몰린 구간', '저가커피 3곳'], 'r100': 5, 'lowcost_r100': 3, 'lowcost_r300': 6, 'opened_1y': 7};
    final p = ScoreMapper.place(CompareOutDto.fromJson(c));
    expect(p.results.firstWhere((r) => r.crowd != null).crowd!.reasons, ['가장 몰린 구간', '저가커피 3곳']);
    expect(p.results.where((r) => r.crowd == null).length, p.results.length - 1); // 옛 서버 형태는 null
    expect(ScoreTexts.nearbyAllCrowded('카페'), '이 근처는 카페가 몰려 있어 추천할 자리가 없어요');
    expect(ScoreTexts.nearbyAllCrowded('중식'), '이 근처는 중식이 몰려 있어 추천할 자리가 없어요');
  });

  test('실제 서버 응답(가산 저가 커피 밀집지, 카페): 자리 경고 · 추천 5곳 · 제외 5곳과 이유', () {
    final n = ScoreMapper.nearby(NearbyBetterDto.fromJson(jsonDecode(File('test/fixtures/nearby_better_crowded.json').readAsStringSync()) as Map<String, dynamic>));
    final out = n.items.where((s) => s.crowded ?? false).toList();
    expect(n.excluded, 5);
    expect(out.length, 5);
    expect(n.items.length - out.length, 5);
    expect(out.first.crowdedReasons.single, contains('가장 몰린 구간'));
    final p = ScoreMapper.place(CompareOutDto.fromJson(jsonDecode(File('test/fixtures/compare_crowd.json').readAsStringSync()) as Map<String, dynamic>));
    final cafe = p.byCode('cafe')!;
    expect(cafe.crowd!.crowded, isTrue);
    expect(cafe.crowd!.reasons.single, '반경 500m 카페 132곳(가장 몰린 구간)');
    expect(ScoreTexts.crowdNumbers('카페', cafe.crowd!), '100m 안 카페 4곳 · 300m 안 저가 커피 15곳 · 최근 1년 개업 8곳');
    expect(p.results.where((r) => r.crowd?.crowded ?? false).length, 1); // 다른 업종은 경고 없음
  });
}
