import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/biz_base.dart';
import '../../domain/entities/biz_score.dart';
import '../../domain/entities/place_query.dart';
import '../../presentation/common/score_texts.dart';
import '../../presentation/compare/compare_notifier.dart';
import '../../presentation/detail/detail_notifier.dart';
import '../../presentation/detail/nearby_better_provider.dart';
import '../../util/format.dart';
import '../router.dart';
import '../widgets/data_notice.dart';
import '../widgets/large_store_card.dart';
import '../widgets/address_edit.dart';
import '../widgets/area_card.dart';
import '../widgets/area_input.dart';
import '../widgets/place_insights.dart';
import '../widgets/delta_chip.dart';
import '../widgets/evidence_ui.dart';
import '../widgets/failure_view.dart';
import '../widgets/grade_badge.dart';
import '../widgets/score_info.dart';
import '../widgets/section_card.dart';
import '../widgets/survival_ring.dart';

/// 상세: 한 자리 · 한 업종.
class DetailScreen extends ConsumerWidget {
  const DetailScreen({super.key, required this.place, required this.bizCode});

  final PlaceQuery place;
  final String bizCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (place: place, bizCode: bizCode);
    final res = ref.watch(detailProvider(args));
    return Scaffold(
      appBar: AppBar(title: Text(res.value?.name ?? '업종 상세')),
      body: res.when(
        data: (s) => DetailBody(score: s, place: place),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => FailureView(
          error: e,
          onRetry: () => ref.read(detailProvider(args).notifier).reload(),
          onBack: () => context.canPop() ? context.pop() : context.go(LocscorePaths.home),
        ),
      ),
    );
  }
}

/// 핵심(확률·강점·약점)만 한 화면에. 나머지는 "더 알아보기" 한 줄 요약 → 눌러서 하위 화면.
class DetailBody extends ConsumerWidget {
  const DetailBody({super.key, required this.score, required this.place});

