/// 면적 기본값(/v1/area_hint): 같은 건물 가게들의 인허가 면적으로 예정 면적 칸을 채울 값.
/// 이 자리의 면적이라고 단정할 수 없다(지금 상태와 다를 수 있음).
class AreaHint {
  const AreaHint({
    required this.found,
    this.level,
    this.floor,
    this.unit,
    this.areaM2,
    this.p25,
    this.p75,
    this.n,
    this.lastOpen,
    this.note = '',
    this.dataDate,
    this.largeStore = false,
  });

  /// 기록이 없으면 false(칸은 비워 둔다).
  final bool found;

  /// 어느 묶음의 값인지.
  final AreaHintLevel? level;

  /// 층(지하는 음수).
  final int? floor;
  final String? unit;

  /// 기본값으로 넣을 면적(㎡).
  final double? areaM2;

  /// 층·건물: 가게들 면적의 25~75% 범위.
  final double? p25, p75;

  /// 근거 가게 수.
  final int? n;

  /// 근거 기록 중 가장 최근 개업일 "2023-04-01".
  final String? lastOpen;
  final String note;

  /// 인허가 자료 기준일.
  final String? dataDate;

  /// 대규모점포 건물(백화점·마트 매대 기록이 섞여 그대로 쓰면 안 됨). 자동으로 넣지 않고 [note] 를 보인다.
  final bool largeStore;
}

/// unit = 호실, floor = 층, building = 건물.
enum AreaHintLevel { unit, floor, building }
