import 'biz_base.dart';

/// 점수 없는 서비스 업종의 주변 현황(센 숫자, 예측 아님).
class AreaFacts {
  const AreaFacts({required this.available, this.radiusM, required this.dataDate, required this.items, this.total});

  /// false: 센 범위 밖 = 모름(0 이 아님) → "정보 없음".
  final bool available;
  final int? radiusM;
  final String dataDate;
  final List<FactItem> items;

  /// 음식점 전체 합계(`food_facts` 에만 옴: 점수 있는 업종 포함). 없으면 null.
  final FactTotal? total;
}

class FactTotal {
  const FactTotal({required this.nActive, required this.opened1y, required this.closed1y});

  final int nActive, opened1y, closed1y;
}

class FactItem {
  const FactItem({
    required this.code,
    required this.name,
    required this.nActive,
    required this.opened1y,
    required this.closed1y,
    this.base,
  });

  final String code;
  final String name;
  final int nActive;
  final int opened1y;
  final int closed1y;
  final BizBase? base;
}
