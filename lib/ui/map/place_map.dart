import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/di/providers.dart';
import '../../domain/entities/map_layer.dart';
import '../../util/lat_lng.dart';
import 'place_map_stub.dart'
    if (dart.library.io) 'place_map_mobile.dart'
    if (dart.library.js_interop) 'place_map_web.dart' as platform;

/// 번호 붙은 핀(여러 곳 비교).
class MapPin {
  const MapPin(this.position, this.label);

  final LatLng position;
  final String label;

  @override
  bool operator ==(Object other) => other is MapPin && other.position == position && other.label == label;

  @override
  int get hashCode => Object.hash(position, label);
}

/// 지도 위에 그릴 원 하나(색·글씨까지 정해진 것). [id] 가 같으면 같은 원으로 보고 다시 그리지 않는다.
class MapCircleSpec {
  const MapCircleSpec({
    required this.id,
    required this.center,
    required this.radiusM,
    required this.fill,
    required this.stroke,
    this.strokeWidth = 1,
    this.label,
    this.labelMinZoom = 0,
    this.tappable = true,
  });

  final String id;
  final LatLng center;
  final double radiusM;
  final Color fill, stroke;
  final double strokeWidth;

  /// 원 가운데 글씨(상권 이름·"마포구 36%"). [labelMinZoom] 보다 확대했을 때만.
  final String? label;
  final double labelMinZoom;

  /// false: 누름을 받지 않는다(지도 누름이 그대로 통과) — 반경 표시처럼 보기만 하는 원.
  final bool tappable;

  /// 자리 둘레 반경 원(주변 가게를 센 범위). 옅게 칠하고 가는 테두리, 누름은 통과.
  static MapCircleSpec radius(LatLng center, {double radiusM = 500}) => MapCircleSpec(
        id: 'radius_${center.lat}_${center.lon}_$radiusM',
        center: center,
        radiusM: radiusM,
        fill: const Color(0x0F2F6BFF),
        stroke: const Color(0x802F6BFF),
        strokeWidth: 1.5,
        tappable: false,
      );
}

/// 앱이 쓰는 유일한 지도 위젯. 지도 종류(네이버)는 place_map_*.dart 안에만 있다.
class PlaceMap extends ConsumerWidget {
  const PlaceMap({
    super.key,
    required this.center,
    this.marker,
    this.pins = const [],
    required this.onTap,
    this.zoom = 15,
    this.circles = const [],
    this.onCircleTap,
    this.onViewport,
    this.recenter = 0,
    this.focusY = 0.5,
    this.myLocation,
    this.markerLabel,
    this.markerValue,
    this.markerNote,
    this.markerColor,
    this.fitRadiusM,
    this.fitPadding = EdgeInsets.zero,
  });

  final LatLng center;
  final LatLng? marker;

  /// [marker] 를 말풍선 핀으로. 흰 카드에 두 줄: 작은 제목([markerLabel] "카페 · 3년 생존") /
  /// 큰 값([markerValue] "61%") + 색 글([markerNote] "평균보다 +4%p", 색 [markerColor]). 제목이 null 이면 기본 핀.
  final String? markerLabel;
  final String? markerValue;
  final String? markerNote;
  final Color? markerColor;

  /// 있으면 [zoom]·[focusY] 대신 [center] 둘레 이 반경(m)이 다 보이게 맞춘다(반경 원이 화면에 들어오게).
  /// [fitPadding] 은 창·버튼에 가린 가장자리 — 그 안쪽에 맞춘다.
  final double? fitRadiusM;
  final EdgeInsets fitPadding;
  final List<MapPin> pins;
  final double zoom;

  /// 지도 누름 → 위도·경도.
  final void Function(LatLng) onTap;

  /// 레이어 원(서버가 묶어 준 것). 지도 SDK 의 마커 묶기는 쓰지 않는다.
  final List<MapCircleSpec> circles;
  final void Function(String id)? onCircleTap;

  /// 지도 이동이 멈출 때마다(범위·확대 단계).
  final void Function(MapViewport)? onViewport;

  /// 값이 바뀌면 [center]·[zoom] 으로 카메라를 되돌린다(사용자가 옮긴 뒤 "원래 자리로").
  final int recenter;

  /// [center] 를 화면 세로 어디에 둘지(0 = 맨 위, 0.5 = 가운데). 아래에서 올라온 창이 지도를 가릴 때
  /// 보이는 부분의 가운데 값을 넣으면 핀이 창에 가리지 않는다. 위치 계산은 지도 SDK 가 한다.
  final double focusY;

  /// 내 위치(파란 점). 모르면 null.
  final LatLng? myLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(locscoreConfigProvider).hasMapKey) return const _NoKey();
    return platform.buildPlatformMap(
      center: center,
      marker: marker,
      pins: pins,
      zoom: zoom,
      onTap: onTap,
      circles: circles,
      onCircleTap: onCircleTap,
      onViewport: onViewport,
      recenter: recenter,
      focusY: focusY,
      myLocation: myLocation,
      markerLabel: markerLabel,
      markerValue: markerValue,
      markerNote: markerNote,
      markerColor: markerColor,
      fitRadiusM: fitRadiusM,
      fitPadding: fitPadding,
    );
  }
}

/// 앱 시작 때 한 번(모바일 SDK 인증). 키가 없으면 아무것도 안 한다.
Future<void> initPlaceMap(LocscoreConfig config) async {
  if (!config.hasMapKey) return;
  await platform.initPlatformMap(config.naverMapClientId);
}

class _NoKey extends StatelessWidget {
  const _NoKey();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return ColoredBox(
      color: t.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            '지도 키가 없어 지도를 표시할 수 없어요.\n주소 검색은 그대로 사용할 수 있어요.',
            textAlign: TextAlign.center,
            style: t.textTheme.bodySmall,
          ),
        ),
      ),
    );
  }
}
