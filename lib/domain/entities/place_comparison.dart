import '../../util/lat_lng.dart';
import 'biz_score.dart';
import 'place_query.dart';
import 'place_score.dart';

/// 여러 곳 비교의 한 자리. 한 곳이 실패해도 나머지는 보여 준다.
class ComparedPlace {
  const ComparedPlace({required this.index, required this.query, required this.name, this.result, this.error});

  /// 1부터. 지도 표시 번호.
  final int index;
  final PlaceQuery query;
  final String name;
  final PlaceScore? result;

  /// 실패 이유(core Failure). domain 은 core 를 모르므로 Object.
  final Object? error;

  bool get ok => result != null;
  LatLng? get position => result?.position;
}

/// 한 업종에서의 자리 순위 한 줄.
class PlaceRank {
  const PlaceRank({required this.rank, required this.place, required this.score});

  final int rank;
  final ComparedPlace place;
  final BizScore score;
}

/// 여러 곳 비교 결과와 규칙.
///
/// 같은 업종 안에서는 자리끼리 생존 확률·점수를 바로 비교할 수 있다(업종끼리 비교와 다름).
class PlaceComparison {
  const PlaceComparison(this.places);

  /// 생존 확률 차이가 이보다 작으면 '비슷'으로 본다(%p).
  /// 모델은 자리를 대략 가르는 수준(AUC 0.62)이라 1~2%p 차이로 순위를 매기지 않는다 — 앱에서 정한 값.
  static const similarPp = 2.0;

  static bool similar(double pA, double pB) => ((pA - pB).abs() * 100) < similarPp;

  final List<ComparedPlace> places;

  List<ComparedPlace> get succeeded => places.where((p) => p.ok).toList(growable: false);

  /// 결과가 있는 업종(첫 자리의 서버 순서를 따르고, 다른 자리에만 있는 업종을 뒤에).
  List<({String code, String name})> get bizTypes {
    final seen = <String>{};
    final out = <({String code, String name})>[];
    for (final p in succeeded) {
      for (final r in p.result!.results) {
        if (seen.add(r.code)) out.add((code: r.code, name: r.name));
      }
    }
    return out;
  }

  /// 한 업종에서 자리 순위: 3년 생존 확률 높은 순. 같으면 입력 순서.
  List<PlaceRank> rankFor(String bizCode) {
    final rows = <(ComparedPlace, BizScore)>[
      for (final p in succeeded)
        if (p.result!.byCode(bizCode) case final s?) (p, s),
    ]..sort((a, b) {
        final c = b.$2.pSurvive3y.compareTo(a.$2.pSurvive3y);
        return c != 0 ? c : a.$1.index.compareTo(b.$1.index);
      });
    return [for (var i = 0; i < rows.length; i++) PlaceRank(rank: i + 1, place: rows[i].$1, score: rows[i].$2)];
  }

  /// 업종마다 가장 나은 자리.
  List<({String code, String name, PlaceRank best, int count})> get bestPerBiz => [
        for (final b in bizTypes)
          if (rankFor(b.code) case final r when r.isNotEmpty) (code: b.code, name: b.name, best: r.first, count: r.length),
      ];
}
