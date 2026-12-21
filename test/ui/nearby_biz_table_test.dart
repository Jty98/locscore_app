import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/domain/entities/site_timeline.dart';
import 'package:locscore_app/ui/widgets/facts_table.dart';

void main() {
  test('이 건물 영업 중: 개업 뒤 같은 업종 폐업이 없는 것만 남긴다', () {
    // 동탄대로 646-2 실제 응답 순서(최근 것부터)
    const t = SiteTimeline(basis: '', events: [
      TimelineEvent(ym: '2026-06', bizName: '카페', isOpen: false),
      TimelineEvent(ym: '2024-08', bizName: '고깃집', isOpen: true),
      TimelineEvent(ym: '2024-04', bizName: '기타 음식점', isOpen: true),
      TimelineEvent(ym: '2023-04', bizName: '카페', isOpen: true),
    ]);
    expect(NearbyBizTable.stillOpen(t).map((e) => e.bizName), ['고깃집', '기타 음식점']);
    expect(NearbyBizTable.stillOpen(null), isEmpty);
  });
}
