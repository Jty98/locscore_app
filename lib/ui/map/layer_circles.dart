import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/map_layer.dart';
import '../../presentation/map/map_layers_notifier.dart';
import '../../presentation/search/search_notifier.dart';
import '../../util/lat_lng.dart';
import '../widgets/map_layers_ui.dart';
import 'layer_style.dart';
import 'place_map.dart';

/// 지도 레이어 원을 쓰는 화면(찾기·주변 지도)이 같이 쓰는 부분.
/// 받은 원이 바뀔 때만 그릴 원을 다시 만든다 → 지도는 바뀐 원만 더하고 뺀다.
mixin LayerCircles<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  Map<String, MapCircles>? _from;
  List<MapCircleSpec> _specs = const [];
  Map<String, (String, MapCircle)> _index = const {};

  /// build 안에서 부른다.
  List<MapCircleSpec> watchCircleSpecs() {
    final byLayer = ref.watch(mapCirclesProvider.select((s) => s.byLayer));
    if (!identical(byLayer, _from)) {
      _from = byLayer;
      final (specs, index) = LayerStyle.build(byLayer);
      _specs = specs;
      _index = index;
    }
    return _specs;
  }

  void onViewport(MapViewport v) => ref.read(mapCirclesProvider.notifier).onViewport(v);

  /// 원 누름 → 설명 창. "가운데 자리 보기"를 누르면 [onOpen].
  void onLayerCircleTap(String id, void Function(LatLng center) onOpen) {
    final hit = _index[id];
    final from = hit == null ? null : _from?[hit.$1];
    if (hit == null || from == null) return;
    final (layer, circle) = hit;
    final biz = ref.read(searchProvider).bizCode;
    final bizName =
        (ref.read(bizTypesProvider).value ?? const []).where((b) => b.code == biz).map((b) => b.name).firstOrNull;
    showCircleSheet(
      context,
      layerId: layer,
      circle: circle,
      from: from,
      bizName: bizName,
      onOpen: () => onOpen(circle.center),
    );
  }
}

/// 지도 위 둥근 흰 버튼(원래 자리로·크게 보기).
class MapRoundButton extends StatelessWidget {
  const MapRoundButton({super.key, required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 2,
        shadowColor: Colors.black26,
        child: IconButton(
          tooltip: tooltip,
          icon: Icon(icon, size: 20),
          color: const Color(0xFF191F28),
          visualDensity: VisualDensity.compact,
          onPressed: onPressed,
        ),
      );
}
