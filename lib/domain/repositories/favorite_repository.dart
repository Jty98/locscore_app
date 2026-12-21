import '../entities/favorite_place.dart';

/// 즐겨찾기 저장소 약속(기기 안). data 층이 구현한다.
abstract interface class FavoriteRepository {
  Future<List<FavoritePlace>> load();

  /// 같은 자리(id)가 있으면 바꾼다. 새 목록을 돌려준다(최근 저장한 것이 앞).
  Future<List<FavoritePlace>> save(FavoritePlace place);

  Future<List<FavoritePlace>> remove(String id);
}
