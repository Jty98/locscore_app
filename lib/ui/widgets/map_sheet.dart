import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../map/layer_circles.dart';
import '../router.dart';

/// 지도가 화면 전체이고 내용은 아래에서 끌어올리는 창(지도 앱처럼). 자리 분석·여러 곳 비교의 좁은 화면 배치.
/// 뒤로 가기·제목 알약·오른쪽 버튼은 지도 위에 떠 있고, 창을 다 올려도 그 줄은 남는다.
class MapSheet extends StatelessWidget {
  const MapSheet({super.key, required this.mapBuilder, required this.children, this.actions = const [], this.title, this.initial = 0.58, this.onExtent});

  /// [height] 화면 높이, [top] 위쪽 버튼 줄 아래 끝. 핀을 보이는 영역에 두려면 [centerFor] 를 쓴다.
  final Widget Function(BuildContext context, double height, double top) mapBuilder;

  /// 창 안 내용(스크롤).
  final List<Widget> children;

  /// 오른쪽 위에 세로로 쌓을 버튼.
  final List<Widget> actions;

  /// 뒤로 가기 옆 알약 제목.
  final String? title;

  /// 처음 창 높이(화면 대비). 내용 첫 부분이 보이고 지도도 위쪽에 남는다.
  final double initial;

  /// 창 높이가 바뀔 때(화면 대비 0~1). "핀으로 이동"이 지금 보이는 지도 가운데를 알 수 있게.
  final void Function(double extent)? onExtent;

  static const min = 0.2;

  /// 창에 가리지 않는 지도(위쪽 버튼 줄 아래 ~ 창 위 끝)의 가운데가 화면 세로 어디인지(0~1).
  /// `PlaceMap.focusY` 에 넣으면 핀이 그 자리에 온다. [extent] 는 지금 창 높이(화면 대비).
  static double focusY({required double height, required double top, double extent = 0.58}) {
    final bottom = height * (1 - extent);
    // 창을 거의 다 올리면 보이는 지도가 없다 → 버튼 줄 바로 아래로.
    return (((top + math.max(bottom, top + 40)) / 2) / height).clamp(0.05, 0.5);
  }

  /// 창과 위쪽 버튼 줄에 가린 가장자리(`PlaceMap.fitPadding`). 창을 많이 올려도 보이는 지도 높이는 120 이상으로 본다.
  static EdgeInsets fitPadding({required double height, required double top, double extent = 0.58}) {
    final bottom = math.min(height * extent, height - top - 120);
    return EdgeInsets.fromLTRB(12, top + 4, 12, math.max(bottom, 0) + 8);
  }

  /// 지도 위 흰 동그라미 안에 일반 아이콘 버튼을 넣는다.
  static Widget round(BuildContext context, Widget button) => Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 2,
        shadowColor: Colors.black26,
        child: Theme(data: Theme.of(context).copyWith(visualDensity: VisualDensity.compact), child: button),
      );

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final top = pad.top + 8;
    final t = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight;
        // 다 올려도 위쪽 버튼 줄은 남긴다.
        final max = (1 - (top + 48) / h).clamp(initial, 1.0);
        return Stack(
          children: [
            Positioned.fill(child: mapBuilder(context, h, top + 48)),
            Positioned(
              top: top,
              left: 10,
              right: 120,
              child: Row(children: [
                MapRoundButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: '뒤로',
                  onPressed: () => context.canPop() ? context.pop() : context.go(LocscorePaths.home),
                ),
                if (title != null) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Material(
                      color: Colors.white,
                      elevation: 3,
                      shadowColor: Colors.black38,
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        child: Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.labelLarge),
                      ),
                    ),
                  ),
                ],
              ]),
            ),
            Positioned(
              top: top,
              right: 10,
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, spacing: 8, children: actions),
            ),
            NotificationListener<DraggableScrollableNotification>(
              onNotification: (n) {
                onExtent?.call(n.extent);
                return false;
              },
              child: DraggableScrollableSheet(
              initialChildSize: initial,
              minChildSize: min,
              maxChildSize: max,
              snap: true,
              snapSizes: [initial],
              builder: (context, controller) => DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppTheme.bg,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                  boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, -2))],
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  child: ListView(
                    controller: controller,
                    padding: EdgeInsets.fromLTRB(12, 0, 12, 24 + pad.bottom),
                    children: [
                      // 끌어올리는 손잡이
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          margin: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(color: AppTheme.line, borderRadius: BorderRadius.circular(2)),
                        ),
                      ),
                      ...children,
                    ],
                  ),
                ),
              ),
            ),
            ),
          ],
        );
      },
    );
  }
}
