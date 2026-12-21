import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/core/di/providers.dart';
import 'package:locscore_app/core/theme/app_theme.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/presentation/map/map_layers_notifier.dart';
import 'package:locscore_app/presentation/multi/compare_tray_notifier.dart';
import 'package:locscore_app/ui/map/place_map.dart';
import 'package:locscore_app/ui/router.dart';
import 'package:locscore_app/ui/screens/compare_screen.dart';
import 'package:locscore_app/ui/widgets/section_card.dart';
import 'package:locscore_app/util/lat_lng.dart';

import '../support/fake_repository.dart';

const nowon = CoordQuery(LatLng(37.657136, 127.062513));
const cityHall = AddressQuery('서울특별시 중구 세종대로 110');
const cityHall1f = AddressQuery('서울특별시 중구 세종대로 110, 1층');
const lotte = AddressQuery('서울특별시 노원구 동일로 1414'); // 롯데백화점 노원점 건물
const myeongdong = AddressQuery('서울특별시 중구 명동8나길 51'); // 신세계백화점 바로 앞 다른 건물(서버 '넓이 추정')
const ganghwa = CoordQuery(LatLng(37.61206, 126.47744)); // 300m 안 가게 3곳 — 근거 약함
const emptyPin = CoordQuery(LatLng(36.82888, 126.73129)); // 건물 없는 핀 + 옆 칸 값
const sogong = AddressQuery('서울 중구 소공로 63'); // 근거 충분
const shinsegaeFront = CoordQuery(LatLng(37.561124, 126.982073)); // 명동8나길 51, 테두리 거리 기준 응답(0m, 가운데 85m)
const dongtanSouth = CoordQuery(LatLng(37.198996, 127.098091)); // 테두리 77m(넓이 추정), 가운데 168m

late ProviderContainer container;
late FakeScoreRepository repo;
late FakeAreaStore areaStore;
String? areaStoreBiz;
List<String> areaStoreAutoOff = const [];

Future<void> pump(WidgetTester t, String location, {double width = 360, String nearby = 'nearby_better.json', double? area, String? hint}) async {
  repo = FakeScoreRepository(
    byKey: {nowon.key: 'compare_delivery.json', cityHall.key: 'compare_address.json', cityHall1f.key: 'compare_address.json', lotte.key: 'compare_same_building.json', myeongdong.key: 'compare_same_building_estimated.json',
      ganghwa.key: 'compare_evidence_sparse.json',
      emptyPin.key: 'compare_evidence_neighbor.json',
      sogong.key: 'compare_evidence_normal.json',
      shinsegaeFront.key: 'compare_large_front.json',
      dongtanSouth.key: 'compare_large_south.json',
    },
    nearbyFixture: nearby,
    hintFixture: hint,
  );
  areaStore = FakeAreaStore(area)
    ..biz = areaStoreBiz
    ..autoOff = [...areaStoreAutoOff];
  t.view.physicalSize = Size(width * 3, 780 * 3);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  await t.pumpWidget(ProviderScope(
    overrides: [
      scoreRepositoryProvider.overrideWithValue(repo),
      storeAreaStoreProvider.overrideWithValue(areaStore),
      favoriteRepositoryProvider.overrideWithValue(FakeFavoriteRepository()),
      recentSearchStoreProvider.overrideWithValue(FakeRecentStore()),
      photoRepositoryProvider.overrideWithValue(FakePhotoRepository()),
      mapRepositoryProvider.overrideWithValue(FakeMapRepository()),
    ],
    retry: (_, _) => null,
    child: Consumer(builder: (context, ref, _) {
      container = ProviderScope.containerOf(context);
      return MaterialApp.router(theme: AppTheme.light(), routerConfig: createRouter(initialLocation: location));
    }),
  ));
  await t.pumpAndSettle();
}

Finder get list => find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;

