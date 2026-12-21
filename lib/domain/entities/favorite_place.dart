import '../../util/lat_lng.dart';
import 'place_query.dart';

/// 즐겨찾기한 자리(기기 안에만 저장).
class FavoritePlace {
  const FavoritePlace({required this.query, required this.name, this.position, this.region, required this.savedAt});

  final PlaceQuery query;

  /// 사용자가 붙인 이름(기본: 주소 또는 "중구 · 지도에서 선택한 자리").
  final String name;
  final LatLng? position;

  /// "서울특별시 중구"
  final String? region;
  final DateTime savedAt;

  String get id => query.key;

  FavoritePlace copyWith({String? name, LatLng? position, String? region}) => FavoritePlace(
        query: query,
        name: name ?? this.name,
        position: position ?? this.position,
        region: region ?? this.region,
        savedAt: savedAt,
      );
}
