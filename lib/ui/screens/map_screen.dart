import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/place_query.dart';
import '../../presentation/multi/compare_tray_notifier.dart';
import '../../util/format.dart';
import '../../util/lat_lng.dart';
import '../map/layer_circles.dart';
import '../map/place_map.dart';
import '../router.dart';
import '../widgets/map_layers_ui.dart';
import '../widgets/place_actions.dart';

/// 주변 지도(전체 화면): 지금 자리를 가운데 두고 주변을 움직여 보며 다른 자리를 고른다.
/// 레이어(배달 상권·유리한 구역…)를 켜서 주변 상권을 같이 본다.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({
    super.key,
    required this.origin,
    this.originName,
    this.initialPick,
  });

  /// 보고 있던 자리.
  final LatLng origin;
  final String? originName;

  /// 작은 지도에서 누른 곳(있으면 고른 채로 연다).
  final LatLng? initialPick;

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> with LayerCircles {
  LatLng? _picked;
  int _recenter = 0;

  /// "핀으로 이동"으로 갈 곳(마지막에 찍은 핀, 없으면 현재 자리).
  LatLng? _goto;

  List<MapCircleSpec>? _layerSeen;
  List<MapCircleSpec> _circles = const [];

  @override
  void initState() {
    super.initState();
    _picked = widget.initialPick;
  }

  void _openPlace(LatLng p) => context.push(compareLocation(CoordQuery(p)));

  void _addToTray(LatLng p) {
    final r = ref
        .read(compareTrayProvider.notifier)
        .add(CoordQuery(p), position: p);
    // 담았으면 카드를 내리고 계속 둘러보게(아래 안내가 카드를 가리지 않게).
    if (r == TrayAdd.added) setState(() => _picked = null);
    showTraySnack(context, ref, r);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final layer = watchCircleSpecs();
    // 현재 자리 둘레 반경 500m(주변 가게를 센 범위)를 레이어 원과 함께. 레이어가 그대로면 같은 목록을 다시 쓴다.
    if (!identical(layer, _layerSeen)) {
      _layerSeen = layer;
      _circles = [MapCircleSpec.radius(widget.origin), ...layer];
    }
    final circles = _circles;
    final picked = _picked;
    final top = MediaQuery.paddingOf(context).top + 8;
    // 지도가 화면 전체. 뒤로 가기·제목·버튼은 지도 위에 떠 있다.
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: PlaceMap(
              center: _goto ?? widget.origin,
              zoom: 16,
              recenter: _recenter,
              pins: [MapPin(widget.origin, '현재 자리')],
              marker: picked,
              circles: circles,
              onViewport: onViewport,
              onCircleTap: (id) => onLayerCircleTap(id, (c) {
                setState(() => _picked = c);
                _openPlace(c);
              }),
              onTap: (p) => setState(() => _picked = p),
            ),
          ),
          Positioned(
            top: top,
            left: 10,
            right: 10,
            child: Row(
              children: [
                MapRoundButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: '뒤로',
                  onPressed: () => context.canPop()
                      ? context.pop()
                      : context.go(LocscorePaths.home),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Material(
                    color: Colors.white,
                    elevation: 3,
                    shadowColor: Colors.black38,
                    borderRadius: BorderRadius.circular(999),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      child: Text(
                        widget.originName == null
                            ? '주변 지도'
                            : '주변 지도 · ${widget.originName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.labelLarge,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: top + 50,
            left: 12,
            right: 12,
            child: const LayerStatusBar(),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 16,
            child: SafeArea(
              top: false,
              // 현재 자리로·레이어: 오른쪽 아래. 아래 안내·자리 카드와 같은 묶음이라 자리를 고르면 카드 높이만큼 올라간다.
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        MapRoundButton(
                          icon: Icons.place_rounded,
                          tooltip: '핀으로 이동',
                          onPressed: () => setState(() {
                            _goto = picked ?? widget.origin;
                            _recenter++;
                          }),
                        ),
                        const SizedBox(height: 8),
                        const LayerButton(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    alignment: Alignment.bottomCenter,
                    child: picked == null
                        ? Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.ink.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '지도를 움직여 둘러보고, 눌러서 다른 자리를 선택하세요',
                                textAlign: TextAlign.center,
                                style: t.labelMedium?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          )
                        : _PickedCard(
                            distanceM: distanceMeters(widget.origin, picked),
                            onClose: () => setState(() => _picked = null),
                            onOpen: () => _openPlace(picked),
                            onAdd: () => _addToTray(picked),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickedCard extends StatelessWidget {
  const _PickedCard({
    required this.distanceM,
    required this.onClose,
    required this.onOpen,
    required this.onAdd,
  });

  final double distanceM;
  final VoidCallback onClose, onOpen, onAdd;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      elevation: 4,
      shadowColor: Colors.black26,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.place_rounded, color: AppTheme.seed, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '선택한 자리 · 현재 자리에서 ${distance(distanceM)}',
                    style: t.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: '선택 취소',
                  icon: const Icon(Icons.close_rounded, size: 20),
                  onPressed: onClose,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(Icons.playlist_add_rounded, size: 20),
                      label: const Text('비교에 추가'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: onOpen,
                      child: const Text('이 자리 분석하기'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
