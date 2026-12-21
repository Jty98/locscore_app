import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../util/format.dart';

/// 보통 가게 대비 차이 배지: ▲ +5.2%p (초록) / ▼ −7.4%p (빨강) / – (회색).
class DeltaChip extends StatelessWidget {
  const DeltaChip(this.pp, {super.key, this.large = false, this.vsAverage = false, this.similarText});

  final double? pp;
  final bool large;

  /// 숫자만으로는 무엇과의 차이인지 알 수 없는 곳(목록)에서: "평균보다 +3.4%p".
  /// 2%p 이내는 "평균과 비슷"(회색)으로만 보인다.
  final bool vsAverage;

  /// 주면 2%p 이내일 때 숫자 대신 이 말을 회색으로 보인다(앞에 "○○ 평균과"가 따로 있을 때 '비슷').
  final String? similarText;

  /// 평균과 2%p 이내인지. 칩 앞에 붙는 말("평균보다"/"평균과")을 고를 때 쓴다.
  static bool isSimilar(double? pp) => pp != null && pp.abs() < similarPp;

  static const similarPp = 2.0;

  @override
  Widget build(BuildContext context) {
    final v = pp;
    final similar = (vsAverage || similarText != null) && isSimilar(v);
    final up = !similar && v != null && v > 0.05;
    final down = !similar && v != null && v < -0.05;
    final fg = up ? AppTheme.good : (down ? AppTheme.bad : AppTheme.ink2);
    final bg = up ? AppTheme.goodSoft : (down ? AppTheme.badSoft : AppTheme.neutralSoft);
    final style = (large ? Theme.of(context).textTheme.titleMedium : Theme.of(context).textTheme.labelMedium)
        ?.copyWith(color: fg, fontWeight: FontWeight.w800);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: large ? 12 : 8, vertical: large ? 6 : 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (up || down) Icon(up ? Icons.arrow_drop_up_rounded : Icons.arrow_drop_down_rounded, color: fg, size: large ? 24 : 18),
        Text(v == null ? '정보 없음' : (similar ? (similarText ?? '평균과 비슷') : '${vsAverage ? '평균보다 ' : ''}${signedPp(v)}'), style: style),
      ]),
    );
  }
}

/// 색 글자만(줄 안에서).
class SignedPpText extends StatelessWidget {
  const SignedPpText(this.pp, {super.key, this.style});

  final double pp;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final c = pp > 0.05 ? AppTheme.good : (pp < -0.05 ? AppTheme.bad : AppTheme.ink2);
    return Text(signedPp(pp), style: (style ?? Theme.of(context).textTheme.bodyMedium)?.copyWith(color: c, fontWeight: FontWeight.w700));
  }
}
