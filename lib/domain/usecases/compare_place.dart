import '../entities/place_query.dart';
import '../entities/place_score.dart';
import '../repositories/score_repository.dart';

/// 한 자리, 모든 업종.
class ComparePlace {
  const ComparePlace(this._repo);

  final ScoreRepository _repo;

  Future<PlaceScore> call(PlaceQuery place, {double? areaM2}) => _repo.compare(place, areaM2: areaM2);
}
