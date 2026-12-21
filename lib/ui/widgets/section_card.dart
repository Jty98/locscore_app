import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// 흰 카드. 제목이 있으면 카드 안 위쪽에.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    this.title,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(AppTheme.pad),
    this.onTap,
  });

  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final body = Padding(
      padding: padding,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        if (title != null) ...[
          Row(children: [
            Expanded(child: Text(title!, style: Theme.of(context).textTheme.titleMedium)),
            ?trailing,
          ]),
          const SizedBox(height: 14),
        ],
        child,
      ]),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? body : InkWell(onTap: onTap, child: body),
    );
  }
}

/// 카드 밖 섹션 제목.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: t.titleMedium),
            if (subtitle != null) ...[const SizedBox(height: 2), Text(subtitle!, style: t.bodySmall)],
          ]),
        ),
        ?trailing,
      ]),
    );
  }
}

/// 작은 회색 글(근거·기준일).
class Caption extends StatelessWidget {
  const Caption(this.text, {super.key, this.maxLines});

  final String text;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => Text(
        text,
        maxLines: maxLines,
        overflow: maxLines == null ? null : TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall,
      );
}

/// 안내 상자(파란 바탕).
class InfoCallout extends StatelessWidget {
  const InfoCallout({super.key, required this.child, this.icon = Icons.info_outline_rounded});

  final Widget child;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppTheme.brandSoft, borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: AppTheme.seed),
          const SizedBox(width: 8),
          Expanded(
            child: DefaultTextStyle.merge(
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppTheme.ink2),
              child: child,
            ),
          ),
        ]),
      );
}

/// 이름 · 값 한 줄.
class KeyValueRow extends StatelessWidget {
  const KeyValueRow(this.label, this.value, {super.key, this.valueWidget});

  final String label;
  final String? value;
  final Widget? valueWidget;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(width: 92, child: Text(label, style: t.bodyMedium?.copyWith(color: AppTheme.ink3))),
        Expanded(child: valueWidget ?? Text(value ?? '–', style: t.bodyMedium?.copyWith(color: AppTheme.ink))),
      ]),
    );
  }
}

/// 하위 화면으로 가는 한 줄: 아이콘 · 제목 · 핵심 한마디 · ›
/// 긴 내용을 한 화면에 쌓지 않고, 요점만 보여 준 뒤 눌러서 들어가게 한다.
class InfoTile extends StatelessWidget {
  const InfoTile({super.key, required this.icon, required this.title, this.summary, required this.onTap, this.color});

  final IconData icon;
  final String title;
  final String? summary;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = color ?? AppTheme.seed;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: c.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(11)),
            child: Icon(icon, size: 20, color: c),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: t.titleSmall),
              if (summary != null) ...[
                const SizedBox(height: 2),
                Text(summary!, style: t.bodySmall?.copyWith(color: AppTheme.ink2), maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.ink3),
        ]),
      ),
    );
  }
}

/// 눌러서 그 자리에서 펼치는 한 줄: 아이콘 · 제목(· 한 줄 요약) · 핵심 값 · ⌄
/// 하위 화면으로 들어가지 않고 요점(값)은 접힌 채로 보이고, 나머지는 눌러서 바로 아래에 편다.
/// [builder] 가 없으면 펼칠 것이 없는 줄(값만).
class ExpandTile extends StatefulWidget {
  const ExpandTile({super.key, required this.icon, required this.title, this.summary, this.value, this.valueColor, this.trailing, this.color, this.builder, this.initiallyOpen = false});

  /// 값 자리에 글 대신 둘 위젯(색 알약 여러 개 등).
  final Widget? trailing;

  final IconData icon;
  final String title;
  final String? summary;

  /// 오른쪽에 굵게 보일 핵심 값("주거 62%").
  final String? value;
  final Color? valueColor;
  final Color? color;

  /// 펼친 내용. 처음 펼칠 때 만든다(지도·추가 조회가 있는 내용).
  final WidgetBuilder? builder;
  final bool initiallyOpen;

  @override
  State<ExpandTile> createState() => _ExpandTileState();
}

class _ExpandTileState extends State<ExpandTile> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = widget.color ?? AppTheme.ink2;
    final head = Padding(
      padding: const EdgeInsets.fromLTRB(16, 11, 8, 11),
      child: Row(children: [
        Icon(widget.icon, size: 20, color: c),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.title, style: t.titleSmall),
            if (widget.summary != null)
              Text(widget.summary!, style: t.bodySmall?.copyWith(color: AppTheme.ink2), maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
        if (widget.trailing != null) ...[const SizedBox(width: 8), widget.trailing!],
        if (widget.value != null) ...[
          const SizedBox(width: 8),
          Text(widget.value!, style: t.labelLarge?.copyWith(color: widget.valueColor ?? AppTheme.ink, fontWeight: FontWeight.w800)),
        ],
        if (widget.builder != null)
          Icon(_open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: AppTheme.ink3)
        else
          const SizedBox(width: 12),
      ]),
    );
    if (widget.builder == null) return head;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      InkWell(onTap: () => setState(() => _open = !_open), child: head),
      if (_open)
        // 안에 든 카드는 테두리·바탕 없이 내용만(카드 속 카드가 되지 않게).
        Theme(
          data: Theme.of(context).copyWith(
            cardTheme: Theme.of(context).cardTheme.copyWith(color: Colors.transparent, shape: const RoundedRectangleBorder()),
          ),
          child: Padding(padding: const EdgeInsets.only(bottom: 6), child: widget.builder!(context)),
        ),
    ]);
  }
}

