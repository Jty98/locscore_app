import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../core/error/failure.dart';
import '../../domain/entities/map_layer.dart';
import '../../util/debounce.dart';
import '../search/search_notifier.dart';

/// 서버가 주는 레이어 목록(이름·범례·기준).
final mapLayersProvider = FutureProvider<List<MapLayerInfo>>((ref) => ref.read(getMapLayersProvider)());

/// 켜진 레이어와 '같은 시·도 안에서' 스위치. 업종은 찾기 화면의 업종 선택을 그대로 쓴다.
class LayerFilter {
  const LayerFilter({this.enabled = const {MapLayerInfo.deliveryZones}, this.withinSido = true});

  final Set<String> enabled;

  /// favorable 을 같은 시·도 가게 자리 대비로(전국 기준이면 서울이 거의 비어 보인다).
  final bool withinSido;

  bool isOn(String id) => enabled.contains(id);

  LayerFilter copyWith({Set<String>? enabled, bool? withinSido}) =>
      LayerFilter(enabled: enabled ?? this.enabled, withinSido: withinSido ?? this.withinSido);
}

class LayerFilterNotifier extends Notifier<LayerFilter> {
  @override
  LayerFilter build() => const LayerFilter();

  void toggle(String id, bool on) =>
      state = state.copyWith(enabled: on ? {...state.enabled, id} : ({...state.enabled}..remove(id)));

  void setWithinSido(bool v) => state = state.copyWith(withinSido: v);
}

final layerFilterProvider = NotifierProvider<LayerFilterNotifier, LayerFilter>(LayerFilterNotifier.new);

/// 레이어 하나의 지금 상태(지도 위 안내에 쓴다).
enum LayerStatus { off, needsBiz, zoomOut, loading, ready, error }

class MapCirclesState {
  const MapCirclesState({this.byLayer = const {}, this.status = const {}, this.viewport});

  /// 켜져 있고 그릴 수 있는 레이어의 원.
  final Map<String, MapCircles> byLayer;
  final Map<String, LayerStatus> status;
  final MapViewport? viewport;

  LayerStatus statusOf(String id) => status[id] ?? LayerStatus.off;
}

/// 지도 이동이 멈추고 300ms 뒤, 켜진 레이어만 다시 받는다(같은 레이어의 이전 요청은 저장소가 끊는다).
class MapCirclesNotifier extends Notifier<MapCirclesState> {
  static const debounce = Duration(milliseconds: 300);

  /// 지역 평균 폐업률은 멀리 볼 때만(확대 단계 11 이하).
  static const regionRatesMaxZoom = 11.0;

  late final Debouncer _debouncer;
  int _seq = 0;

  @override
  MapCirclesState build() {
    _debouncer = Debouncer(debounce);
    ref.onDispose(_debouncer.cancel);
    ref.listen(layerFilterProvider, (_, _) => _refresh());
    ref.listen(searchProvider.select((s) => s.bizCode), (_, _) => _refresh());
    return const MapCirclesState();
  }

  /// 지도가 멈췄을 때(범위·확대 단계).
  void onViewport(MapViewport v) {
    if (v == state.viewport) return;
    state = MapCirclesState(byLayer: state.byLayer, status: state.status, viewport: v);
    _debouncer(_refresh);
  }

  /// 지금 보기로 다시 받는다(필터 바꿈·다시 시도).
  Future<void> refresh() => _refresh();

  Future<void> _refresh() async {
    final v = state.viewport;
    if (v == null) return;
    final seq = ++_seq;
    final filter = ref.read(layerFilterProvider);
    final biz = ref.read(searchProvider).bizCode;
    final List<MapLayerInfo> layers;
    try {
      layers = await ref.read(mapLayersProvider.future);
    } catch (_) {
      if (ref.mounted && seq == _seq) {
        state = MapCirclesState(viewport: v, status: {for (final id in filter.enabled) id: LayerStatus.error});
      }
      return;
    }
    if (!ref.mounted || seq != _seq) return;

    final status = <String, LayerStatus>{};
    final keep = <String, MapCircles>{};
    final toLoad = <MapLayerInfo>[];
    for (final l in layers) {
      if (!filter.isOn(l.id) || !l.available) continue;
      if (l.needsBiz && biz == null) {
        status[l.id] = LayerStatus.needsBiz;
      } else if (l.id == MapLayerInfo.regionRates && v.zoom > regionRatesMaxZoom) {
        status[l.id] = LayerStatus.zoomOut;
      } else {
        status[l.id] = LayerStatus.loading;
        if (state.byLayer[l.id] case final old?) keep[l.id] = old; // 새 원이 올 때까지 옛 원을 둔다
        toLoad.add(l);
      }
    }
    state = MapCirclesState(byLayer: keep, status: status, viewport: v);

    await Future.wait(toLoad.map((l) async {
      try {
        final c = await ref
            .read(getMapCirclesProvider)(l, bizCode: biz, viewport: v, withinSido: filter.withinSido);
        if (!ref.mounted || seq != _seq) return;
        state = MapCirclesState(
          byLayer: {...state.byLayer, l.id: c},
          status: {...state.status, l.id: LayerStatus.ready},
          viewport: state.viewport,
        );
      } on CancelledFailure {
        // 더 새 요청이 있음
      } catch (_) {
        if (!ref.mounted || seq != _seq) return;
        state = MapCirclesState(
          byLayer: {...state.byLayer}..remove(l.id),
          status: {...state.status, l.id: LayerStatus.error},
          viewport: state.viewport,
        );
      }
    }));
  }
}

final mapCirclesProvider = NotifierProvider<MapCirclesNotifier, MapCirclesState>(MapCirclesNotifier.new);
