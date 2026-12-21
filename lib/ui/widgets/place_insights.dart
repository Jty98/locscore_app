import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error/failure.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/biz_base.dart';
import '../../domain/entities/biz_flow.dart';
import '../../domain/entities/cluster.dart';
import '../../domain/entities/size_score.dart';
import '../../presentation/area/store_area_notifier.dart';
import 'area_input.dart';
import '../../domain/entities/delivery_zone.dart';
import '../../domain/entities/nearby_better.dart';
import '../../domain/entities/place_query.dart';
import '../../domain/entities/site.dart';
import '../../domain/entities/site_timeline.dart';
import '../../presentation/common/model_facts.dart';
import '../../presentation/common/score_texts.dart';
import '../../presentation/detail/nearby_better_provider.dart';
import '../../presentation/multi/compare_tray_notifier.dart';
import '../../util/format.dart';
import '../map/layer_style.dart';
import '../router.dart';
import 'delta_chip.dart';
import 'place_actions.dart';
import 'section_card.dart';

/// 배달 주문 많은 상권 배지. 안일 때만 그린다(밖이라고 '배달 적음'이 아니다).
class DeliveryBadge extends StatelessWidget {
  const DeliveryBadge({super.key, required this.zone});

  final DeliveryZone? zone;

  @override
  Widget build(BuildContext context) {
    final text = ScoreTexts.deliveryBadge(zone);
    if (text == null) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    const c = LayerStyle.deliveryColor;
    return Material(
      color: c.withValues(alpha: 0.1),
      shape: StadiumBorder(side: BorderSide(color: c.withValues(alpha: 0.35))),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showDeliveryInfoSheet(context, name: zone!.name),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 5, 8, 5),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.delivery_dining_rounded, size: 16, color: c),
            const SizedBox(width: 5),
            Flexible(
              child: Text(text,
                  style: t.labelMedium?.copyWith(color: _deliveryInk, fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.help_outline_rounded, size: 14, color: _deliveryInk),
          ]),
        ),
      ),
    );
  }
}

const _deliveryInk = Color(0xFFC2410C);

/// "배달 많은 상권이란?" — 짧은 설명 창.
Future<void> showDeliveryInfoSheet(BuildContext context, {String? name}) => showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) {
        final t = Theme.of(context).textTheme;
        const icons = [Icons.delivery_dining_rounded, Icons.info_outline_rounded, Icons.remove_circle_outline_rounded];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.pad, 0, AppTheme.pad, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('배달 많은 상권이란?', style: t.titleLarge),
              if (name != null) ...[
                const SizedBox(height: 4),
                Text('이 자리는 "$name" 상권에 속해요', style: t.bodyMedium?.copyWith(color: _deliveryInk)),
              ],
              const SizedBox(height: 16),
              for (var i = 0; i < ScoreTexts.deliveryInfo.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(children: [
                    Icon(icons[i], size: 20, color: LayerStyle.deliveryColor),
                    const SizedBox(width: 12),
                    Expanded(child: Text(ScoreTexts.deliveryInfo[i], style: t.bodyLarge)),
                  ]),
                ),
              const Caption(ScoreTexts.deliverySource),
            ]),
          ),
        );
      },
    );

/// 같은 자리(필지) 최근 5년 숫자. [showChange] 면 이력 반영으로 바뀐 확률도.
class SiteHistoryCard extends StatelessWidget {
  const SiteHistoryCard({super.key, required this.site, this.showChange = false});

