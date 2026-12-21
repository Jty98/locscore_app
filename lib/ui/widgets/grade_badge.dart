import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/biz_score.dart';
import '../../presentation/common/score_texts.dart';

/// 수준 배지: 5칸 막대 + "낮은 편"처럼 3년 생존 확률이 같은 업종 자리 중 어느 수준인지. 숫자 점수는 뜻을 따로 설명해야 해서 여기서는 보이지 않는다('보는 법'에 있음).
/// 평균과 거의 같은 자리는 순위와 상관없이 '평균 수준'으로 보인다.
class GradeBadge extends StatelessWidget {
  const GradeBadge({super.key, required this.score, this.dense = false});

  final BizScore score;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final g = ScoreTexts.gradeView(score);
    final c = AppTheme.grade(g.grade);
    final w = dense ? 6.0 : 8.0, h = dense ? 6.0 : 7.0;
    return Semantics(
      label: '3년 생존 확률이 ${score.name} 자리 중 ${g.label}, 5단계 중 ${g.level}단계',
      excludeSemantics: true,
      child: Tooltip(
        message: '3년 생존 확률이 다른 ${score.name} 자리들과 비교해 어느 수준인지(5단계)',
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 5),
          decoration: BoxDecoration(color: c.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(999)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 1; i <= 5; i++)
              Container(
                width: w,
                height: h,
                margin: const EdgeInsets.only(right: 2),
                decoration: BoxDecoration(
                    color: i <= g.level ? c : c.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(2)),
              ),
            const SizedBox(width: 4),
            Text(
              g.label,
              style: (dense ? Theme.of(context).textTheme.labelSmall : Theme.of(context).textTheme.labelMedium)
                  ?.copyWith(color: c, fontWeight: FontWeight.w700),
            ),
          ]),
        ),
      ),
    );
  }
}
