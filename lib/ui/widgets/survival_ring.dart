import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// 3년 생존 확률 원형 게이지. 업종 보통 가게 위치를 눈금으로.
class SurvivalRing extends StatelessWidget {
  const SurvivalRing({super.key, required this.p, this.typical, this.size = 132});

  final double p;
  final double? typical;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      label: '3년 생존 확률 ${(p * 100).round()}%',
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(p: p.clamp(0, 1).toDouble(), typical: typical?.clamp(0, 1).toDouble()),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text.rich(TextSpan(children: [
                TextSpan(text: '${(p * 100).round()}', style: t.headlineLarge?.copyWith(fontSize: size * 0.26)),
                TextSpan(text: '%', style: t.titleMedium?.copyWith(color: AppTheme.ink2)),
              ])),
              Text('3년 생존', style: t.labelSmall?.copyWith(color: AppTheme.ink3)),
            ]),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.p, this.typical});

  final double p;
  final double? typical;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 12.0;
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2 + 2);
    const start = -math.pi / 2;
    canvas.drawArc(r, 0, math.pi * 2, false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = AppTheme.neutralSoft);
    canvas.drawArc(r, start, math.pi * 2 * p, false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = AppTheme.seed);
    final ty = typical;
    if (ty != null) {
      final a = start + math.pi * 2 * ty;
      final c = r.center;
      final rad = r.width / 2;
      canvas.drawLine(
        c + Offset(math.cos(a), math.sin(a)) * (rad - stroke / 2 - 3),
        c + Offset(math.cos(a), math.sin(a)) * (rad + stroke / 2 + 3),
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = AppTheme.ink,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.p != p || old.typical != typical;
}
