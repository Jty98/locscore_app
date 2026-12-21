import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/core/di/providers.dart';
import 'package:locscore_app/domain/entities/favorite_place.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/presentation/favorites/favorites_notifier.dart';
import 'package:locscore_app/presentation/multi/compare_tray_notifier.dart';
import 'package:locscore_app/presentation/multi/multi_compare_notifier.dart';
import 'package:locscore_app/util/lat_lng.dart';

import '../support/fake_repository.dart';

const a = AddressQuery('서울특별시 중구 세종대로 110');
const c = CoordQuery(LatLng(37.6542, 127.0568));

ProviderContainer make({List<FavoritePlace>? favs}) {
  final k = ProviderContainer(overrides: [
    scoreRepositoryProvider.overrideWithValue(
        FakeScoreRepository(byKey: {a.key: 'compare_address.json', c.key: 'compare_latlon.json'})),
    favoriteRepositoryProvider.overrideWithValue(FakeFavoriteRepository(favs)),
    recentSearchStoreProvider.overrideWithValue(FakeRecentStore()),
  ], retry: (_, _) => null);
  addTearDown(k.dispose);
  return k;
}

void main() {
  test('즐겨찾기 넣기·빼기·이름 변경', () async {
    final k = make();
    await k.read(favoritesProvider.future);
    final n = k.read(favoritesProvider.notifier);
    expect(await n.toggle(a, name: '시청'), isTrue);
    expect(k.read(isFavoriteProvider(a.key)), isTrue);
    await n.rename(a, '  시청 앞  ');
    expect(k.read(favoritesProvider).value!.single.name, '시청 앞');
    expect(await n.toggle(a, name: '시청'), isFalse);
    expect(k.read(isFavoriteProvider(a.key)), isFalse);
  });

  test('비교 담기: 중복·최대 5곳, 지도 자리는 자동 이름', () {
    final k = make();
    final n = k.read(compareTrayProvider.notifier);
    expect(n.add(c, position: c.position), TrayAdd.added);
    expect(n.add(c), TrayAdd.duplicate);
    expect(k.read(compareTrayProvider).single.autoName, isTrue);
    expect(k.read(compareTrayProvider).single.nameForLink, isNull);
    for (var i = 0; i < 4; i++) {
      expect(n.add(CoordQuery(LatLng(37.5 + i / 100, 127))), TrayAdd.added);
    }
    expect(n.add(a), TrayAdd.full);
    n.remove(c);
    expect(n.add(a, name: '시청'), TrayAdd.added);
    expect(k.read(compareTrayProvider).last.nameForLink, '시청');
  });

  test('여러 곳 비교 이름: 링크 이름 → 즐겨찾기 이름 → 주소 → 시군구·지도', () async {
    final k = make(favs: [FavoritePlace(query: c, name: '노원 후보', savedAt: DateTime(2026))]);
    var r = await k.read(multiCompareProvider(MultiArgs([a.key, c.key])).future);
    expect(r.places.map((p) => p.name), ['서울특별시 중구 세종대로 110', '노원 후보']);
    r = await k.read(multiCompareProvider(MultiArgs([a.key, c.key], ['내 이름', ''])).future);
    expect(r.places.first.name, '내 이름');

    final k2 = make();
    r = await k2.read(multiCompareProvider(MultiArgs([c.key, a.key])).future);
    expect(r.places.first.name, '노원구 · 지도에서 선택한 자리 1');
  });
}
