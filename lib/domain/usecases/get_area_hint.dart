import '../entities/area_hint.dart';
import '../entities/place_query.dart';
import '../repositories/score_repository.dart';

/// 이 자리(주소·좌표)의 면적 기본값. 주소를 고를 때 한 번 부른다.
class GetAreaHint {
  const GetAreaHint(this._repo);

  final ScoreRepository _repo;

  Future<AreaHint> call(PlaceQuery place) => _repo.areaHint(place);
}
