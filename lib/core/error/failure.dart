/// 앱이 다루는 오류 종류(가이드 9장). 순수 Dart.
sealed class Failure implements Exception {
  const Failure(this.message);

  /// 사용자에게 보일 문구.
  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// 404 — 주소를 못 찾았거나 그 자리에 점수가 없음.
final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message, {required this.kind});

  final NotFoundKind kind;
}

enum NotFoundKind { address, score }

/// 422 — 앱이 위치를 잘못 줌(앱 버그). 로그만 남긴다.
final class BadInputFailure extends Failure {
  const BadInputFailure([super.message = '요청이 올바르지 않아요. 잠시 후 다시 시도해 주세요.']);
}

/// 503 — 점수표·통계표가 아직 없음.
final class ServerNotReadyFailure extends Failure {
  const ServerNotReadyFailure([super.message = '서버가 준비 중이에요. 잠시 후 다시 시도해 주세요.']);
}

/// 연결 실패·시간 초과.
final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = '서버에 연결하지 못했어요. 인터넷 연결을 확인해 주세요.']);
}

/// 그 밖의 예상 못 한 응답.
final class UnknownFailure extends Failure {
  const UnknownFailure([super.message = '알 수 없는 오류가 발생했어요. 잠시 후 다시 시도해 주세요.']);
}

/// 내 위치를 못 구함(권한·꺼짐·https 아님).
final class LocationFailure extends Failure {
  const LocationFailure(super.message);
}

/// 자리 사진을 읽거나 저장하지 못함(기기 안).
final class PhotoFailure extends Failure {
  const PhotoFailure(super.message);
}

/// 새 요청이 와서 이전 요청을 끊음(지도 이동). 화면에 보이지 않는다.
final class CancelledFailure extends Failure {
  const CancelledFailure() : super('');
}
