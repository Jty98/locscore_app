import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/rent.dart';
import 'section_card.dart';

/// 상가 임대료 참고(한국부동산원 임대동향조사). 상권 평균이며 점수와 무관하다.
/// "이 가게 임대료는 ○원"처럼 단정하지 않는다 — 면적을 곱한 월세도 만들지 않는다(가이드 7-7).
class RentCard extends StatefulWidget {
  const RentCard({super.key, required this.rent});

  final RentInfo rent;

  /// "11.7만원"(만원 아래는 한 자리).
  static String manwon(int won) {
    final v = won / 10000;
    return '${v >= 100 ? v.round() : v.toStringAsFixed(1)}만원';
  }

  /// 먼저 보일 유형의 값.
  static RentItem? primary(RentInfo r) {
    final l = r.shown;
    if (l.isEmpty) return null;
    return RentInfo.ofType(l, r.primaryType) ?? l.first;
  }

  /// 줄 오른쪽 값: "평당 월 11.7만원".
  static String? value(RentInfo r) {
    final p = primary(r);
    return p == null ? null : '평당 월 ${manwon(p.wonPyeong)}';
  }

  /// 줄 아래 한 줄: 어느 범위의 평균인지.
  static String summary(RentInfo r) {
    if (r.items.isNotEmpty && r.inside) return '${r.areaName ?? '이'} 상권 평균 · 1층';
    if (r.items.isNotEmpty && r.near) {
      return '가까운 조사 상권 ${r.areaName ?? ''}${r.distanceM == null ? '' : '(${r.distanceM}m)'} · 1층';
    }
    if (r.sidoItems.isNotEmpty) return '${r.sidoName ?? '시·도'} 평균 · 1층';
    return '이 위치는 조사 자료가 없어요';
  }

  @override
  State<RentCard> createState() => _RentCardState();
}

class _RentCardState extends State<RentCard> {
  String? _type;
  bool _basis = false;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final r = widget.rent;
    final list = r.shown;
    final cur = RentInfo.ofType(list, _type) ?? RentCard.primary(r);
    if (cur == null) {
      return Padding(padding: const EdgeInsets.fromLTRB(16, 2, 16, 10), child: Caption(r.note.isEmpty ? '이 위치는 임대료 조사 자료가 없어요.' : r.note));
    }
    final own = r.items.isNotEmpty; // 상권 값(아니면 시·도 평균을 보이는 중)
    final sido = own ? RentInfo.ofType(r.sidoItems, cur.type) : null;
    final nat = RentInfo.ofType(r.nationalItems, cur.type);
    final ch = cur.change1yPct;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (list.length > 1) ...[
          Wrap(spacing: 6, children: [
            for (final i in list)
              ChoiceChip(
                label: Text(i.type),
                selected: i.type == cur.type,
                visualDensity: VisualDensity.compact,
                onSelected: (_) => setState(() => _type = i.type),
              ),
          ]),
          const SizedBox(height: 8),
        ],
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Caption('${cur.type} 상가 1층 · 3.3㎡(평)당 월'),
              const SizedBox(height: 2),
              Text(RentCard.manwon(cur.wonPyeong), style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            ]),
          ),
          if (cur.recent.length > 1) SizedBox(width: 120, height: 40, child: CustomPaint(painter: _Spark(cur.recent))),
        ]),
        const SizedBox(height: 8),
        Wrap(spacing: 14, runSpacing: 4, children: [
          if (ch != null)
            _Fact(label: '1년 전보다', value: '${ch > 0 ? '+' : ''}${ch.toStringAsFixed(1)}%', color: ch > 0 ? AppTheme.bad : (ch < 0 ? AppTheme.seed : null)),
          if (cur.vacancyPct != null) _Fact(label: '공실률', value: '${cur.vacancyPct!.toStringAsFixed(1)}%'),
          if (sido != null) _Fact(label: '${r.sidoName ?? '시·도'} 평균', value: RentCard.manwon(sido.wonPyeong)),
          if (nat != null) _Fact(label: '전국 평균', value: RentCard.manwon(nat.wonPyeong)),
        ]),
        if (r.note.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(10)),
            child: Text(r.note, style: t.bodySmall?.copyWith(color: AppTheme.ink2)),
          ),
        ],
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Caption('${r.source} · 점수에는 반영하지 않았어요')),
          if (r.basis.isNotEmpty)
            InkWell(
              onTap: () => setState(() => _basis = !_basis),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(_basis ? '기준 접기' : '기준 보기', style: t.labelMedium?.copyWith(color: AppTheme.seed)),
              ),
            ),
        ]),
        if (_basis) Padding(padding: const EdgeInsets.only(top: 4), child: Caption(r.basis)),
      ]),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value, this.color});

  final String label, value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Text.rich(TextSpan(children: [
      TextSpan(text: '$label ', style: t.bodySmall),
      TextSpan(text: value, style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: color)),
    ]));
  }
}

/// 최근 분기 흐름(작은 선).
class _Spark extends CustomPainter {
  _Spark(this.v);

  final List<double> v;

  @override
  void paint(Canvas canvas, Size size) {
    final lo = v.reduce((a, b) => a < b ? a : b), hi = v.reduce((a, b) => a > b ? a : b);
    final span = hi - lo < 1e-9 ? 1.0 : hi - lo;
    Offset at(int i) => Offset(size.width * i / (v.length - 1), hi - lo < 1e-9 ? size.height / 2 : 4 + (size.height - 8) * (1 - (v[i] - lo) / span));
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < v.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppTheme.seed
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(at(v.length - 1), 3, Paint()..color = AppTheme.seed);
  }

  @override
  bool shouldRepaint(_Spark old) => old.v != v;
}
