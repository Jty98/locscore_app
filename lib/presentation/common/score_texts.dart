import '../../domain/entities/biz_base.dart';
import '../../domain/entities/biz_flow.dart';
import '../../domain/entities/biz_score.dart';
import '../../domain/entities/cluster.dart';
import '../../domain/entities/nearby_better.dart';
import '../../domain/entities/area_hint.dart';
import '../../domain/entities/large_store.dart';
import '../../domain/entities/size_score.dart';
import '../../domain/entities/delivery_zone.dart';
import '../../domain/entities/site.dart';
import '../../util/format.dart';
import 'model_facts.dart';

/// 화면 문구(가이드 7장 표시 규칙). 위젯은 이 문자열만 그린다.
abstract final class ScoreTexts {
  /// "카페 보통 가게보다 −7.4%p" / 모르면 null
  static String? vsTypical(BizScore s) =>
      s.vsTypicalPp == null ? null : '${s.name} 평균보다 ${signedPp(s.vsTypicalPp!)}';

  /// "3년 뒤에도 영업 중일 확률 57%"
  static String survive(BizScore s) => '3년 뒤에도 영업 중일 확률 ${pct(s.pSurvive3y)}';

  /// "카페 10곳 중 약 3곳이 3년 안에 폐업해요" (전국 실제 기록)
  static String baseHeadline(String name, BizBase b) =>
      '$name 10곳 중 약 ${(b.national.closed3y * 10).round()}곳이 3년 안에 폐업해요';

  /// 3년 폐업률 칸: 전국 평균 · 경기 평균 · 수원시 평균(있는 것만).
  static List<({String label, String value})> baseRates(BizBase b) => [
        (label: '전국 평균', value: pct(b.national.closed3y)),
        if (b.sido != null) (label: '${shortSido(b.sidoName ?? '시·도')} 평균', value: pct(b.sido!.closed3y)),
        if (b.sgg != null) (label: '${b.sggName ?? '시군구'} 평균', value: pct(b.sgg!.closed3y)),
      ];

  /// regionalDiffBig 이 거짓이면 덧붙이는 말.
  static String? baseSpreadNote(BizBase b) => b.regionalDiffBig ? null : '지역별 차이가 작은 업종이에요';

  /// "서울 기준으로는 높은 편" — 같은 시·도 가게끼리만 비교한 이 자리 수준(시·도 평균이 아님).
  static String? sidoRank(BizScore s) =>
      s.sidoRank == null ? null : '${shortSido(s.sidoRank!.sido)} 안에서는 ${levelLabel(gradeOf(s.sidoRank!.score))}';

  /// 서버 등급 이름 → 화면 말. '유리·불리'는 무엇이 유리한지 드러나지 않아서,
  /// 바로 옆의 3년 생존 확률이 같은 업종 자리들 가운데 높은지 낮은지로 말한다.
  static String levelLabel(String serverGrade) => switch (serverGrade) {
        '매우 유리' => '매우 높은 편',
        '유리' => '높은 편',
        '보통' => averageLabel,
        '불리' => '낮은 편',
        '매우 불리' => '매우 낮은 편',
        _ => serverGrade,
      };

  /// 평균과 이 정도(%p) 안쪽이면 등급 대신 '평균 수준'으로 보인다(여러 곳 비교의 '비슷' 기준과 같음).
  static const averagePp = 2.0;
  static const averageLabel = '평균 수준';

  /// 점수(0~100) → 등급 이름. 서버 등급 구간(20점 단위)과 같다.
  static String gradeOf(double score) =>
      score >= 80 ? '매우 유리' : score >= 60 ? '유리' : score >= 40 ? '보통' : score >= 20 ? '불리' : '매우 불리';

  /// 화면에 보일 등급: 이름 + 5단계 중 몇 칸. 숫자 점수는 '보는 법'에서만 보인다.
  /// 평균과의 차이가 [averagePp] 안쪽이면 순위와 상관없이 '평균 수준'(3칸).
  /// [label] 은 "낮은 편"처럼 생존 확률 수준, [grade] 는 색을 고르는 서버 등급 이름.
  static ({String label, String grade, int level, bool average}) gradeView(BizScore s) {
    final pp = s.vsTypicalPp;
    if (pp != null && pp.abs() < averagePp) return (label: averageLabel, grade: '보통', level: 3, average: true);
    return (label: levelLabel(s.grade), grade: s.grade, level: (s.score ~/ 20 + 1).clamp(1, 5), average: false);
  }

