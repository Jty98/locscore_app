// 서버 응답 모델. 서버 locscore_server/schemas.py(= /openapi.json)와 같은 모양.
// 손으로 쓴 이유: 필드가 적고, 서버는 '더하기만' 하므로 모르는 필드는 그냥 무시하면 된다(build_runner 불필요).
// 필드를 늘릴 때는 schemas.py 를 보고 nullable 여부를 그대로 따른다.

typedef Json = Map<String, dynamic>;

Json? _obj(Object? v) => v is Map ? v.cast<String, dynamic>() : null;
List<Json> _list(Object? v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : const [];
double _d(Object? v) => (v as num).toDouble();
double? _dn(Object? v) => (v as num?)?.toDouble();
int? _in(Object? v) => (v as num?)?.toInt();
Map<String, double> _shares(Object? v) =>
    v is Map ? {for (final e in v.entries) e.key as String: (e.value as num? ?? 0).toDouble()} : const {};
T? _opt<T>(Object? v, T Function(Json) f) {
  final m = _obj(v);
  return m == null ? null : f(m);
}

class HeadlineDto {
  HeadlineDto.fromJson(Json j)
      : score = _d(j['score']),
        pSurvive3y = _d(j['p_survive_3y']),
        grade = j['grade'] as String,
        basis = j['basis'] as String,
        vsTypicalPp = _dn(j['vs_typical_pp']);

  final double score, pSurvive3y;
  final String grade, basis;
  final double? vsTypicalPp;
}

class FactorDto {
  FactorDto.fromJson(Json j)
      : kind = j['kind'] as String,
        text = j['text'] as String,
        effectPp = _d(j['effect_pp']),
        group = j['group'] as String?;

  final String kind, text;
  final double effectPp;
  final String? group;
}

class SiteDto {
  SiteDto.fromJson(Json j)
      : found = j['found'] as bool,
        closed5y = _in(j['closed_5y']),
        activeNow = _in(j['active_now']),
        lastClose = j['last_close'] as String?,
        closedBiz = j['closed_biz'] as String?,
        activeBiz = j['active_biz'] as String?,
        note = j['note'] as String?,
        pSurvive3y = _dn(j['p_survive_3y']),
        score = _dn(j['score']),
        changePp = _dn(j['change_pp']),
        bigSite = j['big_site'] as bool?;

  final bool found;
  final int? closed5y, activeNow;
  final String? lastClose, closedBiz, activeBiz, note;
  final double? pSurvive3y, score, changePp;
  final bool? bigSite;
}

class AccessLevelDto {
  AccessLevelDto.fromJson(Json j)
      : level = (j['level'] as num).toInt(),
        label = j['label'] as String;

  final int level;
  final String label;
}

class AccessDto {
  AccessDto.fromJson(Json j)
      : parking = _opt(j['parking'], AccessLevelDto.fromJson),
        transit = _opt(j['transit'], AccessLevelDto.fromJson);

  final AccessLevelDto? parking, transit;
}

class LanduseDto {
  LanduseDto.fromJson(Json j)
      : label = j['label'] as String,
        shares = _shares(j['shares']),
        basis = j['basis'] as String;

  final String label;
  final Map<String, double> shares;
  final String basis;
}

class AgeMixDto {
  AgeMixDto.fromJson(Json j)
      : shares = _shares(j['shares']),
        basis = j['basis'] as String;

  final Map<String, double> shares;
  final String basis;
}

class CovidDto {
  CovidDto.fromJson(Json j)
      : level = (j['level'] as num).toInt(),
        label = j['label'] as String,
        ratio = _dn(j['ratio']),
        basis = j['basis'] as String;

  final int level;
  final String label;
  final double? ratio;
  final String basis;
}

class AreaDto {
  AreaDto.fromJson(Json j)
      : landuse = _opt(j['landuse'], LanduseDto.fromJson),
        age = _opt(j['age'], AgeMixDto.fromJson),
        covid = _opt(j['covid'], CovidDto.fromJson);

  final LanduseDto? landuse;
  final AgeMixDto? age;
  final CovidDto? covid;
}

class LocationDto {
  LocationDto.fromJson(Json j)
      : method = j['method'] as String,
        matched = j['matched'] as String?,
        lon = _d(j['lon']),
        lat = _d(j['lat']),
        input = j['input'] as String? ?? '',
        address = j['address'] as String?,
        addressDistanceM = _dn(j['address_distance_m']),
        jibun = j['jibun'] as String?;

  final String method;
  final String? matched;
  final double lon, lat;
  final String input;

  /// 도로명주소(좌표로 찾았으면 50m 안 가장 가까운 것). 없으면 null.
  final String? address;
  final double? addressDistanceM;

  /// 지번(30m 안 필지). 없으면 null.
  final String? jibun;
}

class RegionDto {
  RegionDto.fromJson(Json j)
      : sido = j['sido'] as String,
        sgg = j['sgg'] as String;

  final String sido, sgg;
}

class RateDto {
  RateDto.fromJson(Json j)
      : closed3y = _d(j['closed_3y']),
        n = (j['n'] as num).toInt(),
        spread = j['spread'] as String?;

  final double closed3y;
  final int n;
  final String? spread;
}

class BizBaseDto {
  BizBaseDto.fromJson(Json j)
      : national = RateDto.fromJson(_obj(j['national'])!),
        sido = _opt(j['sido'], RateDto.fromJson),
        sgg = _opt(j['sgg'], RateDto.fromJson),
        region = _opt(j['region'], RegionDto.fromJson),
        basis = j['basis'] as String? ?? '',
        bySize = _opt(j['by_size'], BySizeDto.fromJson);

  final RateDto national;
  final RateDto? sido, sgg;
  final RegionDto? region;
  final String basis;
  final BySizeDto? bySize;
}

class SizeBandDto {
  SizeBandDto.fromJson(Json j)
      : band = j['band'] as String,
        minM2 = _dn(j['min_m2']),
        maxM2 = _dn(j['max_m2']),
        closed3y = _d(j['closed_3y']),
        n = (j['n'] as num).toInt();

  final String band;
  final double? minM2, maxM2;
  final double closed3y;
  final int n;
}

class BySizeDto {
  BySizeDto.fromJson(Json j)
      : national = _list(j['national']).map(SizeBandDto.fromJson).toList(),
        sido = j['sido'] == null ? null : _list(j['sido']).map(SizeBandDto.fromJson).toList(),
        basis = j['basis'] as String? ?? '';

  final List<SizeBandDto> national;
  final List<SizeBandDto>? sido;
  final String basis;
}

class FlowYearDto {
  FlowYearDto.fromJson(Json j)
      : yearsAgo = (j['years_ago'] as num).toInt(),
        opened = (j['opened'] as num).toInt(),
        closed = (j['closed'] as num).toInt();

  final int yearsAgo, opened, closed;
}

class FlowDto {
  FlowDto.fromJson(Json j)
      : activeNow = (j['active_now'] as num).toInt(),
        years = _list(j['years']).map(FlowYearDto.fromJson).toList(),
        basis = j['basis'] as String? ?? '';

  final int activeNow;
  final List<FlowYearDto> years;
  final String basis;
}

class ClusterBandDto {
  ClusterBandDto.fromJson(Json j)
      : band = j['band'] as String? ?? '',
        closed3y = (j['closed_3y'] as num).toDouble(),
        n = (j['n'] as num?)?.toInt() ?? 0,
        lo = _dn(j['lo']),
        hi = _dn(j['hi']);

  final String band;
  final double closed3y;
  final int n;
  final double? lo, hi;
}

/// 가장 가까운 대규모점포(인허가 사업장명).
class NearestLargeDto {
  NearestLargeDto.fromJson(Json j)
      : name = j['name'] as String? ?? '',
        kind = j['kind'] as String?,
        areaM2 = _dn(j['area_m2']),
        distanceM = _dn(j['distance_m']),
        distanceBasis = j['distance_basis'] as String?,
        centerDistanceM = _dn(j['center_distance_m']),
        lon = _dn(j['lon']),
        lat = _dn(j['lat']);

  final String name;
  final String? kind;

  /// 2026-12-16 부터 건물 테두리까지(건물 안·맞닿으면 0). 기준은 [distanceBasis], 가운데까지는 [centerDistanceM].
  final double? areaM2, distanceM, centerDistanceM, lon, lat;

  /// "건물 외곽선" / "넓이 추정" / "점포 좌표". 옛 서버는 null(점포 좌표 거리).
  final String? distanceBasis;
}

/// 대형점포와 같은 건물 안 가게의 3년 폐업률 차이(300m 안 다른 건물 대비).
class SameBuildingEffectDto {
  SameBuildingEffectDto.fromJson(Json j)
      : verdict = j['verdict'] as String? ?? '',
        diffPp = _dn(j['diff_pp']),
        closedSame = _dn(j['closed_same']),
        closedNear = _dn(j['closed_near']),
        nSame = _in(j['n_same']),
        nNear = _in(j['n_near']);

  final String verdict;
  final double? diffPp, closedSame, closedNear;
  final int? nSame, nNear;
}

/// 조회 지점이 대규모점포와 같은 건물일 때(7-4).
class SameBuildingDto {
  SameBuildingDto.fromJson(Json j)
      : name = j['name'] as String? ?? '',
        kind = j['kind'] as String?,
        areaM2 = _dn(j['area_m2']),
        distanceM = _dn(j['distance_m']),
        method = j['method'] as String? ?? '주소',
        effect = _opt(j['effect'], SameBuildingEffectDto.fromJson),
        basis = j['basis'] as String? ?? '';

  final String name;
  final String? kind;
  final double? areaM2, distanceM;
  final String method;
  final SameBuildingEffectDto? effect;
  final String basis;
}

/// 대형점포 근처 효과(참고 통계, 7-4).
class LargeStoreDto {
  LargeStoreDto.fromJson(Json j)
      : verdict = j['verdict'] as String? ?? '',
        diffPp = _dn(j['diff_pp']),
        bands = _list(j['bands']).map(ClusterBandDto.fromJson).toList(),
        nearest = _opt(j['nearest'], NearestLargeDto.fromJson),
        nWithin1km = _in(j['n_within_1km']),
        bandIndex = _in(j['band_index']),
        position = j['position'] as String?,
        sameBuilding = _opt(j['same_building'], SameBuildingDto.fromJson),
        basis = j['basis'] as String? ?? '';

  final String verdict;
  final double? diffPp;
  final List<ClusterBandDto> bands;
  final NearestLargeDto? nearest;
  final SameBuildingDto? sameBuilding;
  final int? nWithin1km, bandIndex;
  final String? position;
  final String basis;
}

/// 업종별 밀집 효과(참고 통계).
class ClusterDto {
  ClusterDto.fromJson(Json j)
      : verdict = j['verdict'] as String? ?? '',
        diffPp = _dn(j['diff_pp']),
        bands = _list(j['bands']).map(ClusterBandDto.fromJson).toList(),
        activeNow = (j['active_now'] as num?)?.toInt(),
        bandIndex = (j['band_index'] as num?)?.toInt(),
        position = j['position'] as String?,
        basis = j['basis'] as String? ?? '';

  final String verdict;
  final double? diffPp;
  final List<ClusterBandDto> bands;
  final int? activeNow, bandIndex;
  final String? position;
  final String basis;
}

class SizeBandScoreDto {
  SizeBandScoreDto.fromJson(Json j)
      : band = j['band'] as String? ?? '',
        minM2 = _dn(j['min_m2']),
        maxM2 = _dn(j['max_m2']),
        repM2 = _dn(j['rep_m2']),
        pSurvive3y = (j['p_survive_3y'] as num).toDouble(),
        score = _dn(j['score']);

  final String band;
  final double? minM2, maxM2, repM2, score;
  final double pSurvive3y;
}

/// 예정 면적을 넣었을 때의 면적 반영 값.
class SizeDto {
  SizeDto.fromJson(Json j)
      : available = j['available'] as bool? ?? false,
        areaM2 = _dn(j['area_m2']),
        note = j['note'] as String?,
        bandIndex = (j['band_index'] as num?)?.toInt(),
        band = j['band'] as String?,
        changePp = _dn(j['change_pp']),
        typicalP = _dn(j['typical_p']),
        byBand = _list(j['by_band']).map(SizeBandScoreDto.fromJson).toList();

  final bool available;
  final double? areaM2, changePp, typicalP;
  final String? note, band;
  final int? bandIndex;
  final List<SizeBandScoreDto> byBand;
}

class DeliveryZoneDto {
  DeliveryZoneDto.fromJson(Json j)
      : inside = j['inside'] as bool? ?? false,
        name = j['name'] as String?,
        basis = j['basis'] as String? ?? '';

  final bool inside;
  final String? name;
  final String basis;
}

class TimelineEventDto {
  TimelineEventDto.fromJson(Json j)
      : ym = j['ym'] as String,
        bizType = j['biz_type'] as String?,
        bizName = j['biz_name'] as String? ?? '',
        kind = j['kind'] as String;

  final String ym;
  final String? bizType;
  final String bizName, kind;
}

class SiteTimelineDto {
  SiteTimelineDto.fromJson(Json j)
      : events = _list(j['events']).map(TimelineEventDto.fromJson).toList(),
        basis = j['basis'] as String? ?? '';

  final List<TimelineEventDto> events;
  final String basis;
}

class BetterSpotDto {
  BetterSpotDto.fromJson(Json j)
      : lon = _d(j['lon']),
        lat = _d(j['lat']),
        address = j['address'] as String?,
        distanceM = _d(j['distance_m']),
        pSurvive3y = _d(j['p_survive_3y']),
        score = _d(j['score']),
        gainPp = _d(j['gain_pp']),
        sameBiz = _obj(j['same_biz']),
        crowded = j['crowded'] as bool?,
        crowdedReasons = (j['crowded_reasons'] as List? ?? const []).whereType<String>().toList();

  final double lon, lat;
  final String? address;
  final double distanceM, pSurvive3y, score, gainPp;

  /// 후보 둘레 같은 업종(active_now·opened_1y·closed_1y·band_index·position). 옛 서버면 없음.
  final Json? sameBiz;
  final bool? crowded;
  final List<String> crowdedReasons;
}

/// 점수 근거 약함 표시(7-5). 옛 서버는 보내지 않는다(null).
class EvidenceDto {
  EvidenceDto.fromJson(Json j)
      : weak = j['weak'] as bool? ?? false,
        nearbyStores300m = _in(j['nearby_stores_300m']),
        nearbyLevel = j['nearby_level'] as String?,
        buildingUnknown = j['building_unknown'] as bool? ?? false,
        neighborCellsOnly = j['neighbor_cells_only'] as bool? ?? false,
        siteNoRecords = j['site_no_records'] as bool?,
        notes = (j['notes'] as List? ?? const []).whereType<String>().toList(),
        basis = j['basis'] as String? ?? '';

  final bool weak, buildingUnknown, neighborCellsOnly;
  final int? nearbyStores300m;
  final String? nearbyLevel;
  final bool? siteNoRecords;
  final List<String> notes;
  final String basis;
}

/// 면적 기본값(/v1/area_hint).
class AreaHintDto {
  AreaHintDto.fromJson(Json j)
      : found = j['found'] as bool? ?? false,
        level = j['level'] as String?,
        floor = _in(j['floor']),
        unit = j['unit']?.toString(),
        areaM2 = _dn(j['area_m2']),
        p25 = _dn(j['p25']),
        p75 = _dn(j['p75']),
        n = _in(j['n']),
        lastOpen = j['last_open'] as String?,
        note = j['note'] as String? ?? '',
        dataDate = j['data_date'] as String?,
        // 대규모점포 건물이면 서버가 붙인다(형태가 bool·객체 어느 쪽이어도 '있음'으로 본다).
        largeStore = j['large_store'] != null && j['large_store'] != false;

  final bool found, largeStore;
  final String? level, unit, lastOpen, dataDate;
  final int? floor, n;
  final double? areaM2, p25, p75;
  final String note;
}

class NearbyBetterDto {
  NearbyBetterDto.fromJson(Json j)
      : bizType = j['biz_type'] as String,
        bizName = j['biz_name'] as String? ?? '',
        basePSurvive3y = _dn(j['base_p_survive_3y']),
        radiusM = _in(j['radius_m']) ?? 1000,
        basis = j['basis'] as String? ?? '',
        excluded = _in(j['excluded']) ?? 0,
        items = _list(j['items']).map(BetterSpotDto.fromJson).toList();

  /// 서버가 밀집이라 뺀(또는 crowded 로 표시한) 후보 수.
  final int excluded;
  final String bizType, bizName;
  final double? basePSurvive3y;
  final int radiusM;
  final String basis;
  final List<BetterSpotDto> items;
}

class MapLayerDto {
  MapLayerDto.fromJson(Json j)
      : id = j['id'] as String,
        name = j['name'] as String? ?? j['id'] as String,
        kind = j['kind'] as String? ?? '',
        needsBiz = j['needs_biz'] as bool? ?? false,
        legend = j['legend'] as String? ?? '',
        basis = j['basis'] as String? ?? '',
        available = j['available'] as bool? ?? true,
        blockByZoom = j['block_by_zoom'] is List
            ? _list(j['block_by_zoom'])
                .where((b) => b['min_zoom'] is num && b['block_m'] is num)
                .map((b) => (minZoom: (b['min_zoom'] as num).toDouble(), blockM: (b['block_m'] as num).toInt()))
                .toList()
            : null,
        maxItems = _in(j['max_items']),
        raw = j;

  final String id, name, kind;
  final bool needsBiz;
  final String legend, basis;
  final bool available;

  /// 확대 단계별 원 묶음 크기(묶는 레이어만).
  final List<({double minZoom, int blockM})>? blockByZoom;
  final int? maxItems;

  /// 기기에 저장할 원본(받지 못했을 때 마지막 것을 쓴다).
  final Json raw;
}

class MapCircleDto {
  MapCircleDto.fromJson(Json j)
      : lon = _d(j['lon']),
        lat = _d(j['lat']),
        radiusM = _d(j['radius_m']),
        label = j['label'] as String?,
        value = _dn(j['value']),
        n = _in(j['n']);

  final double lon, lat, radiusM;
  final String? label;
  final double? value;
  final int? n;
}

class MapCirclesDto {
  MapCirclesDto.fromJson(Json j)
      : layer = j['layer'] as String,
        bizType = j['biz_type'] as String?,
        blockM = _in(j['block_m']),
        basis = j['basis'] as String? ?? '',
        items = _list(j['items']).map(MapCircleDto.fromJson).toList();

  final String layer;
  final String? bizType;
  final int? blockM;
  final String basis;
  final List<MapCircleDto> items;
}

class RankInSidoDto {
  RankInSidoDto.fromJson(Json j)
      : sido = j['sido'] as String,
        score = _d(j['score']),
        n = (j['n'] as num).toInt();

  final String sido;
  final double score;
  final int n;
}

class ScoreOutDto {
  ScoreOutDto.fromJson(Json j)
      : bizType = j['biz_type'] as String,
        bizName = j['biz_name'] as String,
        headline = HeadlineDto.fromJson(_obj(j['headline'])!),
        factors = _list(j['factors']).map(FactorDto.fromJson).toList(),
        modelVersion = j['model_version'] as String,
        dataDate = j['data_date'] as String,
        location = _opt(j['location'], LocationDto.fromJson),
        site = _opt(j['site'], SiteDto.fromJson),
        access = _opt(j['access'], AccessDto.fromJson),
        bizTypicalP = _dn(j['biz_typical_p']),
        area = _opt(j['area'], AreaDto.fromJson),
        bizBase = _opt(j['biz_base'], BizBaseDto.fromJson),
        rankInSido = _opt(j['rank_in_sido'], RankInSidoDto.fromJson),
        flow = _opt(j['flow'], FlowDto.fromJson),
        cluster = _opt(j['cluster'], ClusterDto.fromJson),
        crowd = _obj(j['crowd']),
        largeStore = _opt(j['large_store'], LargeStoreDto.fromJson),
        size = _opt(j['size'], SizeDto.fromJson),
        evidence = _opt(j['evidence'], EvidenceDto.fromJson);

  final String bizType, bizName;
  final HeadlineDto headline;
  final List<FactorDto> factors;
  final String modelVersion, dataDate;
  final LocationDto? location;
  final SiteDto? site;
  final AccessDto? access;
  final double? bizTypicalP;
  final AreaDto? area;
  final BizBaseDto? bizBase;
  final RankInSidoDto? rankInSido;
  final FlowDto? flow;
  final ClusterDto? cluster;

  /// 그 자리의 같은 업종 밀집 경고(crowded·reasons·r100·lowcost_r100·lowcost_r300·opened_1y). 옛 서버면 없음.
  final Json? crowd;
  final LargeStoreDto? largeStore;
  final SizeDto? size;
  final EvidenceDto? evidence;
}

class FactItemDto {
  FactItemDto.fromJson(Json j)
      : bizType = j['biz_type'] as String,
        bizName = j['biz_name'] as String,
        nActive = (j['n_active'] as num).toInt(),
        opened1y = (j['opened_1y'] as num).toInt(),
        closed1y = (j['closed_1y'] as num).toInt(),
        bizBase = _opt(j['biz_base'], BizBaseDto.fromJson);

  final String bizType, bizName;
  final int nActive, opened1y, closed1y;
  final BizBaseDto? bizBase;
}

class FactsDto {
  FactsDto.fromJson(Json j)
      : available = j['available'] as bool,
        radiusM = _in(j['radius_m']),
        dataDate = j['data_date'] as String? ?? '',
        total = _obj(j['total']),
        items = _list(j['items']).map(FactItemDto.fromJson).toList();

  /// `food_facts` 에만 오는 음식점 전체 합계(n_active·opened_1y·closed_1y).
  final Json? total;
  final bool available;
  final int? radiusM;
  final String dataDate;
  final List<FactItemDto> items;
}

class RentItemDto {
  RentItemDto.fromJson(Json j)
      : type = j['type'] as String? ?? '',
        quarter = j['quarter'] as String? ?? '',
        wonPyeong = _in(j['rent_won_pyeong']) ?? 0,
        wonM2 = _in(j['rent_won_m2']) ?? 0,
        vacancyPct = _dn(j['vacancy_pct']),
        change1yPct = _dn(j['change_1y_pct']),
        recent = [
          for (final r in _list(j['recent']))
            if (_dn(r['rent_k_m2']) != null) _dn(r['rent_k_m2'])!,
        ];

  final String type, quarter;
  final int wonPyeong, wonM2;
  final double? vacancyPct, change1yPct;
  final List<double> recent;
}

/// 상가 임대료 참고(`rent`). 옛 서버면 없음.
class RentDto {
  RentDto.fromJson(Json j)
      : available = j['available'] as bool? ?? false,
        status = j['status'] as String? ?? 'far',
        areaName = _obj(j['area'])?['name'] as String?,
        distanceM = _in(_obj(j['area'])?['distance_m']),
        items = _list(j['items']).map(RentItemDto.fromJson).toList(),
        primaryType = j['primary_type'] as String?,
        sidoName = _obj(j['sido'])?['name'] as String?,
        sidoItems = _list(_obj(j['sido'])?['items']).map(RentItemDto.fromJson).toList(),
        nationalItems = _list(_obj(j['national'])?['items']).map(RentItemDto.fromJson).toList(),
        note = j['note'] as String? ?? '',
        source = j['source'] as String? ?? '',
        basis = j['basis'] as String? ?? '';

  final bool available;
  final String status;
  final String? areaName, primaryType, sidoName;
  final int? distanceM;
  final List<RentItemDto> items, sidoItems, nationalItems;
  final String note, source, basis;
}

class CompareOutDto {
  CompareOutDto.fromJson(Json j)
      : location = LocationDto.fromJson(_obj(j['location'])!),
        region = _opt(j['region'], RegionDto.fromJson),
        deliveryZone = _opt(j['delivery_zone'], DeliveryZoneDto.fromJson),
        siteTimeline = _opt(j['site_timeline'], SiteTimelineDto.fromJson),
        site = _opt(j['site'], SiteDto.fromJson),
        area = _opt(j['area'], AreaDto.fromJson),
        results = _list(j['results']).map(ScoreOutDto.fromJson).toList(),
        missing = (j['missing'] as List? ?? const []).cast<String>(),
        facts = _opt(j['facts'], FactsDto.fromJson),
        foodFacts = _opt(j['food_facts'], FactsDto.fromJson),
        rent = _opt(j['rent'], RentDto.fromJson),
        evidence = _opt(j['evidence'], EvidenceDto.fromJson),
        modelVersion = j['model_version'] as String,
        dataDate = j['data_date'] as String;

  final LocationDto location;
  final RegionDto? region;
  final DeliveryZoneDto? deliveryZone;
  final SiteTimelineDto? siteTimeline;
  final SiteDto? site;
  final AreaDto? area;
  final List<ScoreOutDto> results;
  final List<String> missing;
  final FactsDto? facts;

  /// 점수 없는 음식점 업종 현황(옛 서버면 없음).
  final FactsDto? foodFacts;
  final RentDto? rent;
  final EvidenceDto? evidence;
  final String modelVersion, dataDate;
}

class BizTypeDto {
  BizTypeDto.fromJson(Json j)
      : code = j['code'] as String,
        name = j['name'] as String;

  final String code, name;
}

class SuggestItemDto {
  SuggestItemDto.fromJson(Json j)
      : sido = j['sido'] as String,
        sgg = j['sgg'] as String,
        road = j['road'] as String,
        address = j['address'] as String;

  final String sido, sgg, road, address;
}

class SuggestOutDto {
  SuggestOutDto.fromJson(Json j)
      : q = j['q'] as String? ?? '',
        items = _list(j['items']).map(SuggestItemDto.fromJson).toList();

  final String q;
  final List<SuggestItemDto> items;
}

class CompareManyItemDto {
  CompareManyItemDto.fromJson(Json j)
      : index = (j['index'] as num).toInt(),
        ok = j['ok'] as bool,
        status = (j['status'] as num?)?.toInt() ?? (j['ok'] == true ? 200 : 0),
        detail = j['detail'] as String?,
        result = _opt(j['result'], CompareOutDto.fromJson);

  final int index;
  final bool ok;
  final int status;
  final String? detail;
  final CompareOutDto? result;
}

class CompareManyOutDto {
  CompareManyOutDto.fromJson(Json j) : items = _list(j['items']).map(CompareManyItemDto.fromJson).toList();

  final List<CompareManyItemDto> items;
}
