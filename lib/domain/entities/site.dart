/// 같은 자리(필지) 최근 5년 이력. 서비스 업종·필지 모름이면 없음(null).
class Site {
  const Site({
    required this.found,
    this.closed5y,
    this.activeNow,
    this.lastClose,
    this.activeBiz,
    this.closedBiz,
    this.changePp,
    required this.bigSite,
    this.note,
  });

  /// false: 그 필지에 음식점 기록이 없음(0곳으로 계산).
  final bool found;
  final int? closed5y;
  final int? activeNow;
  final String? lastClose;

  /// 지금 영업 중인 가게의 업종별 수("고깃집 1, 중식 1"). 서버가 주지 않으면 null.
  final String? activeBiz;

  /// 최근 5년 폐업한 가게의 업종별 수("카페 4, 기타 2"). 없으면 null·빈 값.
  final String? closedBiz;

  /// 이 자리에 [bizName] 업종이 지금도 없고 최근 5년 폐업 기록에도 없는가.
  /// 서버가 업종별 수를 주지 않으면(옛 서버) 알 수 없으므로 false.
  bool noHistoryOf(String bizName) {
    if (!found || activeBiz == null) return false;
    bool has(String? list) => (list ?? '').split(',').any((e) => e.trim().replaceFirst(RegExp(r'\s*\d+$'), '') == bizName);
    return !has(activeBiz) && !has(closedBiz);
  }

  /// 같은 자리 이력을 넣어 생존 확률이 바뀐 정도(%p).
  final double? changePp;

  /// 큰 건물·상가 전체 기준으로 읽어야 함.
  final bool bigSite;
  final String? note;
}
