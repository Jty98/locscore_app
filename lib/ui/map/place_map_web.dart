import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import '../../domain/entities/map_layer.dart';
import '../../util/lat_lng.dart';
import 'place_map.dart' show MapCircleSpec, MapPin;

// 웹: 네이버 지도 JS v3 를 HtmlElementView 로 감싼 얇은 위젯.
// 키는 web/index.html 에 넣지 않고 실행할 때(--dart-define) 스크립트를 붙여 읽는다.

@JS('naver.maps.Map')
extension type _JsMap._(JSObject _) implements JSObject {
  external _JsMap(web.HTMLElement el, JSObject options);
  external void setCenter(_JsLatLng c);
  external void autoResize();
  external double getZoom();
  external void morph(_JsLatLng c, num zoom);
  external void fitBounds(_JsLatLngBounds b, JSObject margin);
  external _JsBounds getBounds();
}

extension type _JsBounds._(JSObject _) implements JSObject {
  external _JsLatLng getSW();
  external _JsLatLng getNE();
}

@JS('naver.maps.LatLngBounds')
extension type _JsLatLngBounds._(JSObject _) implements JSObject {
  external _JsLatLngBounds(_JsLatLng sw, _JsLatLng ne);
}

@JS('naver.maps.Circle')
extension type _JsCircle._(JSObject _) implements JSObject {
  external _JsCircle(JSObject options);
  external void setMap(_JsMap? map);
}

@JS('naver.maps.LatLng')
extension type _JsLatLng._(JSObject _) implements JSObject {
  external _JsLatLng(num lat, num lng);
  external double lat();
  external double lng();
}

@JS('naver.maps.Marker')
extension type _JsMarker._(JSObject _) implements JSObject {
  external _JsMarker(JSObject options);
  external void setPosition(_JsLatLng p);
  external void setMap(_JsMap? map);
}

@JS('naver.maps.Event.addListener')
external JSAny _addListener(JSObject target, String type, JSFunction listener);

extension type _ClickEvent._(JSObject _) implements JSObject {
  external _JsLatLng get coord;
}

Completer<void>? _loading;

