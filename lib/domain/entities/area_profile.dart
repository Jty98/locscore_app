/// 주변 성격(참고, 점수에 더하지 않음). 각 부분은 자료가 없으면 null.
class AreaProfile {
  const AreaProfile({this.landuse, this.age, this.covid});

  final Landuse? landuse;
  final AgeMix? age;
  final CovidSensitivity? covid;

  bool get isEmpty => landuse == null && age == null && covid == null;
}

class Landuse {
  const Landuse({required this.label, required this.shares, required this.basis});

  final String label;

  /// 주거·업무·상가·공장·창고·기타 → 비율(0~1). 서버가 준 순서 그대로.
  final Map<String, double> shares;
  final String basis;
}

class AgeMix {
  const AgeMix({required this.shares, required this.basis});

  final Map<String, double> shares;
  final String basis;
}

class CovidSensitivity {
  const CovidSensitivity({required this.level, required this.label, this.ratio, required this.basis});

  /// 1 덜 닫음 · 2 비슷 · 3 더 닫음 · 0 자료 부족
  final int level;
  final String label;
  final double? ratio;
  final String basis;
}

/// 주차·대중교통(참고). level 0 은 정보 없음.
class Access {
  const Access({this.parking, this.transit});

  final AccessLevel? parking;
  final AccessLevel? transit;
}

class AccessLevel {
  const AccessLevel({required this.level, required this.label});

  final int level;
  final String label;
}