  final Site site;
  final bool showChange;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SectionCard(
      title: '최근 5년 · 음식점',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (!site.found)
          Text('이 자리(필지)에는 음식점 영업 기록이 없어요.', style: t.bodyMedium)
        else
          StatRow(tiles: [
            StatTile(label: '폐업', value: '${site.closed5y ?? 0}곳', color: AppTheme.bad),
            StatTile(label: '영업 중', value: '${site.activeNow ?? 0}곳'),
            if (site.lastClose != null)
              StatTile(label: '마지막 폐업', value: ym(site.lastClose!.length > 7 ? site.lastClose!.substring(0, 7) : site.lastClose!)),
          ]),
        if (showChange && site.changePp != null) ...[
          const SizedBox(height: 14),
          Row(children: [
            Expanded(child: Text('이력을 반영해 달라진 생존 확률', style: t.bodyMedium?.copyWith(color: AppTheme.ink2))),
            SignedPpText(site.changePp!),
          ]),
        ],
        if (site.found && !site.bigSite) ...[
          const SizedBox(height: 16),
          Text('같은 자리의 폐업 횟수별 폐업률', style: t.titleSmall),
          const SizedBox(height: 2),
          const Caption('전국 음식점 · 새로 연 가게가 3년 안에 폐업한 비율'),
          const SizedBox(height: 6),
          for (var i = 0; i < ModelFacts.closeBySiteHistory.length; i++)
            RateBarRow(
              label: ModelFacts.closeBySiteHistory[i].label,
              value: ModelFacts.closeBySiteHistory[i].closed3y,
              max: ModelFacts.closeBySiteHistory.last.closed3y,
              text: pct(ModelFacts.closeBySiteHistory[i].closed3y),
              color: AppTheme.bad,
              strong: i == ModelFacts.siteHistoryIndex(site.closed5y ?? 0),
            ),
        ],
        if (site.bigSite) ...[
          const SizedBox(height: 8),
          const InfoCallout(child: Text('큰 건물이라 건물 전체를 기준으로 집계한 수치예요.')),
        ],
      ]),
    );
  }
}

/// 같은 필지 개업·폐업 기록(최근 것부터). 개업은 채운 점, 폐업은 빈 점.
class SiteTimelineCard extends StatefulWidget {
  const SiteTimelineCard({super.key, required this.timeline});

  final SiteTimeline timeline;

  @override
  State<SiteTimelineCard> createState() => _SiteTimelineCardState();
}

