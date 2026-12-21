import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../domain/entities/place_query.dart';
import '../presentation/multi/multi_compare_notifier.dart';
import '../util/lat_lng.dart';
import 'screens/about_screen.dart';
import 'screens/compare_screen.dart';
import 'screens/detail_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/map_screen.dart';
import 'screens/more_screens.dart';
import 'screens/multi_compare_screen.dart';
import 'screens/search_screen.dart';

// 주소 형식(웹 공유 링크와 같음). 다른 앱에 넣을 때는 모두 [LocscorePaths.base] 아래에 놓인다(예: /locscore/place?…).
//   /                         찾기
//   /?address=…  /?lat=&lon=  → /place?… (자리 분석)
//   /?biz=cafe&address=…      → /biz/cafe?… (업종 상세)
//   /place?address=… 또는 ?lat=&lon=
//   /place/more/:section?…    자리 더 보기(history · around)
//   /biz/:code?address=… 또는 ?lat=&lon=
//   /biz/:code/more/:section?…  업종 더 보기(flow · size · nearby · site · area)
//   /map?lat=&lon=[&name=…&plat=&plon=]   주변 지도(전체 화면, 지금 자리 가운데)
//   /about
//   /favorites
//   /multi?p=a:주소&p=c:37.5,127.0[&n=이름&n=이름]   여러 곳 비교(최대 5곳)

/// 이 모듈의 경로가 놓이는 자리. 단독 앱은 ''(= '/'), 다른 앱 안에서는 '/locscore' 처럼.
/// [locscoreRoutes] 가 정한다 — 화면은 아래 *Location 함수만 쓰고 경로를 직접 쓰지 않는다.
abstract final class LocscorePaths {
  static String base = '';

  static String get home => base.isEmpty ? '/' : base;
  static String get about => '$base/about';
  static String get favorites => '$base/favorites';
}

/// 주소창 값 → 조회할 자리. 없거나 잘못되면 null.
PlaceQuery? placeFromParams(Map<String, String> q) {
  final a = q['address']?.trim();
  if (a != null && a.length >= 4) return AddressQuery(a);
  final lat = double.tryParse(q['lat'] ?? '');
  final lon = double.tryParse(q['lon'] ?? '');
  if (lat == null || lon == null) return null;
  if (lat < 33 || lat > 38.9 || lon < 124.5 || lon > 132) return null;
  return CoordQuery(LatLng(lat, lon));
}

Map<String, String> placeParams(PlaceQuery p) => switch (p) {
      AddressQuery(:final address) => {'address': address.trim()},
      final CoordQuery c => {'lat': c.latText, 'lon': c.lonText},
    };

String compareLocation(PlaceQuery p) => Uri(path: '${LocscorePaths.base}/place', queryParameters: placeParams(p)).toString();

String detailLocation(PlaceQuery p, String bizCode) =>
    Uri(path: '${LocscorePaths.base}/biz/${Uri.encodeComponent(bizCode)}', queryParameters: placeParams(p)).toString();

/// 자리 더 보기(하위 화면). [section]: history · around
String placeMoreLocation(PlaceQuery p, String section) =>
    Uri(path: '${LocscorePaths.base}/place/more/$section', queryParameters: placeParams(p)).toString();

/// 업종 더 보기(하위 화면). [section]: flow · size · nearby · site · area
String detailMoreLocation(PlaceQuery p, String bizCode, String section) =>
    Uri(path: '${LocscorePaths.base}/biz/${Uri.encodeComponent(bizCode)}/more/$section', queryParameters: placeParams(p))
        .toString();

/// 여러 곳 비교 주소. 이름은 순서대로 n 에(비면 기본 이름).
String multiLocation(List<({PlaceQuery query, String? name})> places, {String? biz}) => Uri(path: '${LocscorePaths.base}/multi', queryParameters: {
      'p': [for (final p in places) p.query.key],
      'n': [for (final p in places) p.name ?? ''],
      'biz': ?biz,
    }).toString();

/// 주변 지도 주소. [pick] 은 작은 지도에서 누른 곳.
String mapLocation(LatLng origin, {String? name, LatLng? pick}) => Uri(path: '${LocscorePaths.base}/map', queryParameters: {
      'lat': origin.lat.toStringAsFixed(6),
      'lon': origin.lon.toStringAsFixed(6),
      'name': ?name,
      if (pick != null) 'plat': pick.lat.toStringAsFixed(6),
      if (pick != null) 'plon': pick.lon.toStringAsFixed(6),
    }).toString();

