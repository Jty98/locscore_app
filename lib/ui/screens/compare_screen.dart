import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/cluster.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/biz_score.dart';
import '../../domain/entities/place_query.dart';
import '../../domain/entities/place_score.dart';
import '../../presentation/common/score_texts.dart';
import '../../presentation/compare/compare_notifier.dart';
import '../../presentation/search/search_notifier.dart';
import '../../util/format.dart';
import '../../util/lat_lng.dart';
import '../map/layer_circles.dart';
import '../map/place_map.dart';
import '../router.dart';
import '../../presentation/area/place_area_provider.dart';
import '../../presentation/area/store_area_notifier.dart';
import '../widgets/rent_card.dart';
import '../widgets/data_notice.dart';
import '../widgets/address_edit.dart';
import '../widgets/area_card.dart';
import '../widgets/facts_table.dart';
import '../widgets/area_input.dart';
import '../widgets/large_store_card.dart';
import '../widgets/map_sheet.dart';
import '../widgets/my_biz.dart';
import '../widgets/delta_chip.dart';
import '../widgets/evidence_ui.dart';
import '../widgets/failure_view.dart';
import '../widgets/place_actions.dart';
import '../widgets/place_insights.dart';
import '../widgets/place_photo.dart';
import '../widgets/section_card.dart';

/// 자리 분석. 좁은 화면은 지도가 화면 전체이고 결과는 아래에서 끌어올리는 창에 있다(지도 앱처럼).
/// 넓은 화면(900px~)은 지도 카드 + 목록. 한 자리의 모든 업종(/v1/compare 한 번), 순서는 서버가 준 대로.
class CompareScreen extends ConsumerWidget {
  const CompareScreen({super.key, required this.place});

