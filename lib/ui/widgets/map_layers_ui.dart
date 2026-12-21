import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/map_layer.dart';
import '../../presentation/common/score_texts.dart';
import '../../presentation/map/map_layers_notifier.dart';
import '../../presentation/search/search_notifier.dart';
import '../../util/format.dart';
import '../map/layer_style.dart';
import 'delta_chip.dart';
import 'section_card.dart';

/// 지도 오른쪽 위 "레이어" 버튼(켜진 수 배지).
class LayerButton extends ConsumerWidget {
  const LayerButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.watch(layerFilterProvider.select((f) => f.enabled.length));
    return Material(
      color: Colors.white,
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showLayerFilterSheet(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Badge.count(
              count: n,
              isLabelVisible: n > 0,
              backgroundColor: AppTheme.seed,
              child: const Icon(Icons.layers_rounded, size: 20, color: AppTheme.ink),
            ),
            const SizedBox(width: 8),
            Text('레이어', style: Theme.of(context).textTheme.labelLarge),
          ]),
        ),
      ),
    );
  }
}

/// 지도 왼쪽 위: 켜진 레이어와 지금 상태(받는 중·업종을 고르세요·넓게 보세요).
class LayerStatusBar extends ConsumerWidget {
  const LayerStatusBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(layerFilterProvider);
    final layers = ref.watch(mapLayersProvider).value ?? const <MapLayerInfo>[];
    final st = ref.watch(mapCirclesProvider);
    final on = [for (final l in layers) if (filter.isOn(l.id)) l];
    if (on.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 6, runSpacing: 6, children: [
      for (final l in on) _StatusChip(layer: l, status: st.statusOf(l.id), count: st.byLayer[l.id]?.items.length),
    ]);
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.layer, required this.status, this.count});

  final MapLayerInfo layer;
  final LayerStatus status;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme.labelSmall?.copyWith(color: AppTheme.ink, fontWeight: FontWeight.w600);
    final note = switch (status) {
      LayerStatus.needsBiz => '업종을 선택하세요',
      LayerStatus.zoomOut => '지도를 축소해 보세요',
      LayerStatus.error => '불러오기 실패',
      LayerStatus.ready when count == 0 => '이 범위에는 없음',
      _ => null,
    };
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 5, 10, 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 4, offset: Offset(0, 1))],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (status == LayerStatus.loading)
          const SizedBox.square(dimension: 12, child: CircularProgressIndicator(strokeWidth: 1.8))
        else
          LayerSwatch(layer.id, size: 12),
        const SizedBox(width: 6),
        Text(_short(layer), style: t),
        if (note != null) ...[
          const SizedBox(width: 4),
          Text('· $note', style: t?.copyWith(color: status == LayerStatus.error ? AppTheme.bad : AppTheme.ink3)),
        ],
      ]),
    );
  }

  static String _short(MapLayerInfo l) => switch (l.id) {
        MapLayerInfo.favorable => '유리한 구역',
        MapLayerInfo.deliveryZones => '배달 상권',
        MapLayerInfo.regionRates => '지역 폐업률',
        _ => l.name,
      };
}

/// 레이어 켜고 끄기 + 범례 + 기준(서버가 준 문구 그대로).
Future<void> showLayerFilterSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => const _LayerSheet(),
    );

