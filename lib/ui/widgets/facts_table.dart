import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/area_facts.dart';
import '../../domain/entities/biz_score.dart';
import '../../domain/entities/site.dart';
import '../../domain/entities/site_timeline.dart';
import '../../util/format.dart';
import 'section_card.dart';

/// 주변 업종 현황 한 줄(센 숫자, 예측 아님).
typedef NearbyBizRow = ({String name, int active, int opened1y, int closed1y, double? closed3y});

/// 주변 업종 현황 표. 서버는 업종을 두 군데로 나눠 준다:
/// - 점수 있는 업종(음식점·약국·노래연습장): 업종별 결과의 `flow`(반경 500m 같은 업종)
/// - 점수 없는 서비스 업종(헬스장·PC방 …): `facts`(반경 300m)
/// `facts` 만 보이면 건물 1층 고깃집 같은 음식점이 빠져 "실제와 다르다"고 읽히므로 둘을 한 표로 보인다.
/// 반경이 달라 묶음마다 기준을 적는다. 0곳인 업종은 줄을 만들지 않고 이름만 한 줄로.
class NearbyBizTable extends StatelessWidget {
  const NearbyBizTable({super.key, required this.results, this.facts, this.foodFacts, this.site, this.timeline});

  final List<BizScore> results;
  final AreaFacts? facts;

  /// 점수 없는 음식점 업종(`food_facts`, 반경 500m). 옛 서버면 null → 표에 없다는 안내만.
  final AreaFacts? foodFacts;

  /// 같은 자리(지번) 기록. 있으면 표 위에 "이 건물에서 영업 중"을 먼저 보인다 —
  /// 고깃집·기타 음식점처럼 점수가 없어 아래 표에 못 들어가는 가게가 여기서 보인다.
  final Site? site;
  final SiteTimeline? timeline;

  /// 최근 기록에서 개업 뒤 같은 업종 폐업이 없는 것(= 아직 영업 중으로 보이는 가게). 최근 것부터.
  static List<TimelineEvent> stillOpen(SiteTimeline? t) {
    if (t == null) return const [];
    final closes = <String, int>{};
    final out = <TimelineEvent>[];
    for (final e in t.events) {
      // events 는 최근 것부터: 폐업을 먼저 만나고, 그 앞선 개업 하나와 짝을 지운다.
      if (!e.isOpen) {
        closes[e.bizName] = (closes[e.bizName] ?? 0) + 1;
      } else if ((closes[e.bizName] ?? 0) > 0) {
        closes[e.bizName] = closes[e.bizName]! - 1;
      } else {
        out.add(e);
      }
    }
    return out;
  }

  /// 점수 있는 업종(많은 순).
  static List<NearbyBizRow> scored(List<BizScore> results) => [
        for (final r in results)
          if (r.flow != null)
            (
              name: r.name,
              active: r.flow!.activeNow,
              opened1y: r.flow!.years.isEmpty ? 0 : r.flow!.years.last.opened,
              closed1y: r.flow!.years.isEmpty ? 0 : r.flow!.years.last.closed,
              closed3y: r.base?.national.closed3y,
            ),
      ]..sort((a, b) => b.active.compareTo(a.active));

  static List<NearbyBizRow> services(AreaFacts? facts) => [
        if (facts != null && facts.available)
          for (final i in facts.items)
            (name: i.name, active: i.nActive, opened1y: i.opened1y, closed1y: i.closed1y, closed3y: i.base?.national.closed3y),
      ]..sort((a, b) => b.active.compareTo(a.active));

  /// 가장 많은 업종 한 개("한식 76곳"). 없으면 null.
  static String? top(List<BizScore> results, AreaFacts? facts) {
    final all = [...scored(results), ...services(facts)].where((r) => r.active > 0).toList();
    if (all.isEmpty) return null;
    final t = all.reduce((a, b) => b.active > a.active ? b : a);
    return '${t.name} ${thousands(t.active)}곳';
  }

