import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/large_store.dart';
import '../../presentation/common/score_texts.dart';
import '../../util/format.dart';
import '../../util/lat_lng.dart';
import '../map/place_map.dart';
import 'section_card.dart';

/// "대형점포 가까움" / 같은 건물이면 "대형점포 건물 안" 주의 배지(노랑). [LargeStore.caution] 일 때만 쓴다.
class LargeStoreBadge extends StatelessWidget {
  const LargeStoreBadge({super.key, this.inBuilding = false});

  final bool inBuilding;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: AppTheme.warnSoft, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.local_mall_outlined, size: 14, color: AppTheme.warn),
          const SizedBox(width: 4),
          Text(inBuilding ? '대형점포 건물 안' : '대형점포 가까움',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppTheme.warn, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// 자리 화면 머리의 사실 한 줄: "대형점포 건물 안 · 이마트 은평점" / "대형점포 255m · 롯데백화점 노원점".
/// 같은 건물이거나, 어느 업종에서든 '가까운 편'일 때만 그린다. 판정이 아니라 사실이라 중립 색.
class LargeStorePlaceChip extends StatelessWidget {
  const LargeStorePlaceChip({super.key, required this.stores});

  /// 이 자리 업종별 대형점포 정보(가장 가까운 점포·같은 건물은 업종과 무관하게 같다).
  final Iterable<LargeStore?> stores;

  static String? textFor(Iterable<LargeStore?> stores) {
    final all = stores.whereType<LargeStore>();
    final same = all.where((l) => l.sameBuilding != null).firstOrNull?.sameBuilding;
    if (same != null && !same.estimated) return '대형점포 건물 안 · ${same.name}';
    if (same != null) return '대형점포 건물 안일 수 있음 · ${same.name}';
    final near = all.where((l) => l.position == '가까운 편' && l.nearest != null).firstOrNull;
    return near == null ? null : '대형점포 ${ScoreTexts.largeDistance(near)} · ${near.nearest!.name}';
  }

  @override
  Widget build(BuildContext context) {
    final text = textFor(stores);
    if (text == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
      decoration: BoxDecoration(color: AppTheme.neutralSoft, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.local_mall_outlined, size: 16, color: AppTheme.ink2),
        const SizedBox(width: 6),
        Flexible(
          child: Text(text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppTheme.ink2, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

/// 대형점포 근처(7-4): 가장 가까운 대규모점포 + 업종 판정 + 구간별 폐업률. 점수에 더하지 않는 참고.
class LargeStoreCard extends StatelessWidget {
  const LargeStoreCard({super.key, required this.name, required this.store, this.here});

  final String name;
  final LargeStore store;

  /// 조회한 자리(지도에 함께 표시).
  final LatLng? here;

  static double _zoomFor(double m) => m < 300 ? 16 : (m < 700 ? 15 : (m < 1500 ? 14 : 13));

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final l = store;
    final n = l.nearest;
    final head = ScoreTexts.largeHeadline(name, l);
    final worse = l.verdict == LargeStoreVerdict.worse;
    final max = l.bands.map((b) => b.closed3y).fold<double>(0.01, (a, b) => a > b ? a : b);
    final storePos = n?.lat == null || n?.lon == null ? null : LatLng(n!.lat!, n.lon!);

    final sb = l.sameBuilding;
    final accent = l.caution ? AppTheme.warn : AppTheme.seed;

    Widget chip(double pp, bool bad) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(color: bad ? AppTheme.warnSoft : AppTheme.neutralSoft, borderRadius: BorderRadius.circular(999)),
          child: Text('폐업률 ${signedPp(pp)}',
              style: t.labelMedium?.copyWith(color: bad ? AppTheme.warn : AppTheme.ink2, fontWeight: FontWeight.w800)),
        );

    Widget storeRow(String title, String? kind, double? areaM2, {String? trailing}) =>
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: accent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(11)),
            child: Icon(Icons.local_mall_outlined, size: 21, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: t.titleMedium),
              if (kind != null || areaM2 != null)
                Caption([?kind, if (areaM2 != null) '매장 ${thousands(areaM2.round())}㎡'].join(' · ')),
            ]),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), Text(trailing, style: t.headlineSmall)],
        ]);

    Widget map(LatLng center, List<MapPin> pins, double zoom, String legend) =>
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            child: SizedBox(height: 180, child: PlaceMap(center: center, marker: here, pins: pins, zoom: zoom, onTap: (_) {})),
          ),
          const SizedBox(height: 4),
          Caption(legend),
        ]);

    // 거리 구간별 판정(가까우면 불리 +x%p). 같은 건물이면 접어서 보인다.
    List<Widget> distanceVerdict() => [
          if (head == null) ...[
            Text(ScoreTexts.largeUnclear(name), style: sb == null ? t.titleMedium : t.titleSmall),
            const SizedBox(height: 4),
            Text('이 업종은 대형점포가 가깝든 멀든 3년 폐업률이 비슷했어요.', style: t.bodyMedium?.copyWith(color: AppTheme.ink2)),
          ] else ...[
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: Text(head, style: sb == null ? t.titleMedium : t.titleSmall)),
              if (l.diffPp != null) ...[const SizedBox(width: 10), chip(l.diffPp!, worse)],
            ]),
            if (l.position != null && sb == null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                    color: l.caution ? AppTheme.warnSoft : AppTheme.brandSoft, borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
                child: Row(children: [
                  Icon(Icons.place_rounded, size: 16, color: accent),
                  const SizedBox(width: 6),
                  Expanded(child: Text('이 자리: 대형점포에서 ${l.position}', style: t.labelLarge?.copyWith(color: accent))),
                ]),
              ),
            ],
            const SizedBox(height: 14),
            const Caption('개업 당시 가장 가까운 대규모점포까지 거리별 · 3년 안 폐업률'),
            const SizedBox(height: 6),
            for (var i = 0; i < l.bands.length; i++)
              RateBarRow(
                label: l.bands[i].band,
                value: l.bands[i].closed3y,
                max: max,
                text: pct(l.bands[i].closed3y),
                // 같은 건물이면 점포 좌표까지 거리가 실제와 달라 이 자리 구간을 강조하지 않는다.
                strong: sb == null && i == l.bandIndex,
              ),
          ],
        ];

    Widget fold(String title, List<Widget> children) => Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            childrenPadding: const EdgeInsets.only(bottom: 8),
            dense: true,
            shape: const Border(),
            collapsedShape: const Border(),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            expandedAlignment: Alignment.centerLeft,
            title: Caption(title),
            children: children,
          ),
        );

    final e = sb?.shownEffect;
    final sameHead = sb == null ? null : ScoreTexts.sameBuildingHeadline(name, sb);
    final sameMax = e == null ? 0.01 : [e.closedSame ?? 0.0, e.closedNear ?? 0.0, 0.01].reduce((a, b) => a > b ? a : b);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (sb != null) ...[
            Text(sb.estimated ? '이 건물 안일 수 있는 대규모점포' : '이 건물 안의 대규모점포', style: t.labelMedium?.copyWith(color: AppTheme.ink3)),
            const SizedBox(height: 6),
            storeRow(sb.name, sb.kind, sb.areaM2),
            if (l.nWithin1km != null) ...[
              const SizedBox(height: 10),
              Text('이 자리 반경 1km 안 대규모점포 ${l.nWithin1km}곳', style: t.bodyMedium?.copyWith(color: AppTheme.ink2)),
            ],
            if (here != null) map(here!, [MapPin(here!, '대')], 16, '대 = 이 자리(대규모점포 건물 안)'),
            if (sb.estimated) ...[
              const SizedBox(height: 6),
              Caption('주소나 건물 외곽선으로는 확인되지 않았어요. 점포 넓이로 어림한 범위(점포에서 ${distance(sb.distanceM ?? 0)}) 안이라 '
                  '같은 건물일 수 있다고 본 것이고, 바로 옆 건물일 수도 있어요.'),
            ]
          ] else ...[
            Text('가장 가까운 대규모점포', style: t.labelMedium?.copyWith(color: AppTheme.ink3)),
            const SizedBox(height: 6),
            if (n == null)
              Text('근처에서 찾지 못했어요', style: t.titleMedium)
            else ...[
              storeRow(n.name, n.kind, n.areaM2, trailing: ScoreTexts.largeDistance(l)),
              if (l.nWithin1km != null) ...[
                const SizedBox(height: 10),
                Text('이 자리 반경 1km 안 대규모점포 ${l.nWithin1km}곳', style: t.bodyMedium?.copyWith(color: AppTheme.ink2)),
              ],
              if (storePos != null && here != null)
                map(LatLng((here!.lat + storePos.lat) / 2, (here!.lon + storePos.lon) / 2), [MapPin(storePos, '대')],
                    _zoomFor(n.centerDistanceM ?? n.distanceM), '핀 = 이 자리 · 대 = 대규모점포'),
            ],
          ],
          const SizedBox(height: 6),
          const Caption('인허가상 사업장명이라 실제 간판과 다를 수 있어요. 휴업 중인 곳은 제외돼요.'),
        ]),
      ),
      const SizedBox(height: 12),
      SectionCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (sb == null)
            ...distanceVerdict()
          else ...[
            if (sameHead == null)
              Text(ScoreTexts.sameBuildingNoEffect(name, sb), style: t.titleMedium)
            else ...[
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text(sameHead, style: t.titleMedium)),
                if (e?.diffPp != null) ...[const SizedBox(width: 10), chip(e!.diffPp!, sb.caution)],
              ]),
              const SizedBox(height: 14),
              Caption('$name 3년 안 폐업률 · 주변 300m 안 다른 건물과 비교'),
              const SizedBox(height: 6),
              if (e?.closedSame != null)
                RateBarRow(label: '같은 건물 안', value: e!.closedSame!, max: sameMax, text: pct(e.closedSame!), strong: true),
              if (e?.closedNear != null)
                RateBarRow(label: '주변 다른 건물', value: e!.closedNear!, max: sameMax, text: pct(e.closedNear!)),
            ],
            const SizedBox(height: 4),
            fold('대형점포와의 거리별로 보기', distanceVerdict()),
          ],
          const SizedBox(height: 10),
          InfoCallout(child: Text(sb == null ? ScoreTexts.largeCaveat : '${ScoreTexts.largeCaveat} ${ScoreTexts.sameBuildingCaveat}')),
          if (l.basis.isNotEmpty || (sb?.basis.isNotEmpty ?? false) || (n != null && ScoreTexts.largeDistanceNote(n) != null))
            fold('자료 근거', [
              if (n != null && sb == null && ScoreTexts.largeDistanceNote(n) != null) Caption(ScoreTexts.largeDistanceNote(n)!),
              if (sb != null && sb.basis.isNotEmpty) Caption('같은 건물: ${sb.basis}'),
              if (l.basis.isNotEmpty) Caption(sb == null ? l.basis : '거리별: ${l.basis}'),
            ]),
        ]),
      ),
    ]);
  }
}
