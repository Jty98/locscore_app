import 'cluster.dart';

/// 대형점포 근처 효과(참고 통계): 개업 때 가장 가까운 대규모점포 거리 구간별 3년 폐업률.
/// 실제 기록의 경향이며 원인이 아니다. 점수에 이미 작게 들어 있으므로 확률에 더하지 않는다.
class LargeStore {
  const LargeStore({
    required this.verdict,
    this.diffPp,
    required this.bands,
    this.nearest,
    this.nWithin1km,
    this.bandIndex,
    this.position,
    this.sameBuilding,
    required this.basis,
  });

  final LargeStoreVerdict verdict;

  /// 가장 가까운 구간 − 가장 먼 구간 3년 폐업률(%p). + 면 가까운 곳에서 더 닫음.
  final double? diffPp;

  /// 가까운 구간 → 먼 구간. band 는 "300m 안" 처럼 업종마다 다르다.
  final List<ClusterBand> bands;
  final NearestLarge? nearest;
  final int? nWithin1km;
  final int? bandIndex;

  /// "가까운 편" · "보통" · "먼 편"
  final String? position;

  /// 이 자리가 대규모점포와 같은 건물 안일 때만. 있으면 거리(m)·'가까운 편' 대신 이것을 앞세운다.
  final SameBuilding? sameBuilding;
  final String basis;

  /// 판정 문장을 보일지('차이 뚜렷하지 않음'이면 숨김).
  bool get hasVerdict => verdict != LargeStoreVerdict.unclear;

  /// 같은 건물로 확인됨(주소·건물 외곽선). 넓이로 추정한 것은 아니다 — 바로 옆 건물일 수 있다.
  bool get inBuilding => sameBuilding != null && !sameBuilding!.estimated;

  /// 주의 배지. 같은 건물 안이면 같은 건물 판정(불리)만 보고,
  /// 아니면 가까우면 불리한 업종인데 이 자리가 가까운 편일 때.
  /// 추정 판정은 '건물 안' 배지에 쓰지 않고 거리 기준으로 본다.
  bool get caution => inBuilding
      ? sameBuilding!.caution
      : verdict == LargeStoreVerdict.worse && position == '가까운 편';
}

/// 이 자리와 같은 건물 안의 대규모점포(여럿이면 면적 큰 것).
class SameBuilding {
  const SameBuilding({required this.name, this.kind, this.areaM2, this.distanceM, this.estimated = false, this.effect, required this.basis});

  final String name;
  final String? kind;
  final double? areaM2;

  /// 조회 지점에서 그 점포 좌표까지(큰 건물은 수백 m 일 수 있다).
  final double? distanceM;

  /// 주소·건물 외곽선이 아니라 점포 넓이로 어림한 원 안이라 맞춘 것("이 건물 안일 수 있어요").
  final bool estimated;

  /// 이 업종 표본이 모자라면 null.
  final SameBuildingEffect? effect;
  final String basis;

  /// 판정 문장을 보일 효과('차이 뚜렷하지 않음'·없음이면 null).
  SameBuildingEffect? get shownEffect => effect == null || effect!.verdict == LargeStoreVerdict.unclear ? null : effect;

  bool get caution => effect?.verdict == LargeStoreVerdict.worse;
}

/// 같은 건물 안 가게 − 300m 안 다른 건물 가게 3년 폐업률. worse = 같은 건물이면 불리.
class SameBuildingEffect {
  const SameBuildingEffect({required this.verdict, this.diffPp, this.closedSame, this.closedNear, this.nSame, this.nNear});

  final LargeStoreVerdict verdict;
  final double? diffPp;
  final double? closedSame, closedNear;
  final int? nSame, nNear;
}

class NearestLarge {
  const NearestLarge({
    required this.name,
    this.kind,
    this.areaM2,
    required this.distanceM,
    this.approx = false,
    this.centerDistanceM,
    this.lon,
    this.lat,
  });

  /// 인허가 사업장명(간판과 다를 수 있음).
  final String name;

  /// "대형마트" · "백화점" · "복합쇼핑몰" …
  final String? kind;
  final double? areaM2;

  /// 건물 테두리까지 거리(건물 안·맞닿으면 0). 옛 서버는 점포 좌표까지.
  final double distanceM;

  /// 외곽선이 없어 넓이로 어림한 원 테두리까지(대략) — "약 15m".
  final bool approx;

  /// 건물 가운데(점포 좌표)까지. 옛 서버는 null.
  final double? centerDistanceM;
  final double? lon, lat;
}

/// worse = 가까우면 불리, better = 가까우면 유리, unclear = 차이 뚜렷하지 않음.
enum LargeStoreVerdict { worse, better, unclear }
