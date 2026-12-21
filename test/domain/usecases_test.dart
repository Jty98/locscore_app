import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/domain/entities/address_suggestion.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/domain/usecases/compare_place.dart';
import 'package:locscore_app/domain/usecases/get_biz_score.dart';
import 'package:locscore_app/domain/usecases/suggest_address.dart';
import 'package:locscore_app/util/lat_lng.dart';

import '../support/fake_repository.dart';

void main() {
  final repo = FakeScoreRepository();

  test('SuggestAddress: 2자 미만은 부르지 않고, 앞뒤 공백을 자른다', () async {
    final uc = SuggestAddress(repo);
    expect(await uc(' 세 '), isEmpty);
    expect(repo.suggestCalls, isEmpty);
    expect(await uc('  세종대로 '), isNotEmpty);
    expect(repo.suggestCalls, ['세종대로']);
  });

  test('ComparePlace · GetBizScore', () async {
    const q = AddressQuery('서울특별시 중구 세종대로 110');
    expect((await ComparePlace(repo)(q)).results, hasLength(9));
    expect((await GetBizScore(repo)(q, 'cafe')).name, '카페');
  });

  test('PlaceQuery 키·같음', () {
    expect(const AddressQuery(' a b c d ') == const AddressQuery('a b c d'), isTrue);
    expect(const CoordQuery(LatLng(37.1234567, 127.0)).key, 'c:37.123457,127.000000');
  });

  test('도로명까지만인 후보는 건물번호를 더 받는다', () {
    const road = AddressSuggestion(sido: '서울특별시', sgg: '중구', road: '세종대로14길', address: '서울특별시 중구 세종대로14길');
    const full = AddressSuggestion(sido: '서울특별시', sgg: '중구', road: '세종대로', address: '서울특별시 중구 세종대로 110');
    const sub = AddressSuggestion(sido: '서울특별시', sgg: '중구', road: '세종대로', address: '서울특별시 중구 세종대로 9-1');
    expect(road.hasBuildingNumber, isFalse);
    expect(full.hasBuildingNumber, isTrue);
    expect(sub.hasBuildingNumber, isTrue);
  });
}
