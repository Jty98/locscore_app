/// 예정 면적(㎡)을 넣었을 때의 면적 반영 결과. 면적을 넣지 않으면 없음(null).
class SizeScore {
  const SizeScore({required this.available, this.areaM2, this.band, this.bandIndex, this.changePp, this.bands = const [], this.note});

  /// false: 서비스 업종(보통 크기 기준으로만 계산) 등 — 점수는 입지 점수 그대로, [note] 를 작게 보인다.
  final bool available;
  final double? areaM2;

  /// 넣은 면적이 든 띠("33~50㎡")와 [bands] 안 순서.
  final String? band;
  final int? bandIndex;

  /// 면적 모를 때(입지 점수) 대비 %p.
  final double? changePp;

  /// 이 자리에서 크기를 바꾸면: 작은 띠 → 큰 띠.
  final List<SizeBandScore> bands;
  final String? note;
}

class SizeBandScore {
  const SizeBandScore({required this.band, this.repM2, required this.pSurvive3y, this.score});

  final String band;

  /// 이 띠를 대표해 계산한 면적. 띠를 고르면 이 값으로 다시 조회한다.
  final double? repM2;
  final double pSurvive3y;
  final double? score;
}