class _SiteTimelineCardState extends State<SiteTimelineCard> {
  static const _first = 5;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final ev = widget.timeline.events;
    final shown = _all ? ev : ev.take(_first).toList();
    final opened = ev.where((e) => e.isOpen).length;
    return SectionCard(
      title: '이 자리 개업·폐업 기록',
      trailing: ev.isEmpty
          ? null
          : Text('개업 $opened · 폐업 ${ev.length - opened}', style: t.labelMedium?.copyWith(color: AppTheme.ink2)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (ev.isEmpty)
          Text('최근 5년 기록 없음', style: t.bodyMedium)
        else ...[
          for (var i = 0; i < shown.length; i++)
            _TimelineRow(e: shown[i], first: i == 0, last: i == shown.length - 1 && (_all || ev.length <= _first)),
          if (ev.length > _first)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => setState(() => _all = !_all),
                child: Text(_all ? '접기' : '${ev.length - _first}건 더 보기'),
              ),
            ),
        ],
        const SizedBox(height: 6),
        const Caption('인허가 기록 기준 · 상호는 표시되지 않아요'),
      ]),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.e, required this.first, required this.last});

  final TimelineEvent e;
  final bool first, last;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = e.isOpen ? AppTheme.good : AppTheme.bad;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 56,
          child: Padding(
            padding: const EdgeInsets.only(top: 9),
            child: Text(ym(e.ym), style: t.labelMedium?.copyWith(color: AppTheme.ink2, fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ),
        SizedBox(
          width: 24,
          child: Column(children: [
            Container(width: 2, height: 12, color: first ? Colors.transparent : AppTheme.line),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: e.isOpen ? c : Colors.white,
                border: Border.all(color: c, width: 2),
              ),
            ),
            Expanded(child: Container(width: 2, color: last ? Colors.transparent : AppTheme.line)),
          ]),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Row(children: [
              Flexible(child: Text(e.bizName, style: t.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis)),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: e.isOpen ? AppTheme.goodSoft : AppTheme.badSoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(e.isOpen ? '개업' : '폐업', style: t.labelSmall?.copyWith(color: c, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// 반경 500m 같은 업종 흐름: 3년치 개업·폐업 막대 한 쌍씩(3년 전 → 최근 1년).
class FlowCard extends StatelessWidget {
  const FlowCard({super.key, required this.name, required this.flow});

  final String name;
  final BizFlow flow;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final max = flow.maxCount == 0 ? 1 : flow.maxCount;
    final trend = ScoreTexts.flowTrend(flow);
    return SectionCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Caption('반경 500m 안 $name'),
              const SizedBox(height: 2),
              Text.rich(TextSpan(children: [
                TextSpan(text: '${thousands(flow.activeNow)}곳', style: t.headlineMedium),
                TextSpan(text: '  영업 중', style: t.bodyMedium?.copyWith(color: AppTheme.ink2)),
              ])),
            ]),
          ),
          if (trend != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(999)),
              child: Text(trend, style: t.labelMedium?.copyWith(color: AppTheme.ink, fontWeight: FontWeight.w700)),
            ),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          height: 152,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (final y in flow.years)
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                    _Bar(value: y.opened, max: max, color: AppTheme.good),
                    const SizedBox(width: 6),
                    _Bar(value: y.closed, max: max, color: AppTheme.bad),
                  ]),
                  const SizedBox(height: 6),
                  Text(ScoreTexts.flowYearLabel(y.yearsAgo),
                      style: t.labelMedium?.copyWith(color: y.yearsAgo == 1 ? AppTheme.ink : AppTheme.ink2)),
                  Text(ScoreTexts.flowNet(y),
                      style: t.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: y.opened == y.closed ? AppTheme.ink3 : (y.opened > y.closed ? AppTheme.good : AppTheme.bad))),
                ]),
              ),
          ]),
        ),
        const SizedBox(height: 10),
        const Row(children: [
          _Legend(color: AppTheme.good, text: '개업'),
          SizedBox(width: 14),
          _Legend(color: AppTheme.bad, text: '폐업'),
        ]),
        const SizedBox(height: 8),
        const Caption('막대 아래 숫자는 개업 − 폐업 · 실제 집계 수치'),
      ]),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.max, required this.color});

  final int value, max;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final h = 86.0 * value / max;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text('$value', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: FontWeight.w800)),
      const SizedBox(height: 3),
      Container(
        width: 22,
        height: h < 3 ? 3 : h,
        decoration: BoxDecoration(
          color: value == 0 ? AppTheme.line : color.withValues(alpha: 0.85),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
        ),
      ),
    ]);
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 5),
        Text(text, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppTheme.ink2)),
      ]);
}

/// 업종별 밀집 효과: 한 문장 판정 + 이 자리 위치 + 구간별 3년 폐업률(이 자리 구간 강조).
class ClusterCard extends StatelessWidget {
  const ClusterCard({super.key, required this.name, required this.cluster});

  final String name;
  final Cluster cluster;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = cluster;
    final head = ScoreTexts.clusterHeadline(name, c);
    final sub = ScoreTexts.clusterSub(c);
    final here = ScoreTexts.clusterHere(name, c);
    final max = c.bands.map((b) => b.closed3y).fold<double>(0.01, (a, b) => a > b ? a : b);
    final worse = c.verdict == ClusterVerdict.worse;
    return SectionCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (head != null) ...[
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Text(head, style: t.titleMedium)),
            if (c.diffPp != null) ...[
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(color: worse ? AppTheme.badSoft : AppTheme.goodSoft, borderRadius: BorderRadius.circular(999)),
                child: Text('폐업률 ${signedPp(c.diffPp!)}',
                    style: t.labelMedium?.copyWith(color: worse ? AppTheme.bad : AppTheme.good, fontWeight: FontWeight.w800)),
              ),
            ],
          ]),
          if (sub != null) ...[const SizedBox(height: 4), Text(sub, style: t.bodyMedium?.copyWith(color: AppTheme.ink2))],
        ] else
          Text('같은 업종 수에 따른 폐업률', style: t.titleMedium),
        if (here != null) ...[
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: AppTheme.brandSoft, borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
            child: Row(children: [
              const Icon(Icons.place_rounded, size: 16, color: AppTheme.seed),
              const SizedBox(width: 6),
              Expanded(child: Text(here, style: t.labelLarge?.copyWith(color: AppTheme.seed))),
            ]),
          ),
        ],
        const SizedBox(height: 14),
        const Caption('개업 당시 반경 500m 안 같은 업종 수별 · 3년 안 폐업률'),
        const SizedBox(height: 6),
        for (var i = 0; i < c.bands.length; i++)
          RateBarRow(
            label: c.bands[i].band,
            value: c.bands[i].closed3y,
            max: max,
            text: pct(c.bands[i].closed3y),
            strong: i == c.bandIndex,
          ),
        const SizedBox(height: 10),
        const InfoCallout(child: Text('실제 기록에서 나타난 경향이에요. 원인이나 예측이 아니며, 점수에는 반영하지 않았어요.')),
      ]),
    );
  }
}

