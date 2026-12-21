import '../entities/map_layer.dart';
import '../repositories/map_repository.dart';

/// 켜진 레이어 하나의 원 목록. 배달 상권은 전체를 받아 화면 범위만 남긴다.
class GetMapCircles {
  const GetMapCircles(this._repo);

  final MapRepository _repo;

  /// 화면 범위를 이만큼(비율) 넓혀 가장자리 원이 잘리지 않게.
  static const _margin = 0.15;

  Future<MapCircles> call(MapLayerInfo layer, {String? bizCode, required MapViewport viewport, bool withinSido = false}) async {
    if (layer.needsBiz && bizCode == null) {
      return MapCircles(layer: layer.id, basis: layer.basis, items: const []);
    }
    if (layer.id == MapLayerInfo.deliveryZones) {
      final all = await _repo.deliveryZones();
      final b = viewport.bounds;
      final dLat = (b.maxLat - b.minLat) * _margin, dLon = (b.maxLon - b.minLon) * _margin;
      final wide = MapBounds(minLat: b.minLat - dLat, minLon: b.minLon - dLon, maxLat: b.maxLat + dLat, maxLon: b.maxLon + dLon);
      return MapCircles(
        layer: all.layer,
        basis: all.basis,
        items: [for (final c in all.items) if (wide.contains(c.center)) c],
      );
    }
    return _repo.circles(layer.id, bizCode: bizCode, viewport: viewport, withinSido: withinSido);
  }
}

/// 레이어 목록(이름·범례는 서버가 준다).
class GetMapLayers {
  const GetMapLayers(this._repo);

  final MapRepository _repo;

  Future<List<MapLayerInfo>> call() => _repo.layers();
}
