import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/favorite_place.dart';
import '../../domain/entities/place_query.dart';
import '../../domain/repositories/favorite_repository.dart';
import '../../util/lat_lng.dart';

/// 즐겨찾기를 기기 안(shared_preferences)에 JSON 으로 둔다. 서버로 보내지 않는다.
class FavoriteStore implements FavoriteRepository {
  FavoriteStore(this._prefs);

  final SharedPreferencesAsync _prefs;
  static const _key = 'favorites_v1';
  static const max = 50;

  @override
  Future<List<FavoritePlace>> load() async {
    final raw = await _prefs.getString(_key);
    if (raw == null) return const [];
    try {
      return (jsonDecode(raw) as List).map((e) => decode((e as Map).cast<String, dynamic>())).whereType<FavoritePlace>().toList();
    } catch (e) {
      debugPrint('[favorites] 읽기 실패, 비움: $e');
      return const [];
    }
  }

  @override
  Future<List<FavoritePlace>> save(FavoritePlace place) async {
    final list = [place, ...(await load()).where((f) => f.id != place.id)].take(max).toList();
    await _write(list);
    return list;
  }

  @override
  Future<List<FavoritePlace>> remove(String id) async {
    final list = (await load()).where((f) => f.id != id).toList();
    await _write(list);
    return list;
  }

  Future<void> _write(List<FavoritePlace> list) => _prefs.setString(_key, jsonEncode(list.map(encode).toList()));

  static Map<String, dynamic> encode(FavoritePlace f) => {
        'q': f.query.key,
        'name': f.name,
        if (f.position != null) 'lat': f.position!.lat,
        if (f.position != null) 'lon': f.position!.lon,
        if (f.region != null) 'region': f.region,
        'at': f.savedAt.toIso8601String(),
      };

  static FavoritePlace? decode(Map<String, dynamic> j) {
    final q = PlaceQuery.fromKey(j['q'] as String? ?? '');
    if (q == null) return null;
    final lat = (j['lat'] as num?)?.toDouble();
    final lon = (j['lon'] as num?)?.toDouble();
    return FavoritePlace(
      query: q,
      name: j['name'] as String? ?? q.label,
      position: lat != null && lon != null ? LatLng(lat, lon) : null,
      region: j['region'] as String?,
      savedAt: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
