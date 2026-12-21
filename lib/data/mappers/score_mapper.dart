import '../../domain/entities/address_suggestion.dart';
import '../../domain/entities/area_facts.dart';
import '../../domain/entities/rent.dart';
import '../../domain/entities/area_hint.dart';
import '../../domain/entities/area_profile.dart';
import '../../domain/entities/biz_base.dart';
import '../../domain/entities/biz_flow.dart';
import '../../domain/entities/biz_score.dart';
import '../../domain/entities/biz_type.dart';
import '../../domain/entities/cluster.dart';
import '../../domain/entities/large_store.dart';
import '../../domain/entities/size_score.dart';
import '../../domain/entities/delivery_zone.dart';
import '../../domain/entities/evidence.dart';
import '../../domain/entities/map_layer.dart';
import '../../domain/entities/nearby_better.dart';
import '../../domain/entities/place_score.dart';
import '../../domain/entities/site.dart';
import '../../domain/entities/site_timeline.dart';
import '../../util/format.dart';
import '../../util/lat_lng.dart';
import '../dto/locscore_dto.dart';

/// DTO → 도메인 엔티티. 화면에 필요한 것만 옮긴다.
abstract final class ScoreMapper {
  static PlaceScore place(CompareOutDto d) => PlaceScore(
        position: LatLng(d.location.lat, d.location.lon),
        matchedAddress: _addr(d.location),
        jibun: d.location.jibun == null ? null : cleanAddress(d.location.jibun!),
        sido: d.region?.sido,
        sgg: d.region?.sgg,
        deliveryZone: d.deliveryZone == null
            ? null
            : DeliveryZone(inside: d.deliveryZone!.inside, name: d.deliveryZone!.name, basis: d.deliveryZone!.basis),
        siteTimeline: d.siteTimeline == null
            ? null
            : SiteTimeline(
                basis: d.siteTimeline!.basis,
                events: [
                  for (final e in d.siteTimeline!.events)
                    TimelineEvent(ym: e.ym, bizName: e.bizName, bizCode: e.bizType, isOpen: e.kind == '개업'),
                ],
              ),
        site: _site(d.site),
        area: _area(d.area),
        results: d.results.map(biz).toList(growable: false),
        missing: List.unmodifiable(d.missing),
        facts: _facts(d.facts),
        foodFacts: _facts(d.foodFacts),
        rent: _rent(d.rent),
        evidence: evidence(d.evidence),
        dataDate: d.dataDate,
        modelVersion: d.modelVersion,
      );

  static BizScore biz(ScoreOutDto d) => BizScore(
        code: d.bizType,
        name: d.bizName,
        score: d.headline.score,
        grade: d.headline.grade,
        pSurvive3y: d.headline.pSurvive3y,
        vsTypicalPp: d.headline.vsTypicalPp,
        basis: d.headline.basis,
        strengths: [for (final f in d.factors) if (f.kind == '강점') Factor(text: f.text, effectPp: f.effectPp)],
        weaknesses: [for (final f in d.factors) if (f.kind != '강점') Factor(text: f.text, effectPp: f.effectPp)],
        base: base(d.bizBase),
        sidoRank: d.rankInSido == null ? null : SidoRank(sido: d.rankInSido!.sido, score: d.rankInSido!.score, n: d.rankInSido!.n),
        site: _site(d.site),
        access: d.access == null ? null : Access(parking: _lvl(d.access!.parking), transit: _lvl(d.access!.transit)),
        area: _area(d.area),
        // 면적 반영 값일 때는 같은 기준(전체 모델)의 보통 가게와 견준다.
        typicalP: (d.size?.available ?? false) ? (d.size!.typicalP ?? d.bizTypicalP) : d.bizTypicalP,
        flow: _flow(d.flow),
        cluster: _cluster(d.cluster),
        crowd: _crowd(d.crowd),
        largeStore: _largeStore(d.largeStore),
        size: _size(d.size),
        evidence: evidence(d.evidence),
        dataDate: d.dataDate,
        modelVersion: d.modelVersion,
      );