Future<void> initPlatformMap(String clientId) {
  if (_loading != null) return _loading!.future;
  final done = _loading = Completer<void>();
  globalContext['navermap_authFailure'] = (() {
    web.console.error('네이버 지도 인증 실패 — 콘솔에 이 웹 서비스 URL(${web.window.location.origin})이 등록됐는지 확인'.toJS);
  }).toJS;
  final s = web.HTMLScriptElement()
    ..src = 'https://oapi.map.naver.com/openapi/v3/maps.js?ncpKeyId=${Uri.encodeQueryComponent(clientId)}'
    ..async = true;
  s.onload = ((web.Event _) => done.complete()).toJS;
  s.onerror = ((web.Event _) => done.completeError(StateError('네이버 지도 스크립트를 불러오지 못함'))).toJS;
  web.document.head!.append(s);
  return done.future;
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
}) =>
    _WebMap(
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

class _WebMap extends StatefulWidget {
  const _WebMap({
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
  State<_WebMap> createState() => _WebMapState();
}

class _WebMapState extends State<_WebMap> {
  _JsMap? _map;
  _JsMarker? _marker;
  _JsMarker? _me;
  web.HTMLElement? _div;
  final _pinMarkers = <_JsMarker>[];
  web.ResizeObserver? _observer;
  String? _error;

  /// 지금 지도에 있는 원·라벨(id → 객체). 바뀐 것만 더하고 뺀다.
  final _circles = <String, _JsCircle>{};
  final _labels = <String, (_JsMarker, double minZoom)>{};

  _JsLatLng _js(LatLng p) => _JsLatLng(p.lat, p.lon);

  void _onElement(web.Element el) {
    final div = el as web.HTMLElement;
    div.style
      ..width = '100%'
      ..height = '100%';
    // 크기가 정해진 뒤에 만들고, 크기가 바뀌면 다시 맞춘다.
    _observer = web.ResizeObserver(((JSArray<web.ResizeObserverEntry> _, web.ResizeObserver _) {
      if (div.clientWidth == 0 || div.clientHeight == 0) return;
      if (_map == null) {
        _create(div);
      } else {
        _map!.autoResize();
      }
    }).toJS)
      ..observe(div);
  }

  Future<void> _create(web.HTMLElement div) async {
    try {
      await _loading?.future;
    } catch (e) {
      if (mounted) setState(() => _error = '지도를 불러오지 못했어요.');
      return;
    }
    if (!mounted || _map != null) return;
    _div = div;
    final opts = JSObject()
      ..['center'] = _focus(widget.zoom)
      ..['zoom'] = widget.zoom.round().toJS;
    final map = _map = _JsMap(div, opts);
    _addListener(map, 'click', ((_ClickEvent e) {
      widget.onTap(LatLng(e.coord.lat(), e.coord.lng()));
    }).toJS);
    _addListener(map, 'idle', (() => _onIdle()).toJS);
    _fit();
    _syncMarker();
    _syncMe();
    _syncCircles();
    _onIdle();
  }

  void _onIdle() {
    final map = _map;
    if (map == null) return;
    final z = map.getZoom();
    for (final (m, minZoom) in _labels.values) {
      m.setMap(z >= minZoom ? map : null);
    }
    final b = map.getBounds();
    final sw = b.getSW(), ne = b.getNE();
    widget.onViewport?.call(MapViewport(
      bounds: MapBounds(minLat: sw.lat(), minLon: sw.lng(), maxLat: ne.lat(), maxLon: ne.lng()),
      zoom: z,
    ));
  }

  String _css(Color c) =>
      'rgba(${(c.r * 255).round()},${(c.g * 255).round()},${(c.b * 255).round()},${c.a.toStringAsFixed(3)})';

  void _syncCircles() {
    final map = _map;
    if (map == null) return;
    final want = {for (final s in widget.circles) s.id: s};
    for (final id in _circles.keys.where((k) => !want.containsKey(k)).toList()) {
      _circles.remove(id)!.setMap(null);
    }
    for (final id in _labels.keys.where((k) => !(want[k]?.label != null)).toList()) {
      _labels.remove(id)!.$1.setMap(null);
    }
    final z = map.getZoom();
    for (final s in widget.circles) {
      if (!_circles.containsKey(s.id)) {
        final opts = JSObject()
          ..['map'] = map
          ..['center'] = _js(s.center)
          ..['radius'] = s.radiusM.toJS
          ..['fillColor'] = _css(s.fill.withValues(alpha: 1)).toJS
          ..['fillOpacity'] = s.fill.a.toJS
          ..['strokeColor'] = _css(s.stroke.withValues(alpha: 1)).toJS
          ..['strokeOpacity'] = s.stroke.a.toJS
          ..['strokeWeight'] = s.strokeWidth.toJS
          ..['clickable'] = s.tappable.toJS;
        final c = _circles[s.id] = _JsCircle(opts);
        if (s.tappable) _addListener(c, 'click', (() => widget.onCircleTap?.call(s.id)).toJS);
      }
      if (s.label != null && !_labels.containsKey(s.id)) {
        final text = const HtmlEscape().convert(s.label!);
        final icon = JSObject()
          ..['content'] = ('<div style="transform:translate(-50%,-50%);white-space:nowrap;font:600 12px/1.2 sans-serif;'
                  'color:#191F28;text-shadow:0 0 3px #fff,0 0 3px #fff,0 0 3px #fff;pointer-events:none">$text</div>')
              .toJS;
        final opts = JSObject()
          ..['position'] = _js(s.center)
          ..['map'] = (z >= s.labelMinZoom ? map : null)
          ..['icon'] = icon
          ..['clickable'] = false.toJS;
        _labels[s.id] = (_JsMarker(opts), s.labelMinZoom);
      }
    }
  }

  void _syncMarker() {
    final map = _map;
    if (map == null) return;
    final m = widget.marker;
    if (m == null) {
      _marker?.setMap(null);
      _marker = null;
    } else if (_marker == null) {
      final opts = JSObject()
        ..['position'] = _js(m)
        ..['map'] = map;
      final label = widget.markerLabel;
      if (label != null) {
        // 말풍선 핀: 흰 카드(작은 제목 / 큰 값 + 색 글) + 아래 꼬리 + 색 점. 점이 그 자리.
        final fg = _css(widget.markerColor ?? const Color(0xFF2F6BFF));
        String esc(String? v) => const HtmlEscape().convert(v ?? '');
        opts['icon'] = (JSObject()
          ..['content'] = ('<div style="transform:translate(-50%,calc(-100% + 5px));display:flex;flex-direction:column;align-items:center;'
                  'filter:drop-shadow(0 1px 3px rgba(0,0,0,.3))">'
                  '<div style="white-space:nowrap;padding:7px 12px;border-radius:12px;background:#fff;font-family:sans-serif;line-height:1.2">'
                  '<div style="font-size:11px;font-weight:600;color:#6B7684">${esc(label)}</div>'
                  '<div><span style="font-size:17px;font-weight:800;color:#191F28">${esc(widget.markerValue)}</span>'
                  '<span style="font-size:12px;font-weight:700;color:$fg;margin-left:6px">${esc(widget.markerNote)}</span></div></div>'
                  '<div style="width:0;height:0;margin-top:-1px;border-left:7px solid transparent;border-right:7px solid transparent;'
                  'border-top:9px solid #fff"></div>'
                  '<div style="width:7px;height:7px;margin-top:-1px;border-radius:50%;background:$fg;border:2px solid #fff"></div></div>')
              .toJS);
      }
      _marker = _JsMarker(opts);
    } else {
      _marker!.setPosition(_js(m));
    }
    _syncPins();
  }

  /// [center] 가 화면 세로 focusY 지점에 오게 하는 지도 중심(웹 지도는 256px 타일: 1px ≈ 156543·cos(위도)/2^zoom m).
  /// [fitRadiusM] 이 있으면 그 반경이 가린 곳 안쪽에 다 보이게 맞춘다. 맞췄으면 true.
  bool _fit() {
    final map = _map;
    final r = widget.fitRadiusM;
    if (map == null || r == null) return false;
    final c = widget.center, p = widget.fitPadding;
    final dLat = r / 111320, dLon = r / (111320 * math.cos(c.lat * math.pi / 180));
    map.fitBounds(
      _JsLatLngBounds(_JsLatLng(c.lat - dLat, c.lon - dLon), _JsLatLng(c.lat + dLat, c.lon + dLon)),
      JSObject()
        ..['top'] = p.top.toJS
        ..['right'] = p.right.toJS
        ..['bottom'] = p.bottom.toJS
        ..['left'] = p.left.toJS,
    );
    return true;
  }

  _JsLatLng _focus(num zoom) {
    final c = widget.center;
    final h = _div?.clientHeight ?? 0;
    if (widget.focusY == 0.5 || h == 0) return _js(c);
    final dy = (0.5 - widget.focusY) * h;
    final mPerPx = 156543.03 * math.cos(c.lat * math.pi / 180) / math.pow(2, zoom);
    return _JsLatLng(c.lat - dy * mPerPx / 111320, c.lon);
  }

  /// 내 위치 파란 점.
  void _syncMe() {
    final map = _map;
    if (map == null) return;
    final me = widget.myLocation;
    if (me == null) {
      _me?.setMap(null);
      _me = null;
    } else if (_me == null) {
      final icon = JSObject()
        ..['content'] = ('<div style="width:16px;height:16px;border-radius:50%;background:#2F6BFF;border:3px solid #fff;'
                'box-shadow:0 0 0 6px rgba(47,107,255,.18),0 1px 4px rgba(0,0,0,.35);transform:translate(-50%,-50%)"></div>')
            .toJS;
      _me = _JsMarker(JSObject()
        ..['position'] = _js(me)
        ..['map'] = map
        ..['icon'] = icon);
    } else {
      _me!.setPosition(_js(me));
    }
  }

  void _syncPins() {
    final map = _map;
    if (map == null) return;
    for (final p in _pinMarkers) {
      p.setMap(null);
    }
    _pinMarkers.clear();
    for (final pin in widget.pins) {
      final label = const HtmlEscape().convert(pin.label);
      final icon = JSObject()
        ..['content'] = ('<div style="min-width:26px;height:26px;padding:0 6px;border-radius:13px;background:#2F6BFF;'
                'color:#fff;font:700 14px/26px sans-serif;text-align:center;box-shadow:0 1px 4px rgba(0,0,0,.35);'
                'transform:translate(-50%,-50%)">$label</div>')
            .toJS;
      final opts = JSObject()
        ..['position'] = _js(pin.position)
        ..['map'] = map
        ..['icon'] = icon;
      _pinMarkers.add(_JsMarker(opts));
    }
  }

  @override
  void didUpdateWidget(covariant _WebMap old) {
    super.didUpdateWidget(old);
    if (old.markerLabel != widget.markerLabel ||
        old.markerValue != widget.markerValue ||
        old.markerNote != widget.markerNote || old.markerColor != widget.markerColor) {
      _marker?.setMap(null); // 모양이 바뀌면 새로 만든다
      _marker = null;
      _syncMarker();
    } else if (old.marker != widget.marker || !listEquals(old.pins, widget.pins)) {
      _syncMarker();
    }
    if (!identical(old.circles, widget.circles)) _syncCircles();
    if (old.myLocation != widget.myLocation) _syncMe();
    if (old.recenter != widget.recenter) {
      if (!_fit()) _map?.morph(_focus(widget.zoom), widget.zoom.round());
    } else if (old.center != widget.center || old.focusY != widget.focusY) {
      final m = _map;
      if (m != null && !_fit()) m.setCenter(_focus(m.getZoom()));
    }
  }

  @override
  void dispose() {
    _observer?.disconnect();
    _marker?.setMap(null);
    _me?.setMap(null);
    for (final p in _pinMarkers) {
      p.setMap(null);
    }
    for (final c in _circles.values) {
      c.setMap(null);
    }
    for (final l in _labels.values) {
      l.$1.setMap(null);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null) return Center(child: Text(_error!));
    return HtmlElementView.fromTagName(tagName: 'div', onElementCreated: (o) => _onElement(o as web.Element));
  }
}
