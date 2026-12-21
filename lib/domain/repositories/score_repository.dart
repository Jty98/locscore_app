import '../entities/address_suggestion.dart';
import '../entities/area_hint.dart';
import '../entities/biz_score.dart';
import '../entities/biz_type.dart';
import '../entities/nearby_better.dart';
import '../entities/place_query.dart';
import '../entities/place_score.dart';

/// 점수 저장소 약속. data 층이 구현한다. 실패는 core `Failure` 로 던진다.
abstract interface class ScoreRepository {
  /// [areaM2]: 예정 면적(㎡). 주면 점수가 면적 반영 값으로 온다. 안 주면 입지만 본 값.
  Future<PlaceScore> compare(PlaceQuery place, {double? areaM2});

  /// 여러 자리 한 번에. 보낸 순서 그대로, 자리마다 결과 또는 실패 이유(core Failure).
  Future<List<({PlaceScore? result, Object? error})>> compareMany(List<PlaceQuery> places, {double? areaM2});

  /// 같은 자리 비교 결과가 캐시에 있으면 다시 부르지 않는다.
  Future<BizScore> score(PlaceQuery place, String bizCode, {double? areaM2});

  /// 이 자리의 면적 기본값(같은 건물 가게들의 면적). 기록이 없으면 found=false.
  Future<AreaHint> areaHint(PlaceQuery place);

  Future<List<BizType>> bizTypes();

  Future<List<AddressSuggestion>> suggest(String q, {int limit = 10});

  /// 같은 업종으로 근처에 더 유리한 자리(반경 [radiusM], 최대 [limit]곳).
  Future<NearbyBetter> nearbyBetter(PlaceQuery place, String bizCode, {int radiusM = 1000, int limit = 5});
}
