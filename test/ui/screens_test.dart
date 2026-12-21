import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/core/di/providers.dart';
import 'package:locscore_app/core/error/failure.dart';
import 'package:locscore_app/core/theme/app_theme.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/ui/router.dart';
import 'package:locscore_app/util/lat_lng.dart';

import '../support/fake_repository.dart';

Future<void> pumpApp(WidgetTester t, FakeScoreRepository repo, String location, {double width = 360, FakePhotoRepository? photos}) async {
  t.view.physicalSize = Size(width * 3, 780 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [
      scoreRepositoryProvider.overrideWithValue(repo),
      recentSearchStoreProvider.overrideWithValue(FakeRecentStore()),
      photoRepositoryProvider.overrideWithValue(photos ?? FakePhotoRepository()),
      mapRepositoryProvider.overrideWithValue(FakeMapRepository()),
    ],
    retry: (_, _) => null,
    child: MaterialApp.router(theme: AppTheme.light(), routerConfig: createRouter(initialLocation: location)),
  ));
  await t.pumpAndSettle();
}

const addr = AddressQuery('서울특별시 중구 세종대로 110');

void main() {
  for (final fx in ['compare_address.json', 'compare_latlon.json', 'compare_sparse.json']) {
    testWidgets('비교 화면 360px — $fx', (t) async {
      await pumpApp(t, FakeScoreRepository(compareFixture: fx), compareLocation(addr));
      expect(t.takeException(), isNull);
      expect(find.text('업종별 결과'), findsOneWidget);
      expect(find.textContaining('3년 생존'), findsWidgets);
    });
  }

  testWidgets('주변 살펴보기: 현황 정보가 없으면 "모름"(0 이 아님)', (t) async {
    await pumpApp(t, FakeScoreRepository(compareFixture: 'compare_sparse.json'), placeMoreLocation(addr, 'around'));
    expect(t.takeException(), isNull);
    expect(find.text('주변 살펴보기'), findsOneWidget);
    expect(find.textContaining('주변 현황 정보가 없어요'), findsOneWidget);
    expect(find.textContaining('0곳이라는 뜻은 아니에요'), findsOneWidget);
  });

  testWidgets('자리 분석 → 업종 상세 → 이 자리 이력(규칙 문구)', (t) async {
    await pumpApp(t, FakeScoreRepository(), compareLocation(addr));
    await t.scrollUntilVisible(find.text('카페'), 200);
    await t.ensureVisible(find.text('카페'));
    await t.pumpAndSettle();
    await t.tap(find.text('카페'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.text('서울 안에서는 매우 높은 편'), findsOneWidget);
    expect(find.text('카페 10곳 중 약 3곳이 3년 안에 폐업해요'), findsOneWidget);
    expect(find.text('서울 평균'), findsOneWidget);
    expect(find.textContaining('같은 자리 이력 반영'), findsOneWidget);
    // 긴 내용은 한 줄 요약만 보이고, 눌러서 들어간다
    final tile = find.text('이 자리 이력');
    await t.scrollUntilVisible(tile, 200);
    await t.pumpAndSettle();
    await t.tap(tile);
    await t.pumpAndSettle();
    expect(find.textContaining('큰 건물이라'), findsOneWidget);
    expect(find.textContaining('이력을 반영해'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  for (final b in ['pharmacies', 'karaoke_rooms']) {
    testWidgets('상세 360px — 서비스 업종 $b (site 없음)', (t) async {
      await pumpApp(t, FakeScoreRepository(compareFixture: 'compare_sparse.json'),
          detailLocation(const CoordQuery(LatLng(37.65, 127.05)), b));
      expect(t.takeException(), isNull);
      expect(find.text('이 자리 이력'), findsNothing);
    });
  }

  testWidgets('오류 화면: 점수 없음', (t) async {
    await pumpApp(
        t, FakeScoreRepository(fail: const NotFoundFailure('이 위치는 점수가 없어요.', kind: NotFoundKind.score)), compareLocation(addr));
    expect(find.text('이 위치는 점수가 없어요.'), findsOneWidget);
    expect(find.text('다시 시도'), findsNothing);
  });

  testWidgets('공유 링크 /?biz=cafe&address=… → 상세', (t) async {
    await pumpApp(t, FakeScoreRepository(), '/?biz=cafe&address=${Uri.encodeQueryComponent(addr.address)}');
    expect(find.textContaining('카페 평균보다'), findsOneWidget);
  });

  testWidgets('찾기 화면 360px · 넓은 화면', (t) async {
    await pumpApp(t, FakeScoreRepository(), '/');
    expect(t.takeException(), isNull);
    // 좁은 화면: 지도가 화면 전체이고 검색 칸·업종 알약이 그 위에 떠 있다(위쪽 제목 막대 없음)
    expect(find.byType(AppBar), findsNothing);
    expect(find.text('주소 검색 (예: 세종대로 110)'), findsOneWidget);
    expect(find.text('여러 곳 비교'), findsOneWidget);
    await pumpApp(t, FakeScoreRepository(), '/', width: 1200);
    expect(t.takeException(), isNull);
  });
}
