/// 업종별 밀집 효과: 개업 때 반경 500m 같은 업종 수에 따라 3년 폐업률이 어떻게 달랐나.
/// 실제 기록의 경향이며 원인·예측이 아니다. 점수에는 넣지 않는다.
class Cluster {
  const Cluster({required this.verdict, this.diffPp, required this.bands, this.activeNow, this.bandIndex, this.position, required this.basis});

  final ClusterVerdict verdict;

  /// 같은 업종 많은 구간 − 적은 구간 3년 폐업률(%p, 시·도 감안). + 면 뭉친 곳에서 더 닫음.
  final double? diffPp;

  /// 같은 업종 적은 구간 → 많은 구간.
  final List<ClusterBand> bands;

  /// 이 자리 반경 500m 지금 같은 업종 수. 흐름 자료가 없는 칸이면 null.
  final int? activeNow;
  final int? bandIndex;

  /// "적은 편" · "보통" · "많은 편"
  final String? position;
  final String basis;
}

class ClusterBand {
  const ClusterBand({required this.band, required this.closed3y, required this.n});

  /// "5~13곳"
  final String band;
  final double closed3y;
  final int n;
}

/// worse = 뭉치면 불리, better = 뭉치면 유리, unclear = 차이 뚜렷하지 않음(판정 문장 없이 숫자만).
enum ClusterVerdict { worse, better, unclear }

/// 그 자리 자체의 같은 업종 밀집 경고(서버 `crowd`). '몰리면 불리' 업종에서만 [crowded] 가 참이 된다.
/// 점수는 바꾸지 않는다 — 모델이 보지 못하는 경쟁(저가커피 밀집 등)을 따로 알리는 표시.
class Crowd {
  const Crowd({required this.crowded, this.reasons = const [], this.r100, this.lowcostR100, this.lowcostR300, this.opened1y});

  final bool crowded;

  /// 화면에 그대로 보일 짧은 이유("100m 안 카페 4곳", "저가커피 3곳").
  final List<String> reasons;

  /// 100m 안 같은 업종 수 · 저가 프랜차이즈 수(카페만) · 최근 1년 같은 업종 개업(반경 500m).
  final int? r100, lowcostR100, lowcostR300, opened1y;
}
