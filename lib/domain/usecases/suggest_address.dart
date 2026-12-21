import '../entities/address_suggestion.dart';
import '../repositories/score_repository.dart';

/// 주소 입력 도움말. 2자 미만이면 부르지 않는다(서버 최소 길이).
class SuggestAddress {
  const SuggestAddress(this._repo);

  final ScoreRepository _repo;
  static const minLength = 2;

  Future<List<AddressSuggestion>> call(String q, {int limit = 10}) async {
    final t = q.trim();
    if (t.length < minLength) return const [];
    return _repo.suggest(t.length > 100 ? t.substring(0, 100) : t, limit: limit);
  }
}
