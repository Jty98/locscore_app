import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/domain/entities/address_suggestion.dart';
import 'package:locscore_app/presentation/search/full_address.dart';

AddressSuggestion s(String sido, String sgg, String roadNo) =>
    AddressSuggestion(sido: sido, sgg: sgg, road: roadNo.split(' ').first, address: '$sido $sgg $roadNo');

void main() {
  final myeongdong = [s('서울특별시', '중구', '명동8나길 51')];
  final jungang = [s('경상북도', '문경시', '중앙로 1'), s('제주특별자치도', '제주시', '중앙로 1')];

  test('시·구 없이 친 주소: 후보가 하나뿐이면 전체 주소로(층·호는 그대로)', () {
    expect(fullAddressFrom('명동8나길 51', myeongdong), '서울특별시 중구 명동8나길 51');
    expect(fullAddressFrom('중구 명동8나길 51', myeongdong), '서울특별시 중구 명동8나길 51');
    expect(fullAddressFrom('명동8나길 51, 2층 201호', myeongdong), '서울특별시 중구 명동8나길 51, 2층 201호');
    expect(fullAddressFrom('명동8나길  51 2층', myeongdong), '서울특별시 중구 명동8나길 51 2층');
  });

  test('이미 전체 주소·후보 여럿·번호가 다르면 바꾸지 않는다', () {
    expect(fullAddressFrom('서울특별시 중구 명동8나길 51', myeongdong), isNull);
    expect(fullAddressFrom('중앙로 1', jungang), isNull); // 어느 중앙로인지 모름 → 그대로 보내 404 안내
    expect(fullAddressFrom('명동8나길 5', myeongdong), isNull); // 51 과 혼동하지 않는다
    expect(fullAddressFrom('명동8나길', myeongdong), isNull); // 건물번호 없음
  });

  test('건물번호 자르기: 도로명 속 숫자와 구분', () {
    expect(splitAddress('명동8나길 51, 2층'), (base: '명동8나길 51', rest: ', 2층'));
    expect(splitAddress('중앙로 1번길 5'), (base: '중앙로 1번길 5', rest: ''));
    expect(splitAddress('세종대로 110-3'), (base: '세종대로 110-3', rest: ''));
  });
}
