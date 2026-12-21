import '../../util/lat_lng.dart';

/// 같은 업종으로 근처에 이 자리보다 유리한 자리(같은 자리 이력 넣기 전 값끼리 비교).
class NearbyBetter {
  const NearbyBetter({
    required this.bizCode,
    required this.bizName,
    this.baseP,
    required this.radiusM,
    required this.basis,
    required this.items,
    this.excluded = 0,
  });

  /// 서버가 같은 업종 밀집으로 본 후보 수(목록에 crowded 로 오지 않았을 때도 알 수 있게).
  final int excluded;

  final String bizCode, bizName;

  /// 이 자리의 (이력 넣기 전) 생존 확률.
  final double? baseP;
  final int radiusM;
  final String basis;

  /// 더 나은 순. 비면 "반경 안에서는 이 자리가 가장 나은 편".
  final List<BetterSpot> items;
}

class BetterSpot {
  const BetterSpot({
    required this.position,
    this.address,
    required this.distanceM,
    required this.pSurvive3y,
    required this.score,
    required this.gainPp,
    this.sameBiz,
    this.crowded,
    this.crowdedReasons = const [],
  });

  final LatLng position;
  final String? address;
  final double distanceM;
  final double pSurvive3y;
  final double score;

  /// 이 자리보다 몇 %p 높은가.
  final double gainPp;

  /// 그 후보 둘레(반경 500m) 같은 업종 현황. 옛 서버면 null.
  final SpotDensity? sameBiz;

  /// 서버가 "기준 자리보다 밀집"이라고 직접 표시한 값(있으면 우선).
  final bool? crowded;

  /// 밀집으로 본 이유(서버 문장 그대로, 짧게).
  final List<String> crowdedReasons;

  /// 기준 자리([originBand])보다 같은 업종이 더 몰린 후보인가.
  bool crowdedThan(int? originBand) => crowded ?? (originBand != null && sameBiz?.bandIndex != null && sameBiz!.bandIndex! > originBand);
}

/// 후보 둘레 같은 업종 수(센 숫자).
class SpotDensity {
  const SpotDensity({required this.activeNow, this.opened1y, this.closed1y, this.bandIndex, this.position, this.r100, this.lowcostR100, this.lowcostR300});

  /// 참고 숫자(밀집 판정에는 쓰지 않음): 100m 안 같은 업종 · 저가 커피 프랜차이즈(카페만).
  final int? r100, lowcostR100, lowcostR300;

  final int activeNow;
  final int? opened1y, closed1y;

  /// 밀집 구간(0 = 가장 적음). 업종별 밀집 효과([Cluster.bands])와 같은 구간.
  final int? bandIndex;

  /// "적은 편" · "보통" · "많은 편"
  final String? position;
}