  final PlaceQuery place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = ref.watch(compareProvider(place));
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final p = res.value;
    if (p != null && !wide) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          body: _Body(place: place, data: p, sheet: true),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('자리 분석'),
        actions: [
          if (p != null) ...[
            AddToCompareButton(query: place, name: p.displayName, position: p.position),
            FavoriteButton(query: place, name: p.displayName, position: p.position, region: p.regionLabel),
          ],
          const SizedBox(width: 4),
        ],
      ),
      body: res.when(
        data: (p) => _Body(place: place, data: p, sheet: false),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => FailureView(
          error: e,
          onRetry: () => ref.read(compareProvider(place).notifier).reload(),
          onBack: () => context.canPop() ? context.pop() : context.go(LocscorePaths.home),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.place, required this.data, required this.sheet});

  final PlaceQuery place;
  final PlaceScore data;

  /// 전체 지도 위 끌어올리는 창으로 그릴까(좁은 화면).
  final bool sheet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = {for (final b in ref.watch(bizTypesProvider).value ?? const []) b.code: b.name};
    final events = data.siteTimeline?.events.length;
    // 면적 반영 값이면 표 머리에 늘 기준 면적을 붙인다.
    final sizeArea = data.results.where((r) => r.sizeApplied).firstOrNull?.size?.areaM2;
    final autoArea = ref.watch(placeAreaProvider(place)).value?.auto ?? false;
    final pyeong = ref.watch(areaUnitProvider);
    final code = ref.watch(searchProvider.select((s) => s.bizCode));
    final mine = code == null ? null : data.byCode(code);
    final site = data.site;
    final nearbyN = data.evidence?.nearbyStores300m;
    final around = [
      if (site != null || data.siteTimeline != null)
        ExpandTile(
          icon: Icons.history_rounded,
          title: '이 자리 이력',
          // 숫자는 글 한 줄에 섞지 않고 색 알약으로: 폐업(빨강) · 영업 중(파랑)
          summary: site != null && site.found ? '최근 5년 · 음식점' : (events != null && events > 0 ? '최근 5년 개업·폐업 기록 $events건' : '최근 5년 기록 없음'),
          trailing: site != null && site.found
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    CountPill(label: '폐업', count: site.closed5y ?? 0, color: AppTheme.bad, soft: AppTheme.badSoft),
                    CountPill(label: '영업 중', count: site.activeNow ?? 0, color: AppTheme.seed, soft: AppTheme.brandSoft),
                  ],
                )
              : null,
          builder: (_) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (site != null) SiteHistoryCard(site: site),
              if (data.siteTimeline != null) SiteTimelineCard(timeline: data.siteTimeline!),
            ],
          ),
        ),
      if (data.facts != null || data.results.any((r) => r.flow != null))
        ExpandTile(
          icon: Icons.storefront_outlined,
          title: '주변 업종 현황',
          // 음식점(업종별 결과의 반경 500m 집계)과 서비스 업종(facts, 반경 300m)을 함께 — facts 만 보면 음식점이 빠진다.
          summary: nearbyN == null ? '지금 영업 중인 가게 수' : '반경 300m 안 가게 ${thousands(nearbyN)}곳',
          value: NearbyBizTable.top(data.results, data.facts),
          builder: (_) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: NearbyBizTable(results: data.results, facts: data.facts, foodFacts: data.foodFacts, site: site, timeline: data.siteTimeline),
          ),
        ),
      if (data.rent != null && data.rent!.available)
        ExpandTile(
          icon: Icons.payments_outlined,
          title: '상가 임대료 참고',
          summary: RentCard.summary(data.rent!),
          value: RentCard.value(data.rent!),
          builder: (_) => RentCard(rent: data.rent!),
        ),
      ...AreaCard.tiles(area: data.area, access: data.results.isEmpty ? null : data.results.first.access),
    ];
    final children = <Widget>[
      if (sheet) _PlaceInfo(data: data, place: place) else _Hero(data: data, place: place),
      // 내 업종을 정했으면 그 결과는 위 카드에 있고, 나머지 업종은 접어 둔다.
      if (mine == null)
        SectionHeader('업종별 결과', subtitle: '${sizeArea == null ? '' : '${ScoreTexts.area(sizeArea, pyeong: pyeong)} 기준${autoArea ? '(자동)' : ''} · '}업종 평균보다 생존 확률이 높은 순')
      else
        const SizedBox(height: 12),
      _BizList(
        place: place,
        results: mine == null
            ? data.results
            : [
                for (final r in data.results)
                  if (r.code != mine.code) r,
              ],
        foldAll: mine != null,
        notes: [
          '오른쪽 값은 이 자리의 3년 생존 확률이 그 업종 평균보다 얼마나 높거나 낮은지예요. 2%p 이내는 비슷하다고 봐요.',
          for (final r in data.results)
            if (ScoreTexts.rareCloseNote(r) != null) '${r.name}: 폐업이 드문 업종이라 자리에 따른 차이가 작아요.',
          if ([
                for (final r in data.results)
                  if (r.size != null && !r.sizeApplied) r.name,
              ]
              case final plain when plain.isNotEmpty)
            '${plain.join('·')} 점수는 평균 크기 가게 기준이에요.',
          if (data.missing.isNotEmpty) '이 자리에서 점수가 없는 업종: ${data.missing.map((c) => names[c] ?? c).join(', ')}',
        ],
      ),
      if (around.isNotEmpty) ...[
        // 하위 화면으로 들어가지 않고 핵심 값은 바로, 나머지는 눌러서 그 자리에서 펼친다.
        const SectionHeader('이 자리와 주변', subtitle: '참고용 · 점수에 반영하지 않았어요'),
        ExpandTileGroup(tiles: around),
      ],
      const SizedBox(height: 12),
      PlacePhotoCard(placeKey: place.key, position: data.position),
      const SizedBox(height: 12),
      DataNotice(dataDate: data.dataDate),
    ];
    // 지도 핀 말풍선: 내 업종이 있으면 그 결과, 없으면 목록 맨 위 업종.
    final pin = mine ?? (data.results.isEmpty ? null : data.results.first);
    if (sheet) return _SheetLayout(data: data, place: place, pin: pin, children: children);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: children),
      ),
    );
  }
}