  /// 폐업이 드문 업종(전국 3년 폐업률 15% 미만, 예: 노래연습장) 안내. 아니면 null.
  static String? rareCloseNote(BizScore s) {
    final r = s.base?.national.closed3y;
    if (r == null || r >= rareCloseRate) return null;
    return '${s.name}${_eunNeun(s.name)} 폐업이 드문 업종이에요(3년 안 전국 ${pct(r)}). '
        '어느 자리든 생존 확률이 높고 자리에 따른 차이가 작아요.';
  }

  static const rareCloseRate = 0.15;

  /// "서울특별시" → "서울", "경기도" → "경기", "전라남도" → "전남"
  static String shortSido(String sido) {
    const map = {
      '서울특별시': '서울', '부산광역시': '부산', '대구광역시': '대구', '인천광역시': '인천', '광주광역시': '광주',
      '대전광역시': '대전', '울산광역시': '울산', '세종특별자치시': '세종', '경기도': '경기', '강원도': '강원',
      '강원특별자치도': '강원', '충청북도': '충북', '충청남도': '충남', '전라북도': '전북', '전북특별자치도': '전북',
      '전라남도': '전남', '경상북도': '경북', '경상남도': '경남', '제주특별자치도': '제주',
    };
    return map[sido] ?? sido;
  }

  /// 받침에 따라 "은/는".
  static String _eunNeun(String word) {
    if (word.isEmpty) return '는';
    final c = word.runes.last;
    if (c < 0xAC00 || c > 0xD7A3) return '는';
    return (c - 0xAC00) % 28 == 0 ? '는' : '은';
  }

  /// 받침에 따라 "이/가".
  static String _iGa(String word) => _eunNeun(word) == '은' ? '이' : '가';

  /// 배달 상권 배지 — 안일 때만. 목록에 없다고 '배달 적음'이 아니므로 그 밖에는 아무것도 보이지 않는다.
  static String? deliveryBadge(DeliveryZone? z) {
    if (z == null || !z.inside) return null;
    return z.name == null ? '배달 많은 상권' : '배달 많은 상권 · ${z.name}';
  }

  /// "반경 500m 카페 83곳"
  static String flowHeadline(String name, BizFlow f) => '반경 500m $name ${thousands(f.activeNow)}곳 영업 중';

  /// 흐름 말 한마디(좋다·나쁘다 판단 없음). 섞여 있으면 null.
  static String? flowTrend(BizFlow f) => switch (f.trend) {
        FlowTrend.shrinking => '3년째 감소 중',
        FlowTrend.growing => '3년째 증가 중',
        FlowTrend.mixed => null,
      };

  /// "최근 1년" · "2년 전" · "3년 전"
  static String flowYearLabel(int yearsAgo) => yearsAgo == 1 ? '최근 1년' : '$yearsAgo년 전';

  /// 가게 크기별 폐업률 머리말. 작은 가게가 2%p 넘게 더 닫으면 그렇다고 말한다.
  static String bySizeHeadline(String name, BySize b) {
    final d = b.smallVsLargePp;
    if (d != null && d >= 2) return '$name${_eunNeun(name)} 가게가 작을수록 폐업이 많아요';
    if (d != null && d <= -2) return '$name${_eunNeun(name)} 가게가 클수록 폐업이 많아요';
    return '$name${_eunNeun(name)} 가게 크기에 따른 차이가 크지 않아요';
  }

  /// "서울 기준" / "전국 기준"
  static String bySizeScope(BySize b, String? sidoName) =>
      b.usesSido ? '${shortSido(sidoName ?? '시·도')} 기준' : '전국 기준';

  static const bySizeNote = '점수와는 별개인 통계예요. 점수는 입지만 반영해요.';

  /// 근처 더 나은 자리가 없을 때.
  static String nearbyEmpty(int radiusM) =>
      '반경 ${radiusM >= 1000 ? '${(radiusM / 1000).toStringAsFixed(radiusM % 1000 == 0 ? 0 : 1)}km' : '${radiusM}m'} 안에서는 이 자리가 가장 좋은 편이에요';

