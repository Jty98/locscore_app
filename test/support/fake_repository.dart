import 'dart:typed_data';

import 'package:locscore_app/core/error/failure.dart';
import 'package:locscore_app/data/dto/locscore_dto.dart';
import 'package:locscore_app/data/local/recent_search_store.dart';
import 'package:locscore_app/data/local/store_area_store.dart';
import 'package:locscore_app/data/mappers/score_mapper.dart';
import 'package:locscore_app/domain/entities/address_suggestion.dart';
import 'package:locscore_app/domain/entities/area_hint.dart';
import 'package:locscore_app/domain/entities/biz_score.dart';
import 'package:locscore_app/domain/entities/biz_type.dart';
import 'package:locscore_app/domain/entities/favorite_place.dart';
import 'package:locscore_app/domain/entities/map_layer.dart';
import 'package:locscore_app/domain/entities/nearby_better.dart';
import 'package:locscore_app/domain/entities/place_photo.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/domain/entities/place_score.dart';
import 'package:locscore_app/domain/repositories/favorite_repository.dart';
import 'package:locscore_app/domain/repositories/map_repository.dart';
import 'package:locscore_app/domain/repositories/photo_repository.dart';
import 'package:locscore_app/domain/repositories/score_repository.dart';

import 'fixtures.dart';

/// fixture 를 돌려주는 가짜 저장소.
class FakeScoreRepository implements ScoreRepository {
  FakeScoreRepository({
    this.compareFixture = 'compare_address.json',
    this.fail,
    this.byKey = const {},
    this.failKeys = const {},
    this.nearbyFixture = 'nearby_better.json',
    this.areaFixture = 'compare_area.json',
    this.hintFixture,
  });

  /// 면적 기본값 fixture. null 이면 기록 없음(found=false).
  final String? hintFixture;
  final hintCalls = <String>[];

  @override
  Future<AreaHint> areaHint(PlaceQuery place) async {
    hintCalls.add(place.key);
    if (hintFixture == null) return const AreaHint(found: false);
    return ScoreMapper.areaHint(AreaHintDto.fromJson(fixtureMap(hintFixture!)));
  }

  /// 예정 면적을 준 조회가 돌려주는 fixture.
  final String areaFixture;
  final areaCalls = <double?>[];

  final String nearbyFixture;
  final nearbyCalls = <String>[];

  final String compareFixture;
  final Failure? fail;

  /// 자리 key → fixture (여러 곳 비교).
  final Map<String, String> byKey;
  final Set<String> failKeys;
  final suggestCalls = <String>[];
  final compareCalls = <String>[];

  @override
  Future<PlaceScore> compare(PlaceQuery place, {double? areaM2}) async {
    compareCalls.add(place.key);
    areaCalls.add(areaM2);
    if (fail != null) throw fail!;
    if (failKeys.contains(place.key)) throw const NotFoundFailure('이 위치는 점수가 없어요.', kind: NotFoundKind.score);
    return ScoreMapper.place(CompareOutDto.fromJson(fixtureMap(areaM2 != null ? areaFixture : (byKey[place.key] ?? compareFixture))));
  }

  final compareManyCalls = <List<String>>[];

  @override
  Future<List<({PlaceScore? result, Object? error})>> compareMany(List<PlaceQuery> places, {double? areaM2}) async {
    compareManyCalls.add([for (final p in places) p.key]);
    return [
      for (final p in places)
        await compare(p, areaM2: areaM2).then<({PlaceScore? result, Object? error})>((r) => (result: r, error: null),
            onError: (Object e) => (result: null, error: e)),
    ];
  }

  @override
  Future<BizScore> score(PlaceQuery place, String bizCode, {double? areaM2}) async {
    if (fail != null) throw fail!;
    return (await compare(place, areaM2: areaM2)).byCode(bizCode) ??
        ScoreMapper.biz(ScoreOutDto.fromJson(fixtureMap('score_$bizCode.json')));
  }

  @override
  Future<NearbyBetter> nearbyBetter(PlaceQuery place, String bizCode, {int radiusM = 1000, int limit = 5}) async {
    nearbyCalls.add('${place.key}|$bizCode');
    return ScoreMapper.nearby(NearbyBetterDto.fromJson(fixtureMap(nearbyFixture)));
  }

  @override
  Future<List<BizType>> bizTypes() async =>
      (fixture('biz_types.json') as List).map((e) => ScoreMapper.bizType(BizTypeDto.fromJson(e))).toList();