/// "이 자리에서 크기를 바꾸면": 면적 띠별 3년 생존 확률(지금 띠 강조). 막대를 누르면 그 크기로 바꾼다.
class SizeSimCard extends ConsumerWidget {
  const SizeSimCard({super.key, required this.size, this.place});

  /// 주면 면적 알약에 이 자리의 기본값(자동)을 보인다.
  final PlaceQuery? place;

  final SizeScore? size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final s = size;
    if (s == null || !s.available || s.bands.isEmpty) {
      return SectionCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s == null ? '가게 크기를 입력해 보세요' : '이 업종은 크기를 반영하지 않아요', style: t.titleMedium),
          const SizedBox(height: 4),
          Text(
            s == null ? '입력하면 가게 크기까지 반영한 점수를 볼 수 있어요.' : ScoreTexts.sizeNote(s.note),
            style: t.bodyMedium?.copyWith(color: AppTheme.ink2),
          ),
          if (s == null) ...[const SizedBox(height: 12), AreaChip(place: place)],
        ]),
      );
    }
    final max = s.bands.map((b) => b.pSurvive3y).fold<double>(0.01, (a, b) => a > b ? a : b);
    final change = ScoreTexts.sizeChange(s);
    final pyeong = ref.watch(areaUnitProvider);
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(AppTheme.pad, AppTheme.pad, AppTheme.pad, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('가게 크기에 따른 생존 확률', style: t.titleMedium),
        const SizedBox(height: 4),
        const Caption('이 자리 기준 · 막대를 누르면 그 크기로 바뀌어요'),
        const SizedBox(height: 10),
        for (var i = 0; i < s.bands.length; i++)
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: i == s.bandIndex || s.bands[i].repM2 == null
                ? null
                : () => ref.read(storeAreaProvider.notifier).set(s.bands[i].repM2!.roundToDouble()),
            child: RateBarRow(
              label: ScoreTexts.inUnit(s.bands[i].band, pyeong: pyeong),
              value: s.bands[i].pSurvive3y,
              max: max,
              text: pct(s.bands[i].pSurvive3y),
              strong: i == s.bandIndex,
            ),
          ),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          AreaChip(place: place),
          if (change != null) Caption(change),
        ]),
        const SizedBox(height: 12),
        const InfoCallout(child: Text('큰 가게일수록 오래 영업한 기록이 반영된 결과예요. 자본·업태 차이도 섞여 있어서, 크게 연다고 생존 확률이 오른다는 뜻은 아니에요.')),
      ]),
    );
  }
}

/// 가게 크기별 3년 폐업률(입지 점수와 별개).
class BySizeCard extends ConsumerWidget {
  const BySizeCard({super.key, required this.name, required this.bySize, this.sidoName});

