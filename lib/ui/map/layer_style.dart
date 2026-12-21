import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/map_layer.dart';
import 'place_map.dart';

/// 레이어마다 색·글씨 규칙. 지도 SDK 와 상관없이 여기서만 정한다(모바일·웹이 같은 색).
abstract final class LayerStyle {
  static const favorableColor = AppTheme.seed;
  static const deliveryColor = Color(0xFFF97316);
  static const regionColor = AppTheme.bad;

  /// 배달 상권 이름은 이만큼 확대했을 때만.
  static const deliveryLabelZoom = 16.0;

  static Color colorOf(String layerId) => switch (layerId) {
        MapLayerInfo.favorable => favorableColor,
        MapLayerInfo.deliveryZones => deliveryColor,
        MapLayerInfo.regionRates => regionColor,
        _ => AppTheme.ink2,
      };

  static IconData iconOf(String layerId) => switch (layerId) {
        MapLayerInfo.favorable => Icons.trending_up_rounded,
        MapLayerInfo.deliveryZones => Icons.delivery_dining_rounded,
        MapLayerInfo.regionRates => Icons.bar_chart_rounded,
        _ => Icons.layers_outlined,
      };

  /// "예측" → 파랑 · "참고" → 회색 · "실제 기록" → 초록
  static (Color fg, Color bg) kindColors(String kind) => switch (kind) {
        '예측' => (AppTheme.seed, AppTheme.brandSoft),
        '실제 기록' => (AppTheme.good, AppTheme.goodSoft),
        _ => (AppTheme.ink2, AppTheme.neutralSoft),
      };

  /// favorable 진하기: 보통 가게 대비 +6%p 이상이면 가장 진하다.
  static double favorableStrength(double? pp) => ((pp ?? 0) / 6).clamp(0.0, 1.0);

  /// region_rates 진하기: 폐업률 15% → 옅게, 45% 이상 → 가장 진하게.
  static double regionStrength(double? rate) => (((rate ?? 0) - 0.15) / 0.30).clamp(0.0, 1.0);

  static String idOf(String layer, MapCircle c) =>
      '$layer|${c.center.lat.toStringAsFixed(6)}|${c.center.lon.toStringAsFixed(6)}|${c.radiusM.round()}|${c.value}';

  /// 받은 원 → 그릴 원. 아래 레이어부터(지역 → 유리한 구역 → 배달 테두리가 맨 위).
  static (List<MapCircleSpec>, Map<String, (String, MapCircle)>) build(Map<String, MapCircles> byLayer) {
    final specs = <MapCircleSpec>[];
    final index = <String, (String, MapCircle)>{};
    for (final layer in [MapLayerInfo.regionRates, MapLayerInfo.favorable, MapLayerInfo.deliveryZones]) {
      final circles = byLayer[layer];
      if (circles == null) continue;
      for (final c in circles.items) {
        final id = idOf(layer, c);
        index[id] = (layer, c);
        specs.add(switch (layer) {
          MapLayerInfo.favorable => MapCircleSpec(
              id: id,
              center: c.center,
              radiusM: c.radiusM,
              fill: favorableColor.withValues(alpha: 0.14 + 0.42 * favorableStrength(c.value)),
              stroke: favorableColor.withValues(alpha: 0.55),
            ),
          MapLayerInfo.deliveryZones => MapCircleSpec(
              id: id,
              center: c.center,
              radiusM: c.radiusM,
              fill: deliveryColor.withValues(alpha: 0.08),
              stroke: deliveryColor.withValues(alpha: 0.95),
              strokeWidth: 2,
              label: c.label,
              labelMinZoom: deliveryLabelZoom,
            ),
          _ => MapCircleSpec(
              id: id,
              center: c.center,
              radiusM: c.radiusM,
              fill: regionColor.withValues(alpha: 0.12 + 0.45 * regionStrength(c.value)),
              stroke: regionColor.withValues(alpha: 0.6),
              label: c.label,
            ),
        });
      }
    }
    return (specs, index);
  }
}

/// 레이어 범례 견본(작은 원 하나).
class LayerSwatch extends StatelessWidget {
  const LayerSwatch(this.layerId, {super.key, this.size = 14});

  final String layerId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = LayerStyle.colorOf(layerId);
    final outline = layerId == MapLayerInfo.deliveryZones;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: outline ? c.withValues(alpha: 0.1) : c.withValues(alpha: 0.45),
        border: Border.all(color: c, width: outline ? 2 : 1),
      ),
    );
  }
}

/// 진하기 범례 막대(옅음 → 진함).
class LayerGradient extends StatelessWidget {
  const LayerGradient({super.key, required this.color, required this.low, required this.high});

  final Color color;
  final String low, high;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme.labelSmall?.copyWith(color: AppTheme.ink2);
    return Row(children: [
      Text(low, style: t),
      const SizedBox(width: 6),
      Expanded(
        child: Container(
          height: 8,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            gradient: LinearGradient(colors: [color.withValues(alpha: 0.14), color.withValues(alpha: 0.56)]),
          ),
        ),
      ),
      const SizedBox(width: 6),
      Text(high, style: t),
    ]);
  }
}
