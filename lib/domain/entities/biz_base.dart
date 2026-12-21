/// 업종 기본 3년 폐업률(실제 기록, 예측 아님).
class BizBase {
  const BizBase({
    required this.national,
    this.sido,
    this.sgg,
    this.sidoName,
    this.sggName,
    required this.regionalDiffBig,
    required this.basis,
    this.bySize,
  });

  final Rate national;
  final Rate? sido;
  final Rate? sgg;
  final String? sidoName;
  final String? sggName;

  /// 전국 행의 spread == "큼" (시군구끼리 차이가 우연보다 큼).
  final bool regionalDiffBig;
  final String basis;

  /// 가게 크기별 3년 폐업률. 입지 점수와 별개(점수는 크기를 넣지 않음). 없으면 null.
  final BySize? bySize;
}

/// 가게 크기(인허가 면적 띠)별 실제 3년 폐업률.
class BySize {
  const BySize({required this.national, this.sido, required this.basis});

  final List<SizeRate> national;

  /// 같은 시·도 행(띠마다 100곳 이상일 때만). 없으면 null.
  final List<SizeRate>? sido;
  final String basis;

  /// 시·도 행이 있으면 그것, 없으면 전국.
  List<SizeRate> get best => (sido != null && sido!.isNotEmpty) ? sido! : national;
  bool get usesSido => sido != null && sido!.isNotEmpty;

  /// 가장 작은 띠와 가장 큰 띠의 차이(%p, 양수 = 작을수록 더 닫음). 띠가 2개 미만이면 null.
  double? get smallVsLargePp {
    final b = best;
    if (b.length < 2) return null;
    return (b.first.closed3y - b.last.closed3y) * 100;
  }
}

class SizeRate {
  const SizeRate({required this.band, this.minM2, this.maxM2, required this.closed3y, required this.n});

  /// "20㎡ 미만", "50~100㎡" …
  final String band;
  final double? minM2, maxM2;
  final double closed3y;
  final int n;
}

class Rate {
  const Rate({required this.closed3y, required this.n});

  /// 3년 안 폐업 비율(0~1).
  final double closed3y;
  final int n;
}
