import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../presentation/common/score_texts.dart';
import '../../domain/entities/place_query.dart';
import '../../presentation/compare/compare_notifier.dart';
import '../../presentation/detail/detail_notifier.dart';
import '../router.dart';
import '../widgets/area_card.dart';
import '../widgets/facts_table.dart';
import '../widgets/large_store_card.dart';
import '../widgets/failure_view.dart';
import '../widgets/place_insights.dart';
import '../widgets/section_card.dart';

// 하위 화면: 자리 분석·업종 상세에서 "더 알아보기"를 눌러 들어온다.
// 한 화면에 한 주제만 — 길게 내려 읽지 않게.

Widget _page(BuildContext context, {required String title, String? subtitle, required List<Widget> children}) => Scaffold(
      appBar: AppBar(
        title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title),
          if (subtitle != null)
            Text(subtitle,
                style: Theme.of(context).textTheme.labelMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
        ]),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: children),
        ),
      ),
    );

Widget _empty(String text) => Padding(padding: const EdgeInsets.all(24), child: Center(child: Caption(text)));

/// 자리 더 보기. [section]: history(이 자리 이력) · around(주변)
class PlaceMoreScreen extends ConsumerWidget {
  const PlaceMoreScreen({super.key, required this.place, required this.section});

  final PlaceQuery place;
  final String section;

  static const history = 'history';
  static const around = 'around';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final res = ref.watch(compareProvider(place));
    final title = section == history ? '이 자리 이력' : '주변 살펴보기';
    return res.when(
      loading: () => Scaffold(appBar: AppBar(title: Text(title)), body: const Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: FailureView(
          error: e,
          onRetry: () => ref.read(compareProvider(place).notifier).reload(),
          onBack: () => context.canPop() ? context.pop() : context.go(LocscorePaths.home),
        ),
      ),
      data: (p) => _page(context, title: title, subtitle: p.displayName, children: [
        if (section == history) ...[
          if (p.site != null) ...[SiteHistoryCard(site: p.site!), const SizedBox(height: 12)],
          if (p.siteTimeline != null) SiteTimelineCard(timeline: p.siteTimeline!),
          if (p.site == null && p.siteTimeline == null) _empty('이 자리의 이력 정보가 없어요.'),
        ] else ...[
          SectionCard(title: '주변 업종 현황', child: NearbyBizTable(results: p.results, facts: p.facts, foodFacts: p.foodFacts)),
          const SizedBox(height: 12),
          AreaCard(area: p.area, access: p.results.isEmpty ? null : p.results.first.access),
        ],
      ]),
    );
  }
}

/// 업종 더 보기. [section]: flow · size · nearby · site · area · large
class DetailMoreScreen extends ConsumerWidget {
  const DetailMoreScreen({super.key, required this.place, required this.bizCode, required this.section});

  final PlaceQuery place;
  final String bizCode;
  final String section;

  static const flow = 'flow';
  static const size = 'size';
  static const nearby = 'nearby';
  static const site = 'site';
  static const area = 'area';
  static const large = 'large';

  static String titleOf(String section) => switch (section) {
        flow => '주변 같은 업종',
        size => '가게 크기',
        nearby => ScoreTexts.nearbyTitle,
        site => '이 자리 이력',
        large => '대형점포 근처',
        _ => '주변 환경',
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final args = (place: place, bizCode: bizCode);
    final res = ref.watch(detailProvider(args));
    final title = titleOf(section);
    return res.when(
      loading: () => Scaffold(appBar: AppBar(title: Text(title)), body: const Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: FailureView(
          error: e,
          onRetry: () => ref.read(detailProvider(args).notifier).reload(),
          onBack: () => context.canPop() ? context.pop() : context.go(LocscorePaths.home),
        ),
      ),
      data: (s) => _page(context, title: title, subtitle: s.name, children: [
        ...switch (section) {
          flow => [
              if (s.cluster != null) ...[ClusterCard(name: s.name, cluster: s.cluster!), const SizedBox(height: 12)],
              if (s.flow != null) FlowCard(name: s.name, flow: s.flow!),
              if (s.flow == null && s.cluster == null) _empty('같은 업종 정보가 없어요.'),
            ],
          size => [
              SizeSimCard(size: s.size, place: place),
              if (s.base?.bySize != null) ...[
                const SizedBox(height: 12),
                BySizeCard(name: s.name, bySize: s.base!.bySize!, sidoName: s.base?.sidoName),
              ],
            ],
          nearby => [NearbyBetterSection(place: place, bizCode: s.code, bizName: s.name, header: false, cluster: s.cluster)],
          large => [
              s.largeStore == null
                  ? _empty('대형점포 정보가 없어요.')
                  : LargeStoreCard(name: s.name, store: s.largeStore!, here: ref.watch(compareProvider(place)).value?.position),
            ],
          site => [s.site == null ? _empty('이 자리의 이력 정보가 없어요.') : SiteHistoryCard(site: s.site!, showChange: true)],
          _ => [AreaCard(area: s.area, access: s.access)],
        },
      ]),
    );
  }
}
