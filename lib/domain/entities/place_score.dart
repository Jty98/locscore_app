import '../../util/lat_lng.dart';
import 'area_facts.dart';
import 'rent.dart';
import 'area_profile.dart';
import 'biz_score.dart';
import 'delivery_zone.dart';
import 'evidence.dart';
import 'site.dart';
import 'site_timeline.dart';

/// /v1/compare 한 번의 결과.
class PlaceScore {
  const PlaceScore({
    required this.position,
    this.matchedAddress,
    this.jibun,
    this.sido,
    this.sgg,
    this.deliveryZone,
    this.siteTimeline,
    this.site,
    this.area,
    required this.results,
    required this.missing,
    this.facts,
    this.foodFacts,
    this.rent,
    this.evidence,
    required this.dataDate,
    required this.modelVersion,
  });

  final LatLng position;
  /// 도로명주소. 주소로 찾았거나, 지도에서 고른 점 50m 안에 주소가 있을 때.
  final String? matchedAddress;

  /// 지번(필지). 없으면 null.
  final String? jibun;
  final String? sido;
  final String? sgg;

  /// 배달 주문 많은 상권 안인가(참고). 통계표에 없으면 null.
  final DeliveryZone? deliveryZone;

  /// 같은 필지 개업·폐업 기록. 필지를 못 정했으면 null, 기록이 없으면 빈 목록.
  final SiteTimeline? siteTimeline;

  /// 같은 자리 이력(음식점 기준). 서비스 업종엔 없음.
  final Site? site;
  final AreaProfile? area;

  /// 서버가 준 순서 그대로(보통 가게 대비 차이 순). 다시 정렬하지 않는다.
  final List<BizScore> results;

  /// 점수 없는 업종 코드.
  final List<String> missing;
  final AreaFacts? facts;

  /// 점수 없는 음식점 업종(고깃집·기타 음식점 …)의 주변 현황. 옛 서버면 null.
  final AreaFacts? foodFacts;

  /// 상가 임대료 참고(상권 평균, 점수와 무관). 옛 서버면 null.
  final RentInfo? rent;

  /// 자리 기준 근거 약함 표시(맨 위 evidence). 옛 서버면 null.
  final Evidence? evidence;
  final String dataDate;
  final String modelVersion;

  /// 목록·즐겨찾기에 쓸 이름: 도로명주소 → 지번 → "노원구 · 지도에서 선택한 자리".
  String get displayName => matchedAddress ?? jibun ?? '${sgg == null ? '' : '$sgg · '}지도에서 선택한 자리';

  String? get regionLabel => [sido, sgg].whereType<String>().join(' ').ifEmptyNull;

  BizScore? byCode(String code) {
    for (final r in results) {
      if (r.code == code) return r;
    }
    return null;
  }
}

extension on String {
  String? get ifEmptyNull => isEmpty ? null : this;
}