/// 좁은 화면: 지도가 화면 전체, 결과는 아래에서 끌어올리는 창. 뒤로·비교 추가·즐겨찾기·지도 버튼은 지도 위에 떠 있다.
class _SheetLayout extends StatefulWidget {
  const _SheetLayout({required this.data, required this.place, required this.children, this.pin});

  /// 핀 말풍선에 적을 업종 결과("카페 · 유리 62점").
  final BizScore? pin;

  final PlaceScore data;
  final PlaceQuery place;
  final List<Widget> children;

  @override
  State<_SheetLayout> createState() => _SheetLayoutState();
}

class _SheetLayoutState extends State<_SheetLayout> {
  int _recenter = 0;

  /// 지금 창 높이(화면 대비). 핀을 창에 가리지 않는 지도 가운데로 보낼 때 쓴다.
  double _extent = 0.58;

  /// 핀을 둘 세로 위치의 기준 창 높이. "핀으로 이동"을 누를 때만 다시 잡는다(창을 끄는 동안 지도가 따라 움직이지 않게).
  double? _focusExtent;

  PlaceScore get data => widget.data;

  /// 주변 가게를 센 범위(반경 500m). 같은 목록을 계속 넘겨야 지도가 다시 그리지 않는다.
  late final _circles = [MapCircleSpec.radius(data.position)];

  void _bigMap({LatLng? pick}) => context.push(mapLocation(data.position, name: data.displayName, pick: pick));

  @override
  Widget build(BuildContext context) {
    final pin = widget.pin;
    return MapSheet(
      mapBuilder: (context, h, top) => PlaceMap(
        // 핀이 창에 가리지 않게 보이는 지도 가운데로.
        center: data.position,
        // 주변을 센 반경 500m 원이 창 위쪽 지도에 다 보이게 축소해서 맞춘다(핀도 그 가운데).
        fitRadiusM: 520,
        fitPadding: MapSheet.fitPadding(height: h, top: top, extent: _focusExtent ?? 0.58),
        // 핀 말풍선: "카페 · 3년 생존 / 61%  평균보다 +4%p" — 등급·점수보다 뜻이 바로 읽히는 확률과 업종 평균 대비.
        markerLabel: pin == null ? null : '${pin.name} · 3년 생존',
        markerValue: pin == null ? null : pct(pin.pSurvive3y),
        markerNote: pin?.vsTypicalPp == null ? null : '평균보다 ${signedPp(pin!.vsTypicalPp!, digits: 0)}',
        markerColor: pin?.vsTypicalPp == null ? AppTheme.ink3 : (pin!.vsTypicalPp! >= 0.5 ? AppTheme.good : (pin.vsTypicalPp! <= -0.5 ? AppTheme.bad : AppTheme.ink3)),
        circles: _circles,
        marker: data.position,
        zoom: 16,
        recenter: _recenter,
        // 누른 곳을 고른 채로 주변 지도를 연다(바로 바꾸지 않음 — 둘러보다 잘못 누르기 쉬워서).
        onTap: (p) => _bigMap(pick: p),
      ),
      actions: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            MapSheet.round(context, AddToCompareButton(query: widget.place, name: data.displayName, position: data.position)),
            MapSheet.round(context, FavoriteButton(query: widget.place, name: data.displayName, position: data.position, region: data.regionLabel)),
          ],
        ),
        MapRoundButton(icon: Icons.open_in_full_rounded, tooltip: '주변 지도 크게 보기', onPressed: _bigMap),
        // 지도를 옮긴 뒤 분석 중인 핀으로 돌아오기(지금 창 높이에 맞춰 보이는 지도 가운데로).
        MapRoundButton(
          icon: Icons.place_rounded,
          tooltip: '핀으로 이동',
          onPressed: () => setState(() {
            _focusExtent = _extent;
            _recenter++;
          }),
        ),
      ],
      onExtent: (e) => _extent = e,
      children: widget.children,
    );
  }
}