  static Evidence? evidence(EvidenceDto? d) => d == null
      ? null
      : Evidence(
          weak: d.weak,
          nearbyStores300m: d.nearbyStores300m,
          nearbyLevel: d.nearbyLevel,
          buildingUnknown: d.buildingUnknown,
          neighborCellsOnly: d.neighborCellsOnly,
          siteNoRecords: d.siteNoRecords,
          notes: List.unmodifiable(d.notes),
          basis: d.basis,
        );

  static BizBase? base(BizBaseDto? d) => d == null
      ? null
      : BizBase(
          national: _rate(d.national),
          sido: d.sido == null ? null : _rate(d.sido!),
          sgg: d.sgg == null ? null : _rate(d.sgg!),
          sidoName: d.region?.sido,
          sggName: d.region?.sgg,
          regionalDiffBig: d.national.spread == '큼',
          basis: d.basis,
          bySize: d.bySize == null || d.bySize!.national.isEmpty
              ? null
              : BySize(
                  national: d.bySize!.national.map(_band).toList(growable: false),
                  sido: d.bySize!.sido?.map(_band).toList(growable: false),
                  basis: d.bySize!.basis,
                ),
        );

  static SizeRate _band(SizeBandDto b) =>
      SizeRate(band: b.band, minM2: b.minM2, maxM2: b.maxM2, closed3y: b.closed3y, n: b.n);

  /// 3년 전 → 최근 1년 순서로(화면 왼쪽부터).
  static BizFlow? _flow(FlowDto? d) => d == null
      ? null
      : BizFlow(
          activeNow: d.activeNow,
          basis: d.basis,
          years: ([...d.years]..sort((a, b) => b.yearsAgo.compareTo(a.yearsAgo)))
              .map((y) => FlowYear(yearsAgo: y.yearsAgo, opened: y.opened, closed: y.closed))
              .toList(growable: false),
        );

  static int? _int(Object? v) => v is num ? v.toInt() : null;

  static Crowd? _crowd(Map<String, dynamic>? j) => j == null
      ? null
      : Crowd(
          crowded: j['crowded'] == true,
          reasons: (j['reasons'] as List? ?? const []).whereType<String>().toList(),
          r100: _int(j['r100']),
          lowcostR100: _int(j['lowcost_r100']),
          lowcostR300: _int(j['lowcost_r300']),
          opened1y: _int(j['opened_1y']),
        );

  static Cluster? _cluster(ClusterDto? d) => d == null || d.bands.isEmpty
      ? null
      : Cluster(
          verdict: switch (d.verdict) {
            '뭉치면 불리' => ClusterVerdict.worse,
            '뭉치면 유리' => ClusterVerdict.better,
            _ => ClusterVerdict.unclear,
          },
          diffPp: d.diffPp,
          bands: [for (final b in d.bands) ClusterBand(band: b.band, closed3y: b.closed3y, n: b.n)],
          activeNow: d.activeNow,
          bandIndex: d.bandIndex,
          position: d.position,
          basis: d.basis,
        );

  static LargeStore? _largeStore(LargeStoreDto? d) => d == null
      ? null
      : LargeStore(
          verdict: switch (d.verdict) {
            '가까우면 불리' => LargeStoreVerdict.worse,
            '가까우면 유리' => LargeStoreVerdict.better,
            _ => LargeStoreVerdict.unclear,
          },
          diffPp: d.diffPp,
          bands: [for (final b in d.bands) ClusterBand(band: b.band, closed3y: b.closed3y, n: b.n)],
          nearest: d.nearest == null || d.nearest!.distanceM == null
              ? null
              : NearestLarge(
                  name: d.nearest!.name,
                  kind: d.nearest!.kind,
                  areaM2: d.nearest!.areaM2,
                  distanceM: d.nearest!.distanceM!,
                  approx: d.nearest!.distanceBasis == '넓이 추정',
                  centerDistanceM: d.nearest!.centerDistanceM,
                  lon: d.nearest!.lon,
                  lat: d.nearest!.lat,
                ),
          nWithin1km: d.nWithin1km,
          bandIndex: d.bandIndex,
          position: d.position,
          sameBuilding: _sameBuilding(d.sameBuilding),
          basis: d.basis,
        );