class _LayerSheet extends ConsumerWidget {
  const _LayerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final layers = ref.watch(mapLayersProvider);
    final filter = ref.watch(layerFilterProvider);
    final biz = ref.watch(searchProvider.select((s) => s.bizCode));
    final types = ref.watch(bizTypesProvider).value ?? const [];
    final bizName = types.where((b) => b.code == biz).map((b) => b.name).firstOrNull;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(AppTheme.pad, 0, AppTheme.pad, 20),
          children: [
            Text('지도 레이어', style: t.titleLarge),
            const SizedBox(height: 16),
            // 업종 고르기(유리한 구역·지역 폐업률은 업종이 필요)
            Text('업종', style: t.titleSmall),
            const SizedBox(height: 8),
            SizedBox(
              height: 40,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final b in types)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(b.name),
                      selected: biz == b.code,
                      onSelected: (on) => ref.read(searchProvider.notifier).selectBiz(on ? b.code : null),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            layers.when(
              loading: () => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
              error: (e, _) => Row(children: [
                const Expanded(child: Caption('레이어 목록을 불러오지 못했어요.')),
                TextButton(onPressed: () => ref.invalidate(mapLayersProvider), child: const Text('다시 시도')),
              ]),
              data: (list) => Column(children: [
                for (final l in list) ...[
                  _LayerTile(
                    layer: l,
                    on: filter.isOn(l.id),
                    blockedReason: !l.available
                        ? '지금은 사용할 수 없어요'
                        : (l.needsBiz && biz == null ? '업종을 선택하면 켤 수 있어요' : null),
                    bizName: bizName,
                    // 실제로 그린 묶음 크기(원이 많으면 표보다 클 수 있다).
                    blockM: filter.isOn(l.id) ? ref.watch(mapCirclesProvider.select((s) => s.byLayer[l.id]?.blockM)) : null,
                    onChanged: (v) => ref.read(layerFilterProvider.notifier).toggle(l.id, v),
                  ),
                  if (l.id == MapLayerInfo.favorable && filter.isOn(l.id))
                    Padding(
                      padding: const EdgeInsets.only(left: 44, bottom: 8),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('같은 시·도 안에서 비교', style: t.bodyMedium),
                            const Caption('끄면 전국 기준으로 비교해요(서울은 거의 표시되지 않아요)'),
                          ]),
                        ),
                        Switch(
                          value: filter.withinSido,
                          onChanged: (v) => ref.read(layerFilterProvider.notifier).setWithinSido(v),
                        ),
                      ]),
                    ),
                  const Divider(),
                ],
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class _LayerTile extends StatelessWidget {
  const _LayerTile({required this.layer, required this.on, this.blockedReason, this.bizName, this.blockM, required this.onChanged});

  final MapLayerInfo layer;
  final bool on;
  final String? blockedReason;
  final String? bizName;
  final int? blockM;
  final ValueChanged<bool> onChanged;

  /// 짧은 설명. 아는 레이어는 앱 문구, 모르는(새) 레이어는 서버가 준 범례.
  static String _about(MapLayerInfo l) => switch (l.id) {
        MapLayerInfo.favorable => '3년 생존에 유리한 곳 · 색이 진할수록 유리해요',
        MapLayerInfo.deliveryZones => '배달 주문이 많은 지역',
        MapLayerInfo.regionRates => '시·군·구별 실제 폐업률 · 축소하면 표시돼요',
        _ => l.legend,
      };

  static List<Widget> _blockLine(int? m) =>
      m == null ? const [] : [Padding(padding: const EdgeInsets.only(top: 4), child: Caption('원 하나는 약 ${distance(m.toDouble())} 구역을 묶은 것이에요'))];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final blocked = blockedReason != null;
    final (kfg, kbg) = LayerStyle.kindColors(layer.kind);
    final c = LayerStyle.colorOf(layer.id);
    final name = layer.id == MapLayerInfo.favorable && bizName != null ? '$bizName에 유리한 구역' : layer.name;
    return Opacity(
      opacity: blocked && !on ? 0.55 : 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: c.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: Icon(LayerStyle.iconOf(layer.id), size: 18, color: c),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(name, style: t.titleSmall),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(color: kbg, borderRadius: BorderRadius.circular(6)),
                  child: Text(layer.kind, style: t.labelSmall?.copyWith(color: kfg, fontWeight: FontWeight.w700)),
                ),
              ]),
              const SizedBox(height: 4),
              Text(_about(layer), style: t.bodySmall?.copyWith(color: AppTheme.ink2)),
              if (layer.id == MapLayerInfo.favorable)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: LayerGradient(color: LayerStyle.favorableColor, low: '+1%p', high: '+6%p 이상'),
                )
              else if (layer.id == MapLayerInfo.regionRates)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: LayerGradient(color: LayerStyle.regionColor, low: '15%', high: '45% 이상'),
                ),
              ..._blockLine(blockM),
              if (blockedReason != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(blockedReason!, style: t.labelMedium?.copyWith(color: AppTheme.seed)),
                ),
            ]),
          ),
          Switch(value: on, onChanged: blocked && !on ? null : onChanged),
        ]),
      ),
    );
  }
}

/// 원을 눌렀을 때: 무엇인지 + (유리한 구역·배달 상권) 그 자리 보기.
Future<void> showCircleSheet(
  BuildContext context, {
  required String layerId,
  required MapCircle circle,
  required MapCircles from,
  String? bizName,
  required VoidCallback onOpen,
}) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) {
        final t = Theme.of(context).textTheme;
        final c = LayerStyle.colorOf(layerId);
        final (title, kind) = switch (layerId) {
          MapLayerInfo.favorable => ('${bizName ?? '이 업종'}에 유리한 구역', '예측'),
          MapLayerInfo.deliveryZones => (circle.label ?? '배달 주문 많은 상권', '참고'),
          _ => (circle.label ?? '지역 평균 폐업률', '실제 기록'),
        };
        final (kfg, kbg) = LayerStyle.kindColors(kind);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.pad, 0, AppTheme.pad, 16),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: c.withValues(alpha: 0.12), shape: BoxShape.circle),
                  child: Icon(LayerStyle.iconOf(layerId), color: c),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: t.titleMedium),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(color: kbg, borderRadius: BorderRadius.circular(6)),
                      child: Text(kind, style: t.labelSmall?.copyWith(color: kfg, fontWeight: FontWeight.w700)),
                    ),
                  ]),
                ),
              ]),
              const SizedBox(height: 16),
              ...switch (layerId) {
                MapLayerInfo.favorable => [
                    KeyValueRow('업종 평균 대비', null, valueWidget: DeltaChip(circle.value, similarText: '비슷')),
                    if (circle.label != null) KeyValueRow('평균 점수', circle.label),
                    if (circle.n != null)
                      KeyValueRow('묶은 구역', '${thousands(circle.n!)}칸${from.blockM == null ? '' : ' · ${distance(from.blockM!.toDouble())} 단위'}'),
                    const SizedBox(height: 8),
                    const InfoCallout(child: Text('3년 생존 예측이에요. 원 안의 모든 자리가 유리한 것은 아니에요.')),
                  ],
                MapLayerInfo.deliveryZones => [
                    for (final l in ScoreTexts.deliveryInfo)
                      Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('· $l', style: t.bodyMedium)),
                  ],
                _ => [
                    if (circle.value != null) KeyValueRow('실제 3년 폐업률', pct(circle.value!)),
                    if (circle.n != null) KeyValueRow('집계한 개업 수', '${thousands(circle.n!)}곳'),
                  ],
              },
              const SizedBox(height: 8),
              if (layerId == MapLayerInfo.deliveryZones) const Caption(ScoreTexts.deliverySource),
              if (layerId != MapLayerInfo.regionRates) ...[
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    onOpen();
                  },
                  icon: const Icon(Icons.place_rounded),
                  label: Text(layerId == MapLayerInfo.favorable ? '이 구역 중심 자리 분석하기' : '이 상권 중심 자리 분석하기'),
                ),
              ],
            ]),
          ),
        );
      },
    );