/// 업종 줄 목록. 처음엔 위 [_first]개만 보여 화면이 길어지지 않게 한다.
/// [foldAll] 이면(내 업종을 정했을 때) 전부 접어 두고 "다른 업종 n개 보기" 한 줄만 보인다.
class _BizList extends StatefulWidget {
  const _BizList({required this.place, required this.results, this.foldAll = false, this.notes = const []});

  final PlaceQuery place;
  final List<BizScore> results;
  final bool foldAll;

  /// 목록을 읽는 법·예외 안내. 목록을 다 펼쳤을 때만 보인다.
  final List<String> notes;

  @override
  State<_BizList> createState() => _BizListState();
}

class _BizListState extends State<_BizList> {
  static const _first = 3;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final results = widget.results;
    if (results.isEmpty) return const SizedBox.shrink();
    final first = widget.foldAll ? 0 : _first;
    final foldable = results.length > first + 1;
    final shown = foldable && !_all ? first : results.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < shown; i++) ...[
                if (i > 0) const Divider(indent: 20, endIndent: 20),
                _BizRow(score: results[i], onTap: () => context.push(detailLocation(widget.place, results[i].code))),
              ],
              if (foldable) ...[
                if (shown > 0) const Divider(indent: 20, endIndent: 20),
                InkWell(
                  onTap: () => setState(() => _all = !_all),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _all ? '접기' : (widget.foldAll ? '다른 업종 ${results.length}개 보기' : '나머지 ${results.length - first}개 업종 보기'),
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppTheme.seed),
                        ),
                        Icon(_all ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppTheme.seed, size: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_all || !foldable)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final n in widget.notes) Caption(n)]),
          ),
      ],
    );
  }
}

class _Hero extends StatefulWidget {
  const _Hero({required this.data, required this.place});

  final PlaceScore data;
  final PlaceQuery place;

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  int _recenter = 0;

  PlaceScore get data => widget.data;
  PlaceQuery get place => widget.place;

  void _bigMap({LatLng? pick}) => context.push(mapLocation(data.position, name: data.displayName, pick: pick));

  @override
  Widget build(BuildContext context) {
    // 지도는 화면 높이의 1/4 남짓 — 결과가 스크롤 없이 보이게. 크게 보려면 오른쪽 위 버튼(주변 지도).
    final mapHeight = (MediaQuery.sizeOf(context).height * 0.28).clamp(180.0, 320.0);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: mapHeight,
            child: Stack(
              children: [
                Positioned.fill(
                  child: PlaceMap(
                    center: data.position,
                    marker: data.position,
                    zoom: 16,
                    recenter: _recenter,
                    // 누른 곳을 고른 채로 주변 지도를 연다(바로 바꾸지 않음 — 둘러보다 잘못 누르기 쉬워서).
                    onTap: (p) => _bigMap(pick: p),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: MapRoundButton(icon: Icons.open_in_full_rounded, tooltip: '주변 지도 크게 보기', onPressed: _bigMap),
                ),
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: MapRoundButton(icon: Icons.center_focus_strong_rounded, tooltip: '이 자리로 되돌리기', onPressed: () => setState(() => _recenter++)),
                ),
              ],
            ),
          ),
          _PlaceInfo(data: data, place: place, card: false),
        ],
      ),
    );
  }
}

/// 자리 이름 · 알약(내 업종·가게 크기·배달·대형점포) · 근거 약함 한 줄 · 내 업종 결과.
/// 주소는 한 번만: 제목(층·호를 붙여 찾았으면 그대로) + 지번은 동·번지만.
class _PlaceInfo extends StatelessWidget {
  const _PlaceInfo({required this.data, required this.place, this.card = true});