LatLng? _latLon(String? lat, String? lon) {
  final a = double.tryParse(lat ?? ''), b = double.tryParse(lon ?? '');
  if (a == null || b == null || a < 33 || a > 38.9 || b < 124.5 || b > 132) return null;
  return LatLng(a, b);
}

MultiArgs multiArgsFrom(Uri uri) =>
    MultiArgs(uri.queryParametersAll['p'] ?? const [], uri.queryParametersAll['n'] ?? const []);

/// 단독 앱용 라우터.
GoRouter createRouter({String initialLocation = '/'}) =>
    GoRouter(initialLocation: initialLocation, routes: locscoreRoutes());

/// 이 모듈의 모든 화면. 다른 앱의 GoRouter 에 `...locscoreRoutes(basePath: '/locscore')` 로 끼워 넣는다.
/// [wrap] 은 화면마다 씌울 것(모듈 테마 등) — `LocscoreScope.wrap` 참고.
List<RouteBase> locscoreRoutes({String basePath = '', Widget Function(Widget screen)? wrap}) {
  assert(basePath.isEmpty || (basePath.startsWith('/') && !basePath.endsWith('/')), "basePath 는 '' 또는 '/이름'");
  LocscorePaths.base = basePath;
  final home = LocscorePaths.home;
  Widget w(Widget screen) => wrap == null ? screen : wrap(screen);
  String? needPlace(GoRouterState state) => placeFromParams(state.uri.queryParameters) == null ? home : null;
  return [
    GoRoute(
      path: home,
      redirect: (context, state) {
        // 하위 경로(/place, /biz/…)로 갈 때도 부모 redirect 가 불리므로 처음 화면일 때만.
        if (state.uri.path != home) return null;
        final q = state.uri.queryParameters;
        final place = placeFromParams(q);
        if (place == null) return null;
        final biz = q['biz'];
        return biz != null && biz.isNotEmpty ? detailLocation(place, biz) : compareLocation(place);
      },
      builder: (context, state) => w(const SearchScreen()),
      routes: [
        GoRoute(
          path: 'place',
          redirect: (context, state) => needPlace(state),
          builder: (context, state) => w(CompareScreen(place: placeFromParams(state.uri.queryParameters)!)),
          routes: [
            GoRoute(
              path: 'more/:section',
              builder: (context, state) => w(PlaceMoreScreen(
                place: placeFromParams(state.uri.queryParameters)!,
                section: state.pathParameters['section']!,
              )),
            ),
          ],
        ),
        GoRoute(
          path: 'map',
          redirect: (context, state) =>
              _latLon(state.uri.queryParameters['lat'], state.uri.queryParameters['lon']) == null ? home : null,
          builder: (context, state) {
            final q = state.uri.queryParameters;
            return w(MapScreen(
              origin: _latLon(q['lat'], q['lon'])!,
              originName: q['name'],
              initialPick: _latLon(q['plat'], q['plon']),
            ));
          },
        ),
        GoRoute(
          path: 'biz/:code',
          redirect: (context, state) => needPlace(state),
          builder: (context, state) => w(DetailScreen(
            place: placeFromParams(state.uri.queryParameters)!,
            bizCode: state.pathParameters['code']!,
          )),
          routes: [
            GoRoute(
              path: 'more/:section',
              builder: (context, state) => w(DetailMoreScreen(
                place: placeFromParams(state.uri.queryParameters)!,
                bizCode: state.pathParameters['code']!,
                section: state.pathParameters['section']!,
              )),
            ),
          ],
        ),
        GoRoute(path: 'about', builder: (context, state) => w(const AboutScreen())),
        GoRoute(path: 'favorites', builder: (context, state) => w(const FavoritesScreen())),
        GoRoute(
          path: 'multi',
          redirect: (context, state) => multiArgsFrom(state.uri).queries.isEmpty ? home : null,
          builder: (context, state) =>
              w(MultiCompareScreen(args: multiArgsFrom(state.uri), initialBiz: state.uri.queryParameters['biz'])),
        ),
      ],
    ),
  ];
}
