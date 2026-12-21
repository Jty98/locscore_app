import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:locscore_app/core/di/providers.dart';
import 'package:locscore_app/locscore.dart';

import '../support/fake_repository.dart';

// 다른 앱에 기능으로 넣었을 때: 그 앱의 라우터 아래(/locscore)에서 모든 화면 이동이 접두어를 지킨다.
void main() {
  tearDown(() => LocscorePaths.base = '');

  testWidgets('호스트 앱 라우터에 끼워 넣기', (t) async {
    t.view.physicalSize = const Size(360 * 3, 780 * 3);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    const config = LocscoreConfig(apiBase: 'http://host.example');
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: Center(
            child: TextButton(onPressed: () => context.push(LocscorePaths.home), child: const Text('입지점수 열기')),
          ),
        ),
      ),
      ...locscoreRoutes(basePath: '/locscore', wrap: LocscoreScope.wrap),
    ]);
    late ProviderContainer k;
    await t.pumpWidget(ProviderScope(
      overrides: [
        locscoreConfigProvider.overrideWithValue(config),
        scoreRepositoryProvider.overrideWithValue(FakeScoreRepository()),
        favoriteRepositoryProvider.overrideWithValue(FakeFavoriteRepository()),
        recentSearchStoreProvider.overrideWithValue(FakeRecentStore()),
        photoRepositoryProvider.overrideWithValue(FakePhotoRepository()),
        mapRepositoryProvider.overrideWithValue(FakeMapRepository()),
      ],
      retry: (_, _) => null,
      child: Consumer(builder: (context, ref, _) {
        k = ProviderScope.containerOf(context);
        return MaterialApp.router(theme: ThemeData(colorSchemeSeed: Colors.purple), routerConfig: router);
      }),
    ));
    await t.pumpAndSettle();
    expect(k.read(locscoreConfigProvider).apiBase, 'http://host.example');
    expect(k.read(dioProvider).options.baseUrl, 'http://host.example');

    await t.tap(find.text('입지점수 열기'));
    await t.pumpAndSettle();
    expect(find.text('주소 검색 (예: 세종대로 110)'), findsOneWidget);
    expect(router.state.uri.path, '/locscore');
    // 모듈 화면은 호스트 테마(보라)가 아니라 모듈 테마로 그린다
    expect(Theme.of(t.element(find.text('주소 검색 (예: 세종대로 110)'))).colorScheme.primary, AppTheme.seed);

    const addr = AddressQuery('서울특별시 중구 세종대로 110');
    expect(compareLocation(addr), startsWith('/locscore/place?'));
    router.push(compareLocation(addr));
    await t.pumpAndSettle();
    expect(find.text('업종별 결과'), findsOneWidget);

    await t.scrollUntilVisible(find.text('자세히'), 300,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    await t.pumpAndSettle();
    await t.tap(find.text('자세히'));
    await t.pumpAndSettle();
    // 한 줄 안내 → 알아 둘 점(예측과 실제 차이, AUC 같은 지표 이름은 안 보임) → 서비스 안내
    expect(find.text('예측과 실제는 거의 같았어요'), findsOneWidget);
    expect(find.textContaining('최대 0.9%p'), findsOneWidget);
    expect(find.textContaining('가게 운영 방식이나 주변 임대료'), findsOneWidget);
    expect(find.textContaining('AUC'), findsNothing);
    await t.tap(find.text('서비스 안내 보기'));
    await t.pumpAndSettle();
    expect(router.state.uri.path, '/locscore/about');
    expect(t.takeException(), isNull);
  });

  testWidgets('공유 링크도 접두어 아래에서 풀린다', (t) async {
    final router = GoRouter(
      initialLocation: '/locscore?biz=cafe&address=${Uri.encodeQueryComponent('서울특별시 중구 세종대로 110')}',
      routes: locscoreRoutes(basePath: '/locscore'),
    );
    await t.pumpWidget(ProviderScope(
      overrides: [
        scoreRepositoryProvider.overrideWithValue(FakeScoreRepository()),
        favoriteRepositoryProvider.overrideWithValue(FakeFavoriteRepository()),
        recentSearchStoreProvider.overrideWithValue(FakeRecentStore()),
        photoRepositoryProvider.overrideWithValue(FakePhotoRepository()),
        mapRepositoryProvider.overrideWithValue(FakeMapRepository()),
      ],
      retry: (_, _) => null,
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ));
    await t.pumpAndSettle();
    expect(router.state.uri.path, '/locscore/biz/cafe');
    expect(find.textContaining('카페 평균보다'), findsOneWidget);
  });
}