  static SameBuilding? _sameBuilding(SameBuildingDto? d) => d == null || d.name.isEmpty
      ? null
      : SameBuilding(
          name: d.name,
          kind: d.kind,
          areaM2: d.areaM2,
          distanceM: d.distanceM,
          // '주소'·'건물 외곽선'만 확인된 것. '넓이 추정'(옛 판 '대지 넓이 추정')은 점포 넓이로 어림한 원이라 옆 건물도 걸린다.
          estimated: d.method.contains('추정'),
          effect: d.effect == null
              ? null
              : SameBuildingEffect(
                  verdict: switch (d.effect!.verdict) {
                    '같은 건물이면 불리' => LargeStoreVerdict.worse,
                    '같은 건물이면 유리' => LargeStoreVerdict.better,
                    _ => LargeStoreVerdict.unclear,
                  },
                  diffPp: d.effect!.diffPp,
                  closedSame: d.effect!.closedSame,
                  closedNear: d.effect!.closedNear,
                  nSame: d.effect!.nSame,
                  nNear: d.effect!.nNear,
                ),
          basis: d.basis,
        );

  static SizeScore? _size(SizeDto? d) => d == null
      ? null
      : SizeScore(
          available: d.available,
          areaM2: d.areaM2,
          band: d.band,
          bandIndex: d.bandIndex,
          changePp: d.changePp,
          note: d.note,
          bands: [
            for (final b in d.byBand) SizeBandScore(band: b.band, repM2: b.repM2, pSurvive3y: b.pSurvive3y, score: b.score),
          ],
        );

  static AreaHint areaHint(AreaHintDto d) => AreaHint(
        found: d.found && d.areaM2 != null,
        level: switch (d.level) {
          '호실' => AreaHintLevel.unit,
          '층' => AreaHintLevel.floor,
          '건물' => AreaHintLevel.building,
          _ => null,
        },
        floor: d.floor,
        unit: d.unit,
        areaM2: d.areaM2,
        p25: d.p25,
        p75: d.p75,
        n: d.n,
        lastOpen: d.lastOpen,
        note: d.note,
        dataDate: d.dataDate,
        largeStore: d.largeStore,
      );

  static NearbyBetter nearby(NearbyBetterDto d) => NearbyBetter(
        bizCode: d.bizType,
        bizName: d.bizName,
        baseP: d.basePSurvive3y,
        radiusM: d.radiusM,
        basis: d.basis,
        excluded: d.excluded,
        items: [
          for (final i in d.items)
            BetterSpot(
              position: LatLng(i.lat, i.lon),
              address: i.address == null ? null : cleanAddress(i.address!),
              distanceM: i.distanceM,
              pSurvive3y: i.pSurvive3y,
              score: i.score,
              gainPp: i.gainPp,
              crowded: i.crowded,
              crowdedReasons: i.crowdedReasons,
              sameBiz: i.sameBiz == null || i.sameBiz!['active_now'] is! num
                  ? null
                  : SpotDensity(
                      activeNow: (i.sameBiz!['active_now'] as num).toInt(),
                      opened1y: (i.sameBiz!['opened_1y'] as num?)?.toInt(),
                      closed1y: (i.sameBiz!['closed_1y'] as num?)?.toInt(),
                      bandIndex: (i.sameBiz!['band_index'] as num?)?.toInt(),
                      position: i.sameBiz!['position'] as String?,
                      r100: (i.sameBiz!['r100'] as num?)?.toInt(),
                      lowcostR100: (i.sameBiz!['lowcost_r100'] as num?)?.toInt(),
                      lowcostR300: (i.sameBiz!['lowcost_r300'] as num?)?.toInt(),
                    ),
            ),
        ],
      );

  static MapLayerInfo layer(MapLayerDto d) => MapLayerInfo(
        id: d.id,
        name: d.name,
        kind: d.kind,
        needsBiz: d.needsBiz,
        legend: d.legend,
        basis: d.basis,
        available: d.available,
        blockByZoom: d.blockByZoom == null
            ? null
            : ([for (final b in d.blockByZoom!) ZoomBlock(minZoom: b.minZoom, blockM: b.blockM)]
              ..sort((a, b) => b.minZoom.compareTo(a.minZoom))),
        maxItems: d.maxItems,
      );

