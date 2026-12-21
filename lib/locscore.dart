/// 입지점수 모듈의 공개 창구. 다른 앱은 이 파일만 import 한다(`package:locscore_app/locscore.dart`).
///
/// 넣는 법(README '다른 앱에 넣기'):
/// ```dart
/// await Locscore.init(config);                       // 지도 SDK 인증(앱 시작 때 한 번)
/// runApp(LocscoreScope(config: config, child: HostApp()));
/// GoRouter(routes: [...hostRoutes, ...locscoreRoutes(basePath: '/locscore', wrap: LocscoreScope.wrap)]);
/// context.push(LocscorePaths.home);                  // 모듈 열기
/// ```
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/config/app_config.dart';
import 'core/di/providers.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/responsive.dart';
import 'ui/map/place_map.dart';
import 'ui/router.dart';

export 'core/config/app_config.dart' show LocscoreConfig;
export 'core/theme/app_theme.dart' show AppTheme;
export 'core/theme/responsive.dart' show Responsive;
export 'domain/entities/place_query.dart';
export 'ui/router.dart'
    show LocscorePaths, compareLocation, createRouter, detailLocation, locscoreRoutes, mapLocation, multiLocation;
export 'util/lat_lng.dart' show LatLng;

/// 이 패키지 이름(다른 앱에서 글꼴·자산을 찾을 때).
const locscorePackage = 'locscore_app';

abstract final class Locscore {
  /// 앱 시작 때 한 번: 지도 SDK 인증. 키가 없거나 실패해도 앱은 뜬다(지도 자리에 안내).
  static Future<void> init([LocscoreConfig config = const LocscoreConfig.fromEnvironment()]) async {
    try {
      await initPlaceMap(config);
    } catch (e) {
      debugPrint('[locscore] 지도 초기화 실패: $e');
    }
  }
}

/// 모듈의 상태·설정 범위. 앱(또는 모듈 화면들) 위에 한 번 둔다.
/// 호스트 앱이 Riverpod 을 쓰지 않아도 된다 — 모듈 상태는 이 안에만 있다.
class LocscoreScope extends StatelessWidget {
  const LocscoreScope({super.key, this.config = const LocscoreConfig.fromEnvironment(), required this.child});

  final LocscoreConfig config;
  final Widget child;

  /// `locscoreRoutes(wrap: LocscoreScope.wrap)` — 호스트 테마와 상관없이 모듈 화면을 모듈 테마로 그린다.
  static Widget wrap(Widget screen) => Theme(data: AppTheme.light(fontPackage: locscorePackage), child: screen);

  @override
  Widget build(BuildContext context) => ProviderScope(
        overrides: [locscoreConfigProvider.overrideWithValue(config)],
        // 재시도는 dio 가 1회 한다. Riverpod 자동 재시도는 끈다(404 를 거듭 부르지 않게).
        retry: (_, _) => null,
        child: child,
      );
}

/// 단독 앱(이 저장소의 main.dart 가 쓴다).
class LocscoreApp extends StatefulWidget {
  const LocscoreApp({super.key});

  @override
  State<LocscoreApp> createState() => _LocscoreAppState();
}

class _LocscoreAppState extends State<LocscoreApp> {
  final _router = createRouter();

  @override
  Widget build(BuildContext context) => MaterialApp.router(
        title: '창업 자리 생존 점수',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        themeMode: ThemeMode.light, // 기기마다 같은 모양(어두운 테마는 나중에)
        routerConfig: _router,
        builder: Responsive.builder, // 기기 크기별 같은 비율
        locale: const Locale('ko'),
        supportedLocales: const [Locale('ko')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
      );
}