  final BizScore score;
  final PlaceQuery place;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = score;
    // 지도에서 선택한 자리는 좌표 대신 서버가 찾은 주소를 보인다.
    final placeName = ref.watch(compareProvider(place)).value?.displayName ?? (place is AddressQuery ? place.label : '지도에서 선택한 자리');
    final nearby = ref.watch(nearbyBetterProvider((place: place, bizCode: s.code)));
    final nearbySummary = nearby.when(
      loading: () => '찾는 중…',
      error: (_, _) => '눌러서 다시 시도',
      data: (n) => n.items.isEmpty ? '이 자리가 가장 좋은 편' : '${n.items.length}곳 · 최대 ${signedPp(n.items.first.gainPp)}',
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 0, 6),
            child: Row(children: [
              Expanded(child: Caption(placeName, maxLines: 2)),
              // 주소(층·호)를 고치면 같은 업종으로 다시 분석한다.
              AddressEditButton(
                initial: place is AddressQuery ? place.label : (ref.watch(compareProvider(place)).value?.matchedAddress ?? ''),
                onChanged: (a) => context.push(detailLocation(AddressQuery(a), s.code)),
              ),
            ]),
          ),
          _Hero(s: s, place: place),
          if (s.strengths.isNotEmpty || s.weaknesses.isNotEmpty) ...[
            const SectionHeader('강점·약점', subtitle: '3년 생존 확률에 미친 영향'),
            _Factors(s: s),
          ],
          // 하위 화면으로 들어가지 않는다: 요점은 줄에 보이고, 누르면 그 자리에서 펼쳐진다.
          const SectionHeader('더 알아보기', subtitle: '눌러서 펼쳐 보기'),
          ExpandTileGroup(tiles: [
            ExpandTile(
              icon: Icons.near_me_outlined,
              title: ScoreTexts.nearbyTitle,
              summary: nearbySummary,
              color: AppTheme.good,
              builder: (_) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: NearbyBetterSection(place: place, bizCode: s.code, bizName: s.name, header: false, cluster: s.cluster),
              ),
            ),
            if (s.flow != null || s.cluster != null)
              ExpandTile(
                icon: Icons.storefront_outlined,
                title: '주변 같은 업종',
                summary: ScoreTexts.sameBizShort(s.flow, s.cluster),
                builder: (_) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (s.cluster != null) ClusterCard(name: s.name, cluster: s.cluster!),
                  if (s.flow != null) FlowCard(name: s.name, flow: s.flow!),
                  if (s.crowd != null && ScoreTexts.crowdNumbers(s.name, s.crowd!) != null)
                    Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 10), child: Caption('참고 · ${ScoreTexts.crowdNumbers(s.name, s.crowd!)!}')),
                ]),
              ),
            if (s.largeStore != null)
              ExpandTile(
                icon: Icons.local_mall_outlined,
                title: '대형점포 근처',
                summary: ScoreTexts.largeShort(s.largeStore!),
                color: s.largeStore!.caution ? AppTheme.warn : null,
                builder: (_) => LargeStoreCard(name: s.name, store: s.largeStore!, here: ref.read(compareProvider(place)).value?.position),
              ),
            ExpandTile(
              icon: Icons.straighten_rounded,
              title: '가게 크기',
              summary: ScoreTexts.sizeShort(s.size) ??
                  (s.base?.bySize == null ? '크기를 입력하면 점수에 반영돼요' : ScoreTexts.bySizeShort(s.base!.bySize!)),
              builder: (_) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizeSimCard(size: s.size, place: place),
                if (s.base?.bySize != null) BySizeCard(name: s.name, bySize: s.base!.bySize!, sidoName: s.base?.sidoName),
              ]),
            ),
            if (s.site != null)
              ExpandTile(
                icon: Icons.history_rounded,
                title: '이 자리 이력',
                summary: ScoreTexts.siteShort(s.site),
                builder: (_) => SiteHistoryCard(site: s.site!, showChange: true),
              ),
            ...AreaCard.tiles(area: s.area, access: s.access),
          ]),
          const SizedBox(height: 12),
          DataNotice(dataDate: s.dataDate),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: () => context.push(compareLocation(place)),
            icon: const Icon(Icons.grid_view_rounded),
            label: const Text('이 자리의 다른 업종 보기'),
          ),
        ]),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.s, required this.place});

  final BizScore s;
  final PlaceQuery place;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final rank = ScoreTexts.sidoRank(s);
    return SectionCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          SurvivalRing(p: s.pSurvive3y, typical: s.typicalP, size: 108),
          const SizedBox(width: 18),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.name, style: t.headlineSmall),
              const SizedBox(height: 8),
              // 무엇이 높고 낮은지를 문장으로 말한다: "카페 자리 중 생존 확률이 [낮은 편]"
              Caption('${s.name} 자리 중 생존 확률이'),
              const SizedBox(height: 4),
              // 좁은 화면에서는 배지가 칸 폭에 맞게 조금 줄어든다.
              FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: GradeBadge(score: s)),
              const SizedBox(height: 2),
              ScoreInfoButton(score: s),
              if (s.largeStore?.caution ?? false) ...[const SizedBox(height: 6), FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: LargeStoreBadge(inBuilding: s.largeStore!.inBuilding))],
              if (rank != null) ...[const SizedBox(height: 6), Text(rank, style: t.labelMedium?.copyWith(color: AppTheme.ink2))],
              const SizedBox(height: 8),
              AreaChip(compact: true, place: place),
            ]),
          ),
        ]),
        // 점수 바로 아래: 근거가 약한 이유를 서버 문장 그대로(옆 칸 값 안내 포함). 점수는 그대로 둔다(7-5).
        // 눌러야 문장이 펼쳐지는 한 줄 — 자리를 차지하지 않되 빠뜨리지 않는다.
        if (s.crowd?.crowded ?? false) ...[const SizedBox(height: 12), CrowdLine(name: s.name, crowd: s.crowd!)],
        if (s.weakEvidence) ...[
          const SizedBox(height: 12),
          EvidenceLine(evidence: s.evidence!, extra: [if (s.site?.noHistoryOf(s.name) ?? false) '이 자리 ${s.name} 이력 없음']),
        ] else if (s.site?.noHistoryOf(s.name) ?? false) ...[
          const SizedBox(height: 10),
          Align(alignment: Alignment.centerLeft, child: ReasonPill('이 자리 ${s.name} 이력 없음', icon: Icons.history_toggle_off_rounded)),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${s.name} 평균${DeltaChip.isSimilar(s.vsTypicalPp) ? '과' : '보다'}', style: t.bodyMedium?.copyWith(color: AppTheme.ink2)),
                if (s.typicalP != null) Caption('평균 생존 확률 ${pct(s.typicalP!)}'),
              ]),
            ),
            DeltaChip(s.vsTypicalPp, large: true, similarText: '비슷'),
          ]),
        ),
        if (ScoreTexts.rareCloseNote(s) case final note?) ...[
          const SizedBox(height: 10),
          InfoCallout(child: Text(note)),
        ],
        if (ScoreTexts.sizeChange(s.size) case final change?) ...[
          const SizedBox(height: 8),
          Padding(padding: const EdgeInsets.only(left: 2), child: Caption(change)),
        ] else if (s.size != null && !s.size!.available) ...[
          const SizedBox(height: 8),
          Padding(padding: const EdgeInsets.only(left: 2), child: Caption(ScoreTexts.sizeNote(s.size!.note))),
        ],
        const SizedBox(height: 14),
        _BaseRates(name: s.name, base: s.base),
        const SizedBox(height: 10),
        Caption('${s.basis} · ${s.dataDate} 자료 기준'),
      ]),
    );
  }
}

