import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../presentation/common/model_facts.dart';
import '../../presentation/common/score_texts.dart';
import '../../util/format.dart';
import '../widgets/section_card.dart';

/// 소개: 무엇을 보는지·한계·자료 출처.
class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('서비스 안내')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text('가게 자리와 업종을 선택하면, 그 자리에 문을 연 가게가 3년 뒤에도 영업하고 있을 가능성을 공공데이터로 추정해 보여 드려요.',
                style: t.bodyLarge),
            const SizedBox(height: 16),
            SectionCard(
              title: '결과 보는 법',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
                Text('· 업종 평균 대비(%p): 해당 업종 평균보다 이 자리가 얼마나 유리한지를 나타내요. 업종끼리 비교할 때는 이 값을 보세요.'),
                SizedBox(height: 4),
                Text('· 등급·점수(0~100): 최근 개업한 같은 업종 가게들 가운데 이 자리가 어느 정도 위치인지를 나타내요. 업종이 다르면 비교할 수 없어요.'),
                SizedBox(height: 4),
                Text('· 업종 평균 폐업률: 그 업종이 3년 안에 폐업한 실제 비율이에요. 노래연습장처럼 원래 폐업이 드문 업종도 있어요.'),
                SizedBox(height: 4),
                Text('· 시·도 기준 점수: 전국 기준으로는 서울 대부분이 불리하게 나오기 때문에, 같은 시·도 안에서 비교한 점수도 함께 보여 드려요.'),
              ]),
            ),
            const SizedBox(height: 12),
            const AccuracyCard(),
            const SizedBox(height: 12),
            SectionCard(
              title: '유의할 점',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(padding: EdgeInsets.only(bottom: 4), child: Text('· 공공데이터(인허가·통계·건축물대장) 기준이라 실제 간판·영업 상태와 다를 수 있어요.')),
                for (final l in ScoreTexts.limits) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('· $l')),
              ]),
            ),
            const SizedBox(height: 12),
            const SectionCard(
              title: '자료 출처',
              child: Text('행정안전부 지방행정 인허가(LOCALDATA), 통계청 SGIS, 소상공인시장진흥공단 상가(상권)정보, '
                  '국토교통부 건축물대장 등 공공데이터. 지도: NAVER Maps. 글꼴: Pretendard 기반 LocscoreSans(SIL OFL 1.1).'),
            ),
            const SizedBox(height: 12),
            const SectionCard(
              title: '개인정보',
              child: Text('로그인이 필요 없고, 개인정보를 저장하지 않아요. 최근 검색한 주소는 이 기기에만 저장돼요. '
                  '내 위치는 자리를 찾을 때만 사용하고 저장하지 않아요.'),
            ),
            const SizedBox(height: 12),
            Caption('서버 ${ref.watch(locscoreConfigProvider).apiBase}'),
          ]),
        ),
      ),
    );
  }
}

/// "얼마나 맞나요": 모델이 본 순서대로 실제 3년 생존율이 올라갔는지(검증 결과).
class AccuracyCard extends StatelessWidget {
  const AccuracyCard({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const d = ModelFacts.survivalByDecile;
    final gap = ((d.last - d.first) * 100).toStringAsFixed(1);
    return SectionCard(
      title: '예측과 실제 비교',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('학습에 쓰지 않은 가게 ${thousands(ModelFacts.testShops)}곳으로 검증했어요', style: t.titleSmall),
        const SizedBox(height: 6),
        const Text('예측 순서대로 10묶음으로 나눠 보면, 묶음마다 예측한 생존율과 실제 생존율이 ${ModelFacts.maxGapPp}%p 안에서 맞았어요.'),
        const SizedBox(height: 10),
        const Caption('예측 하위 → 상위 순 · 음식점 실제 3년 생존율'),
        const SizedBox(height: 14),
        SizedBox(
          height: 116,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < d.length; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    if (i == 0 || i == d.length - 1)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('${(d[i] * 100).round()}%',
                            maxLines: 1,
                            softWrap: false,
                            style: t.labelSmall?.copyWith(fontWeight: FontWeight.w800, color: i == 0 ? AppTheme.bad : AppTheme.good)),
                      ),
                    const SizedBox(height: 3),
                    Container(
                      height: 72 * d[i] / d.last,
                      decoration: BoxDecoration(
                        color: i == 0 ? AppTheme.bad : (i == d.length - 1 ? AppTheme.good : AppTheme.seed.withValues(alpha: 0.35)),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                      ),
                    ),
                  ]),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 6),
        Row(children: const [Caption('하위 10%'), Spacer(), Caption('상위 10%')]),
        const SizedBox(height: 14),
        Text('· 예측 상위 10%와 하위 10% 자리의 실제 생존율은 $gap%p 차이가 났어요.'),
        const SizedBox(height: 4),
        const Text('· 다만 예측 상위 10% 자리에서도 5곳 중 1곳은 3년 안에 폐업했어요.'),
        const SizedBox(height: 4),
        const Text('· 가게 하나의 성패를 맞히는 것이 아니라, 여러 자리 중 더 위험한 곳을 가려내는 도구예요.'),
        const SizedBox(height: 4),
        const Text('· 폐업이 잦았던 자리인지가 가장 강한 신호였고, 가게 크기도 입지 전체만큼 영향이 컸어요.'),
      ]),
    );
  }
}
