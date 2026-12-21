import '../entities/biz_type.dart';
import '../repositories/score_repository.dart';

/// 업종 목록(하드코딩하지 않는다).
class GetBizTypes {
  const GetBizTypes(this._repo);

  final ScoreRepository _repo;

  Future<List<BizType>> call() => _repo.bizTypes();
}
