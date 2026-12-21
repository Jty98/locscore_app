import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_naver_map/flutter_naver_map.dart';

import '../../domain/entities/map_layer.dart';
import '../../util/lat_lng.dart';
import 'place_map.dart' show MapCircleSpec, MapPin;

// iOS·Android: 공식 flutter_naver_map. (macOS 등 dart:io 의 다른 플랫폼은 안내만.)

bool get _supported =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

Future<void> initPlatformMap(String clientId) async {
  if (!_supported) return;
  await FlutterNaverMap().init(
    clientId: clientId,
    onAuthFailed: (e) =>
        debugPrint('[map] 네이버 지도 인증 실패: $e — 콘솔에 번들 ID·패키지 이름이 등록됐는지 확인'),
  );
}

Widget buildPlatformMap({
  required LatLng center,
  LatLng? marker,
  List<MapPin> pins = const [],
  required double zoom,
  required void Function(LatLng) onTap,
  List<MapCircleSpec> circles = const [],
  void Function(String id)? onCircleTap,
  void Function(MapViewport)? onViewport,
  int recenter = 0,
  double focusY = 0.5,
  LatLng? myLocation,
  String? markerLabel,
  String? markerValue,
  String? markerNote,
  Color? markerColor,
  double? fitRadiusM,
  EdgeInsets fitPadding = EdgeInsets.zero,
}) {
  if (!_supported) return const Center(child: Text('이 플랫폼은 지도를 지원하지 않아요.'));
  return _MobileMap(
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

class _MobileMap extends StatefulWidget {
  const _MobileMap({
    required this.center,
    this.marker,
    this.pins = const [],
    required this.zoom,
    required this.onTap,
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
  final List<MapPin> pins;
  final double zoom;
  final void Function(LatLng) onTap;
  final List<MapCircleSpec> circles;
  final void Function(String id)? onCircleTap;
  final void Function(MapViewport)? onViewport;
  final int recenter;
  final double focusY;
  final LatLng? myLocation;
  final String? markerLabel;
  final String? markerValue;
  final String? markerNote;
  final Color? markerColor;
  final double? fitRadiusM;
  final EdgeInsets fitPadding;

  @override
  State<_MobileMap> createState() => _MobileMapState();
}

/// 글씨만 보이게 하는 1×1 투명 그림(라벨 마커 아이콘).
final _clearPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class _MobileMapState extends State<_MobileMap> {
  NaverMapController? _c;
  NOverlayImage? _clear;

  /// 지금 지도에 있는 원·라벨(id → 오버레이). 바뀐 것만 더하고 뺀다.
  final _circleIds = <String>{};
  final _labelIds = <String>{};
  int _pinCount = 0;
  bool _hadPlace = false;

  NLatLng _n(LatLng p) => NLatLng(p.lat, p.lon);

  @override
  void didUpdateWidget(covariant _MobileMap old) {
    super.didUpdateWidget(old);
    final c = _c;
    if (c == null) return;
    if (old.marker != widget.marker ||
        old.markerLabel != widget.markerLabel ||
        old.markerValue != widget.markerValue ||
        old.markerNote != widget.markerNote ||
        old.markerColor != widget.markerColor ||
        !listEquals(old.pins, widget.pins)) {
      _syncMarker(c);
    }
    if (!identical(old.circles, widget.circles)) _syncCircles(c);
    if (old.myLocation != widget.myLocation) _syncMe(c);
    if (old.recenter != widget.recenter) {
      // "핀으로 이동": 확대 단계까지 되돌리며 부드럽게.
      c.updateCamera(
        _cam(zoom: true)..setAnimation(
          animation: NCameraAnimation.easing,
          duration: const Duration(milliseconds: 400),
        ),
      );
    } else if (old.center != widget.center || old.focusY != widget.focusY) {
      c.updateCamera(_cam());
    }
  }

  /// [center] 가 화면의 (가운데, focusY) 지점에 오게 하는 카메라 이동. 어긋남 계산은 SDK(pivot)에 맡긴다.
  NCameraUpdate _cam({bool zoom = false}) {
    final r = widget.fitRadiusM;
    if (r != null) {
      // 반경이 가린 곳 안쪽에 다 들어오게(확대 단계·가운데는 SDK 가 정한다).
      final c = widget.center;
      final dLat = r / 111320, dLon = r / (111320 * math.cos(c.lat * math.pi / 180));
      return NCameraUpdate.fitBounds(
        NLatLngBounds(southWest: NLatLng(c.lat - dLat, c.lon - dLon), northEast: NLatLng(c.lat + dLat, c.lon + dLon)),
        padding: widget.fitPadding,
      );
    }
    return NCameraUpdate.scrollAndZoomTo(target: _n(widget.center), zoom: zoom ? widget.zoom : null)
      ..setPivot(NPoint(0.5, widget.focusY));
  }

  /// 내 위치 파란 점(SDK 기본 위치 표시).
  void _syncMe(NaverMapController c) {
    final o = c.getLocationOverlay();
    final me = widget.myLocation;
    if (me == null) {
      o.setIsVisible(false);
    } else {
      o.setPosition(_n(me));
      o.setIsVisible(true);
    }
  }

  Future<void> _syncMarker(NaverMapController c) async {
    // 레이어 라벨 마커는 건드리지 않게 id 로 지운다.
    if (_hadPlace) {
      await c.deleteOverlay(
        const NOverlayInfo(type: NOverlayType.marker, id: 'place'),
      );
    }
    for (var i = 0; i < _pinCount; i++) {
      await c.deleteOverlay(
        NOverlayInfo(type: NOverlayType.marker, id: 'pin_$i'),
      );
    }
    final m = widget.marker;
    _hadPlace = m != null;
    _pinCount = widget.pins.length;
    final place = m == null ? null : await _placeMarker(m);
    await c.addOverlayAll({
      ?place,
      for (var i = 0; i < widget.pins.length; i++)
        NMarker(
          id: 'pin_$i',
          position: _n(widget.pins[i].position),
          caption: NOverlayCaption(text: widget.pins[i].label, textSize: 15),
          iconTintColor: const Color(0xFF2F6BFF),
        )..setGlobalZIndex(300000),
    });
  }

  /// 자리 핀. 제목이 있으면 말풍선 카드(흰 바탕 두 줄 + 아래 꼬리), 못 그리면 기본 핀 위에 글만.
  Future<NMarker> _placeMarker(LatLng m) async {
    final label = widget.markerLabel;
    if (label == null || !mounted) return NMarker(id: 'place', position: _n(m))..setGlobalZIndex(300000);
    final color = widget.markerColor ?? const Color(0xFF2F6BFF);
    final b = _Bubble(label, widget.markerValue ?? '', widget.markerNote ?? '', color);
    try {
      final size = b.size;
      final icon = await NOverlayImage.fromWidget(
        context: context,
        size: size,
        widget: SizedBox.fromSize(size: size, child: CustomPaint(painter: b)),
      );
      return NMarker(id: 'place', position: _n(m), icon: icon, size: size, anchor: const NPoint(0.5, 1))..setGlobalZIndex(300000);
    } catch (e) {
      debugPrint('[map] 말풍선 핀을 만들지 못함: $e');
      return NMarker(
        id: 'place',
        position: _n(m),
        captionAligns: const [NAlign.top],
        caption: NOverlayCaption(text: '$label ${widget.markerValue ?? ''}'.trim(), textSize: 14, color: color, haloColor: Colors.white),
      )..setGlobalZIndex(300000);
    }
  }

  Future<void> _syncCircles(NaverMapController c) async {
    final want = {for (final s in widget.circles) s.id: s};
    for (final id in _circleIds.difference(want.keys.toSet()).toList()) {
      await c.deleteOverlay(
        NOverlayInfo(type: NOverlayType.circleOverlay, id: id),
      );
      _circleIds.remove(id);
    }
    final wantLabels = {
      for (final s in widget.circles)
        if (s.label != null) 'label_${s.id}': s,
    };
    for (final id in _labelIds.difference(wantLabels.keys.toSet()).toList()) {
      await c.deleteOverlay(NOverlayInfo(type: NOverlayType.marker, id: id));
      _labelIds.remove(id);
    }
    final add = <NAddableOverlay>{};
    for (final s in widget.circles) {
      if (_circleIds.add(s.id)) {
        final o = NCircleOverlay(
          id: s.id,
          center: _n(s.center),
          radius: s.radiusM,
          color: s.fill,
          outlineColor: s.stroke,
          outlineWidth: s.strokeWidth,
        );
        if (s.tappable) {
          o.setOnTapListener((_) => widget.onCircleTap?.call(s.id));
        }
        add.add(o);
      }
      final lid = 'label_${s.id}';
      if (s.label != null && _labelIds.add(lid)) {
        final m = NMarker(
          id: lid,
          position: _n(s.center),
          icon: _clear, // onMapReady 에서 먼저 만든다
          size: const Size(1, 1),
          captionAligns: const [NAlign.center],
          caption: NOverlayCaption(
            text: s.label!,
            textSize: 12,
            color: const Color(0xFF191F28),
            haloColor: Colors.white,
            minZoom: s.labelMinZoom,
          ),
        );
        m.setOnTapListener((_) => widget.onCircleTap?.call(s.id));
        add.add(m);
      }
    }
    if (add.isNotEmpty) await c.addOverlayAll(add);
  }

  Future<void> _emitViewport() async {
    final c = _c;
    final cb = widget.onViewport;
    if (c == null || cb == null) return;
    try {
      final b = await c.getContentBounds();
      final pos = await c.getCameraPosition();
      cb(
        MapViewport(
          bounds: MapBounds(
            minLat: b.southWest.latitude,
            minLon: b.southWest.longitude,
            maxLat: b.northEast.latitude,
            maxLon: b.northEast.longitude,
          ),
          zoom: pos.zoom,
        ),
      );
    } catch (e) {
      debugPrint('[map] 범위를 읽지 못함: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return NaverMap(
      // 스크롤 화면(ListView) 안에서도 끌기·두 손가락 확대가 지도로 가게 한다.
      // 이게 없으면 세로 끌기를 화면 스크롤이 가져가 지도가 움직이지 않는다.
      forceGesture: true,
      options: NaverMapViewOptions(
        initialCameraPosition: NCameraPosition(
          target: _n(widget.center),
          zoom: widget.zoom,
        ),
        locale: const Locale('ko'),
        consumeSymbolTapEvents: false,
      ),
      onMapReady: (c) async {
        _c = c;
        _clear = await NOverlayImage.fromByteArray(_clearPng);
        if (widget.focusY != 0.5 || widget.fitRadiusM != null) await c.updateCamera(_cam());
        _syncMe(c);
        await _syncMarker(c);
        await _syncCircles(c);
        await _emitViewport();
      },
      onCameraIdle: _emitViewport,
      onMapTapped: (_, latLng) =>
          widget.onTap(LatLng(latLng.latitude, latLng.longitude)),
    );
  }
}

/// 말풍선 핀 그림: 흰 카드(작은 제목 / 큰 값 + 색 글) + 아래 가운데 꼬리 + 끝의 색 점. 꼬리 끝이 그 자리.
class _Bubble extends CustomPainter {
  _Bubble(this.title, this.value, this.note, this.color);

  final String title, value, note;
  final Color color;

  static const _ink = Color(0xFF191F28), _sub = Color(0xFF6B7684);
  static const _tail = 9.0, _dot = 5.0, _padH = 12.0, _padV = 7.0, _gap = 6.0;

  TextPainter _tp(String s, double size, FontWeight w, Color c) =>
      TextPainter(text: TextSpan(text: s, style: TextStyle(fontSize: size, fontWeight: w, color: c, height: 1.2)), textDirection: TextDirection.ltr, maxLines: 1)..layout();

  late final _t = _tp(title, 11, FontWeight.w600, _sub);
  late final _v = _tp(value, 17, FontWeight.w800, _ink);
  late final _n = _tp(note, 12, FontWeight.w700, color);

  double get _row2 => _v.width + (note.isEmpty ? 0 : _gap + _n.width);

  Size get size => Size(
        (math.max(_t.width, _row2) + _padH * 2 + 4).ceilToDouble(),
        (_padV * 2 + _t.height + 1 + _v.height + _tail + _dot + 4).ceilToDouble(),
      );

  @override
  void paint(Canvas canvas, Size size) {
    final boxH = _padV * 2 + _t.height + 1 + _v.height;
    final box = RRect.fromRectAndRadius(Rect.fromLTWH(2, 2, size.width - 4, boxH), const Radius.circular(12));
    final cx = size.width / 2, by = box.bottom;
    final path = Path()
      ..addRRect(box)
      ..moveTo(cx - 7, by - 1)
      ..lineTo(cx, by + _tail)
      ..lineTo(cx + 7, by - 1)
      ..close();
    canvas.drawPath(path.shift(const Offset(0, 1)), Paint()..color = const Color(0x40000000)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2));
    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawPath(path, Paint()..color = const Color(0x1F000000)..style = PaintingStyle.stroke..strokeWidth = 1);
    // 꼬리 끝 = 그 자리. 색 점으로 찍는다.
    final tip = Offset(cx, by + _tail + _dot - 1);
    canvas.drawCircle(tip, _dot, Paint()..color = Colors.white);
    canvas.drawCircle(tip, _dot - 1.5, Paint()..color = color);
    final left = box.left + _padH;
    _t.paint(canvas, Offset(left, box.top + _padV));
    final y2 = box.top + _padV + _t.height + 1;
    _v.paint(canvas, Offset(left, y2));
    if (note.isNotEmpty) _n.paint(canvas, Offset(left + _v.width + _gap, y2 + _v.height - _n.height - 1.5));
  }

  @override
  bool shouldRepaint(_Bubble old) => old.title != title || old.value != value || old.note != note || old.color != color;
}
