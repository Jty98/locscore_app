import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:locscore_app/core/di/providers.dart';
import 'package:locscore_app/core/theme/app_theme.dart';
import 'package:locscore_app/core/theme/responsive.dart';
import 'package:locscore_app/domain/entities/favorite_place.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/ui/router.dart';
import 'package:locscore_app/util/lat_lng.dart';

import '../support/fake_repository.dart';

const a = AddressQuery('서울특별시 중구 세종대로 110');
const c = CoordQuery(LatLng(37.6542, 127.0568));

Future<void> pump(WidgetTester t, String location, {double width = 360, List<FavoritePlace>? favs, bool scaled = false, FakePhotoRepository? photos}) async {
  t.view.physicalSize = Size(width * 3, 780 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [
      scoreRepositoryProvider.overrideWithValue(
          FakeScoreRepository(byKey: {a.key: 'compare_address.json', c.key: 'compare_latlon.json'})),
      favoriteRepositoryProvider.overrideWithValue(FakeFavoriteRepository(favs)),
      recentSearchStoreProvider.overrideWithValue(FakeRecentStore()),
      photoRepositoryProvider.overrideWithValue(photos ?? FakePhotoRepository()),
      mapRepositoryProvider.overrideWithValue(FakeMapRepository()),
    ],
    retry: (_, _) => null,
    child: MaterialApp.router(
      theme: AppTheme.light(),
      routerConfig: createRouter(initialLocation: location),
      builder: scaled ? Responsive.builder : null,
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('여러 곳 비교 360px: 요약 → 업종 순위', (t) async {
    await pump(t, multiLocation([(query: a, name: '시청'), (query: c, name: null)]));
    expect(t.takeException(), isNull);
    expect(find.text('업종별 가장 유리한 자리'), findsOneWidget);
    expect(find.text('노원구 · 지도에서 선택한 자리 1'), findsWidgets);
    await t.ensureVisible(find.widgetWithText(ChoiceChip, '카페'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ChoiceChip, '카페'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.textContaining('3년 생존 확률이 높은 순'), findsOneWidget);
    await t.scrollUntilVisible(find.text('2위'), 200,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    expect(find.text('1위'), findsOneWidget);
    expect(find.text('2위'), findsOneWidget);
  });

  testWidgets('즐겨찾기: 2곳 골라 비교하기', (t) async {
    await pump(t, '/favorites', favs: [
      FavoritePlace(query: a, name: '시청', savedAt: DateTime(2026)),
      FavoritePlace(query: c, name: '노원 후보', region: '서울특별시 노원구', savedAt: DateTime(2026)),
    ]);
    expect(find.text('2곳 이상 선택하세요 (0/5)'), findsOneWidget);
    await t.tap(find.byType(Checkbox).first);
    await t.tap(find.byType(Checkbox).last);
    await t.pumpAndSettle();
    await t.tap(find.text('선택한 2곳 비교하기'));
    await t.pumpAndSettle();
    expect(find.text('2곳 비교'), findsOneWidget);
    expect(find.text('노원 후보'), findsWidgets);
  });

  testWidgets('비교 화면 ☆ 누르면 즐겨찾기에 들어간다', (t) async {
    await pump(t, compareLocation(a));
    await t.tap(find.byTooltip('즐겨찾기에 추가'));
    await t.pumpAndSettle();
    expect(find.byTooltip('즐겨찾기에서 삭제'), findsOneWidget);
  });

  testWidgets('찾기 화면 여러 곳 비교 모드', (t) async {
    await pump(t, '/');
    await t.tap(find.text('여러 곳 비교'));
    await t.pumpAndSettle();
    expect(find.text('비교할 자리 (0/5)'), findsOneWidget);
    await t.enterText(find.byType(TextField), '서울특별시 중구 세종대로 110');
    await t.pump(); // 검색 중: 지도 자리에 후보·버튼
    await t.tap(find.text('이 주소 추가'));
    await t.pumpAndSettle();
    expect(find.text('비교할 자리 (1/5)'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  group('기기 크기 대응: 폭이 달라도 같은 비율', () {
    for (final w in [320.0, 360.0, 393.0, 430.0]) {
      testWidgets('폭 $w', (t) async {
        await pump(t, '/', width: w, scaled: true);
        expect(t.takeException(), isNull);
        final ctx = t.element(find.text('주소 검색 (예: 세종대로 110)'));
        expect(MediaQuery.sizeOf(ctx).width, closeTo(Responsive.designWidth, 0.01));
        // 화면에 그려진 검색 안내 글 폭 ÷ 화면 폭 이 기기마다 같다(= 기준 폭 375 에서의 비율)
        final title = find.text('주소 검색 (예: 세종대로 110)');
        expect(t.getRect(title).width / w, closeTo(t.getSize(title).width / Responsive.designWidth, 0.0005));
      });
    }

    testWidgets('넓은 화면은 1.3배에서 멈추고 2단 배치', (t) async {
      await pump(t, '/', width: 1200, scaled: true);
      final ctx = t.element(find.text('입지점수'));
      expect(MediaQuery.sizeOf(ctx).width, closeTo(1200 / Responsive.maxScale, 0.01));
      expect(t.takeException(), isNull);
    });
  });

  group('현장 사진', () {
    final png = img.encodePng(img.Image(width: 8, height: 8));

    Future<void> scrollTo(WidgetTester t, Finder f) async {
      await t.scrollUntilVisible(f, 200,
          scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
      await t.pumpAndSettle();
    }

    testWidgets('사진이 없으면 남기기 안내(360px)', (t) async {
      await pump(t, compareLocation(a));
      await scrollTo(t, find.text('현장 사진 남기기'));
      expect(find.byTooltip('사진 찍기'), findsOneWidget);
      expect(find.byTooltip('앨범에서 고르기'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('사진이 있으면 보여 주고, 지우면 안내로 돌아간다', (t) async {
      final photos = FakePhotoRepository({a.key: png});
      await pump(t, compareLocation(a), photos: photos);
      await scrollTo(t, find.text('현장 사진'));
      expect(find.text('2026.12.14 · 직접 찍음'), findsOneWidget);
      expect(t.takeException(), isNull);

      await t.ensureVisible(find.byTooltip('사진 메뉴'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('사진 메뉴'));
      await t.pumpAndSettle();
      await t.tap(find.text('사진 지우기'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, '지우기'));
      await t.pumpAndSettle();
      expect(photos.bytes, isEmpty);
      await t.scrollUntilVisible(find.text('현장 사진 남기기'), -200,
          scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
      expect(find.text('현장 사진 남기기'), findsOneWidget);
    });

    testWidgets('즐겨찾기·여러 곳 비교에 작은 사진', (t) async {
      final photos = FakePhotoRepository({a.key: png});
      await pump(t, '/favorites', photos: photos, favs: [
        FavoritePlace(query: a, name: '시청', savedAt: DateTime(2026)),
        FavoritePlace(query: c, name: '노원 후보', savedAt: DateTime(2026)),
      ]);
      expect(find.byType(Image), findsOneWidget); // 시청만 사진, 노원은 빈 칸
      expect(find.byIcon(Icons.storefront_outlined), findsOneWidget);
      expect(t.takeException(), isNull);

      await t.tap(find.byType(Image));
      await t.pumpAndSettle();
      expect(find.byTooltip('닫기'), findsOneWidget);
      await t.tap(find.byTooltip('닫기'));
      await t.pumpAndSettle();

      await pump(t, multiLocation([(query: a, name: '시청'), (query: c, name: null)]), photos: photos);
      expect(find.byType(Image), findsWidgets);
      expect(t.takeException(), isNull);
    });
  });
}
