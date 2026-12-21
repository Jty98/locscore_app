import '../entities/biz_score.dart';
import '../entities/place_query.dart';
import '../repositories/score_repository.dart';

/// 한 자리, 한 업종(업종을 먼저 고른 사용자).
class GetBizScore {
  const GetBizScore(this._repo);

  final ScoreRepository _repo;

  Future<BizScore> call(PlaceQuery place, String bizCode, {double? areaM2}) => _repo.score(place, bizCode, areaM2: areaM2);
}
