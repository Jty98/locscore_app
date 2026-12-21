import '../entities/map_layer.dart';

/// 지도 레이어 저장소 약속. 묶는 일은 서버가 한다 — 앱은 받은 원을 그리기만 한다.
abstract interface class MapRepository {
  Future<List<MapLayerInfo>> layers();

  /// 화면 범위 레이어(favorable·region_rates). 같은 레이어의 이전 요청은 끊는다(CancelledFailure).
  Future<MapCircles> circles(String layerId, {String? bizCode, required MapViewport viewport, bool withinSido = false});

  /// 배달 주문 많은 상권 전체(하루 한 번 받아 기기에 저장).
  Future<MapCircles> deliveryZones();
}