  static const nearbyNote = '3년 생존 예측만 비교했어요. 경쟁으로 매출이 나뉘는 것은 반영되지 않았어요. 누르면 그 자리를 새로 분석해요.';

  /// 밀집한 곳을 빼고 나니 남는 후보가 없을 때.
  static String nearbyAllCrowded(String name) => '이 근처는 $name${_iGa(name)} 몰려 있어 추천할 자리가 없어요';

  static const nearbyTitle = '근처 생존 예측이 더 높은 자리';

  /// 업종이 같은 업종 밀집에 민감한지 한 줄(근처 자리 목록 위). [hidden] = 밀집해서 목록에서 뺀 후보 수.
  static String? nearbyCluster(String name, ClusterVerdict? v, {int hidden = 0}) => switch (v) {
        ClusterVerdict.worse => '$name${_eunNeun(name)} 같은 업종이 몰린 곳일수록 폐업이 많았어요.${hidden > 0 ? ' $name${_iGa(name)} 몰린 곳 $hidden곳은 추천에서 뺐어요.' : ''}',
        ClusterVerdict.better => '$name${_eunNeun(name)} 가게가 모여 있는 곳에서 폐업이 적었던 업종이에요.',
        ClusterVerdict.unclear => '$name${_eunNeun(name)} 같은 업종 수에 따른 폐업 차이가 뚜렷하지 않았어요.',
        null => null,
      };

  /// 업종 줄 옆 작은 꼬리표: 밀집이 상관있는 업종만.
  static String? clusterTag(ClusterVerdict? v) => switch (v) {
        ClusterVerdict.worse => '몰리면 불리',
        ClusterVerdict.better => '모이면 유리',
        _ => null,
      };

  /// 후보 한 줄: "주변 카페 12곳 · 적은 편 · 1년 +1 −3"
  /// [crowded] 면 구간 이름('보통') 대신 "이 자리보다 많음" — 같은 '보통' 구간 안에서도 기준 자리보다 몰린 곳이라서.
  static String spotDensity(String name, SpotDensity d, {bool crowded = false}) => [
        '주변 $name ${thousands(d.activeNow)}곳',
        if (crowded) '이 자리보다 많음' else if (d.position != null) d.position!,
        if ((d.opened1y ?? 0) > 0 || (d.closed1y ?? 0) > 0) '1년 +${d.opened1y ?? 0} −${d.closed1y ?? 0}',
      ].join(' · ');

  /// 그 자리의 참고 숫자 한 줄(판정 아님): "100m 안 카페 4곳 · 300m 안 저가 커피 15곳 · 최근 1년 개업 8곳".
  /// 저가 커피 옆이라 위험하다는 뜻으로 쓰지 않는다 — 자료상 근거가 약하다(서버 V-116).
  static String? crowdNumbers(String name, Crowd c) {
    final l = [
      if (c.r100 != null) '100m 안 $name ${c.r100}곳',
      if (c.lowcostR300 != null) '300m 안 저가 커피 ${c.lowcostR300}곳',
      if (c.opened1y != null) '최근 1년 개업 ${c.opened1y}곳',
    ];
    return l.isEmpty ? null : l.join(' · ');
  }

  /// "−3" · "+2" · "0" (그 해 개업 − 폐업)
  static String flowNet(FlowYear y) {
    final d = y.opened - y.closed;
    return d == 0 ? '0' : (d > 0 ? '+$d' : '−${-d}');
  }

  /// "45㎡" · "26.4㎡"
  static String areaM2(double m2) => '${m2 == m2.roundToDouble() ? m2.round() : m2.toStringAsFixed(1)}㎡';

  /// "45㎡ · 13.6평"
  /// 면적 기본값 안내 첫 줄: 어느 가게들의 면적을 넣었는지 + 지금과 다를 수 있음.
  static String areaHintLine(AreaHint h) {
    final range = h.p25 == null || h.p75 == null || h.p25 == h.p75
        ? ''
        : ', ${areaM2(h.p25!).replaceAll('㎡', '')}~${areaM2(h.p75!)}';
    final count = h.n == null ? '' : (h.n == 1 ? '기록 1곳뿐' : '${h.n}곳$range');
    final paren = count.isEmpty ? '' : '($count)';
    final floor = h.floor == null ? '' : (h.floor! < 0 ? ' 지하 ${-h.floor!}층' : ' ${h.floor}층');
    final unit = h.unit == null || h.unit!.isEmpty ? '' : '(${h.unit!.endsWith('호') ? h.unit : '${h.unit}호'})';
    final what = switch (h.level) {
      AreaHintLevel.unit => '이 호실$unit에 있던 가게의 면적${h.n == 1 ? '' : paren}을',
      AreaHintLevel.floor => '이 건물$floor 가게들의 면적$paren을',
      _ => '이 건물 가게들의 면적$paren을',
    };
    return '$what 넣었어요. 지금 상태와 다를 수 있으니 실제 면적을 알면 고쳐 주세요.';
  }

