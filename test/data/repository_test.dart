import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/core/error/failure.dart';
import 'package:locscore_app/core/network/dio_client.dart';
import 'package:locscore_app/data/api/locscore_api.dart';
import 'package:locscore_app/data/repositories/score_repository_impl.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/util/lat_lng.dart';

import '../support/fixtures.dart';

(ScoreRepositoryImpl, FakeAdapter) build((int, String)? Function(RequestOptions) route) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test'));
  final adapter = FakeAdapter(route);
  dio.httpClientAdapter = adapter;
  dio.interceptors.add(RetryOnceInterceptor(dio, wait: Duration.zero));
  return (ScoreRepositoryImpl(LocscoreApi(dio)), adapter);
}

const addr = AddressQuery('서울특별시 중구 세종대로 110');

void main() {
  test('compare 뒤 같은 자리 상세는 다시 부르지 않는다(캐시)', () async {
    final (repo, a) = build((o) => (200, fixtureText('compare_address.json')));
    final p = await repo.compare(addr);
    final again = await repo.compare(addr);
    final cafe = await repo.score(addr, 'cafe');
    expect(identical(p, again), isTrue);
    expect(cafe.code, 'cafe');
    expect(a.calls, hasLength(1));
    expect(a.calls.single.path, '/v1/compare');
    expect(a.calls.single.queryParameters['address'], '서울특별시 중구 세종대로 110');
  });

  test('비교 없이 업종부터 고르면 /v1/score', () async {
    final (repo, a) = build((o) => (200, fixtureText('score_pharmacies.json')));
    final s = await repo.score(const CoordQuery(LatLng(37.5, 127.0)), 'pharmacies');
    expect(s.code, 'pharmacies');
    expect(a.calls.single.path, '/v1/score');
    expect(a.calls.single.queryParameters, {'biz_type': 'pharmacies', 'lat': '37.500000', 'lon': '127.000000'});
  });

  test('404 주소 못 찾음 / 점수 없음을 구분한다', () async {
    var (repo, _) = build((o) => (404, fixtureText('error_404.json')));
    await expectLater(repo.compare(addr),
        throwsA(isA<NotFoundFailure>().having((f) => f.kind, 'kind', NotFoundKind.address)));
    (repo, _) = build((o) => (404, '{"detail":"no score for this location"}'));
    await expectLater(repo.compare(addr),
        throwsA(isA<NotFoundFailure>().having((f) => f.kind, 'kind', NotFoundKind.score)));
  });

  test('422 → BadInput, 503 → ServerNotReady(재시도 안 함)', () async {
    var (repo, a) = build((o) => (422, '{"detail":"address 하나, 또는 lon·lat 둘 중 한 가지만 주세요"}'));
    await expectLater(repo.compare(addr), throwsA(isA<BadInputFailure>()));
    (repo, a) = build((o) => (503, '{"detail":"no published score version yet"}'));
    await expectLater(repo.compare(addr), throwsA(isA<ServerNotReadyFailure>()));
    expect(a.calls, hasLength(1));
  });

  test('연결 실패는 한 번 다시 부르고 Network', () async {
    final (repo, a) = build((o) => null);
    await expectLater(repo.compare(addr), throwsA(isA<NetworkFailure>()));
    expect(a.calls, hasLength(2));
  });

  test('연결 실패 뒤 재시도가 성공하면 결과를 준다(새벽 새 판 재시작)', () async {
    var n = 0;
    final (repo, a) = build((o) => n++ == 0 ? null : (200, fixtureText('compare_address.json')));
    final p = await repo.compare(addr);
    expect(p.results, isNotEmpty);
    expect(a.calls, hasLength(2));
  });

  test('업종 목록은 한 번만 받는다', () async {
    final (repo, a) = build((o) => (200, fixtureText('biz_types.json')));
    await repo.bizTypes();
    await repo.bizTypes();
    expect(a.calls, hasLength(1));
  });
}
