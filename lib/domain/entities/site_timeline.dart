/// 같은 필지 최근 5년 인허가 개업·폐업(최근 것부터, 최대 12건). 상호는 없다.
class SiteTimeline {
  const SiteTimeline({required this.events, required this.basis});

  final List<TimelineEvent> events;
  final String basis;
}

class TimelineEvent {
  const TimelineEvent({required this.ym, required this.bizName, this.bizCode, required this.isOpen});

  /// "2023-07"
  final String ym;
  final String bizName;
  final String? bizCode;

  /// 개업이면 참, 폐업이면 거짓.
  final bool isOpen;
}