  /// 직접 넣은 값이 있을 때 참고로 보이는 한 줄: "이 건물 1층 가게들의 면적 기록: 8곳, 41.2~64㎡"
  static String areaHintFact(AreaHint h) {
    final range = h.p25 == null || h.p75 == null || h.p25 == h.p75
        ? (h.areaM2 == null ? '' : areaM2(h.areaM2!))
        : '${areaM2(h.p25!).replaceAll('㎡', '')}~${areaM2(h.p75!)}';
    final floor = h.floor == null ? '' : (h.floor! < 0 ? ' 지하 ${-h.floor!}층' : ' ${h.floor}층');
    final where = h.level == AreaHintLevel.unit ? '이 호실' : '이 건물$floor';
    return '$where 가게들의 면적 기록: ${[if (h.n != null) '${h.n}곳', if (range.isNotEmpty) range].join(', ')} (지금 상태와 다를 수 있어요)';
  }

  /// 둘째 줄: "인허가 자료 기준 2026-12-10 · 가장 최근 기록 2020-01"
  static String? areaHintDates(AreaHint h) {
    final last = h.lastOpen == null || h.lastOpen!.length < 7 ? null : h.lastOpen!.substring(0, 7);
    final parts = [if (h.dataDate != null) '인허가 자료 기준 ${h.dataDate}', if (last != null) '가장 최근 기록 $last'];
    return parts.isEmpty ? null : parts.join(' · ');
  }

  static const areaHintTooSmall = '기록된 면적이 10㎡ 미만이라 자동으로 넣지 않았어요.';

  static const areaHintLargeStore = '대형점포 건물이라 매장 기록이 섞여 있어 자동으로 넣지 않았어요.';

  static const areaHintNone = '이 건물의 면적 기록이 없어요. 면적을 직접 입력해 주세요.';

  static String areaBoth(double m2) => '${areaM2(m2)} · ${(m2 / 3.3058).toStringAsFixed(1)}평';

  /// "13.6평" (소수 첫째 자리, .0 은 뗀다)
  static String areaPyeong(double m2) {
    final p = (m2 / 3.3058 * 10).round() / 10;
    return '${p == p.roundToDouble() ? p.round() : p.toStringAsFixed(1)}평';
  }

  /// 고른 단위로: 평이면 "13.6평", 아니면 "45㎡".
  static String area(double m2, {required bool pyeong}) => pyeong ? areaPyeong(m2) : areaM2(m2);

  /// 글 속의 "20㎡"·"20~33㎡" 를 평으로 바꾼다(띠 이름 "20㎡ 미만" → "6평 미만"). 띠 경계라 정수 평으로.
  static String inUnit(String text, {required bool pyeong}) => !pyeong
      ? text
      : text.replaceAllMapped(RegExp(r'([0-9]+(?:\.[0-9]+)?)(~[0-9]+(?:\.[0-9]+)?)?\s*㎡'), (m) {
          String p(String v) => '${(double.parse(v) / 3.3058).round()}';
          return '${p(m[1]!)}${m[2] == null ? '' : '~${p(m[2]!.substring(1))}'}평';
        });

  /// "면적 모를 때보다 +5.2%p"
  static String? sizeChange(SizeScore? s) =>
      s == null || !s.available || s.changePp == null ? null : '크기 반영 전보다 ${signedPp(s.changePp!)}';

  /// 가게 크기 한 줄 요약: "45㎡ 기준 · 면적 모를 때보다 +5.2%p" / 서비스 업종은 "보통 크기 기준"
  static String? sizeShort(SizeScore? s) {
    if (s == null) return null;
    if (!s.available) return '평균 크기 기준으로만 계산돼요';
    return [if (s.areaM2 != null) '${areaM2(s.areaM2!)} 기준', ?sizeChange(s)].join(' · ');
  }

