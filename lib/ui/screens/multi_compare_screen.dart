import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error/failure.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/biz_score.dart';
import '../../domain/entities/place_comparison.dart';
import '../../presentation/common/score_texts.dart';
import '../../presentation/multi/multi_compare_notifier.dart';
import '../../presentation/search/search_notifier.dart';
import '../../util/format.dart';
import '../../util/lat_lng.dart';
import '../map/place_map.dart';
import '../router.dart';
import '../widgets/data_notice.dart';
import '../widgets/area_input.dart';
import '../widgets/delta_chip.dart';
import '../widgets/evidence_ui.dart';
import '../widgets/failure_view.dart';
import '../widgets/map_sheet.dart';
import '../widgets/place_actions.dart';
import '../map/layer_style.dart';
import '../widgets/place_number.dart';
import '../widgets/place_photo.dart';
import '../widgets/prob_bar.dart';
import '../widgets/section_card.dart';

/// 여러 곳 비교: 고른 자리들만 나란히. 업종을 고르면 그 업종에서 자리 순위.
class MultiCompareScreen extends ConsumerStatefulWidget {
  const MultiCompareScreen({super.key, required this.args, this.initialBiz});

  final MultiArgs args;
  final String? initialBiz;

  @override
  ConsumerState<MultiCompareScreen> createState() => _MultiCompareScreenState();
}

class _MultiCompareScreenState extends ConsumerState<MultiCompareScreen> {
  /// null = 업종별 요약 요약.
  /// 주소창에 업종이 없으면 내 업종부터.
  late String? _biz = widget.initialBiz ?? ref.read(searchProvider).bizCode;

  @override
  Widget build(BuildContext context) {
    final res = ref.watch(multiCompareProvider(widget.args));
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final title = '${widget.args.queries.length}곳 비교';
    void reload() => ref.read(multiCompareProvider(widget.args).notifier).reload();
    final c = res.value;
    // 좁은 화면: 지도가 화면 전체(번호 핀), 비교 결과는 끌어올리는 창.
    if (c != null && c.succeeded.isNotEmpty && !wide) {
      final pins = _MapCard.pinsOf(c);
      final zoom = _MapCard.zoomFor(pins);
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          body: MapSheet(
            title: title,
            mapBuilder: (context, h, top) =>
                PlaceMap(center: _MapCard.centerOf(pins), focusY: MapSheet.focusY(height: h, top: top), pins: pins, zoom: zoom, onTap: (_) {}),
            children: _content(c, reload),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: res.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => FailureView(error: e, onRetry: reload),
        data: (c) {
          if (c.succeeded.isEmpty) {
            return FailureView(
              error: c.places.first.error ?? const UnknownFailure(),
              onRetry: reload,
              onBack: () => context.canPop() ? context.pop() : context.go(LocscorePaths.home),
            );
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 32), children: [
                _MapCard(c: c),
                const SizedBox(height: 12),
                ..._content(c, reload),
              ]),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _content(PlaceComparison c, VoidCallback reload) {
    final biz = c.bizTypes.any((b) => b.code == _biz) ? _biz : null;
    return [
      _Places(c: c, onRetry: reload),
      SectionHeader(
        biz == null ? '업종별 가장 유리한 자리' : '${c.bizTypes.firstWhere((b) => b.code == biz).name} 자리 순위',
        subtitle: biz == null ? '업종을 누르면 자리별 순위' : '3년 생존 확률이 높은 순 · 누르면 상세',
        trailing: const AreaChip(compact: true),
      ),
      _BizChips(c: c, selected: biz, onSelected: (b) => setState(() => _biz = b)),
      const SizedBox(height: 10),
      if (biz == null) _Summary(c: c, onPick: (b) => setState(() => _biz = b)) else _Ranking(c: c, biz: biz),
      const SizedBox(height: 8),
      const DataNotice(),
    ];
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({required this.c});

  final PlaceComparison c;

  static List<MapPin> pinsOf(PlaceComparison c) => [for (final p in c.succeeded) MapPin(p.position!, '${p.index}')];

  static LatLng centerOf(List<MapPin> pins) => LatLng(
        pins.map((p) => p.position.lat).reduce((a, b) => a + b) / pins.length,
        pins.map((p) => p.position.lon).reduce((a, b) => a + b) / pins.length,
      );

  @override
  Widget build(BuildContext context) {
    final pins = pinsOf(c);
    // 넓은 화면: 화면 높이의 1/3쯤.
    final h = (MediaQuery.sizeOf(context).height * 0.34).clamp(220.0, 360.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: SizedBox(
        height: h,
        child: PlaceMap(center: centerOf(pins), pins: pins, zoom: zoomFor(pins), onTap: (_) {}),
      ),
    );
  }

  /// 핀이 모두 보이게 대략 맞춘 확대 수준.
  static double zoomFor(List<MapPin> pins) {
    if (pins.length < 2) return 15;
    final lats = pins.map((p) => p.position.lat);
    final lons = pins.map((p) => p.position.lon);
    final span = [
      lats.reduce((a, b) => a > b ? a : b) - lats.reduce((a, b) => a < b ? a : b),
      lons.reduce((a, b) => a > b ? a : b) - lons.reduce((a, b) => a < b ? a : b),
    ].reduce((a, b) => a > b ? a : b);
    if (span < 0.005) return 15;
    if (span < 0.01) return 14;
    if (span < 0.03) return 13;
    if (span < 0.06) return 12;
    if (span < 0.15) return 11;
    if (span < 0.4) return 10;
    if (span < 1) return 9;
    return 7;
  }
}

/// 비교하는 자리: 한 자리 한 줄(번호 · 사진 · 이름). 누르면 그 자리의 모든 업종.
class _Places extends StatelessWidget {
  const _Places({required this.c, required this.onRetry});

  final PlaceComparison c;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final failed = c.places.any((p) => !p.ok);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        for (final p in c.places) ...[
          if (p.index > 1) const Divider(indent: 52),
          InkWell(
            onTap: () => context.push(compareLocation(p.query)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 0, 0),
              child: Row(children: [
                PlaceNumber(p.index, size: 22),
                const SizedBox(width: 12),
                PlaceThumb(placeKey: p.query.key, size: 30, gap: 8),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall),
                    if (!p.ok)
                      Text(p.error is Failure ? (p.error as Failure).message : '결과를 불러오지 못했어요',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12))
                    else if (p.result!.deliveryZone?.inside ?? false)
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.delivery_dining_rounded, size: 14, color: LayerStyle.deliveryColor),
                        const SizedBox(width: 3),
                        Text('배달 많은 상권', style: t.labelSmall?.copyWith(color: const Color(0xFFC2410C))),
                      ])
                    else if (p.result!.regionLabel != null && !p.name.contains(p.result!.sgg ?? '\u0000'))
                      Caption(p.result!.regionLabel!, maxLines: 1),
                  ]),
                ),
                if (p.ok)
                  Theme(
                    data: Theme.of(context).copyWith(visualDensity: VisualDensity.compact),
                    child: FavoriteButton(query: p.query, name: p.name, position: p.position, region: p.result!.regionLabel),
                  )
                else
                  const SizedBox(height: 40),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.ink3, size: 20),
                const SizedBox(width: 6),
              ]),
            ),
          ),
        ],
        if (failed) Align(alignment: Alignment.centerRight, child: TextButton(onPressed: onRetry, child: const Text('다시 시도'))),
      ]),
    );
  }
}

