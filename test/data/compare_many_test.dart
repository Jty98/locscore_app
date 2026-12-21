import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/core/error/failure.dart';
import 'package:locscore_app/data/api/locscore_api.dart';
import 'package:locscore_app/data/dto/locscore_dto.dart';
import 'package:locscore_app/data/mappers/score_mapper.dart';
import 'package:locscore_app/data/repositories/score_repository_impl.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/util/format.dart';
import 'package:locscore_app/util/lat_lng.dart';

import '../support/fixtures.dart';

const a = AddressQuery('서울특별시 중구 세종대로 110');
const c = CoordQuery(LatLng(37.6542, 127.0568));
const far = CoordQuery(LatLng(35.95, 128.95));
const bad = AddressQuery('없는주소 아무거나 999');

(ScoreRepositoryImpl, FakeAdapter) build((int, String)? Function(RequestOptions) route) {
  final dio = Dio(BaseOptions(baseUrl: 'http://test'));
  final adapter = FakeAdapter(route);
  dio.httpClientAdapter = adapter;
  return (ScoreRepositoryImpl(LocscoreApi(dio)), adapter);
}

void main() {
  test('POST /v1/compare_many: 순서 그대로, 실패한 자리만 Failure', () async {
    final (repo, ad) = build((o) => (200, fixtureText('compare_many.json')));
    final r = await repo.compareMany([a, c, far, bad]);
    expect(ad.calls.single.path, '/v1/compare_many');
    expect(r[0].result!.matchedAddress, '서울특별시 중구 세종대로 110');
    expect(r[1].result, isNotNull);
    expect(r[2].error, isA<NotFoundFailure>().having((f) => f.kind, 'kind', NotFoundKind.score));
    expect(r[3].error, isA<NotFoundFailure>().having((f) => f.kind, 'kind', NotFoundKind.address));
  });

  test('보내는 본문: 주소는 address, 좌표는 lat·lon', () async {
    Object? body;
    final (repo, _) = build((o) {
      body = o.data;
      return (200, jsonEncode({'items': []}));
    });
    await repo.compareMany([a, c]);
    expect(body, {
      'places': [
        {'address': '서울특별시 중구 세종대로 110'},
        {'lat': 37.6542, 'lon': 127.0568},
      ],
    });
  });

  test('캐시에 있는 자리는 빼고 보낸다', () async {
    var many = 0;
    final (repo, ad) = build((o) {
      if (o.path == '/v1/compare') return (200, fixtureText('compare_address.json'));
      many++;
      final sent = ((o.data as Map)['places'] as List);
      expect(sent, hasLength(1));
      final m = fixtureMap('compare_many.json');
      return (200, jsonEncode({'items': [(m['items'] as List)[1]..['index'] = 0]}));
    });
    await repo.compare(a);
    final r = await repo.compareMany([a, c]);
    expect(many, 1);
    expect(r.every((x) => x.result != null), isTrue);
    // 둘 다 캐시 → 부르지 않음
    await repo.compareMany([a, c]);
    expect(ad.calls, hasLength(2));
  });

  test('옛 서버(경로 없음 404)면 한 곳씩 /v1/compare', () async {
    final (repo, ad) = build((o) => o.path == '/v1/compare_many'
        ? (404, '{"detail":"Not Found"}')
        : (200, fixtureText(o.queryParameters.containsKey('address') ? 'compare_address.json' : 'compare_latlon.json')));
    final r = await repo.compareMany([a, c]);
    expect(r.every((x) => x.result != null), isTrue);
    expect(ad.calls.map((u) => u.path), ['/v1/compare_many', '/v1/compare', '/v1/compare']);
  });

  test('6곳 이상 등 요청 전체가 422 면 BadInput', () async {
    final (repo, _) = build((o) => (422, '{"detail":[]}'));
    await expectLater(repo.compareMany([a, c]), throwsA(isA<BadInputFailure>()));
  });

  test('지도에서 선택한 자리의 도로명·지번, 부번 0 정리', () {
    final p = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_latlon_addr.json')));
    expect(p.matchedAddress, '서울특별시 노원구 상계로 72');
    expect(p.jibun, '서울특별시 노원구 상계동 333');
    expect(p.displayName, '서울특별시 노원구 상계로 72');
    final none = ScoreMapper.place(CompareOutDto.fromJson(fixtureMap('compare_latlon.json')));
    expect(none.matchedAddress, isNull);
    expect(none.displayName, '노원구 · 지도에서 선택한 자리');
    expect(cleanAddress('서울특별시 노원구 동일로 1414-0'), '서울특별시 노원구 동일로 1414');
    expect(cleanAddress('상계동 593-14'), '상계동 593-14');
    expect(cleanAddress('세종대로 110'), '세종대로 110');
  });
}
