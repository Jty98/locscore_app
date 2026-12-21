import '../entities/nearby_better.dart';
import '../entities/place_query.dart';
import '../repositories/score_repository.dart';

/// 같은 업종으로 근처에 더 유리한 자리(상세 화면 아래).
class GetNearbyBetter {
  const GetNearbyBetter(this._repo);

  final ScoreRepository _repo;

  Future<NearbyBetter> call(PlaceQuery place, String bizCode) => _repo.nearbyBetter(place, bizCode);
}
