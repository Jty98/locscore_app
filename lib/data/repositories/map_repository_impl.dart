import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/map_layer.dart';
import '../../domain/repositories/map_repository.dart';
import '../api/locscore_api.dart';
import '../dto/locscore_dto.dart';
import '../mappers/score_mapper.dart';
import 'score_repository_impl.dart' show guardApi;

/// 지도 레이어. 배달 상권은 하루 한 번 받아 기기에 저장(약 110KB).
/// 나머지는 화면보다 넓은 범위를 격자에 맞춰 받아 두고, 화면이 그 안에 있으면 다시 묻지 않는다.
class MapRepositoryImpl implements MapRepository {
  MapRepositoryImpl(this._api, this._prefs, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final LocscoreApi _api;
  final SharedPreferencesAsync _prefs;
  final DateTime Function() _now;

  List<MapLayerInfo>? _layers;
  MapCircles? _delivery;
  final _circles = <_Area>[];
  final _tokens = <String, CancelToken>{};

  static const deliveryKey = 'delivery_zones_v1';
  static const deliveryTtl = Duration(days: 1);

  /// 받아 둔 범위를 기억하는 시간·개수.
  static const areaTtl = Duration(minutes: 10);
  static const maxAreas = 40;

  /// 화면 폭·높이에 이만큼씩 사방으로 더 받는다.
  static const margin = 0.25;

  static const layersKey = 'map_layers_v1';

  /// 레이어 목록은 앱을 켤 때 한 번 받아 두고, 받지 못하면 마지막으로 받은 것을 쓴다.
  @override
  Future<List<MapLayerInfo>> layers() async {
    if (_layers != null) return _layers!;
    try {
      final dtos = await guardApi(_api.mapLayers);
      try {
        await _prefs.setString(layersKey, jsonEncode([for (final d in dtos) d.raw]));
      } catch (e) {
        debugPrint('[map] 레이어 목록 저장 실패: $e');
      }
      return _layers = dtos.map(ScoreMapper.layer).toList(growable: false);
    } catch (e) {
      final saved = await _readSavedLayers();
      if (saved != null) return _layers = saved;
      rethrow;
    }
  }

  Future<List<MapLayerInfo>?> _readSavedLayers() async {
    try {
      final s = await _prefs.getString(layersKey);
      if (s == null) return null;
      return [
        for (final j in (jsonDecode(s) as List).whereType<Map>()) ScoreMapper.layer(MapLayerDto.fromJson(j.cast<String, dynamic>())),
      ];
    } catch (e) {
      debugPrint('[map] 레이어 목록 저장본 읽기 실패: $e');
      return null;
    }
  }

  Future<MapLayerInfo?> _layer(String id) async {
    try {
      return (await layers()).where((l) => l.id == id).firstOrNull;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<MapCircles> circles(String layerId, {String? bizCode, required MapViewport viewport, bool withinSido = false}) async {
    final wide = requestBounds(viewport.bounds);
    final screen = clampToService(viewport.bounds);
    if (wide == null || screen == null) {
      // 화면이 서버가 다루는 범위(한국) 밖이면 묻지 않는다.
      return MapCircles(layer: layerId, bizCode: bizCode, basis: '', items: const []);
    }
    final z = viewport.zoom.floor();
    // 묶음 크기 표가 있으면 같은 묶음 단계 안의 확대·축소는 같은 원이다 → 단계로 묶어 기억한다.
    final want = (await _layer(layerId))?.blockFor(viewport.zoom);
    final group = [layerId, bizCode, want == null ? 'z$z' : 'b$want', withinSido].join('|');
    final hit = _find(group, viewport.bounds);
    if (hit != null) return hit;

    var r = await _fetch(layerId, bizCode, wide, z, withinSido);
    var got = wide;
    // 범위가 넓어 서버가 원을 더 크게 묶었으면(max_items 초과), 화면 범위만 다시 받아 원래 크기로 보여 준다.
    if (want != null && (r.blockM ?? 0) > want) {
      r = await _fetch(layerId, bizCode, screen, z, withinSido);
      got = screen;
    }
    _remember(_Area(group, got, r, _now()));
    return r;
  }

  Future<MapCircles> _fetch(String layerId, String? bizCode, MapBounds b, int z, bool withinSido) async {
    _tokens.remove(layerId)?.cancel();
    final token = _tokens[layerId] = CancelToken();
    try {
      return ScoreMapper.circles(await guardApi(() => _api.mapCircles(layerId,
          bizType: bizCode, bounds: b, zoom: z, withinSido: withinSido, cancel: token)));
    } finally {
      if (identical(_tokens[layerId], token)) _tokens.remove(layerId);
    }
  }

  MapCircles? _find(String group, MapBounds b) {
    final now = _now();
    _circles.removeWhere((a) => now.difference(a.at) > areaTtl);
    for (final a in _circles.reversed) {
      if (a.group == group && _covers(a.bounds, b)) return a.circles;
    }
    return null;
  }

  void _remember(_Area a) {
    _circles.removeWhere((o) => o.group == a.group && _covers(a.bounds, o.bounds));
    if (_circles.length >= maxAreas) _circles.removeAt(0);
    _circles.add(a);
  }

  static bool _covers(MapBounds outer, MapBounds inner) =>
      outer.minLat <= inner.minLat && outer.minLon <= inner.minLon && outer.maxLat >= inner.maxLat && outer.maxLon >= inner.maxLon;

  /// 화면을 [margin]만큼 넓힌 뒤 격자(화면 크기의 약 1/4, 2의 거듭제곱 도)에 맞춰 바깥쪽으로 늘린다.
  /// 조금 움직인 화면도 같은 범위 안에 들어 다시 묻지 않고, 서버에 가는 값도 같아진다.
  @visibleForTesting
  static MapBounds? requestBounds(MapBounds v) {
    final h = v.maxLat - v.minLat, w = v.maxLon - v.minLon;
    final span = math.max(h, w);
    if (!(span > 0)) return clampToService(v);
    final g = math.pow(2, (math.log(span / 4) / math.ln2).floor()).toDouble();
    double down(double x) => (x / g).floor() * g;
    double up(double x) => (x / g).ceil() * g;
    return clampToService(MapBounds(
      minLat: down(v.minLat - h * margin),
      minLon: down(v.minLon - w * margin),
      maxLat: up(v.maxLat + h * margin),
      maxLon: up(v.maxLon + w * margin),
    ));
  }

  /// 서버가 받는 범위(한국 둘레). 밖이면 422 를 주므로 잘라서 보낸다.
  static const serviceArea = MapBounds(minLat: 32.5, minLon: 124.0, maxLat: 39.5, maxLon: 132.5);

  /// 서버 범위로 자른다. 겹치는 곳이 없으면 null.
  @visibleForTesting
  static MapBounds? clampToService(MapBounds b) {
    const s = serviceArea;
    final r = MapBounds(
      minLat: math.max(s.minLat, b.minLat),
      minLon: math.max(s.minLon, b.minLon),
      maxLat: math.min(s.maxLat, b.maxLat),
      maxLon: math.min(s.maxLon, b.maxLon),
    );
    return r.minLat < r.maxLat && r.minLon < r.maxLon ? r : null;
  }

  @override
  Future<MapCircles> deliveryZones() async {
    if (_delivery != null) return _delivery!;
    final saved = await _readSaved();
    if (saved != null && _now().difference(saved.$1) < deliveryTtl) return _delivery = saved.$2;
    try {
      final raw = await guardApi(_api.deliveryZonesRaw);
      final c = ScoreMapper.circles(MapCirclesDto.fromJson(raw));
      _delivery = c;
      await _prefs.setString(deliveryKey, jsonEncode({'at': _now().toIso8601String(), 'data': raw}));
      return c;
    } catch (e) {
      // 받지 못하면 오래된 저장본이라도 쓴다.
      if (saved != null) return _delivery = saved.$2;
      rethrow;
    }
  }

  Future<(DateTime, MapCircles)?> _readSaved() async {
    try {
      final s = await _prefs.getString(deliveryKey);
      if (s == null) return null;
      final j = jsonDecode(s) as Map<String, dynamic>;
      final at = DateTime.tryParse(j['at'] as String? ?? '');
      if (at == null) return null;
      return (at, ScoreMapper.circles(MapCirclesDto.fromJson((j['data'] as Map).cast<String, dynamic>())));
    } catch (e) {
      debugPrint('[map] 배달 상권 저장본 읽기 실패: $e');
      return null;
    }
  }
}

class _Area {
  _Area(this.group, this.bounds, this.circles, this.at);

  final String group;
  final MapBounds bounds;
  final MapCircles circles;
  final DateTime at;
}
