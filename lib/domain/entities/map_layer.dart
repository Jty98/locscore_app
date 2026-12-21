import '../../util/lat_lng.dart';

/// 지도 레이어 종류. 서버(/v1/map/layers)가 이름·범례를 준다 — 새 레이어가 와도 앱은 그대로 그린다.
class MapLayerInfo {
  const MapLayerInfo({
    required this.id,
    required this.name,
    required this.kind,
    required this.needsBiz,
    required this.legend,
    required this.basis,
    required this.available,
    this.blockByZoom,
    this.maxItems,
  });

  final String id, name;

  /// "예측" · "참고" · "실제 기록"
  final String kind;

  /// 업종을 골라야 켤 수 있다(favorable·region_rates).
  final bool needsBiz;
  final String legend, basis;
  final bool available;

  /// 확대 단계별 원 묶음 크기(큰 minZoom 부터). 묶지 않는 레이어는 null.
  final List<ZoomBlock>? blockByZoom;

  /// 원이 이보다 많으면 서버가 한 단계 더 크게 묶는다.
  final int? maxItems;

  /// 이 확대 단계의 묶음 크기(m). 표가 없으면 null.
  int? blockFor(double zoom) {
    final t = blockByZoom;
    if (t == null || t.isEmpty) return null;
    for (final b in t) {
      if (zoom >= b.minZoom) return b.blockM;
    }
    return t.last.blockM;
  }

  static const favorable = 'favorable';
  static const deliveryZones = 'delivery_zones';
  static const regionRates = 'region_rates';
}

class ZoomBlock {
  const ZoomBlock({required this.minZoom, required this.blockM});

  final double minZoom;
  final int blockM;
}

/// 지도 위 원 하나(서버가 묶어 준 것).
class MapCircle {
  const MapCircle({required this.center, required this.radiusM, this.label, this.value, this.n});

  final LatLng center;
  final double radiusM;
  final String? label;

  /// favorable: 보통 가게 대비 %p · region_rates: 3년 폐업률(0~1) · delivery: 없음
  final double? value;
  final int? n;
}

/// 한 레이어의 원 목록.
class MapCircles {
  const MapCircles({required this.layer, this.bizCode, this.blockM, required this.basis, required this.items});

  final String layer;
  final String? bizCode;
  final int? blockM;
  final String basis;
  final List<MapCircle> items;
}

/// 지도 화면 범위(남서·북동).
class MapBounds {
  const MapBounds({required this.minLat, required this.minLon, required this.maxLat, required this.maxLon});

  final double minLat, minLon, maxLat, maxLon;

  bool contains(LatLng p) => p.lat >= minLat && p.lat <= maxLat && p.lon >= minLon && p.lon <= maxLon;

  @override
  bool operator ==(Object other) =>
      other is MapBounds &&
      other.minLat == minLat &&
      other.minLon == minLon &&
      other.maxLat == maxLat &&
      other.maxLon == maxLon;

  @override
  int get hashCode => Object.hash(minLat, minLon, maxLat, maxLon);

  @override
  String toString() => 'MapBounds($minLat,$minLon ~ $maxLat,$maxLon)';
}

/// 지도가 멈춘 뒤의 보기(범위 + 확대 단계).
class MapViewport {
  const MapViewport({required this.bounds, required this.zoom});

  final MapBounds bounds;

  /// 네이버 지도 확대 단계(정수로 내림해서 서버에 보낸다).
  final double zoom;

  @override
  bool operator ==(Object other) => other is MapViewport && other.bounds == bounds && other.zoom == zoom;

  @override
  int get hashCode => Object.hash(bounds, zoom);
}
