import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../util/format.dart';

/// 3년 생존 확률 막대. 업종 보통 가게(중앙값) 위치를 세로선으로.
class ProbBar extends StatelessWidget {
  const ProbBar({super.key, required this.p, this.typical, this.height = 8, this.color});

  final double p;
  final double? typical;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '3년 생존 확률 ${pct(p)}${typical == null ? '' : ', 업종 평균 ${pct(typical!)}'}',
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        return SizedBox(
          height: height + 8,
          child: Stack(clipBehavior: Clip.none, children: [
            Positioned(
              top: 4,
              left: 0,
              right: 0,
              child: Container(
                height: height,
                decoration: BoxDecoration(color: AppTheme.neutralSoft, borderRadius: BorderRadius.circular(height)),
              ),
            ),
            Positioned(
              top: 4,
              left: 0,
              child: Container(
                width: w * p.clamp(0.0, 1.0),
                height: height,
                decoration: BoxDecoration(color: color ?? AppTheme.seed, borderRadius: BorderRadius.circular(height)),
              ),
            ),
            if (typical != null)
              Positioned(
                left: (w * typical!.clamp(0.0, 1.0) - 1.5).clamp(0.0, w - 3),
                top: 0,
                child: Container(
                  width: 3,
                  height: height + 8,
                  decoration: BoxDecoration(color: AppTheme.ink, borderRadius: BorderRadius.circular(2)),
                ),
              ),
          ]),
        );
      }),
    );
  }
}
