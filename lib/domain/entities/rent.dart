/// 상가 임대료 참고(한국부동산원 임대동향조사). 점수와 무관하고 **상권 평균**이다 — 그 건물·호실 값이 아니다.
class RentInfo {
  const RentInfo({
    required this.available,
    required this.status,
    this.areaName,
    this.distanceM,
    required this.items,
    this.primaryType,
    this.sidoName,
    required this.sidoItems,
    required this.nationalItems,
    required this.note,
    required this.source,
    required this.basis,
  });

  final bool available;

  /// 'inside' 조사 상권 안 · 'near' 가까운 상권(1km 안) · 'far' 근처에 없음(시·도 평균만).
  final String status;
  final String? areaName;
  final int? distanceM;

  /// 그 상권의 상가 유형별 값(소규모·중대형·집합 중 조사된 것).
  final List<RentItem> items;
  final String? primaryType;
  final String? sidoName;
  final List<RentItem> sidoItems, nationalItems;

  /// 화면에 그대로 보일 안내 · 출처 · 자세한 기준.
  final String note, source, basis;

  bool get inside => status == 'inside';
  bool get near => status == 'near';

  /// 먼저 보일 값들: 상권 값이 있으면 그것, 없으면 시·도 평균.
  List<RentItem> get shown => items.isNotEmpty ? items : sidoItems;

  static RentItem? ofType(List<RentItem> list, String? type) {
    for (final i in list) {
      if (i.type == type) return i;
    }
    return null;
  }
}

class RentItem {
  const RentItem({required this.type, required this.quarter, required this.wonPyeong, required this.wonM2, this.vacancyPct, this.change1yPct, required this.recent});

  /// '소규모' · '중대형' · '집합'
  final String type;
  final String quarter;

  /// 1층 월 임대료(보증금 환산 포함, 계약면적 기준): 3.3㎡당 · 1㎡당 원.
  final int wonPyeong, wonM2;
  final double? vacancyPct, change1yPct;

  /// 최근 분기 흐름(오래된 것부터, 천원/㎡).
  final List<double> recent;
}
