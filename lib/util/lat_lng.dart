import 'dart:math' as math;

/// 위도·경도(WGS84) 값 객체. 지도·API·도메인이 같이 쓴다(순수 Dart).
class LatLng {
  const LatLng(this.lat, this.lon);

  final double lat;
  final double lon;

  /// 서울시청. 지도 첫 위치.
  static const seoulCityHall = LatLng(37.5666, 126.9784);

  @override
  bool operator ==(Object other) => other is LatLng && other.lat == lat && other.lon == lon;

  @override
  int get hashCode => Object.hash(lat, lon);

  @override
  String toString() => 'LatLng($lat, $lon)';
}

/// 두 점 사이 거리(m, 하버사인).
double distanceMeters(LatLng a, LatLng b) {
  const r = 6371000.0;
  final dLat = _rad(b.lat - a.lat);
  final dLon = _rad(b.lon - a.lon);
  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(_rad(a.lat)) * math.cos(_rad(b.lat)) * math.pow(math.sin(dLon / 2), 2);
  return 2 * r * math.asin(math.min(1.0, math.sqrt(h)));
}

double _rad(double d) => d * math.pi / 180;