  /// 크기를 반영하지 않는 업종 안내. 서버 문구에서 기준 크기("50㎡")만 가져와 앱 말투로 쓴다.
  static String sizeNote(String? serverNote) {
    final m = serverNote == null ? null : RegExp(r'([0-9.]+)\s*㎡').firstMatch(serverNote);
    return '이 업종은 평균 크기${m == null ? '' : '(${m[1]}㎡)'} 가게 기준으로만 계산돼요.';
  }

  /// 밀집 효과 한 문장(경향이지 원인·예측이 아님). 차이가 뚜렷하지 않으면 문장 없이 숫자만 → null.
  static String? clusterHeadline(String name, Cluster c) => switch (c.verdict) {
        ClusterVerdict.worse => '$name${_eunNeun(name)} 같은 업종이 많은 곳일수록 폐업이 많았어요',
        ClusterVerdict.better => '$name${_eunNeun(name)} 같은 업종이 모여 있는 곳에서 폐업이 적었어요',
        ClusterVerdict.unclear => null,
      };

  static String? clusterSub(Cluster c) => switch (c.verdict) {
        ClusterVerdict.worse => '경쟁 가게가 적은 곳이 유리했던 업종이에요',
        ClusterVerdict.better => '가게가 모여 있을수록 유리했던 업종이에요',
        ClusterVerdict.unclear => null,
      };

  /// "이 자리 반경 500m 카페 78곳 · 많은 편" / 이 자리 숫자를 모르면 null
  static String? clusterHere(String name, Cluster c) => c.activeNow == null
      ? null
      : ['이 자리 반경 500m 안 $name ${thousands(c.activeNow!)}곳', ?c.position].join(' · ');

  /// 대형점포 판정 문장. '차이 뚜렷하지 않음'이면 null(줄을 숨긴다).
  static String? largeHeadline(String name, LargeStore l) => switch (l.verdict) {
        LargeStoreVerdict.worse =>
          '$name${_eunNeun(name)} 대형점포와 가까울수록${l.bands.isEmpty ? '' : '(${l.bands.first.band})'} 폐업이 많았어요',
        LargeStoreVerdict.better => '$name${_eunNeun(name)} 대형점포와 가까운 곳에서 오히려 폐업이 적었어요',
        LargeStoreVerdict.unclear => null,
      };

  static String largeUnclear(String name) => '$name${_eunNeun(name)} 대형점포와의 거리에 따른 차이가 뚜렷하지 않았어요';

  /// 대형점포까지 거리(건물 테두리 기준): "55m" / 넓이로 어림했으면 "약 55m" / 맞닿았으면 "바로 앞".
  /// 거리 구간 이름("200m~400m")은 붙이지 않는다 — 구간은 가운데 거리 기준이라 큰 건물 앞에서는 어긋난다.
  static String? largeDistance(LargeStore l) {
    final n = l.nearest;
    if (n == null) return null;
    // 0m = 건물 안이거나 맞닿음. 주소·외곽선으로 확인된 같은 건물은 화면이 "이 건물 안"을 쓰므로 여기 오지 않는다.
    if (n.distanceM <= 0) return '바로 앞';
    return '${n.approx ? '약 ' : ''}${distance(n.distanceM)}';
  }

  /// [자세히]용: "거리는 건물 테두리까지(넓이로 어림) · 건물 가운데까지 85m". 옛 서버면 null.
  static String? largeDistanceNote(NearestLarge n) => n.centerDistanceM == null
      ? null
      : '거리는 건물 테두리까지${n.approx ? '(건물 넓이로 어림)' : ''} · 건물 가운데까지 ${distance(n.centerDistanceM!)}';

  /// "롯데백화점 노원점 · 255m"
  static String? largeNearest(LargeStore l) => l.nearest == null ? null : '${l.nearest!.name} · ${largeDistance(l)}';

  /// 더 알아보기 한 줄: "255m · 가까운 편" / 판정 없는 업종은 거리만
  static String largeShort(LargeStore l) {
    if (l.sameBuilding != null) return sameBuildingShort(l.sameBuilding!);
    final d = largeDistance(l);
    final parts = [?d, if (l.hasVerdict) ?l.position];
    return parts.isEmpty ? '대형점포 정보' : parts.join(' · ');
  }