  final String name;
  final BySize bySize;
  final String? sidoName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final pyeong = ref.watch(areaUnitProvider);
    final rows = bySize.best;
    final max = rows.map((r) => r.closed3y).fold<double>(0.01, (a, b) => a > b ? a : b);
    final hi = rows.map((r) => r.closed3y).reduce((a, b) => a > b ? a : b);
    return SectionCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(ScoreTexts.bySizeHeadline(name, bySize), style: t.titleMedium),
        const SizedBox(height: 4),
        Row(children: [
          Expanded(child: Caption('3년 안 폐업률 · ${ScoreTexts.bySizeScope(bySize, sidoName)}')),
          const AreaUnitToggle(),
        ]),
        const SizedBox(height: 8),
        for (final r in rows)
          RateBarRow(label: ScoreTexts.inUnit(r.band, pyeong: pyeong), value: r.closed3y, max: max, text: pct(r.closed3y), color: AppTheme.bad, strong: r.closed3y == hi),
        const SizedBox(height: 10),
        const InfoCallout(child: Text(ScoreTexts.bySizeNote)),
      ]),
    );
  }
}

/// 같은 업종으로 근처에 더 유리한 자리. 누르면 그 좌표로 다시 조회, 오른쪽 버튼으로 비교에 추가.
class NearbyBetterSection extends ConsumerStatefulWidget {
  const NearbyBetterSection({super.key, required this.place, required this.bizCode, required this.bizName, this.header = true, this.cluster});

  final bool header;

  final PlaceQuery place;
  final String bizCode, bizName;

  /// 이 업종의 밀집 효과와 기준 자리의 밀집 구간. '몰리면 불리' 업종이면 기준 자리보다 더 몰린 후보를 접어 둔다.
  final Cluster? cluster;

  @override
  ConsumerState<NearbyBetterSection> createState() => _NearbyBetterSectionState();
}

class _NearbyBetterSectionState extends ConsumerState<NearbyBetterSection> {
  bool _showCrowded = false;

  @override
  Widget build(BuildContext context) {
    final place = widget.place, bizCode = widget.bizCode, bizName = widget.bizName;
    final args = (place: place, bizCode: bizCode);
    final res = ref.watch(nearbyBetterProvider(args));
    final verdict = widget.cluster?.verdict;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.header) SectionHeader(ScoreTexts.nearbyTitle, subtitle: '같은 $bizName · 반경 ${distance((res.value?.radiusM ?? 1000).toDouble())}'),
      res.when(
        loading: () => const SectionCard(child: Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))),
        error: (e, _) => SectionCard(
          child: Row(children: [
            Expanded(child: Caption(e is Failure ? e.message : '근처 자리를 불러오지 못했어요.')),
            TextButton(onPressed: () => ref.invalidate(nearbyBetterProvider(args)), child: const Text('다시 시도')),
          ]),
        ),
        data: (n) {
          if (n.items.isEmpty) {
            // 밀집한 곳을 서버가 빼고 나니 남는 후보가 없는 경우와, 원래 더 나은 곳이 없는 경우를 구별한다.
            return n.excluded > 0
                ? InfoCallout(icon: Icons.groups_2_outlined, child: Text(ScoreTexts.nearbyAllCrowded(bizName)))
                : InfoCallout(icon: Icons.emoji_events_outlined, child: Text(ScoreTexts.nearbyEmpty(n.radiusM)));
          }
          // '몰리면 불리' 업종: 기준 자리보다 같은 업종이 더 몰린 후보는 기본 목록에서 뺀다(눌러야 보임).
          // 서버 판정(crowded)이 먼저. 옛 서버면 '몰리면 불리' 업종에서 기준 자리보다 구간이 높은 후보.
          final crowded = n.items.where((s) => s.crowded ?? (verdict == ClusterVerdict.worse && s.crowdedThan(widget.cluster?.bandIndex))).toList();
          // 밀집한 곳은 추천에서 뺀다(접어 두는 것이 아니라 제외) — 아래 작은 글씨로만 확인할 수 있다.
          final shown = n.items.where((s) => !crowded.contains(s)).toList();
          final line = ScoreTexts.nearbyCluster(bizName, verdict, hidden: crowded.isNotEmpty ? crowded.length : n.excluded);
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (line != null) ...[
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(verdict == ClusterVerdict.worse ? Icons.groups_2_outlined : Icons.info_outline_rounded,
                      size: 15, color: verdict == ClusterVerdict.worse ? AppTheme.warn : AppTheme.ink3),
                ),
                const SizedBox(width: 6),
                Expanded(child: Caption(line)),
              ]),
              const SizedBox(height: 8),
            ],
            if (shown.isEmpty)
              InfoCallout(icon: Icons.groups_2_outlined, child: Text(ScoreTexts.nearbyAllCrowded(bizName)))
            else
              Card(
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  for (var i = 0; i < shown.length; i++) ...[
                    if (i > 0) const Divider(indent: 56),
                    _SpotTile(index: i + 1, spot: shown[i], bizName: bizName),
                  ],
                ]),
              ),
            const SizedBox(height: 8),
            const Caption(ScoreTexts.nearbyNote),
            if (crowded.isNotEmpty) ...[
              // 제외한 곳: 추천이 아니라 확인용. 작은 글씨로만 열 수 있고, 왜 뺐는지 이유를 붙여 보인다.
              Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  onTap: () => setState(() => _showCrowded = !_showCrowded),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(_showCrowded ? '제외한 곳 접기' : '제외한 ${crowded.length}곳 보기',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppTheme.ink3, decoration: TextDecoration.underline)),
                  ),
                ),
              ),
              if (_showCrowded)
                Card(
                  color: AppTheme.warnSoft,
                  clipBehavior: Clip.antiAlias,
                  child: Column(children: [
                    for (var i = 0; i < crowded.length; i++) ...[
                      if (i > 0) const Divider(indent: 56),
                      _SpotTile(index: null, spot: crowded[i], bizName: bizName, crowded: true),
                    ],
                  ]),
                ),
            ],
          ]);
        },
      ),
    ]);
  }
}

