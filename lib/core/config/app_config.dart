import 'package:flutter/foundation.dart';

/// 모듈 설정. 단독 앱은 빌드 값(--dart-define)에서 읽고, 다른 앱에 넣을 때는 그 앱이 값을 넘긴다
/// (`LocscoreScope(config: …)` → `locscoreConfigProvider`). 전역 상태가 아니라 값 객체다.
///
/// ```bash
/// flutter run --dart-define-from-file=env/dev.json
/// ```
@immutable
class LocscoreConfig {
  const LocscoreConfig({required this.apiBase, this.naverMapClientId = '', this.verboseLog = !kReleaseMode});

  /// --dart-define 의 API_BASE · NAVER_MAP_CLIENT_ID.
  const LocscoreConfig.fromEnvironment()
      : apiBase = const String.fromEnvironment('API_BASE', defaultValue: 'https://api.example.com'),
        naverMapClientId = const String.fromEnvironment('NAVER_MAP_CLIENT_ID'),
        verboseLog = !kReleaseMode;

  /// 조회 서버 주소(https).
  final String apiBase;

  /// 네이버 클라우드 Maps 의 Client ID(ncpKeyId). 비어 있으면 지도 대신 안내를 보인다.
  final String naverMapClientId;

  /// API 호출 로그(개발 빌드만).
  final bool verboseLog;

  bool get hasMapKey => naverMapClientId.isNotEmpty;
}
