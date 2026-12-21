import '../entities/place_comparison.dart';
import '../entities/place_query.dart';
import '../repositories/score_repository.dart';

/// 여러 자리를 한꺼번에 비교(POST /v1/compare_many). 실패한 자리는 따로 표시한다.
class CompareMany {
  const CompareMany(this._repo);

  final ScoreRepository _repo;
  static const maxPlaces = 5;

  Future<PlaceComparison> call(List<({PlaceQuery query, String name})> places, {double? areaM2}) async {
    final list = places.take(maxPlaces).toList();
    final results = await _repo.compareMany([for (final p in list) p.query], areaM2: areaM2);
    return PlaceComparison([
      for (var i = 0; i < list.length; i++)
        ComparedPlace(
          index: i + 1,
          query: list[i].query,
          name: list[i].name,
          result: results[i].result,
          error: results[i].error,
        ),
    ]);
  }
}