/// 업종 평균 폐업률: 한 문장 + 전국·시도·시군구 평균 칸.
class _BaseRates extends StatelessWidget {
  const _BaseRates({required this.name, required this.base});

  final String name;
  final BizBase? base;

  @override
  Widget build(BuildContext context) {
    final b = base;
    if (b == null) return const Caption('업종 평균 폐업률 정보가 없어요');
    final t = Theme.of(context).textTheme;
    final rates = ScoreTexts.baseRates(b);
    final note = ScoreTexts.baseSpreadNote(b);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(ScoreTexts.baseHeadline(name, b), style: t.titleSmall),
      const SizedBox(height: 2),
      Caption(['$name 3년 폐업률', ?note].join(' · ')),
      const SizedBox(height: 10),
      StatRow(tiles: [
        for (var i = 0; i < rates.length; i++)
          StatTile(label: rates[i].label, value: rates[i].value, color: i == rates.length - 1 && i > 0 ? AppTheme.seed : null),
      ]),
    ]);
  }
}

class _Factors extends StatelessWidget {
  const _Factors({required this.s});

  final BizScore s;

  @override
  Widget build(BuildContext context) {
    final all = [...s.strengths, ...s.weaknesses];
    final maxAbs = all.map((f) => f.effectPp.abs()).fold<double>(0.1, (a, b) => a > b ? a : b);
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(AppTheme.pad, 8, AppTheme.pad, 8),
      child: Column(children: [
        for (var i = 0; i < all.length; i++) ...[
          if (i > 0) const Divider(),
          _FactorRow(f: all[i], maxAbs: maxAbs),
        ],
      ]),
    );
  }
}

class _FactorRow extends StatelessWidget {
  const _FactorRow({required this.f, required this.maxAbs});

  final Factor f;
  final double maxAbs;

  @override
  Widget build(BuildContext context) {
    final good = f.effectPp > 0;
    final c = good ? AppTheme.good : AppTheme.bad;
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: good ? AppTheme.goodSoft : AppTheme.badSoft, shape: BoxShape.circle),
          child: Icon(good ? Icons.thumb_up_alt_rounded : Icons.thumb_down_alt_rounded, size: 15, color: c),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(f.text, style: t.bodyMedium),
            const SizedBox(height: 6),
            LayoutBuilder(
              builder: (context, box) => Container(
                width: box.maxWidth * (f.effectPp.abs() / maxAbs).clamp(0.04, 1.0),
                height: 5,
                decoration: BoxDecoration(color: c.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(3)),
              ),
            ),
          ]),
        ),
        const SizedBox(width: 10),
        SignedPpText(f.effectPp),
      ]),
    );
  }
}
