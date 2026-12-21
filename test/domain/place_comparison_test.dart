import 'package:locscore_app/domain/entities/place_comparison.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/core/error/failure.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/domain/usecases/compare_many.dart';
import 'package:locscore_app/util/lat_lng.dart';

import '../support/fake_repository.dart';

const a = AddressQuery('서울특별시 중구 세종대로 110');
const c = CoordQuery(LatLng(37.6542, 127.0568));
const bad = CoordQuery(LatLng(35.0, 128.0));

void main() {
  final repo = FakeScoreRepository(byKey: {a.key: 'compare_address.json', c.key: 'compare_latlon.json'}, failKeys: {bad.key});

  test('PlaceQuery key 되돌리기', () {
    expect(PlaceQuery.fromKey(a.key), a);
    expect(PlaceQuery.fromKey(c.key), c);
    expect(PlaceQuery.fromKey('c:10,10'), isNull);
    expect(PlaceQuery.fromKey('x:abc'), isNull);
    expect(PlaceQuery.fromKey('a:ab'), isNull);
  });

  test('한 자리가 실패해도 나머지는 결과가 있다', () async {
    final r = await CompareMany(repo)([(query: a, name: 'A'), (query: bad, name: ''), (query: c, name: 'C')]);
    expect(r.places.map((p) => p.index), [1, 2, 3]);
    expect(r.places[1].ok, isFalse);
    expect(r.places[1].error, isA<NotFoundFailure>());
    expect(r.succeeded, hasLength(2));
  });

  test('업종 안 자리 순위: 3년 생존 확률 높은 순', () async {
    final r = await CompareMany(repo)([(query: a, name: 'A'), (query: c, name: 'C')]);
    final cafe = r.rankFor('cafe');
    expect(cafe, hasLength(2));
    expect(cafe.first.score.pSurvive3y >= cafe.last.score.pSurvive3y, isTrue);
    expect(cafe.map((x) => x.rank), [1, 2]);
    // 중구(같은 자리 폐업 많음, -23%p) 보다 노원구(+5%p)가 카페에 낫다
    expect(cafe.first.place.name, 'C');
  });

  test('업종별 요약는 모든 업종을 덮는다', () async {
    final r = await CompareMany(repo)([(query: a, name: 'A'), (query: c, name: 'C')]);
    final best = r.bestPerBiz;
    expect(best.map((b) => b.code).toSet(), r.bizTypes.map((b) => b.code).toSet());
    for (final b in best) {
      expect(b.best.rank, 1);
      expect(b.count, 2);
    }
  });

  test('최대 5곳', () async {
    final many = [for (var i = 0; i < 7; i++) (query: CoordQuery(LatLng(37.5 + i / 100, 127.0)), name: '$i')];
    final r = await CompareMany(FakeScoreRepository())(many);
    expect(r.places, hasLength(CompareMany.maxPlaces));
  });

  test('2%p 안쪽 차이는 비슷한 것으로 본다', () {
    expect(PlaceComparison.similar(0.58, 0.565), isTrue);
    expect(PlaceComparison.similar(0.58, 0.60), isFalse);
    expect(PlaceComparison.similar(0.58, 0.41), isFalse);
  });
}