  /// "이 건물 안" / "이 건물 안(추정)"
  static String sameBuildingShort(SameBuilding b) => b.estimated ? '이 건물 안일 수 있음' : '이 건물 안';

  /// 같은 건물 판정 문장. 판정이 없으면 null.
  static String? sameBuildingHeadline(String name, SameBuilding b) => switch (b.shownEffect?.verdict) {
        LargeStoreVerdict.worse => '$name${_eunNeun(name)} 대형점포와 같은 건물 안에서 폐업이 더 많았어요',
        LargeStoreVerdict.better => '$name${_eunNeun(name)} 대형점포와 같은 건물 안에서 폐업이 더 적었어요',
        _ => null,
      };

  /// 판정이 없을 때: 표본 부족 / 차이 없음
  static String sameBuildingNoEffect(String name, SameBuilding b) => b.effect == null
      ? '$name${_eunNeun(name)} 같은 건물 안 가게 기록이 적어 비교하지 못했어요'
      : '$name${_eunNeun(name)} 같은 건물 안이어도 폐업률 차이가 뚜렷하지 않았어요';

  static const sameBuildingCaveat = '입점 매장은 매장 개편·이전 때 인허가가 새로 나면서 폐업으로 집계되는 경우가 섞여 있어요.';

  static const largeCaveat = '실제 기록에서 나타난 경향일 뿐, 원인은 아니에요. 대형점포에서 먼 곳은 대체로 도심 외곽이라 그 영향도 섞여 있어요. '
      '점수에 이미 일부 반영돼 있어 확률에 따로 더하지 않았어요.';

  /// 한 줄 요약: "78곳 · 많은 편 · 3년째 감소 중"
  static String? sameBizShort(BizFlow? f, Cluster? c) {
    final n = f?.activeNow ?? c?.activeNow;
    final parts = [if (n != null) '${thousands(n)}곳', ?c?.position, ?(f == null ? null : flowTrend(f))];
    if (parts.isEmpty) return c == null ? null : clusterSub(c);
    return parts.join(' · ');
  }

  /// 서버 근거 문구에서 반경만: "반경 500m 건물 연면적 (…)" → "반경 500m". 없으면 null.
  static String? radiusOf(String? basis) {
    if (basis == null) return null;
    final m = RegExp(r'반경\s*([0-9.,]+\s*(?:km|m))').firstMatch(basis);
    return m == null ? null : '반경 ${m[1]!.replaceAll(' ', '')}';
  }

  /// "평소의 1.02배"
  static String? covidRatio(double? ratio) => ratio == null ? null : '평소의 ${ratio.toStringAsFixed(2)}배';

  /// "숫자 읽는 법": 이 자리의 실제 숫자로 푼 설명(확률 · 보통 가게 대비 · 점수 · 시·도 기준).
  static List<({String title, String text})> scoreGuide(BizScore s) {
    final pp = s.vsTypicalPp;
    return [
      (title: '3년 생존 ${pct(s.pSurvive3y)}', text: '이 자리에 ${s.name}${_eulReul(s.name)} 열었을 때 3년 뒤에도 영업하고 있을 확률이에요.'),
      if (pp != null)
        (
          title: '${s.name} 평균보다 ${signedPp(pp)}',
          text: '${s.name} 평균${s.typicalP == null ? '' : '(${pct(s.typicalP!)})'}보다 '
              '${pp.abs().toStringAsFixed(1)}%p ${pp >= 0 ? '높아요' : '낮아요'}. 업종끼리 비교할 때는 이 값을 보세요.',
        ),
      if (gradeView(s).average)
        (
          title: '생존 확률이 ${s.name} 자리 중 $averageLabel',
          text: '이 자리의 3년 생존 확률이 ${s.name} 평균과 ${averagePp.toStringAsFixed(0)}%p 이내라서 평균 수준으로 표시해요.',
        )
      else
        (
          title: '생존 확률이 ${s.name} 자리 중 ${levelLabel(s.grade)}',
          text: '전국의 다른 ${s.name} 자리들과 비교했을 때 이 자리의 3년 생존 확률이 어느 수준인지를 '
              '5단계(매우 낮은 편 ~ 매우 높은 편)로 나타낸 거예요. 다른 업종과는 비교할 수 없어요.',
        ),
      if (rareCloseNote(s) case final note?) (title: '폐업이 드문 업종', text: note),
      if (s.sidoRank != null)
        (
          title: sidoRank(s)!,
          text: '생존 확률을 ${shortSido(s.sidoRank!.sido)} 안의 ${s.name} 자리끼리만 비교한 결과예요. 폐업이 많은 지역은 전국과 비교하면 낮게 나오기 때문에 함께 보여 드려요.',
        ),
    ];
  }

