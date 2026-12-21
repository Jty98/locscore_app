import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/biz_score.dart';
import '../../presentation/common/score_texts.dart';
import '../router.dart';

/// "숫자 읽는 법" — 이 자리의 실제 숫자로 확률·%p·점수가 무엇인지 풀어 준다.
Future<void> showScoreInfoSheet(BuildContext context, BizScore s) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) {
        final t = Theme.of(context).textTheme;
        final rows = ScoreTexts.scoreGuide(s);
        const icons = [Icons.donut_large_rounded, Icons.compare_arrows_rounded, Icons.leaderboard_rounded, Icons.map_outlined];
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.pad, 0, AppTheme.pad, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('점수 보는 법', style: t.titleLarge),
              const SizedBox(height: 14),
              for (var i = 0; i < rows.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(color: AppTheme.brandSoft, borderRadius: BorderRadius.circular(10)),
                      child: Icon(icons[i % icons.length], size: 18, color: AppTheme.seed),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(rows[i].title, style: t.titleSmall),
                        const SizedBox(height: 2),
                        Text(rows[i].text, style: t.bodyMedium?.copyWith(color: AppTheme.ink2)),
                      ]),
                    ),
                  ]),
                ),
              Row(children: [
                Expanded(child: Text(ScoreTexts.limitShort, style: t.bodySmall)),
                TextButton(
                  onPressed: () {
                    final router = GoRouter.of(context);
                    Navigator.of(context).pop();
                    router.push(LocscorePaths.about);
                  },
                  child: const Text('예측과 실제 비교 보기'),
                ),
              ]),
            ]),
          ),
        );
      },
    );

/// 등급 배지 옆 "읽는 법" 버튼.
class ScoreInfoButton extends StatelessWidget {
  const ScoreInfoButton({super.key, required this.score});

  final BizScore score;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => showScoreInfoSheet(context, score),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.help_outline_rounded, size: 16, color: AppTheme.ink2),
            const SizedBox(width: 3),
            Text('보는 법', style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppTheme.ink2)),
          ]),
        ),
      );
}
