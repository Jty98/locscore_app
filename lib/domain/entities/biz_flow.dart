/// 반경 500m 같은 업종의 흐름(센 숫자, 예측 아님).
class BizFlow {
  const BizFlow({required this.activeNow, required this.years, required this.basis});

  final int activeNow;

  /// 오래된 해부터(3년 전 → 최근 1년). 화면 왼쪽부터 그 순서로.
  final List<FlowYear> years;
  final String basis;

  /// 세 해 모두 폐업이 더 많으면 줄어드는 중, 모두 개업이 더 많으면 늘어나는 중. 좋다·나쁘다 판단은 하지 않는다.
  FlowTrend get trend {
    if (years.isEmpty) return FlowTrend.mixed;
    if (years.every((y) => y.closed > y.opened)) return FlowTrend.shrinking;
    if (years.every((y) => y.opened > y.closed)) return FlowTrend.growing;
    return FlowTrend.mixed;
  }

  int get maxCount => years.fold(0, (m, y) => [m, y.opened, y.closed].reduce((a, b) => a > b ? a : b));
}

class FlowYear {
  const FlowYear({required this.yearsAgo, required this.opened, required this.closed});

  /// 1 = 자료 기준일 전 12개월.
  final int yearsAgo;
  final int opened, closed;
}

enum FlowTrend { shrinking, growing, mixed }