  final PlaceScore data;
  final PlaceQuery place;

  /// 흰 카드로 감쌀까(끌어올리는 창 안). 지도 카드 아래에 붙을 때는 false.
  final bool card;

  /// "경기도 화성시 동탄구 영천동 873-1" → "영천동 873-1"(도로명주소와 겹치는 앞부분을 뗀다).
  static String shortJibun(String jibun, String? address) {
    final j = jibun.split(' '), a = (address ?? '').split(' ');
    var i = 0;
    while (i < j.length - 1 && i < a.length && j[i] == a[i]) {
      i++;
    }
    return j.sublist(i).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final matched = data.matchedAddress;
    // 층·호를 붙여 조회했으면 입력한 그대로가 제목(서버가 찾은 주소에는 층·호가 없다).
    final title = switch (place) {
      AddressQuery(:final label) when matched != null && label.startsWith(matched) => label,
      _ => data.displayName,
    };
    final body = Padding(
      padding: const EdgeInsets.fromLTRB(AppTheme.pad, 12, AppTheme.pad, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: t.titleMedium),
          // 지번(동·번지만) 줄 오른쪽에 주소 수정 — 제목이 한 줄을 다 쓴다.
          Row(
            children: [
              Expanded(child: data.jibun != null && data.jibun != matched ? Caption('지번 ${shortJibun(data.jibun!, matched)}', maxLines: 1) : const SizedBox.shrink()),
              AddressEditButton(initial: place is AddressQuery ? place.label : (matched ?? ''), onChanged: (a) => context.push(compareLocation(AddressQuery(a)))),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (ScoreTexts.deliveryBadge(data.deliveryZone) != null) DeliveryBadge(zone: data.deliveryZone),
              const MyBizChip(),
              AreaChip(place: place),
              if (LargeStorePlaceChip.textFor(data.results.map((r) => r.largeStore)) != null) LargeStorePlaceChip(stores: data.results.map((r) => r.largeStore)),
            ],
          ),
          // 한적한 곳·건물 없는 핀이면 점수 근거가 약하다는 안내(점수는 그대로, 7-5).
          if (data.evidence?.weak ?? false) ...[const SizedBox(height: 10), EvidenceLine(evidence: data.evidence!)],
          _Headline(place: place, data: data),
        ],
      ),
    );
    return card ? Card(clipBehavior: Clip.antiAlias, child: body) : body;
  }
}

/// 자리 화면의 결론 칸. 내 업종을 정했으면 그 업종의 결과(누르면 상세), 아니면 이 자리에서 가장 나은 업종.
class _Headline extends ConsumerWidget {
  const _Headline({required this.place, required this.data});