class _BizChips extends StatelessWidget {
  const _BizChips({required this.c, required this.selected, required this.onSelected});

  final PlaceComparison c;
  final String? selected;
  final void Function(String?) onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          ChoiceChip(label: const Text('업종별 요약'), selected: selected == null, onSelected: (_) => onSelected(null)),
          for (final b in c.bizTypes)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: ChoiceChip(label: Text(b.name), selected: selected == b.code, onSelected: (_) => onSelected(b.code)),
            ),
        ]),
      );
}

/// 업종마다 가장 나은 자리(번호) · 그 자리의 3년 생존 · 꼴찌 자리와의 차이. 처음엔 [_first]줄만.
class _Summary extends StatefulWidget {
  const _Summary({required this.c, required this.onPick});

  final PlaceComparison c;
  final void Function(String) onPick;

  @override
  State<_Summary> createState() => _SummaryState();
}

class _SummaryState extends State<_Summary> {
  static const _first = 3;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = widget.c;
    final rows = c.bestPerBiz;
    final foldable = rows.length > _first + 1;
    final shown = foldable && !_all ? _first : rows.length;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        for (var i = 0; i < shown; i++) ...[
          if (i > 0) const Divider(indent: AppTheme.pad, endIndent: AppTheme.pad),
          InkWell(
            onTap: () => widget.onPick(rows[i].code),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppTheme.pad, 10, 12, 10),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(rows[i].name, style: t.titleSmall),
                    if (rows[i].count > 1) ...[
                      const SizedBox(height: 2),
                      Caption(_gap(c, rows[i].code) < PlaceComparison.similarPp
                          ? '자리 간 차이가 거의 없어요'
                          : '자리 간 차이 ${_gap(c, rows[i].code).toStringAsFixed(1)}%p'),
                    ],
                  ]),
                ),
                PlaceNumber(rows[i].best.place.index, size: 22),
                const SizedBox(width: 8),
                SizedBox(
                  width: 48,
                  child: Text(pct(rows[i].best.score.pSurvive3y), textAlign: TextAlign.right, style: t.titleMedium),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.ink3),
              ]),
            ),
          ),
        ],
        if (foldable) ...[
          const Divider(indent: AppTheme.pad, endIndent: AppTheme.pad),
          InkWell(
            onTap: () => setState(() => _all = !_all),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(_all ? '접기' : '나머지 ${rows.length - _first}개 업종 보기', style: t.labelLarge?.copyWith(color: AppTheme.seed)),
                Icon(_all ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppTheme.seed, size: 20),
              ]),
            ),
          ),
        ],
      ]),
    );
  }

  static double _gap(PlaceComparison c, String code) {
    final r = c.rankFor(code);
    return (r.first.score.pSurvive3y - r.last.score.pSurvive3y) * 100;
  }
}