  @override
  Future<List<AddressSuggestion>> suggest(String q, {int limit = 10}) async {
    suggestCalls.add(q);
    if (fail != null) throw fail!;
    return SuggestOutDto.fromJson(fixtureMap('suggest.json')).items.map(ScoreMapper.suggestion).toList();
  }
}

/// 예정 면적 저장소(메모리).
class FakeAreaStore implements StoreAreaStore {
  FakeAreaStore([this.m2]);

  double? m2;
  bool pyeong = false;

  @override
  Future<double?> load() async => m2;

  @override
  Future<void> save(double? v) async => m2 = v;

  @override
  Future<bool> loadUsesPyeong() async => pyeong;

  @override
  Future<void> saveUsesPyeong(bool v) async => pyeong = v;

  var autoOff = <String>[];

  @override
  Future<List<String>> loadAutoOff() async => autoOff;

  @override
  Future<void> saveAutoOff(List<String> keys) async => autoOff = keys;

  String? biz;

  @override
  Future<String?> loadBiz() async => biz;

  @override
  Future<void> saveBiz(String? code) async => biz = code;
}

class FakeRecentStore implements RecentSearchStore {
  final items = <String>[];

  @override
  Future<List<String>> load() async => List.of(items);

  @override
  Future<List<String>> add(String address) async {
    items
      ..remove(address)
      ..insert(0, address);
    return List.of(items);
  }

  @override
  Future<void> clear() async => items.clear();
}

class FakeFavoriteRepository implements FavoriteRepository {
  FakeFavoriteRepository([List<FavoritePlace>? initial]) : items = [...?initial];

  final List<FavoritePlace> items;

  @override
  Future<List<FavoritePlace>> load() async => List.of(items);

  @override
  Future<List<FavoritePlace>> save(FavoritePlace place) async {
    items
      ..removeWhere((f) => f.id == place.id)
      ..insert(0, place);
    return List.of(items);
  }

  @override
  Future<List<FavoritePlace>> remove(String id) async {
    items.removeWhere((f) => f.id == id);
    return List.of(items);
  }
}

/// 기기 안 사진 저장소 대신(그림 변환 없이 바이트를 그대로 둔다).
class FakePhotoRepository implements PhotoRepository {
  FakePhotoRepository([Map<String, Uint8List>? seed]) {
    for (final e in (seed ?? const <String, Uint8List>{}).entries) {
      bytes[e.key] = e.value;
      meta[e.key] = PlacePhoto(placeKey: e.key, savedAt: DateTime(2026, 12, 14), fromCamera: true, onSite: true);
    }
  }

  final bytes = <String, Uint8List>{};
  final meta = <String, PlacePhoto>{};

  @override
  Future<Map<String, PlacePhoto>> loadAll() async => Map.of(meta);

  @override
  Future<Uint8List?> thumb(String placeKey) async => bytes[placeKey];

  @override
  Future<Uint8List?> full(String placeKey) async => bytes[placeKey];

  @override
  Future<PlacePhoto> save(String placeKey, Uint8List original, {required bool fromCamera, bool? onSite}) async {
    bytes[placeKey] = original;
    return meta[placeKey] =
        PlacePhoto(placeKey: placeKey, savedAt: DateTime(2026, 12, 14), fromCamera: fromCamera, onSite: onSite);
  }

  @override
  Future<void> remove(String placeKey) async {
    bytes.remove(placeKey);
    meta.remove(placeKey);
  }
}

/// 지도 레이어 가짜 저장소(fixture).
class FakeMapRepository implements MapRepository {
  final circleCalls = <String>[];

  @override
  Future<List<MapLayerInfo>> layers() async =>
      (fixture('map_layers.json') as List).map((e) => ScoreMapper.layer(MapLayerDto.fromJson(e))).toList();

  @override
  Future<MapCircles> circles(String layerId, {String? bizCode, required MapViewport viewport, bool withinSido = false}) async {
    circleCalls.add('$layerId|$bizCode|${viewport.zoom.floor()}|$withinSido');
    return ScoreMapper.circles(MapCirclesDto.fromJson(fixtureMap('map_${layerId == 'favorable' ? 'favorable' : 'region_rates'}.json')));
  }

  @override
  Future<MapCircles> deliveryZones() async =>
      ScoreMapper.circles(MapCirclesDto.fromJson(fixtureMap('map_delivery_zones.json')));
}