  @override
  Widget build(BuildContext context) {
    final a = scored(results), b = services(facts), f = services(foodFacts);
    final total = foodFacts != null && foodFacts!.available ? foodFacts!.total : null;
    final here = site != null && site!.found ? (site!.activeNow ?? 0) : 0;
    final open = stillOpen(timeline);
    if (a.isEmpty && b.isEmpty && f.isEmpty && here == 0) {
      return Caption(facts != null && !facts!.available ? '이 위치는 주변 현황 정보가 없어요(집계 범위 밖). 0곳이라는 뜻은 아니에요.' : '주변 업종 정보가 없어요.');
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (here > 0) ...[
        // 업종 이름: 서버가 준 값이 먼저. 없으면 기록에서 어림하되, 곳수와 맞아떨어질 때만 보인다
        // (5년보다 오래된 가게의 폐업이 섞이면 짝이 어긋나 틀린 업종을 말하게 된다 — 동탄대로 646-2 실제 응답에서 확인).
        _Here(
          count: here,
          text: (site!.activeBiz?.isNotEmpty ?? false) ? site!.activeBiz : (open.length == here ? open.map((e) => '${e.bizName}(${e.ym} 개업)').join(' · ') : null),
        ),
        const SizedBox(height: 14),
      ],
      if (total != null) ...[
        Row(children: [
          Expanded(child: Text('주변 음식점 전체', style: Theme.of(context).textTheme.labelLarge)),
          Caption('반경 ${foodFacts!.radiusM ?? 500}m  '),
          Text('${thousands(total.nActive)}곳', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 12),
      ],
      if (a.isNotEmpty) _Group(title: '음식점·약국·노래연습장', scope: '반경 500m', rows: a, head: true),
      if (a.isNotEmpty && f.isNotEmpty) const SizedBox(height: 14),
      if (f.isNotEmpty) _Group(title: '점수 없는 음식점 업종', scope: '반경 ${foodFacts?.radiusM ?? 500}m', rows: f, head: a.isEmpty),
      if ((a.isNotEmpty || f.isNotEmpty) && b.isNotEmpty) const SizedBox(height: 14),
      if (b.isNotEmpty) _Group(title: '그 밖의 서비스 업종', scope: '반경 ${facts?.radiusM ?? '?'}m', rows: b, head: a.isEmpty && f.isEmpty),
      if (facts != null && !facts!.available) ...[
        const SizedBox(height: 8),
        const Caption('서비스 업종은 이 위치의 집계가 없어요(0곳이라는 뜻은 아니에요).'),
      ],
      const SizedBox(height: 10),
      const Caption('인허가 기준 실제 집계 · + 개업 · − 폐업(최근 1년) · 3년 폐업률은 전국 평균'),
      if (foodFacts != null && !foodFacts!.available) const Caption('점수 없는 음식점 업종은 이 위치의 집계가 없어요(0곳이라는 뜻은 아니에요).'),
      if (a.isNotEmpty && foodFacts == null) const Caption('고깃집·횟집·제과점·기타 음식점처럼 점수를 매기지 않는 업종은 표에 없어요.'),
    ]);
  }
}

/// 이 건물(같은 지번)에서 지금 영업 중인 음식점.
class _Here extends StatelessWidget {
  const _Here({required this.count, this.text});

  final int count;
  final String? text;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(color: AppTheme.brandSoft, borderRadius: BorderRadius.circular(10)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('이 건물에서 영업 중인 음식점', style: t.labelLarge)),
          Text('${thousands(count)}곳', style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: AppTheme.seed)),
        ]),
        if (text != null) ...[
          const SizedBox(height: 4),
          Text(text!, style: t.bodySmall),
        ],
        const SizedBox(height: 2),
        const Caption('같은 지번 기준 · 아래 표와 따로 센 값'),
      ]),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.scope, required this.rows, required this.head});

  final String title, scope;
  final List<NearbyBizRow> rows;
  final bool head;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final hs = t.labelSmall?.copyWith(color: AppTheme.ink3);
    final num = t.bodyMedium?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    final shown = rows.where((r) => r.active > 0 || r.opened1y > 0 || r.closed1y > 0).toList();
    final zero = rows.where((r) => !shown.contains(r)).map((r) => r.name).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(title, style: t.labelLarge),
        const SizedBox(width: 6),
        Caption(scope),
      ]),
      const SizedBox(height: 4),
      if (shown.isNotEmpty)
        Table(
          columnWidths: const {0: FlexColumnWidth(2.4), 1: FlexColumnWidth(1.1), 2: FlexColumnWidth(1.5), 3: FlexColumnWidth(1.3)},
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            if (head)
              TableRow(children: [
                Text('업종', style: hs),
                Text('영업 중', style: hs, textAlign: TextAlign.end),
                Text('1년 개업·폐업', style: hs, textAlign: TextAlign.end),
                Text('3년 폐업률', style: hs, textAlign: TextAlign.end),
              ]),
            for (final r in shown)
              TableRow(
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppTheme.line, width: 0.6))),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Text(r.name, style: t.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  Text('${thousands(r.active)}곳', textAlign: TextAlign.end, style: num?.copyWith(fontWeight: FontWeight.w700)),
                  if (r.opened1y == 0 && r.closed1y == 0)
                    Text('변동 없음', textAlign: TextAlign.end, style: t.bodySmall)
                  else
                    Text.rich(
                      TextSpan(children: [
                        if (r.opened1y > 0) TextSpan(text: '+${thousands(r.opened1y)}', style: const TextStyle(color: AppTheme.good)),
                        if (r.opened1y > 0 && r.closed1y > 0) const TextSpan(text: '  '),
                        if (r.closed1y > 0) TextSpan(text: '−${thousands(r.closed1y)}', style: const TextStyle(color: AppTheme.bad)),
                      ]),
                      textAlign: TextAlign.end,
                      style: num?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  Text(r.closed3y == null ? '–' : pct(r.closed3y!), textAlign: TextAlign.end, style: num),
                ],
              ),
          ],
        ),
      if (zero.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Caption('0곳: ${zero.join(' · ')}')),
    ]);
  }
}
