import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/data/local/favorite_store.dart';
import 'package:locscore_app/domain/entities/favorite_place.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/util/lat_lng.dart';

void main() {
  test('저장 형식 왕복', () {
    final f = FavoritePlace(
      query: const CoordQuery(LatLng(37.6542, 127.0568)),
      name: '역 앞',
      position: const LatLng(37.6542, 127.0568),
      region: '서울특별시 노원구',
      savedAt: DateTime(2026, 12, 14),
    );
    final back = FavoriteStore.decode(FavoriteStore.encode(f))!;
    expect(back.id, f.id);
    expect(back.name, '역 앞');
    expect(back.position, f.position);
    expect(back.region, f.region);
    expect(back.savedAt, f.savedAt);
  });

  test('주소 즐겨찾기, 망가진 값은 버린다', () {
    final f = FavoritePlace(query: const AddressQuery('서울특별시 중구 세종대로 110'), name: '시청', savedAt: DateTime(2026));
    expect(FavoriteStore.decode(FavoriteStore.encode(f))!.query, f.query);
    expect(FavoriteStore.decode({'q': 'zzz'}), isNull);
  });
}