class _SpotTile extends ConsumerWidget {
  const _SpotTile({required this.index, required this.spot, required this.bizName, this.crowded = false});

  /// 기준 자리보다 같은 업종이 더 몰린 후보(펼쳐 볼 때만 보임) — 주황으로 표시.
  final bool crowded;

  /// 추천 순번. 제외한 곳은 null(순번 대신 주의 표시).
  final int? index;
  final BetterSpot spot;
  final String bizName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final q = CoordQuery(spot.position);
    final name = spot.address ?? '지도에서 선택한 자리';
    final inTray = ref.watch(compareTrayProvider.select((l) => l.any((e) => e.query.key == q.key)));
    return InkWell(
      onTap: () => context.push(compareLocation(q)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: index == null ? Colors.white : AppTheme.goodSoft, shape: BoxShape.circle),
            child: index == null
                ? const Icon(Icons.groups_2_outlined, size: 15, color: AppTheme.warn)
                : Text('$index', style: t.labelMedium?.copyWith(color: AppTheme.good, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: t.bodyMedium, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                DeltaChip(spot.gainPp),
                Caption('${distance(spot.distanceM)} · 3년 생존 ${pct(spot.pSurvive3y)}'),
              ]),
              // 제외한 곳은 서버가 준 이유를 그대로, 없으면 주변 수.
              if (crowded && spot.crowdedReasons.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(spot.crowdedReasons.join(' · '), style: t.bodySmall?.copyWith(color: AppTheme.warn, fontWeight: FontWeight.w600)),
              ] else if (spot.sameBiz != null) ...[
                const SizedBox(height: 3),
                Text(ScoreTexts.spotDensity(bizName, spot.sameBiz!, crowded: crowded), style: t.bodySmall?.copyWith(color: crowded ? AppTheme.warn : AppTheme.ink3, fontWeight: crowded ? FontWeight.w600 : null)),
              ],
            ]),
          ),
          IconButton(
            tooltip: inTray ? '비교에 추가됨' : '비교에 추가',
            icon: Icon(inTray ? Icons.playlist_add_check_rounded : Icons.playlist_add_rounded,
                color: inTray ? AppTheme.seed : AppTheme.ink2),
            onPressed: inTray
                ? null
                : () {
                    final r = ref.read(compareTrayProvider.notifier).add(q, name: name, position: spot.position);
                    showTraySnack(context, ref, r);
                  },
          ),
        ]),
      ),
    );
  }
}