  static MapCircles circles(MapCirclesDto d) => MapCircles(
        layer: d.layer,
        bizCode: d.bizType,
        blockM: d.blockM,
        basis: d.basis,
        items: [
          for (final c in d.items)
            MapCircle(center: LatLng(c.lat, c.lon), radiusM: c.radiusM, label: c.label, value: c.value, n: c.n),
        ],
      );

  static BizType bizType(BizTypeDto d) => BizType(code: d.code, name: d.name);

  static AddressSuggestion suggestion(SuggestItemDto d) =>
      AddressSuggestion(sido: d.sido, sgg: d.sgg, road: d.road, address: d.address);

  /// 서버가 준 도로명주소, 없고 주소로 찾았으면 입력한 주소.
  static String? _addr(LocationDto l) {
    final a = l.address ?? (l.method == '위경도' ? null : l.input);
    return a == null || a.trim().isEmpty ? null : cleanAddress(a);
  }

  static Rate _rate(RateDto d) => Rate(closed3y: d.closed3y, n: d.n);

  static AccessLevel? _lvl(AccessLevelDto? d) => d == null || d.level == 0 ? null : AccessLevel(level: d.level, label: d.label);

  static Site? _site(SiteDto? d) => d == null
      ? null
      : Site(
          found: d.found,
          closed5y: d.closed5y,
          activeNow: d.activeNow,
          lastClose: d.lastClose,
          activeBiz: d.activeBiz,
          closedBiz: d.closedBiz,
          changePp: d.changePp,
          bigSite: d.bigSite ?? false,
          note: d.note,
        );

  static AreaProfile? _area(AreaDto? d) {
    if (d == null) return null;
    final a = AreaProfile(
      landuse: d.landuse == null ? null : Landuse(label: d.landuse!.label, shares: d.landuse!.shares, basis: d.landuse!.basis),
      age: d.age == null ? null : AgeMix(shares: d.age!.shares, basis: d.age!.basis),
      covid: d.covid == null
          ? null
          : CovidSensitivity(level: d.covid!.level, label: d.covid!.label, ratio: d.covid!.ratio, basis: d.covid!.basis),
    );
    return a.isEmpty ? null : a;
  }

  static List<RentItem> _rentItems(List<RentItemDto> l) => [
        for (final i in l)
          if (i.wonPyeong > 0)
            RentItem(type: i.type, quarter: i.quarter, wonPyeong: i.wonPyeong, wonM2: i.wonM2, vacancyPct: i.vacancyPct, change1yPct: i.change1yPct, recent: i.recent),
      ];

  static RentInfo? _rent(RentDto? d) => d == null
      ? null
      : RentInfo(
          available: d.available,
          status: d.status,
          areaName: d.areaName,
          distanceM: d.distanceM,
          items: _rentItems(d.items),
          primaryType: d.primaryType,
          sidoName: d.sidoName,
          sidoItems: _rentItems(d.sidoItems),
          nationalItems: _rentItems(d.nationalItems),
          note: d.note,
          source: d.source,
          basis: d.basis,
        );

  static AreaFacts? _facts(FactsDto? d) => d == null
      ? null
      : AreaFacts(
          available: d.available,
          radiusM: d.radiusM,
          dataDate: d.dataDate,
          total: d.total == null
              ? null
              : FactTotal(
                  nActive: (d.total!['n_active'] as num?)?.toInt() ?? 0,
                  opened1y: (d.total!['opened_1y'] as num?)?.toInt() ?? 0,
                  closed1y: (d.total!['closed_1y'] as num?)?.toInt() ?? 0,
                ),
          items: [
            for (final i in d.items)
              FactItem(
                code: i.bizType,
                name: i.bizName,
                nActive: i.nActive,
                opened1y: i.opened1y,
                closed1y: i.closed1y,
                base: base(i.bizBase),
              ),
          ],
        );
}
