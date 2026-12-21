import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/error/failure.dart';
import '../../domain/entities/address_suggestion.dart';
import '../../domain/entities/area_hint.dart';
import '../../domain/entities/biz_score.dart';
import '../../domain/entities/biz_type.dart';
import '../../domain/entities/nearby_better.dart';
import '../../domain/entities/place_query.dart';
import '../../domain/entities/place_score.dart';
import '../../domain/repositories/score_repository.dart';
import '../api/locscore_api.dart';
import '../cache/memory_cache.dart';
import '../mappers/score_mapper.dart';

class ScoreRepositoryImpl implements ScoreRepository {
  ScoreRepositoryImpl(this._api, {MemoryCache<PlaceScore>? compareCache, MemoryCache<BizScore>? scoreCache})
      : _compare = compareCache ?? MemoryCache(),
        _score = scoreCache ?? MemoryCache();

  final LocscoreApi _api;
  final MemoryCache<PlaceScore> _compare;
  final MemoryCache<BizScore> _score;
  List<BizType>? _bizTypes;
  final _nearby = MemoryCache<NearbyBetter>();
  final _hint = MemoryCache<AreaHint>();

  /// 면적을 넣은 결과와 안 넣은 결과는 기준이 달라 따로 둔다.
  static String _key(PlaceQuery p, double? areaM2) => areaM2 == null ? p.key : '${p.key}|a${LocscoreApi.areaText(areaM2)}';

  @override
  Future<PlaceScore> compare(PlaceQuery place, {double? areaM2}) async {
    final key = _key(place, areaM2);
    final hit = _compare.get(key);
    if (hit != null) return hit;
    final result = ScoreMapper.place(await _guard(() => _api.compare(place, areaM2: areaM2)));
    _compare.put(key, result);
    return result;
  }

  /// 캐시에 없는 자리만 POST /v1/compare_many 로 한 번에 부른다.
  /// 서버가 이 경로를 모르면(404·405, 옛 서버) 한 곳씩 /v1/compare 로 대신한다.
  @override
  Future<List<({PlaceScore? result, Object? error})>> compareMany(List<PlaceQuery> places, {double? areaM2}) async {
    final out = List<({PlaceScore? result, Object? error})?>.filled(places.length, null);
    final missing = <int>[];
    for (var i = 0; i < places.length; i++) {
      final hit = _compare.get(_key(places[i], areaM2));
      if (hit != null) {
        out[i] = (result: hit, error: null);
      } else {
        missing.add(i);
      }
    }
    if (missing.isNotEmpty) {
      try {
        final res = await _guard(() => _api.compareMany([for (final i in missing) places[i]], areaM2: areaM2));
        for (final item in res.items) {
          if (item.index < 0 || item.index >= missing.length) continue;
          final i = missing[item.index];
          if (item.ok && item.result != null) {
            final r = ScoreMapper.place(item.result!);
            _compare.put(_key(places[i], areaM2), r);
            out[i] = (result: r, error: null);
          } else {
            out[i] = (result: null, error: failureFor(item.status, item.detail ?? ''));
          }
        }
      } on _EndpointMissing {
        await Future.wait([for (final i in missing) _one(places[i], areaM2).then((r) => out[i] = r)]);
      }
    }
    return [for (final o in out) o ?? (result: null, error: const UnknownFailure())];
  }

  Future<({PlaceScore? result, Object? error})> _one(PlaceQuery q, double? areaM2) async {
    try {
      return (result: await compare(q, areaM2: areaM2), error: null);
    } catch (e) {
      return (result: null, error: e);
    }
  }

  @override
  Future<BizScore> score(PlaceQuery place, String bizCode, {double? areaM2}) async {
    final fromCompare = _compare.get(_key(place, areaM2))?.byCode(bizCode);
    if (fromCompare != null) return fromCompare;
    final key = '${_key(place, areaM2)}|$bizCode';
    final hit = _score.get(key);
    if (hit != null) return hit;
    final result = ScoreMapper.biz(await _guard(() => _api.score(place, bizCode, areaM2: areaM2)));
    _score.put(key, result);
    return result;
  }

  @override
  Future<List<BizType>> bizTypes() async =>
      _bizTypes ??= (await _guard(_api.bizTypes)).map(ScoreMapper.bizType).toList(growable: false);

  @override
  Future<List<AddressSuggestion>> suggest(String q, {int limit = 10}) async =>
      (await _guard(() => _api.suggest(q, limit: limit))).items.map(ScoreMapper.suggestion).toList(growable: false);

  /// 같은 자리는 한 번만 부른다(자리 결과 → 상세로 옮겨도 다시 부르지 않음).
  @override
  Future<AreaHint> areaHint(PlaceQuery place) async {
    final hit = _hint.get(place.key);
    if (hit != null) return hit;
    final r = ScoreMapper.areaHint(await _guard(() => _api.areaHint(place)));
    _hint.put(place.key, r);
    return r;
  }

  @override
  Future<NearbyBetter> nearbyBetter(PlaceQuery place, String bizCode, {int radiusM = 1000, int limit = 5}) async {
    final key = '${place.key}|$bizCode|$radiusM|$limit';
    final hit = _nearby.get(key);
    if (hit != null) return hit;
    final r = ScoreMapper.nearby(await _guard(() => _api.nearbyBetter(place, bizCode, radiusM: radiusM, limit: limit)));
    _nearby.put(key, r);
    return r;
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if ((code == 404 || code == 405) && e.requestOptions.path == '/v1/compare_many') throw const _EndpointMissing();
      throw mapDioError(e);
    } on Failure {
      rethrow;
    } catch (e, st) {
      // 응답 모양이 예상과 다름(파싱 실패 등).
      debugPrint('[api] unexpected: $e\n$st');
      throw const UnknownFailure();
    }
  }
}

/// dio 호출을 감싸 오류를 Failure 로 바꾼다(다른 저장소도 쓴다).
Future<T> guardApi<T>(Future<T> Function() call) async {
  try {
    return await call();
  } on DioException catch (e) {
    if (e.type == DioExceptionType.cancel) throw const CancelledFailure();
    throw mapDioError(e);
  } on Failure {
    rethrow;
  } catch (e, st) {
    debugPrint('[api] unexpected: $e\n$st');
    throw const UnknownFailure();
  }
}

class _EndpointMissing implements Exception {
  const _EndpointMissing();
}

/// HTTP 오류 → 앱 Failure (가이드 9장).
Failure mapDioError(DioException e) {
  final res = e.response;
  if (res == null) return const NetworkFailure();
  final detail = res.data is Map ? (res.data as Map)['detail'] : null;
  return failureFor(res.statusCode ?? 0, detail is String ? detail : '', raw: res.data);
}

/// 상태 코드·detail → Failure. compare_many 의 자리별 결과에도 쓴다.
Failure failureFor(int status, String text, {Object? raw}) {
  switch (status) {
    case 404:
      return text.startsWith('주소를 찾지 못함')
          ? const NotFoundFailure('주소를 찾지 못했어요. 추천 주소에서 선택하거나 지도에서 자리를 선택해 주세요.', kind: NotFoundKind.address)
          : const NotFoundFailure('이 위치는 점수가 없어요. 위치를 조금 옮겨 다시 선택해 주세요.', kind: NotFoundKind.score);
    case 422:
      debugPrint('[api] 422 bad input: ${raw ?? text}');
      return const BadInputFailure();
    case 503:
      return const ServerNotReadyFailure();
    default:
      return const UnknownFailure();
  }
}