void main() {
  testWidgets('자리 분석: 배달 상권 배지 → 설명 창(360px)', (t) async {
    await pump(t, compareLocation(nowon));
    final badge = find.text('배달 많은 상권 · 노원역9번 출구');
    await t.scrollUntilVisible(badge, 100, scrollable: list);
    await t.tap(badge);
    await t.pumpAndSettle();
    expect(find.text('배달 많은 상권이란?'), findsOneWidget);
    expect(find.text('이 표시가 없다고 배달이 적다는 뜻은 아니에요.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('자리 분석 → 이 자리 이력: 개업·폐업 기록', (t) async {
    await pump(t, compareLocation(nowon));
    final tile = find.text('이 자리 이력');
    await t.scrollUntilVisible(tile, 300, scrollable: list);
    await t.pumpAndSettle();
    // 접힌 줄: 숫자는 색 알약으로(폐업 · 영업 중)
    expect(find.text('최근 5년 · 음식점'), findsOneWidget);
    expect(find.byType(CountPill), findsNWidgets(2));
    await t.tap(tile);
    await t.pumpAndSettle();
    expect(find.text('이 자리 개업·폐업 기록'), findsOneWidget);
    expect(find.text('제과점'), findsWidgets);
    final more = find.textContaining('건 더 보기');
    await t.scrollUntilVisible(more, 200, scrollable: list);
    await t.ensureVisible(more);
    await t.pumpAndSettle();
    await t.tap(more);
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('접기'), 200, scrollable: list);
    expect(find.text('접기'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('배달 상권 밖이면 배지를 그리지 않는다', (t) async {
    await pump(t, compareLocation(cityHall));
    expect(find.textContaining('배달 많은 상권'), findsNothing);
  });

  testWidgets('상세: 한 줄 요약만 보이고, 눌러서 그 자리에서 흐름·크기·근처를 편다(하위 화면 없음)', (t) async {
    await pump(t, detailLocation(nowon, 'cafe'));
    Future<void> toggle(String title) async {
      await t.scrollUntilVisible(find.text(title), 200, scrollable: list);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(title));
      await t.pumpAndSettle();
      await t.tap(find.text(title));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text('카페'), findsWidgets); // 같은 화면(업종 상세)에 머문다
      expect(find.byType(BackButton), findsOneWidget);
    }

    expect(find.textContaining('반경 500m 안 카페'), findsNothing); // 처음에는 자세한 카드를 쌓지 않는다
    await toggle('주변 같은 업종');
    expect(find.textContaining('반경 500m 안 카페'), findsOneWidget);
    expect(find.text('최근 1년'), findsOneWidget);
    await toggle('주변 같은 업종'); // 다시 누르면 접힌다
    expect(find.text('최근 1년'), findsNothing);

    await toggle('가게 크기');
    expect(find.text('가게 크기를 입력해 보세요'), findsOneWidget); // 면적을 안 넣었을 때
    expect(find.text('20㎡ 미만'), findsOneWidget);
    expect(find.text('100㎡ 이상'), findsOneWidget);
    await toggle('가게 크기');

    await toggle('근처 생존 예측이 더 높은 자리');
    expect(find.text('서울특별시 노원구 동일로214길 32'), findsOneWidget);
    await t.ensureVisible(find.byTooltip('비교에 추가').first);
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('비교에 추가').first);
    await t.pumpAndSettle();
    expect(container.read(compareTrayProvider).single.query.key, 'c:37.649166,127.063523');
    expect(find.byTooltip('비교에 추가됨'), findsOneWidget);
  });

  testWidgets('대형점포: 가까우면 불리한 업종 + 가까운 편이면 주의 배지, 눌러서 구간별 폐업률(360px)', (t) async {
    await pump(t, detailLocation(nowon, 'cafe'));
    expect(find.text('대형점포 가까움'), findsOneWidget);
    final tile = find.text('대형점포 근처');
    await t.scrollUntilVisible(tile, 200, scrollable: list);
    await t.pumpAndSettle();
    expect(find.text('255m · 가까운 편'), findsOneWidget);
    await t.tap(tile);
    await t.pumpAndSettle();
    expect(find.text('롯데백화점 노원점'), findsOneWidget);
    expect(find.textContaining('대형점포와 가까울수록(300m 안) 폐업이 많았어요'), findsOneWidget);
    expect(find.text('폐업률 +8.6%p'), findsOneWidget);
    expect(find.text('이 자리: 대형점포에서 가까운 편'), findsOneWidget);
    await t.scrollUntilVisible(find.text('2km 넘게'), 200, scrollable: list);
    expect(t.takeException(), isNull);
  });

  testWidgets('대형점포 같은 건물: 거리 대신 "이 건물 안", 같은 건물 판정을 앞에, 거리 판정은 접어서(360px)', (t) async {
    await pump(t, detailLocation(lotte, 'cafe'));
    expect(find.text('대형점포 건물 안'), findsOneWidget);
    expect(find.text('대형점포 가까움'), findsNothing);
    final tile = find.text('대형점포 근처');
    await t.scrollUntilVisible(tile, 200, scrollable: list);
    await t.pumpAndSettle();
    expect(find.text('이 건물 안'), findsOneWidget);
    await t.tap(tile);
    await t.pumpAndSettle();
    expect(find.text('이 건물 안의 대규모점포'), findsOneWidget);
    expect(find.text('롯데백화점 노원점'), findsOneWidget);
    expect(find.text('55m'), findsNothing); // 같은 건물이면 거리를 보이지 않는다
    expect(find.text('카페는 대형점포와 같은 건물 안에서 폐업이 더 많았어요'), findsOneWidget);
    expect(find.text('폐업률 +5.7%p'), findsOneWidget);
    expect(find.text('같은 건물 안'), findsOneWidget);
    expect(find.text('주변 다른 건물'), findsOneWidget);
    expect(find.textContaining('대형점포와 가까울수록'), findsNothing); // 접혀 있음
    final more = find.text('대형점포와의 거리별로 보기');
    await t.scrollUntilVisible(more, 200, scrollable: list);
    await t.ensureVisible(more);
    await t.pumpAndSettle();
    await t.tap(more);
    await t.pumpAndSettle();
    expect(find.textContaining('대형점포와 가까울수록'), findsOneWidget);
    expect(find.textContaining('이 자리: 대형점포에서'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('대형점포 같은 건물: 거리로는 유리한 업종(약국)도 같은 건물 판정이 불리면 주의, 표본 없는 업종은 사실만', (t) async {
    await pump(t, detailLocation(lotte, 'pharmacies'));
    expect(find.text('대형점포 건물 안'), findsOneWidget);
    await pump(t, detailLocation(lotte, 'karaoke_rooms'));
    expect(find.text('대형점포 건물 안'), findsNothing);
    final tile = find.text('대형점포 근처');
    await t.scrollUntilVisible(tile, 200, scrollable: list);
    await t.pumpAndSettle();
    await t.tap(tile);
    await t.pumpAndSettle();
    expect(find.text('노래연습장은 같은 건물 안 가게 기록이 적어 비교하지 못했어요'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('대형점포: 차이가 뚜렷하지 않은 업종은 판정·막대 없이 거리만', (t) async {
    await pump(t, detailLocation(nowon, 'snack'));
    expect(find.text('대형점포 가까움'), findsNothing);
    final tile = find.text('대형점포 근처');
    await t.scrollUntilVisible(tile, 200, scrollable: list);
    await t.pumpAndSettle();
    expect(find.text('255m'), findsOneWidget);
    await t.tap(tile);
    await t.pumpAndSettle();
    expect(find.textContaining('차이가 뚜렷하지 않았어요'), findsOneWidget);
    expect(find.text('300m 안'), findsNothing);
  });

  testWidgets('근처에 더 나은 자리가 없으면 요약에서 바로 알려 준다', (t) async {
    await pump(t, detailLocation(nowon, 'cafe'), nearby: 'nearby_better_empty.json');
    final msg = find.text('이 자리가 가장 좋은 편');
    await t.scrollUntilVisible(msg, 200, scrollable: list);
    expect(msg, findsOneWidget);
  });

  testWidgets('찾기 화면은 스크롤 없이 지도가 남은 높이를 다 쓴다(360px)', (t) async {
    await pump(t, '/');
    expect(find.byType(ListView), findsOneWidget); // 업종 한 줄(가로)뿐
    expect(t.getSize(find.byType(PlaceMap)).height, greaterThan(480)); // 780 중
    expect(t.takeException(), isNull);
  });

  testWidgets('지도 레이어 시트: 업종을 고르면 유리한 구역을 켤 수 있다(360px)', (t) async {
    await pump(t, '/');
    await t.tap(find.text('레이어'));
    await t.pumpAndSettle();
    expect(find.text('지도 레이어'), findsOneWidget);
    expect(find.text('배달 주문 많은 상권'), findsOneWidget);
    expect(find.text('업종을 선택하면 켤 수 있어요'), findsNWidgets(2));
    expect(t.takeException(), isNull);

    final sheet = find.byType(BottomSheet);
    await t.tap(find.descendant(of: sheet, matching: find.widgetWithText(ChoiceChip, '카페')));
    await t.pumpAndSettle();
    expect(find.text('카페에 유리한 구역'), findsOneWidget);
    await t.tap(find.descendant(of: sheet, matching: find.byType(Switch)).first);
    await t.pumpAndSettle();
    expect(container.read(layerFilterProvider).isOn('favorable'), isTrue);
    expect(find.text('같은 시·도 안에서 비교'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('자리 화면 지도 → 주변 지도 크게 보기(360px)', (t) async {
    await pump(t, compareLocation(nowon));
    expect(find.byTooltip('핀으로 이동'), findsOneWidget);
    await t.tap(find.byTooltip('주변 지도 크게 보기'));
    await t.pumpAndSettle();
    expect(find.text('주변 지도 · 서울특별시 노원구 상계로3길 21'), findsOneWidget);
    expect(find.byType(AppBar), findsNothing); // 지도가 화면 전체, 제목은 지도 위에
    expect(find.text('지도를 움직여 둘러보고, 눌러서 다른 자리를 선택하세요'), findsOneWidget);
    expect(find.text('레이어'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('주변 지도: 선택한 자리를 비교에 추가·보기', (t) async {
    await pump(t, mapLocation(const LatLng(37.657136, 127.062513), name: '노원', pick: const LatLng(37.6595, 127.0625)));
    expect(find.textContaining('선택한 자리 · 현재 자리에서 26'), findsOneWidget);
    await t.tap(find.text('비교에 추가'));
    await t.pumpAndSettle();
    expect(container.read(compareTrayProvider).single.query.key, 'c:37.659500,127.062500');
    expect(find.text('비교에 추가'), findsNothing); // 담으면 카드를 내린다
  });

  testWidgets('주변 지도: 선택한 자리 분석하기', (t) async {
    await pump(t, mapLocation(const LatLng(37.657136, 127.062513), pick: const LatLng(37.6595, 127.0625)));
    await t.tap(find.text('이 자리 분석하기'));
    await t.pumpAndSettle();
    expect(find.byType(CompareScreen), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('잘못된 주변 지도 주소는 처음 화면으로', (t) async {
    await pump(t, '/map?lat=x&lon=1');
    expect(find.text('주소 검색 (예: 세종대로 110)'), findsOneWidget);
    expect(find.textContaining('주변 지도'), findsNothing);
  });

  testWidgets('가게 크기: 넣으면 면적과 함께 다시 조회하고 기준을 표시(360px)', (t) async {
    await pump(t, detailLocation(nowon, 'cafe'));
    expect(repo.areaCalls.last, isNull);
    await t.tap(find.text('가게 크기 입력'));
    await t.pumpAndSettle();
    await t.tap(find.text('평'));
    await t.pump();
    await t.enterText(find.byType(TextField), '20');
    await t.pump();
    expect(find.text('= 66.1㎡'), findsOneWidget);
    await t.tap(find.text('적용'));
    await t.pumpAndSettle();
    expect(repo.areaCalls.last, 66.1);
    expect(areaStore.m2, 66.1);
    expect(areaStore.pyeong, isTrue);
    expect(find.text('20평 기준'), findsOneWidget); // 평으로 넣었으면 평으로 보인다
    expect(find.textContaining('가게 크기(45㎡)'), findsOneWidget); // 서버가 준 기준 문구 그대로
    expect(t.takeException(), isNull);
  });

  testWidgets('가게 크기 화면: 크기를 바꾸면 막대 · 누르면 그 크기로', (t) async {
    await pump(t, detailMoreLocation(nowon, 'cafe', 'size'), area: 45);
    expect(find.text('가게 크기에 따른 생존 확률'), findsOneWidget);
    expect(find.text('크기 반영 전보다 +5.2%p'), findsOneWidget);
    expect(find.text('74%'), findsOneWidget); // 100㎡ 이상 띠
    await t.tap(find.text('50~100㎡').first);
    await t.pumpAndSettle();
    expect(repo.areaCalls.last, 69); // 그 띠의 대표 면적(68.5)을 반올림
    expect(t.takeException(), isNull);
  });

  testWidgets('면적 기본값: 안 넣었으면 이 자리 기본값으로 조회하고 "(자동)" · 입력 창에 안내 두 줄(360px)', (t) async {
    await pump(t, compareLocation(nowon), hint: 'area_hint_floor.json');
    expect(repo.hintCalls, [nowon.key]);
    expect(repo.areaCalls, [42.0]); // 기본값도 area_m2 로 보낸다
    expect(find.text('42㎡ 기준 (자동)'), findsOneWidget);
    await t.tap(find.text('42㎡ 기준 (자동)'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(TextField, '42'), findsOneWidget);
    expect(find.textContaining('이 건물 1층 가게들의 면적(8곳, 41.2~64㎡)을 넣었어요.'), findsOneWidget);
    expect(find.text('인허가 자료 기준 2026-12-10 · 가장 최근 기록 2026-07'), findsOneWidget);
    expect(find.text('입력 지우기'), findsNothing);
    // 고치면 안내가 사라지고, 적용하면 그 값으로 다시 조회
    await t.enterText(find.byType(TextField), '30');
    await t.pumpAndSettle();
    expect(find.textContaining('넣었어요'), findsNothing); // 자동 안내 대신 참고 한 줄
    expect(find.textContaining('가게들의 면적 기록'), findsOneWidget);
    await t.tap(find.text('적용'));
    await t.pumpAndSettle();
    expect(repo.areaCalls.last, 30);
    expect(find.textContaining('(자동)'), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('면적 기본값: "면적 없이 보기"로 끄고, 다시 기본값을 넣을 수 있다(360px)', (t) async {
    await pump(t, compareLocation(nowon), hint: 'area_hint_floor.json');
    await t.tap(find.text('42㎡ 기준 (자동)'));
    await t.pumpAndSettle();
    await t.tap(find.text('면적 없이 보기'));
    await t.pumpAndSettle();
    expect(repo.areaCalls.last, isNull);
    expect(find.textContaining('(자동)'), findsNothing);
    await t.tap(find.text('가게 크기 입력'));
    await t.pumpAndSettle();
    expect(find.text('이 자리는 면적 없이 보고 있어요.'), findsOneWidget);
    expect(find.text('면적 없이 보기'), findsNothing);
    await t.tap(find.text('이 건물 기본값 42㎡ 넣기'));
    await t.pumpAndSettle();
    expect(repo.areaCalls.last, 42.0);
    expect(find.text('42㎡ 기준 (자동)'), findsOneWidget);
    expect(repo.hintCalls.length, 1);
    // 끈 자리는 기기에 기억한다
    await t.tap(find.text('42㎡ 기준 (자동)'));
    await t.pumpAndSettle();
    await t.tap(find.text('면적 없이 보기'));
    await t.pumpAndSettle();
    expect(areaStore.autoOff, [nowon.key]);
    expect(t.takeException(), isNull);
  });

  testWidgets('면적 기본값: 기억해 둔 "면적 없이 보기" 자리는 다시 열어도 면적 없이 조회', (t) async {
    areaStoreAutoOff = [nowon.key];
    addTearDown(() => areaStoreAutoOff = const []);
    await pump(t, compareLocation(nowon), hint: 'area_hint_floor.json');
    expect(repo.areaCalls, [null]);
    expect(find.text('가게 크기 입력'), findsOneWidget);
  });

  testWidgets('대형점포: 자리 화면에도 같은 건물 사실 한 줄과 업종별 주의 배지(360px)', (t) async {
    await pump(t, compareLocation(lotte));
    expect(find.text('대형점포 건물 안 · 롯데백화점 노원점'), findsOneWidget);
    await t.scrollUntilVisible(find.text('분식'), 200, scrollable: list); // 약국 줄(같은 건물 판정 불리)이 보이게
    await t.pumpAndSettle();
    expect(find.text('대형점포 건물 안'), findsWidgets);
    expect(t.takeException(), isNull);
  });

  testWidgets('면적 기본값: 10㎡ 미만이면 자동으로 넣지 않고 입력 창에 참고로만', (t) async {
    await pump(t, compareLocation(nowon), hint: 'area_hint_small.json');
    expect(repo.areaCalls, [null]);
    expect(find.text('가게 크기 입력'), findsOneWidget);
    await t.tap(find.text('가게 크기 입력'));
    await t.pumpAndSettle();
    expect(find.text('이 건물 가게들의 면적 기록: 621곳, 3.3~21.5㎡ (지금 상태와 다를 수 있어요)'), findsOneWidget);
    expect(find.text('기록된 면적이 10㎡ 미만이라 자동으로 넣지 않았어요.'), findsOneWidget);
    expect(find.text('면적 없이 보기'), findsNothing);
    await t.tap(find.text('3.3㎡ 넣기'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(TextField, '3.3'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('면적 기본값: 서버가 대규모점포 건물로 표시하면 자동으로 넣지 않고 서버 안내를 보인다', (t) async {
    await pump(t, compareLocation(nowon), hint: 'area_hint_large.json');
    expect(repo.areaCalls, [null]);
    await t.tap(find.text('가게 크기 입력'));
    await t.pumpAndSettle();
    expect(find.text('대규모점포 건물이라 그대로 쓰지 마세요.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('주소 수정: 자리 화면에서 층·호를 붙여 고치면 그 주소로 다시 분석(360px)', (t) async {
    await pump(t, compareLocation(cityHall), hint: 'area_hint_floor.json');
    await t.tap(find.text('주소 수정'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(TextField, '서울특별시 중구 세종대로 110'), findsOneWidget);
    await t.enterText(find.byType(TextField), '서울특별시 중구 세종대로 110, 1층');
    await t.pumpAndSettle(const Duration(milliseconds: 400));
    await t.tap(find.text('이 주소로 다시 분석'));
    await t.pumpAndSettle();
    expect(repo.compareCalls.last, 'a:서울특별시 중구 세종대로 110, 1층');
    expect(repo.hintCalls.last, 'a:서울특별시 중구 세종대로 110, 1층'); // 면적 기본값도 새 주소로
    expect(t.takeException(), isNull);
  });

  testWidgets('자리 화면 주소는 한 번만: 층·호를 붙인 입력이 제목, 지번은 동·번지만(360px)', (t) async {
    await pump(t, compareLocation(cityHall1f));
    expect(find.text('서울특별시 중구 세종대로 110, 1층'), findsOneWidget);
    expect(find.text('지번 태평로1가 31'), findsOneWidget);
    expect(find.textContaining('입력한 주소'), findsNothing);
    expect(find.text('서울특별시 중구'), findsNothing); // 지역 이름 줄을 따로 두지 않는다
    expect(t.takeException(), isNull);
  });

  testWidgets('주소 수정: 업종 상세에서도 고치면 같은 업종으로 다시 분석', (t) async {
    await pump(t, detailLocation(cityHall, 'cafe'));
    await t.tap(find.text('주소 수정'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '서울특별시 중구 세종대로 110, 2층 201호');
    await t.pumpAndSettle(const Duration(milliseconds: 400));
    await t.tap(find.text('이 주소로 다시 분석'));
    await t.pumpAndSettle();
    expect(repo.hintCalls.last, 'a:서울특별시 중구 세종대로 110, 2층 201호');
    expect(find.text('보는 법'), findsOneWidget); // 상세 화면 그대로
    expect(t.takeException(), isNull);
  });

  testWidgets('대형점포: 넓이로 추정한 같은 건물은 "건물 안"이라고 단정하지 않는다(대형점포 바로 앞 건물)', (t) async {
    await pump(t, compareLocation(myeongdong));
    expect(find.text('대형점포 건물 안 · 신세계백화점'), findsNothing);
    expect(find.text('대형점포 건물 안일 수 있음 · 신세계백화점'), findsOneWidget);
    expect(find.text('대형점포 건물 안'), findsNothing); // 노란 '건물 안' 배지 없음(거리 기준 '가까움'만)
    await pump(t, detailMoreLocation(myeongdong, 'cafe', 'large'));
    expect(find.text('이 건물 안일 수 있는 대규모점포'), findsOneWidget);
    expect(find.textContaining('바로 옆 건물일 수도 있어요'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('면적 기본값: 사용자가 넣은 값은 덮어쓰지 않는다', (t) async {
    await pump(t, compareLocation(nowon), area: 45, hint: 'area_hint_floor.json');
    expect(repo.areaCalls, [45]); // 넣은 값 그대로
    expect(repo.hintCalls, [nowon.key]); // 기본값은 참고용으로 한 번 받아 둔다
    expect(find.textContaining('(자동)'), findsNothing);
    await t.tap(find.text('45㎡ · 13.6평 기준'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(TextField, '45'), findsOneWidget);
    expect(find.text('이 건물 1층 가게들의 면적 기록: 8곳, 41.2~64㎡ (지금 상태와 다를 수 있어요)'), findsOneWidget);
    await t.tap(find.text('42㎡ 넣기'));
    await t.pumpAndSettle();
    expect(find.widgetWithText(TextField, '42'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('면적 기본값: 기록이 없으면 면적 없이 조회하고 직접 입력 안내', (t) async {
    await pump(t, compareLocation(cityHall));
    expect(repo.hintCalls, [cityHall.key]);
    expect(repo.areaCalls, [null]);
    await t.tap(find.text('가게 크기 입력'));
    await t.pumpAndSettle();
    expect(find.text('이 건물의 면적 기록이 없어요. 면적을 직접 입력해 주세요.'), findsOneWidget);
  });

  testWidgets('크기를 빼면 면적 없이 다시 조회', (t) async {
    await pump(t, compareLocation(nowon), area: 45);
    expect(repo.areaCalls.last, 45);
    expect(find.textContaining('45㎡ 기준 · 업종 평균보다'), findsOneWidget);
    await t.tap(find.text('45㎡ · 13.6평 기준'));
    await t.pumpAndSettle();
    await t.tap(find.text('입력 지우기'));
    await t.pumpAndSettle();
    expect(repo.areaCalls.last, isNull);
    expect(find.text('가게 크기 입력'), findsOneWidget);
  });

  testWidgets('주변 같은 업종: 밀집 효과 한 문장 + 이 자리 위치', (t) async {
    await pump(t, detailMoreLocation(nowon, 'cafe', 'flow'), area: 45);
    expect(find.text('카페는 같은 업종이 많은 곳일수록 폐업이 많았어요'), findsOneWidget);
    expect(find.text('폐업률 +9.5%p'), findsOneWidget);
    expect(find.text('이 자리 반경 500m 안 카페 78곳 · 많은 편'), findsOneWidget);
    expect(find.text('44곳 이상'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('차이가 뚜렷하지 않은 업종은 판정 문장 없이 막대만', (t) async {
    await pump(t, detailMoreLocation(nowon, 'korean', 'flow'), area: 45);
    expect(find.text('같은 업종 수에 따른 폐업률'), findsOneWidget);
    expect(find.textContaining('더 많이 닫았어요'), findsNothing);
    expect(find.textContaining('덜 닫았어요'), findsNothing);
  });

  testWidgets('이 자리와 주변: 하위 화면 없이 가장 큰 비율이 바로 보이고, 눌러서 그 자리에서 펼친다(360px)', (t) async {
    await pump(t, compareLocation(nowon));
    await t.scrollUntilVisible(find.text('코로나 시기 폐업'), 300, scrollable: list);
    await t.pumpAndSettle();
    expect(find.text('주변 살펴보기'), findsNothing); // 들어가는 줄이 없다
    // 접힌 채로 핵심 값: "주거 62%" 같은 가장 큰 비율
    final landuse = find.ancestor(of: find.text('건물 용도'), matching: find.byType(ExpandTile));
    expect(find.descendant(of: landuse, matching: find.textContaining('%')), findsOneWidget);
    final age = find.ancestor(of: find.text('거주 인구'), matching: find.byType(ExpandTile));
    expect(find.descendant(of: age, matching: find.textContaining('%')), findsOneWidget);
    expect(find.textContaining('반경 500m', findRichText: true), findsNothing);
    await t.tap(find.text('건물 용도'));
    await t.pumpAndSettle();
    expect(find.descendant(of: landuse, matching: find.textContaining('%')), findsAtLeastNWidgets(2)); // 나머지 비율이 펼쳐진다
    expect(find.byType(CompareScreen), findsOneWidget); // 같은 화면
    expect(find.textContaining('반경 500m', findRichText: true), findsWidgets);
    await t.ensureVisible(find.text('거주 인구'));
    await t.pumpAndSettle();
    await t.tap(find.text('거주 인구'));
    await t.pumpAndSettle();
    expect(find.textContaining('반경 1.5km', findRichText: true), findsWidgets);
    await t.scrollUntilVisible(find.text('코로나 시기 폐업'), 300, scrollable: list);
    expect(find.text('편리'), findsOneWidget);
    expect(find.textContaining('평소의 1.02배'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('상세: 좌표 대신 주소를 보이고, 숫자 읽는 법을 연다', (t) async {
    await pump(t, detailLocation(nowon, 'cafe'));
    expect(find.text('서울특별시 노원구 상계로3길 21'), findsOneWidget);
    expect(find.textContaining('위도'), findsNothing);
    await t.tap(find.text('보는 법'));
    await t.pumpAndSettle();
    expect(find.text('점수 보는 법'), findsOneWidget);
    expect(find.text('생존 확률이 카페 자리 중 매우 낮은 편'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('내 업종: 정하면 자리 화면 맨 위가 그 업종 결과로, 기기에 기억', (t) async {
    await pump(t, compareLocation(nowon));
    expect(find.text('업종별 결과'), findsOneWidget);
    expect(find.text('나머지 6개 업종 보기'), findsOneWidget); // 정하기 전: 위 3개만
    await t.tap(find.text('내 업종 선택'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ChoiceChip, '카페'));
    await t.pumpAndSettle();
    expect(find.text('내 업종 · 카페'), findsOneWidget);
    // 정한 뒤: 내 업종만 보이고 나머지는 한 줄로 접힌다
    expect(find.text('업종별 결과'), findsNothing);
    expect(find.text('다른 업종 8개 보기'), findsOneWidget);
    expect(find.text('한식'), findsNothing);
    await t.drag(list, const Offset(0, -300)); // 결과 창을 끌어올린다
    await t.pumpAndSettle();
    await t.tap(find.text('다른 업종 8개 보기'));
    await t.pumpAndSettle();
    expect(find.text('한식'), findsOneWidget);
    await t.ensureVisible(find.text('내 업종 · 카페'));
    await t.pumpAndSettle();
    expect(areaStore.biz, 'cafe');
    await t.tap(find.text('내 업종 · 카페'));
    await t.pumpAndSettle();
    expect(find.text('강점·약점'), findsOneWidget); // 업종 상세로
    expect(t.takeException(), isNull);
  });

  testWidgets('기억한 내 업종으로 시작 · 이력 화면의 참고 막대', (t) async {
    areaStoreBiz = 'cafe';
    await pump(t, compareLocation(nowon));
    expect(find.text('내 업종 · 카페'), findsOneWidget);
    areaStoreBiz = null;
  });

  testWidgets('이 자리 이력: 같은 자리 폐업 수별 참고 막대', (t) async {
    await pump(t, detailMoreLocation(nowon, 'cafe', 'site'));
    expect(find.text('같은 자리의 폐업 횟수별 폐업률'), findsOneWidget);
    expect(find.text('3곳 이상'), findsOneWidget);
    expect(find.text('41%'), findsOneWidget);
  });

  testWidgets('근거 약함: 자리 화면에는 한 줄로만, 누르면 서버 문장이 펼쳐진다 · 업종 줄에는 작은 표시(360px)', (t) async {
    await pump(t, compareLocation(ganghwa));
    // 접힌 한 줄: 표시 + 짧은 이유
    expect(find.text('점수 근거 약함'), findsOneWidget);
    expect(find.text('주변 가게 3곳뿐'), findsOneWidget);
    expect(find.text('이 자리 가게 기록 없음'), findsOneWidget);
    expect(find.textContaining('가게가 3곳뿐입니다'), findsNothing);
    await t.ensureVisible(find.text('점수 근거 약함'));
    await t.tap(find.text('점수 근거 약함'));
    await t.pumpAndSettle();
    expect(find.textContaining('가게가 3곳뿐입니다'), findsOneWidget);
    expect(find.textContaining('첫 가게 자리일 수 있음'), findsOneWidget);
    expect(find.textContaining('센 숫자'), findsNothing); // 근거는 한 번 더 접혀 있다
    await t.tap(find.text('근거 보기'));
    await t.pumpAndSettle();
    expect(find.textContaining('센 숫자'), findsOneWidget);
    // 업종 줄: 이름 옆 작은 표시만
    await t.scrollUntilVisible(find.text('업종별 결과'), 200, scrollable: list);
    await t.pumpAndSettle();
    expect(find.text('근거 약함'), findsAtLeastNWidgets(3));
    expect(t.takeException(), isNull);
  });

  testWidgets('근거 약함: 업종 상세 점수 아래 한 줄, 누르면 이 업종 문장(옆 칸 값 안내 포함)', (t) async {
    await pump(t, detailLocation(emptyPin, 'karaoke_rooms'));
    expect(find.text('점수 근거 약함'), findsOneWidget);
    for (final r in ['주변 가게 2곳뿐', '건물 없는 곳', '옆 칸 점수']) {
      expect(find.text(r), findsOneWidget);
    }
    await t.tap(find.text('점수 근거 약함'));
    await t.pumpAndSettle();
    expect(find.textContaining('건물이 아닌 곳(공터·도로 등)일 수 있습니다'), findsOneWidget);
    expect(find.textContaining('바로 옆 칸 값으로 보여 줍니다'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('근거가 충분한 자리는 배지·문장이 없다', (t) async {
    await pump(t, compareLocation(sogong));
    expect(find.text('근거 약함'), findsNothing);
    expect(find.text('점수 근거 약함'), findsNothing);
    await pump(t, detailLocation(sogong, 'cafe'));
    expect(find.text('근거 약함'), findsNothing);
  });

  testWidgets('대형점포 거리: 바로 앞 건물은 "바로 앞", 넓이로 어림한 거리는 "약", 가운데 거리는 자료 근거에만(360px)', (t) async {
    await pump(t, compareLocation(shinsegaeFront));
    expect(find.text('대형점포 바로 앞 · 신세계백화점'), findsOneWidget);
    await pump(t, detailLocation(dongtanSouth, 'cafe'));
    final tile = find.text('대형점포 근처');
    await t.scrollUntilVisible(tile, 300, scrollable: list);
    await t.pumpAndSettle();
    expect(find.text('약 77m · 가까운 편'), findsOneWidget);
    await t.tap(tile);
    await t.pumpAndSettle();
    expect(find.text('업종 상세'), findsNothing);
    expect(find.text('약 77m'), findsOneWidget); // 같은 화면에서 바로 아래에 펼쳐진다
    expect(find.textContaining('200m'), findsNothing); // 거리 숫자 옆에 구간 이름을 붙이지 않는다
    final fold = find.text('자료 근거');
    await t.ensureVisible(fold);
    await t.pumpAndSettle();
    await t.tap(fold);
    await t.pumpAndSettle();
    expect(find.textContaining('건물 가운데까지 168m'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('소개: 예측과 실제 비교', (t) async {
    await pump(t, '/about');
    await t.scrollUntilVisible(find.text('예측과 실제 비교'), 200, scrollable: list);
    expect(find.textContaining('0.9%p 안에서'), findsOneWidget);
    expect(find.textContaining('160,848곳'), findsOneWidget);
    await t.scrollUntilVisible(find.textContaining('37.6%p'), 200, scrollable: list);
    expect(t.takeException(), isNull);
  });
}
