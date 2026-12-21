import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/core/di/providers.dart';
import 'package:locscore_app/core/error/failure.dart';
import 'package:locscore_app/domain/entities/place_query.dart';
import 'package:locscore_app/presentation/common/score_texts.dart';
import 'package:locscore_app/presentation/compare/compare_notifier.dart';
import 'package:locscore_app/presentation/detail/detail_notifier.dart';
import 'package:locscore_app/presentation/search/search_notifier.dart';
import 'package:locscore_app/util/format.dart';

import '../support/fake_repository.dart';

ProviderContainer container(FakeScoreRepository repo) {
  final c = ProviderContainer(
    overrides: [
      scoreRepositoryProvider.overrideWithValue(repo),
      recentSearchStoreProvider.overrideWithValue(FakeRecentStore()),
    ],
    retry: (_, _) => null,
  );
  addTearDown(c.dispose);
  return c;
}

const addr = AddressQuery('서울특별시 중구 세종대로 110');

void main() {
  test('주소 입력: 300ms 쉬어야 한 번 부른다', () async {
    final repo = FakeScoreRepository();
    final c = container(repo);
    final sub = c.listen(searchProvider, (_, _) {});
    final n = c.read(searchProvider.notifier);
    n.onQueryChanged('세종');
    await Future<void>.delayed(const Duration(milliseconds: 100));
    n.onQueryChanged('세종대');
    await Future<void>.delayed(const Duration(milliseconds: 100));
    n.onQueryChanged('세종대로');
    expect(repo.suggestCalls, isEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(repo.suggestCalls, ['세종대로']);
    expect(sub.read().suggestions, isNotEmpty);
    expect(sub.read().loadingSuggestions, isFalse);
  });

  test('한 글자로 줄이면 후보를 비우고 부르지 않는다', () async {
    final repo = FakeScoreRepository();
    final c = container(repo);
    final sub = c.listen(searchProvider, (_, _) {});
    c.read(searchProvider.notifier).onQueryChanged('세');
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(repo.suggestCalls, isEmpty);
    expect(sub.read().suggestions, isEmpty);
  });

  test('도움말 실패는 문구로', () async {
    final c = container(FakeScoreRepository(fail: const NetworkFailure()));
    final sub = c.listen(searchProvider, (_, _) {});
    c.read(searchProvider.notifier).onQueryChanged('세종대로');
    await Future<void>.delayed(const Duration(milliseconds: 400));
    expect(sub.read().suggestError, const NetworkFailure().message);
  });

  test('최근 검색 기억', () async {
    final c = container(FakeScoreRepository());
    final sub = c.listen(searchProvider, (_, _) {});
    await c.read(searchProvider.notifier).remember('서울특별시 중구 세종대로 110');
    expect(sub.read().recent, ['서울특별시 중구 세종대로 110']);
  });

  test('비교: 로딩 → 결과', () async {
    final c = container(FakeScoreRepository());
    final sub = c.listen(compareProvider(addr), (_, _) {});
    expect(sub.read().isLoading, isTrue);
    final p = await c.read(compareProvider(addr).future);
    expect(p.results.first.code, 'pharmacies');
  });

  test('비교: 오류 → Failure', () async {
    final c = container(FakeScoreRepository(fail: const ServerNotReadyFailure()));
    final sub = c.listen(compareProvider(addr), (_, _) {});
    await expectLater(c.read(compareProvider(addr).future), throwsA(isA<ServerNotReadyFailure>()));
    expect(sub.read().error, isA<ServerNotReadyFailure>());
  });

  test('상세', () async {
    final c = container(FakeScoreRepository());
    final args = (place: addr, bizCode: 'cafe');
    c.listen(detailProvider(args), (_, _) {});
    expect((await c.read(detailProvider(args).future)).name, '카페');
  });

  group('표시 문구(가이드 7장)', () {
    test('업종 기본 폐업률·지역·받침', () async {
      final p = await FakeScoreRepository().compare(addr);
      final cafe = p.byCode('cafe')!;
      expect(ScoreTexts.baseHeadline('카페', cafe.base!), '카페 10곳 중 약 3곳이 3년 안에 폐업해요');
      expect(ScoreTexts.baseRates(cafe.base!).map((r) => '${r.label} ${r.value}').join(' · '), '전국 평균 32% · 서울 평균 35% · 중구 평균 27%');
      expect(ScoreTexts.baseSpreadNote(cafe.base!), isNull); // spread 큼
      expect(ScoreTexts.sidoRank(cafe), '서울 안에서는 매우 높은 편');
      expect(ScoreTexts.vsTypical(cafe), '카페 평균보다 −23.2%p');
      expect(ScoreTexts.siteShort(p.site), '최근 5년 폐업 17곳 · 영업 중 5곳');
    });

    test('지역 차이 작은 업종', () async {
      final p = await FakeScoreRepository().compare(addr);
      final small = p.results.map((r) => r.base).whereType<Object>().cast().where((b) => !b.regionalDiffBig);
      for (final b in small) {
        expect(ScoreTexts.baseSpreadNote(b), '지역별 차이가 작은 업종이에요');
      }
    });

    test('숫자 형식', () {
      expect(signedPp(-7.44), '−7.4%p');
      expect(signedPp(2.5), '+2.5%p');
      expect(signedPp(0.01), '±0.0%p');
      expect(pct(0.5718), '57%');
      expect(thousands(1234567), '1,234,567');
    });
  });
}