/// 한 업종에서 자리 순위.
class _Ranking extends StatelessWidget {
  const _Ranking({required this.c, required this.biz});

  final PlaceComparison c;
  final String biz;

  @override
  Widget build(BuildContext context) {
    final rows = c.rankFor(biz);
    final missing = c.succeeded.where((p) => p.result!.byCode(biz) == null).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final r in rows) ...[
        _RankCard(r: r, best: rows.first),
        const SizedBox(height: 8),
      ],
      if (rows.length > 1 && rows.skip(1).any((r) => PlaceComparison.similar(r.score.pSurvive3y, rows.first.score.pSurvive3y)))
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 0, 4, 4),
          child: Caption('2%p 이내 차이는 비슷한 수준으로 봐요. 현장을 직접 확인하고 결정하세요.'),
        ),
      if (missing.isNotEmpty) Caption('점수가 없는 자리: ${missing.map((p) => '${p.index}번').join(', ')}'),
    ]);
  }
}

class _RankCard extends StatelessWidget {
  const _RankCard({required this.r, required this.best});

  final PlaceRank r;
  final PlaceRank best;

  static const _medal = [Color(0xFFF5B400), Color(0xFFA7B0BA), Color(0xFFC98B4E)];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = r.score;
    final first = r.rank == 1;
    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: first ? const BorderSide(color: AppTheme.seed, width: 1.5) : BorderSide.none,
      ),
      child: InkWell(
        onTap: () => context.push(detailLocation(r.place.query, s.code)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppTheme.pad, 10, 12, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: r.rank <= 3 ? _medal[r.rank - 1] : AppTheme.neutralSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text('${r.rank}위',
                    style: t.labelMedium?.copyWith(color: r.rank <= 3 ? Colors.white : AppTheme.ink2, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 10),
              PlaceNumber(r.place.index, size: 22),
              const SizedBox(width: 8),
              PlaceThumb(placeKey: r.place.query.key, size: 32, gap: 8),
              Expanded(child: Text(r.place.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.titleSmall)),
              const Icon(Icons.chevron_right_rounded, color: AppTheme.ink3),
            ]),
            const SizedBox(height: 4),
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(pct(s.pSurvive3y), style: t.headlineSmall?.copyWith(color: first ? AppTheme.seed : AppTheme.ink)),
              const SizedBox(width: 6),
              Expanded(child: Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('3년 생존', style: t.bodySmall))),
              if (r.rank > 1)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: PlaceComparison.similar(s.pSurvive3y, best.score.pSurvive3y)
                      ? Text('1위와 비슷한 수준', style: t.labelMedium?.copyWith(color: AppTheme.ink2, fontWeight: FontWeight.w700))
                      : Row(mainAxisSize: MainAxisSize.min, children: [
                          const Caption('1위보다 '),
                          SignedPpText((s.pSurvive3y - best.score.pSurvive3y) * 100, style: t.bodySmall),
                        ]),
                ),
            ]),
            const SizedBox(height: 6),
            ProbBar(p: s.pSurvive3y, typical: s.typicalP, height: 6),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
              DeltaChip(s.vsTypicalPp, vsAverage: true),
              if (_largeText(s) case final txt?) _LargeCell(text: txt, caution: s.largeStore!.caution),
              if (s.weakEvidence) const EvidenceBadge(),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// "대형점포 255m". 판정이 '차이 뚜렷하지 않음'인 업종이면 칸을 비운다(7-4).
String? _largeText(BizScore s) {
  final l = s.largeStore;
  if (l == null) return null;
  if (l.inBuilding) return '대형점포 건물 안'; // 넓이로 추정한 것은 거리로 보인다
  if (!l.hasVerdict || l.nearest == null) return null;
  return '대형점포 ${ScoreTexts.largeDistance(l)}';
}

class _LargeCell extends StatelessWidget {
  const _LargeCell({required this.text, required this.caution});

  final String text;
  final bool caution;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: caution ? AppTheme.warnSoft : AppTheme.neutralSoft, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.local_mall_outlined, size: 13, color: caution ? AppTheme.warn : AppTheme.ink3),
          const SizedBox(width: 3),
          Text(text,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: caution ? AppTheme.warn : AppTheme.ink2, fontWeight: FontWeight.w700)),
        ]),
      );
}
