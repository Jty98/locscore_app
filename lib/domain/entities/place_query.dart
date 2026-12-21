import '../../util/lat_lng.dart';

/// 조회할 자리: 주소 하나 또는 위도·경도(둘 중 하나만).
sealed class PlaceQuery {
  const PlaceQuery();

  /// 캐시·라우터에서 쓰는 고정 문자열.
  String get key;

  /// 화면 제목용.
  String get label;

  /// [key] 를 되돌린다(즐겨찾기 저장·여러 곳 비교 주소). 잘못되면 null.
  static PlaceQuery? fromKey(String key) {
    if (key.startsWith('a:')) {
      final a = key.substring(2).trim();
      return a.length >= 4 ? AddressQuery(a) : null;
    }
    if (key.startsWith('c:')) {
      final parts = key.substring(2).split(',');
      if (parts.length != 2) return null;
      final lat = double.tryParse(parts[0]);
      final lon = double.tryParse(parts[1]);
      if (lat == null || lon == null || lat < 33 || lat > 38.9 || lon < 124.5 || lon > 132) return null;
      return CoordQuery(LatLng(lat, lon));
    }
    return null;
  }
}

final class AddressQuery extends PlaceQuery {
  const AddressQuery(this.address);

  final String address;

  @override
  String get key => 'a:${address.trim()}';

  @override
  String get label => address.trim();

  @override
  bool operator ==(Object other) => other is AddressQuery && other.address.trim() == address.trim();

  @override
  int get hashCode => address.trim().hashCode;
}

final class CoordQuery extends PlaceQuery {
  const CoordQuery(this.position);

  final LatLng position;

  /// 100m 격자보다 충분히 잘게(소수 6자리 ≈ 0.1m).
  String get latText => position.lat.toStringAsFixed(6);
  String get lonText => position.lon.toStringAsFixed(6);

  @override
  String get key => 'c:$latText,$lonText';

  @override
  String get label => '위도 ${position.lat.toStringAsFixed(5)}, 경도 ${position.lon.toStringAsFixed(5)}';

  @override
  bool operator ==(Object other) => other is CoordQuery && other.key == key;

  @override
  int get hashCode => key.hashCode;
}