/// [ExpandTile] 여러 개를 한 카드에.
class ExpandTileGroup extends StatelessWidget {
  const ExpandTileGroup({super.key, required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < tiles.length; i++) ...[if (i > 0) const Divider(indent: 48), tiles[i]],
        ]),
      );
}

/// [InfoTile] 여러 개를 한 카드에.
class InfoTileGroup extends StatelessWidget {
  const InfoTileGroup({super.key, required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < tiles.length; i++) ...[if (i > 0) const Divider(indent: 68), tiles[i]],
        ]),
      );
}

/// 숫자 하나: 작은 이름 위, 큰 값 아래. [StatRow] 안에서 쓴다.
class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.color});

  final String label, value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.labelMedium?.copyWith(color: AppTheme.ink2)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, maxLines: 1, style: t.titleLarge?.copyWith(color: color ?? AppTheme.ink)),
        ),
      ]),
    );
  }
}

/// [StatTile] 2~3개를 같은 폭으로 나란히.
class StatRow extends StatelessWidget {
  const StatRow({super.key, required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => Row(children: [
        for (var i = 0; i < tiles.length; i++) ...[if (i > 0) const SizedBox(width: 8), Expanded(child: tiles[i])],
      ]);
}

/// 이름 · 가로 막대 · 값 한 줄. [strong] 이면 진하게.
class RateBarRow extends StatelessWidget {
  const RateBarRow({super.key, required this.label, required this.value, required this.max, required this.text, this.color = AppTheme.seed, this.strong = false});

  final String label, text;
  final double value, max;
  final Color color;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(children: [
        SizedBox(width: 76, child: Text(label, style: t.bodySmall?.copyWith(color: AppTheme.ink))),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => Stack(children: [
              Container(height: 14, decoration: BoxDecoration(color: AppTheme.bg, borderRadius: BorderRadius.circular(7))),
              Container(
                width: box.maxWidth * (max <= 0 ? 0.03 : (value / max).clamp(0.03, 1.0)),
                height: 14,
                decoration: BoxDecoration(color: strong ? color : color.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(7)),
              ),
            ]),
          ),
        ),
        SizedBox(
          width: 44,
          child: Text(text, textAlign: TextAlign.right, style: t.labelLarge?.copyWith(color: strong ? color : AppTheme.ink)),
        ),
      ]),
    );
  }
}

/// 비율 묶음을 한 줄 띠로(합 100%) + 아래에 이름·값.
class ShareBar extends StatelessWidget {
  const ShareBar({super.key, required this.shares});

  /// 이름 → 비율(0~1). 0 은 빼고 큰 순서로 그린다.
  final Map<String, double> shares;

  static const _colors = [AppTheme.seed, AppTheme.good, Color(0xFFF59E0B), Color(0xFF8B5CF6), Color(0xFF14B8A6), AppTheme.ink3];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final e = shares.entries.where((x) => x.value >= 0.005).toList()..sort((a, b) => b.value.compareTo(a.value));
    if (e.isEmpty) return const Caption('정보 없음');
    Color c(int i) => _colors[i < _colors.length ? i : _colors.length - 1];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox(
          height: 16,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < e.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(flex: (e[i].value * 1000).round().clamp(1, 1000), child: ColoredBox(color: c(i))),
            ],
          ]),
        ),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 14, runSpacing: 6, children: [
        for (var i = 0; i < e.length; i++)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: c(i), borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 5),
            Text(e[i].key, style: t.bodySmall?.copyWith(color: AppTheme.ink2)),
            const SizedBox(width: 4),
            Text('${(e[i].value * 100).round()}%', style: t.labelLarge),
          ]),
      ]),
    ]);
  }
}

/// 숫자를 색으로 구분해 보이는 작은 알약: "폐업 4" · "영업 중 10".
class CountPill extends StatelessWidget {
  const CountPill({super.key, required this.label, required this.count, required this.color, required this.soft});

  final String label;
  final int count;
  final Color color, soft;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: soft, borderRadius: BorderRadius.circular(8)),
      child: Text.rich(TextSpan(children: [
        TextSpan(text: '$label ', style: t.labelSmall?.copyWith(color: color)),
        TextSpan(text: '$count', style: t.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w800)),
      ])),
    );
  }
}