  static String _eulReul(String word) {
    if (word.isEmpty) return '를';
    final c = word.runes.last;
    if (c < 0xAC00 || c > 0xD7A3) return '를';
    return (c - 0xAC00) % 28 == 0 ? '를' : '을';
  }

  /// 결과 화면 맨 아래 한 줄(누르면 [notice] 가 펼쳐진다).
  static const noticeShort = '공공데이터로 추정한 참고용 결과예요. 실제와 다를 수 있어요';

  /// 결과를 볼 때 알아 둘 점 4가지(짧게). 둘째 줄이 '예측과 실제의 차이'.
  static final notice = [
    (title: '공공데이터로 계산했어요', text: '인허가·통계·건축물대장 같은 공공 기록이 기준이에요. 실제 간판이나 지금 영업 상태와 다를 수 있어요.'),
    (
      title: '예측과 실제는 거의 같았어요',
      text: '학습에 쓰지 않은 가게 ${thousands(ModelFacts.testShops)}곳으로 확인했어요. 예측 순서대로 10묶음으로 나눠 보니, '
          '묶음마다 예측한 생존율과 실제 생존율이 ${ModelFacts.maxGapPp}%p 안에서 맞았어요.',
    ),
    (title: '가게 하나의 결과는 다를 수 있어요', text: '비슷한 자리 여러 곳의 평균이에요. 예측 상위 10% 자리에서도 5곳 중 1곳은 3년 안에 문을 닫았어요.'),
    (title: '자리만 본 결과예요', text: '가게 운영 방식이나 주변 임대료에 따라 달라지는 부분은 반영되지 않았어요.'),
  ];

  /// 화면 아래 한 줄 안내(자세한 것은 소개 화면).
  static const limitShort = '3년 생존 가능성만 예측해요. 매출·임대료는 반영하지 않아요.';

  /// 배달 상권 설명(짧게, 한 줄에 하나).
  static const deliveryInfo = [
    '배달 주문이 다른 지역보다 많은 곳이에요.',
    '이 표시가 없다고 배달이 적다는 뜻은 아니에요.',
    '점수에는 반영하지 않았어요. 참고용이에요.',
  ];
  static const deliverySource = '소상공인365 · 2024년 1월 기준';

  /// "최근 5년 폐업 4곳 · 영업 10곳"
  static String? siteShort(Site? s) {
    if (s == null) return null;
    if (!s.found) return '최근 5년 음식점 기록 없음';
    return '최근 5년 폐업 ${s.closed5y ?? 0}곳 · 영업 중 ${s.activeNow ?? 0}곳';
  }

  /// "78곳 영업 · 3년째 감소 중"
  static String flowShort(BizFlow f) => ['${thousands(f.activeNow)}곳 영업 중', ?flowTrend(f)].join(' · ');

  /// "작을수록 더 닫아요 (42% ↔ 24%)"
  static String bySizeShort(BySize b) {
    final r = b.best;
    final d = b.smallVsLargePp;
    final head = d != null && d >= 2 ? '작을수록 폐업이 많아요' : (d != null && d <= -2 ? '클수록 폐업이 많아요' : '크기에 따른 차이는 작아요');
    return r.length < 2 ? head : '$head (${pct(r.first.closed3y)} ↔ ${pct(r.last.closed3y)})';
  }

  static const limits = [
    '3년 동안 폐업하지 않을 가능성만 예측해요. 가게 운영 방식이나 주변 임대료에 따라 달라지는 부분은 반영되지 않았어요.',
    '점수(0~100)는 같은 업종 가게들 가운데 이 자리가 어느 정도 위치인지를 나타내요. 업종끼리 점수를 비교하지 마세요.',
    '업종끼리는 "업종 평균보다 몇 %p"로 비교해요.',
    '주변 현황은 실제로 집계한 수치이며 예측이 아니에요.',
    '투자·창업 결정을 대신하지 않아요. 참고 자료로만 활용해 주세요.',
  ];
}
