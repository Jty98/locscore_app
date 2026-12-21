/// 점수 근거가 약한 자리 표시(서버 `evidence`, 가이드 7-5).
///
/// 점수는 바꾸지 않는다. 한적한 곳·건물 없는 핀·옆 칸 값처럼 실제로 연 가게가 드문 경우에
/// "근거 약함" 배지와 서버 문장([notes])을 그대로 보여 줄 뿐이다.
class Evidence {
  const Evidence({
    required this.weak,
    this.nearbyStores300m,
    this.nearbyLevel,
    this.buildingUnknown = false,
    this.neighborCellsOnly = false,
    this.siteNoRecords,
    this.notes = const [],
    this.basis = '',
  });

  /// 주변 가게 '없음'·'적음', [buildingUnknown], [neighborCellsOnly] 중 하나라도 참.
  final bool weak;

  /// 반경 300m 안 지금 영업 중 가게(음식점·서비스) 수. 칸이 표에 없으면 null.
  final int? nearbyStores300m;

  /// "없음" / "적음" / "보통". 칸이 표에 없으면 null.
  final String? nearbyLevel;

  /// 지도 핀 50m 안 도로명주소 없음(공터·도로일 수 있음).
  final bool buildingUnknown;

  /// 찍은 칸에 이 업종 점수가 없어 옆 칸 값(업종별 결과에서만).
  final bool neighborCellsOnly;

  /// 같은 필지 최근 5년 개업·폐업 기록 없음(안내만, [weak] 에 안 들어감).
  final bool? siteNoRecords;

  /// 화면에 그대로 보일 문장.
  final List<String> notes;
  final String basis;
}