  final PlaceQuery place;
  final PlaceScore data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final code = ref.watch(searchProvider.select((s) => s.bizCode));
    final mine = code == null ? null : data.byCode(code);
    final box = BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(AppTheme.radiusSm));
    // 자리 전체가 근거 약함이면 바로 위 한 줄이 이미 말한다 — 이 업종만 약할 때(옆 칸 값)만 배지를 붙인다.
    final weakHere = (mine?.weakEvidence ?? false) && !(data.evidence?.weak ?? false);
    // 이 자리에 내 업종이 있었던 적이 없으면(영업 중·최근 5년 폐업 모두 없음) 들어가 보지 않아도 알 수 있게 한 줄.
    final noHistory = mine != null && (data.site?.noHistoryOf(mine.name) ?? false);
    if (mine != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Material(
              color: AppTheme.brandSoft,
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.push(detailLocation(place, mine.code)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '내 업종 · ${mine.name}',
                              style: t.labelMedium?.copyWith(color: AppTheme.seed, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(text: pct(mine.pSurvive3y), style: t.headlineSmall),
                                  TextSpan(text: '  3년 생존', style: t.bodySmall),
                                ],
                              ),
                            ),
                            if ((mine.largeStore?.caution ?? false) || weakHere || noHistory) ...[
                              const SizedBox(height: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 6,
                                  children: [
                                    if (mine.largeStore?.caution ?? false) LargeStoreBadge(inBuilding: mine.largeStore!.inBuilding),
                                    if (weakHere) const EvidenceBadge(),
                                    if (noHistory) ReasonPill('이 자리 ${mine.name} 이력 없음', icon: Icons.history_toggle_off_rounded),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (mine.vsTypicalPp != null) ...[Caption('${mine.name} 평균${DeltaChip.isSimilar(mine.vsTypicalPp) ? '과' : '보다'}'), const SizedBox(height: 4)],
                          DeltaChip(mine.vsTypicalPp, large: true, similarText: '비슷'),
                        ],
                      ),
                      const Icon(Icons.chevron_right_rounded, color: AppTheme.ink3),
                    ],
                  ),
                ),
              ),
            ),
            // 이 자리가 내 업종 밀집 지역이면 점수 바로 아래에 이유와 함께(점수는 그대로).
            if (mine.crowd?.crowded ?? false) ...[const SizedBox(height: 8), CrowdLine(name: mine.name, crowd: mine.crowd!)],
          ],
        ),
      );
    }
    if (code != null) {
      final name = ref.watch(bizTypesProvider).value?.where((b) => b.code == code).firstOrNull?.name ?? '내 업종';
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(14),
        decoration: box,
        child: Text('이 자리는 $name 점수가 없어요. 아래에서 다른 업종을 확인해 보세요.', style: t.bodyMedium?.copyWith(color: AppTheme.ink2)),
      );
    }
    // 업종을 정하지 않았으면 바로 아래 '업종별 결과' 첫 줄이 가장 높은 업종이라 따로 되풀이하지 않는다.
    return const SizedBox.shrink();
  }
}

/// 업종 한 줄: 이름 · 등급 · 3년 생존 · 보통 대비. 나머지는 상세에서.
class _BizRow extends StatelessWidget {
  const _BizRow({required this.score, required this.onTap});

  final BizScore score;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppTheme.pad, 10, 8, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 근거 약함(7-5)은 줄을 따로 쓰지 않고 이름 옆에 작게 — 문장은 상세에서. 좁으면 아래로 넘어간다.
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(score.name, style: t.titleSmall),
                          if (score.weakEvidence)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.info_outline_rounded, size: 13, color: AppTheme.ink3),
                                const SizedBox(width: 2),
                                Text(EvidenceBadge.label, style: t.labelSmall?.copyWith(color: AppTheme.ink3)),
                              ],
                            ),
                          // 같은 업종 밀집이 상관있는 업종만 꼬리표(무관한 업종은 아무것도 안 붙인다).
                          if (score.crowd?.crowded ?? false)
                            Text(
                              '밀집 지역',
                              style: t.labelSmall?.copyWith(color: AppTheme.warn, fontWeight: FontWeight.w800),
                            )
                          else if (ScoreTexts.clusterTag(score.cluster?.verdict) != null)
                            Text(
                              ScoreTexts.clusterTag(score.cluster?.verdict)!,
                              style: t.labelSmall?.copyWith(
                                color: score.cluster!.verdict == ClusterVerdict.worse ? AppTheme.warn : AppTheme.good,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Caption('3년 생존 ${pct(score.pSurvive3y)}'),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                DeltaChip(score.vsTypicalPp, vsAverage: true),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.ink3),
              ],
            ),
            // 이 업종이 대형점포 건물 안·가까이에서 폐업이 더 많았을 때만(주의). 좁은 폭에서도 한 줄을 다 쓴다.
            if (score.largeStore?.caution ?? false) ...[const SizedBox(height: 6), LargeStoreBadge(inBuilding: score.largeStore!.inBuilding)],
          ],
        ),
      ),
    );
  }
}
