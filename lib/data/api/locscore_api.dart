import 'package:dio/dio.dart';

import '../../domain/entities/map_layer.dart';
import '../../domain/entities/place_query.dart';
import '../dto/locscore_dto.dart';

/// 조회 서버 /v1/* (GET, 읽기 전용). 오류 변환은 저장소가 한다.
class LocscoreApi {
  const LocscoreApi(this._dio);

  final Dio _dio;

  Map<String, String> _place(PlaceQuery p) => switch (p) {
        AddressQuery(:final address) => {'address': address.trim()},
        final CoordQuery c => {'lat': c.latText, 'lon': c.lonText},
      };

  /// "45" · "26.4" (소수 한 자리까지)
  static String areaText(double m2) => m2 == m2.roundToDouble() ? m2.round().toString() : m2.toStringAsFixed(1);

  Future<CompareOutDto> compare(PlaceQuery place, {double? areaM2}) async {
    final r = await _dio.get<Map<String, dynamic>>('/v1/compare',
        queryParameters: {..._place(place), if (areaM2 != null) 'area_m2': areaText(areaM2)});
    return CompareOutDto.fromJson(r.data!);
  }

  /// 여러 자리 한 번에(최대 5곳). 서버가 보낸 순서 그대로 돌려준다.
  Future<CompareManyOutDto> compareMany(List<PlaceQuery> places, {double? areaM2}) async {
    final r = await _dio.post<Map<String, dynamic>>('/v1/compare_many', data: {
      'places': [
        for (final p in places)
          switch (p) {
            AddressQuery(:final address) => {'address': address.trim()},
            final CoordQuery c => {'lat': c.position.lat, 'lon': c.position.lon},
          },
      ],
      'area_m2': ?areaM2,
    });
    return CompareManyOutDto.fromJson(r.data!);
  }

  Future<ScoreOutDto> score(PlaceQuery place, String bizType, {double? areaM2}) async {
    final r = await _dio.get<Map<String, dynamic>>('/v1/score',
        queryParameters: {'biz_type': bizType, ..._place(place), if (areaM2 != null) 'area_m2': areaText(areaM2)});
    return ScoreOutDto.fromJson(r.data!);
  }

  Future<List<BizTypeDto>> bizTypes() async {
    final r = await _dio.get<List<dynamic>>('/v1/biz_types');
    return r.data!.whereType<Map>().map((e) => BizTypeDto.fromJson(e.cast<String, dynamic>())).toList();
  }

  Future<SuggestOutDto> suggest(String q, {int limit = 10}) async {
    final r = await _dio.get<Map<String, dynamic>>('/v1/address/suggest', queryParameters: {'q': q, 'limit': limit});
    return SuggestOutDto.fromJson(r.data!);
  }

  /// 면적 기본값: 같은 건물 가게들의 인허가 면적. 주소에 층·호가 있으면 그대로 보낸다.
  Future<AreaHintDto> areaHint(PlaceQuery place) async {
    final r = await _dio.get<Map<String, dynamic>>('/v1/area_hint', queryParameters: _place(place));
    return AreaHintDto.fromJson(r.data!);
  }

  /// 같은 업종으로 근처에 더 유리한 자리.
  Future<NearbyBetterDto> nearbyBetter(PlaceQuery place, String bizType, {int radiusM = 1000, int limit = 5}) async {
    final r = await _dio.get<Map<String, dynamic>>('/v1/nearby_better',
        // 밀집 후보도 표시(crowded)와 이유를 붙여 받는다 — 추천에서는 앱이 빼고, "제외한 곳 보기"에서만 보인다.
        queryParameters: {'biz_type': bizType, ..._place(place), 'radius_m': radiusM, 'limit': limit, 'include_crowded': true});
    return NearbyBetterDto.fromJson(r.data!);
  }

  Future<List<MapLayerDto>> mapLayers() async {
    final r = await _dio.get<List<dynamic>>('/v1/map/layers');
    return r.data!.whereType<Map>().map((e) => MapLayerDto.fromJson(e.cast<String, dynamic>())).toList();
  }

  /// 화면 범위 레이어(favorable·region_rates). [cancel] 로 이전 요청을 끊는다.
  Future<MapCirclesDto> mapCircles(
    String layerId, {
    String? bizType,
    required MapBounds bounds,
    required int zoom,
    bool withinSido = false,
    CancelToken? cancel,
  }) async {
    final r = await _dio.get<Map<String, dynamic>>(
      '/v1/map/$layerId',
      queryParameters: {
        'biz_type': ?bizType,
        'min_lon': bounds.minLon.toStringAsFixed(5),
        'min_lat': bounds.minLat.toStringAsFixed(5),
        'max_lon': bounds.maxLon.toStringAsFixed(5),
        'max_lat': bounds.maxLat.toStringAsFixed(5),
        'zoom': zoom,
        if (withinSido) 'within_sido': true,
      },
      cancelToken: cancel,
    );
    return MapCirclesDto.fromJson(r.data!);
  }

  /// 배달 상권 전체(약 1,200곳). 범위 없이 한 번에.
  Future<Map<String, dynamic>> deliveryZonesRaw() async {
    final r = await _dio.get<Map<String, dynamic>>('/v1/map/delivery_zones');
    return r.data!;
  }
}
