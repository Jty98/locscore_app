import 'package:flutter/material.dart';

/// 기기 크기 대응: 기준 폭(375, iPhone 기준 디자인)에 맞춰 앱 전체(UI·글자·여백)를 같은 비율로 키우고 줄인다.
///
/// - 휴대폰(폭 320~487): 비율이 정확히 같다. 360 폭 안드로이드와 430 폭 아이폰에서 같은 모양.
/// - 태블릿·데스크톱 웹: 1.3배에서 멈추고 남는 폭은 넓은 배치(2단)로 쓴다(글자가 너무 커지지 않게).
/// - 시스템 글자 크기 설정은 따르지 않는다(비율 유지). 필요하면 [followSystemTextScale] 를 켠다.
abstract final class Responsive {
  static const designWidth = 375.0;
  static const minScale = 0.85;
  static const maxScale = 1.3;
  static const followSystemTextScale = false;

  static double scaleFor(double physicalLogicalWidth) =>
      (physicalLogicalWidth / designWidth).clamp(minScale, maxScale).toDouble();

  /// MaterialApp.builder 에 넣는다. Navigator(다이얼로그·스낵바 포함) 전체가 같은 비율로 그려진다.
  static Widget builder(BuildContext context, Widget? child) => _Scaled(child: child ?? const SizedBox.shrink());
}

class _Scaled extends StatelessWidget {
  const _Scaled({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final size = mq.size;
    if (size.isEmpty) return child;
    final s = Responsive.scaleFor(size.width);
    final logical = Size(size.width / s, size.height / s);
    final data = mq.copyWith(
      size: logical,
      devicePixelRatio: mq.devicePixelRatio * s,
      padding: mq.padding / s,
      viewPadding: mq.viewPadding / s,
      viewInsets: mq.viewInsets / s,
      systemGestureInsets: mq.systemGestureInsets / s,
      textScaler: Responsive.followSystemTextScale ? mq.textScaler : TextScaler.noScaling,
    );
    return SizedBox.fromSize(
      size: size,
      child: FittedBox(
        fit: BoxFit.fill,
        alignment: Alignment.topLeft,
        child: SizedBox.fromSize(
          size: logical,
          child: MediaQuery(data: data, child: child),
        ),
      ),
    );
  }
}
