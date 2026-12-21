import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/area_profile.dart';
import '../../presentation/common/score_texts.dart';
import '../../util/format.dart';
import 'section_card.dart';

/// 주변 성격(참고, 점수에 더하지 않음)을 눌러서 펼치는 줄로: 건물 용도·거주 인구는 가장 큰 비율을 값으로 보이고
/// 누르면 나머지가 그 자리에서 펼쳐진다. 교통·주차·코로나는 값만 있는 줄. 하위 화면으로 들어가지 않는다.
class AreaCard extends StatelessWidget {
  const AreaCard({super.key, this.area, this.access});

  final AreaProfile? area;
  final Access? access;

  /// 가장 큰 비율 한 개: "주거 62%". 없으면 null.
  static String? topShare(Map<String, double> shares) {
    if (shares.isEmpty) return null;
    final top = shares.entries.reduce((a, b) => b.value > a.value ? b : a);
    return top.value <= 0 ? null : '${top.key} ${(top.value * 100).round()}%';
  }

  /// [ExpandTileGroup] 에 넣을 줄들. 자리 화면은 이력·업종 현황 줄과 한 카드로 묶는다.
  static List<Widget> tiles({AreaProfile? area, Access? access}) {
    final a = area;
    final covid = a?.covid != null && a!.covid!.level != 0 ? a.covid : null;
    final ages = a?.age?.shares ?? const <String, double>{};
    final ageMax = ages.values.fold<double>(0, (m, v) => v > m ? v : m);
    return [
      if (a?.landuse != null)
        ExpandTile(
          icon: Icons.apartment_rounded,
          title: '건물 용도',
          summary: a!.landuse!.label,
          value: topShare(a.landuse!.shares),
          builder: (_) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Scope(radius: ScoreTexts.radiusOf(a.landuse!.basis), what: '건물 면적'),
              ShareBar(shares: a.landuse!.shares),
              const SizedBox(height: 8),
              Caption(a.landuse!.basis),
            ]),
          ),
        ),
      if (ages.isNotEmpty)
        ExpandTile(
          icon: Icons.groups_2_outlined,
          title: '거주 인구',
          value: topShare(ages),
          builder: (_) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _Scope(radius: ScoreTexts.radiusOf(a?.age?.basis), what: '거주 인구'),
              for (final e in ages.entries)
                RateBarRow(label: e.key, value: e.value, max: ageMax, text: pct(e.value), strong: e.value == ageMax),
              if (a?.age?.basis.isNotEmpty ?? false) ...[const SizedBox(height: 8), Caption(a!.age!.basis)],
            ]),
          ),
        ),
      if (access?.transit != null)
        ExpandTile(icon: Icons.directions_subway_rounded, title: '대중교통', value: access!.transit!.label, valueColor: _color(access.transit!.level)),
      if (access?.parking != null)
        ExpandTile(icon: Icons.local_parking_rounded, title: '주차', value: access!.parking!.label, valueColor: _color(access.parking!.level)),
      if (covid != null)
        ExpandTile(
          icon: Icons.coronavirus_outlined,
          title: '코로나 시기 폐업',
          summary: [ScoreTexts.radiusOf(covid.basis), ScoreTexts.covidRatio(covid.ratio)].whereType<String>().join(' · '),
          value: covid.label == '비슷' ? '평소 수준' : covid.label,
          // 1 덜 닫음(좋음) · 2 비슷 · 3 더 닫음(나쁨) — 교통과 방향이 반대
          valueColor: _color(4 - covid.level),
        ),
    ];
  }

  /// 3 좋음 · 2 보통 · 1 나쁨
  static Color _color(int level) => level >= 3 ? AppTheme.good : (level <= 1 ? AppTheme.bad : const Color(0xFFB45309));

  @override
  Widget build(BuildContext context) {
    final rows = tiles(area: area, access: access);
    if (rows.isEmpty) return const SectionCard(title: '주변 환경', child: Caption('정보 없음'));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ExpandTileGroup(tiles: rows),
      const Padding(padding: EdgeInsets.fromLTRB(4, 8, 4, 0), child: Caption('참고용이에요. 점수에는 반영하지 않았어요.')),
    ]);
  }
}

/// "📍 이 자리 반경 500m · 건물 면적 기준"
class _Scope extends StatelessWidget {
  const _Scope({required this.radius, required this.what});

  final String? radius;
  final String what;

  @override
  Widget build(BuildContext context) {
    if (radius == null) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        const Icon(Icons.adjust_rounded, size: 15, color: AppTheme.ink2),
        const SizedBox(width: 5),
        Flexible(
          child: Text.rich(
            TextSpan(children: [
              const TextSpan(text: '이 자리 '),
              TextSpan(text: radius, style: const TextStyle(color: AppTheme.ink, fontWeight: FontWeight.w700)),
              TextSpan(text: ' 안 $what 기준'),
            ]),
            style: t.bodySmall?.copyWith(color: AppTheme.ink2),
          ),
        ),
      ]),
    );
  }
}
