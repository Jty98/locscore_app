import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// 지도 핀과 같은 번호 동그라미.
class PlaceNumber extends StatelessWidget {
  const PlaceNumber(this.n, {super.key, this.size = 24});

  final int n;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: const BoxDecoration(color: AppTheme.seed, shape: BoxShape.circle),
        child: Text('$n', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * 0.55)),
      );
}
