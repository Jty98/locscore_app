import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../presentation/common/model_facts.dart';
import '../../presentation/common/score_texts.dart';
import '../router.dart';
import 'section_card.dart';

/// 결과 화면 맨 아래 한 줄 안내: 공공데이터로 추정한 참고용 결과라는 것.
/// 누르면 "결과를 볼 때 알아 둘 점"(자료 출처 · 예측과 실제의 차이 · 반영하지 않은 것)이 아래에서 올라온다.
class DataNotice extends StatelessWidget {
  const DataNotice({super.key, this.dataDate});

  /// 자료 기준일("2026-12-10"). 있으면 한 줄 끝에 붙인다.
  final String? dataDate;

  static const more = '자세히';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => showDataNoticeSheet(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Padding(padding: EdgeInsets.only(top: 2), child: Icon(Icons.info_outline_rounded, size: 15, color: AppTheme.ink3)),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              dataDate == null ? ScoreTexts.noticeShort : '${ScoreTexts.noticeShort} · $dataDate 자료 기준',
              style: t.bodySmall,
            ),
          ),
          const SizedBox(width: 8),
          Text(more, style: t.labelLarge?.copyWith(color: AppTheme.seed)),
        ]),
      ),
    );
  }
}

Future<void> showDataNoticeSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) {
        final t = Theme.of(context).textTheme;
        const icons = [Icons.account_balance_outlined, Icons.fact_check_outlined, Icons.storefront_outlined, Icons.block_rounded];
        final rows = ScoreTexts.notice;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(AppTheme.pad, 0, AppTheme.pad, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('결과를 볼 때 알아 둘 점', style: t.titleLarge),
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
                        if (i == 1) ...[const SizedBox(height: 8), const _GapBox()],
                      ]),
                    ),
                  ]),
                ),
              Row(children: [
                const Expanded(child: Caption('참고 자료예요. 창업·투자 결정을 대신하지 않아요.')),
                TextButton(
                  onPressed: () {
                    final router = GoRouter.of(context);
                    Navigator.of(context).pop();
                    router.push(LocscorePaths.about);
                  },
                  child: const Text('서비스 안내 보기'),
                ),
              ]),
            ]),
          ),
        );
      },
    );

/// 예측과 실제의 차이를 숫자 하나로: "구간별 차이 최대 0.9%p".
class _GapBox extends StatelessWidget {
  const _GapBox();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: AppTheme.goodSoft, borderRadius: BorderRadius.circular(10)),
      child: Row(children: [
        Expanded(child: Text('예측 생존율과 실제 생존율의 차이', style: t.bodySmall?.copyWith(color: AppTheme.ink2))),
        Text('최대 ${ModelFacts.maxGapPp}%p', style: t.titleSmall?.copyWith(color: AppTheme.good)),
      ]),
    );
  }
}
