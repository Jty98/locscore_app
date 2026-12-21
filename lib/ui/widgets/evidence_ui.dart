import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/cluster.dart';
import '../../domain/entities/evidence.dart';

/// "근거 약함" 회색 배지(7-5). [Evidence.weak] 일 때만 쓴다.
/// 점수를 흐리거나 깎아 보이지 않게, 판정이 아닌 중립 색으로만 붙인다.
class EvidenceBadge extends StatelessWidget {
  const EvidenceBadge({super.key});

  static const label = '근거 약함';

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(color: AppTheme.neutralSoft, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.info_outline_rounded, size: 14, color: AppTheme.ink2),
          const SizedBox(width: 4),
          Text(label, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: AppTheme.ink2, fontWeight: FontWeight.w700)),
        ]),
      );
}

/// 서버 문장([Evidence.notes])을 한 줄씩 그대로 보이고, '근거'를 누르면 [Evidence.basis] 를 작게 편다.
/// weak 가 아니어도 notes 가 있으면(예: 필지 기록 없음 안내) 보인다 — 다만 배지 머리는 weak 일 때만.
class EvidenceNotes extends StatefulWidget {
  const EvidenceNotes({super.key, required this.evidence});

  final Evidence evidence;

  /// 보일 문장이 있는가.
  static bool shows(Evidence? e) => e != null && e.notes.isNotEmpty;

  @override
  State<EvidenceNotes> createState() => _EvidenceNotesState();
}

class _EvidenceNotesState extends State<EvidenceNotes> {
  bool _basis = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.evidence;
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      decoration: BoxDecoration(color: AppTheme.neutralSoft, borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (e.weak) ...[
          Row(children: [
            const Icon(Icons.info_outline_rounded, size: 16, color: AppTheme.ink2),
            const SizedBox(width: 6),
            Text('점수 ${EvidenceBadge.label}', style: t.labelLarge?.copyWith(color: AppTheme.ink2, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
        ],
        for (final n in e.notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('· ', style: t.bodySmall?.copyWith(color: AppTheme.ink2)),
              Expanded(child: Text(n, style: t.bodySmall?.copyWith(color: AppTheme.ink2))),
            ]),
          ),
        if (e.basis.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4), minimumSize: const Size(0, 32), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              onPressed: () => setState(() => _basis = !_basis),
              child: Text(_basis ? '근거 접기' : '근거 보기', style: t.labelMedium?.copyWith(color: AppTheme.ink3)),
            ),
          ),
        if (_basis) Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(e.basis, style: t.bodySmall)),
      ]),
    );
  }
}

/// 근거 약함을 한 줄로: "ⓘ 근거 약함 [주변 가게 3곳뿐] [이 자리 가게 기록 없음]" — 이유가 알약으로 바로 보이고,
/// 누르면 서버 문장([EvidenceNotes])이 그 자리에서 펼쳐진다. [Evidence.weak] 일 때만 쓴다.
class EvidenceLine extends StatefulWidget {
  const EvidenceLine({super.key, required this.evidence, this.extra = const []});

  final Evidence evidence;

  /// 서버 표시 밖에 덧붙일 이유("이 자리 카페 이력 없음").
  final List<String> extra;

  /// 이유를 짧게 하나씩.
  static List<String> reasons(Evidence e) => [
        if (e.nearbyLevel == '없음') '주변 가게 없음' else if (e.nearbyLevel == '적음') '주변 가게 ${e.nearbyStores300m ?? 0}곳뿐',
        if (e.buildingUnknown) '건물 없는 곳',
        if (e.neighborCellsOnly) '옆 칸 점수',
        if (e.siteNoRecords ?? false) '이 자리 가게 기록 없음',
      ];

  @override
  State<EvidenceLine> createState() => _EvidenceLineState();
}

class _EvidenceLineState extends State<EvidenceLine> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final e = widget.evidence;
    final t = Theme.of(context).textTheme;
    if (_open) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _open = false),
        child: EvidenceNotes(evidence: e),
      );
    }
    final reasons = [...EvidenceLine.reasons(e), ...widget.extra];
    return Material(
      color: AppTheme.neutralSoft,
      borderRadius: BorderRadius.circular(10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: e.notes.isEmpty ? null : () => setState(() => _open = true),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
          child: Row(children: [
            Expanded(
              child: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.info_outline_rounded, size: 15, color: AppTheme.ink2),
                  const SizedBox(width: 5),
                  Text('점수 ${EvidenceBadge.label}', style: t.labelMedium?.copyWith(color: AppTheme.ink2, fontWeight: FontWeight.w700)),
                ]),
                for (final r in reasons) ReasonPill(r),
              ]),
            ),
            if (e.notes.isNotEmpty) const Icon(Icons.expand_more_rounded, size: 18, color: AppTheme.ink3),
          ]),
        ),
      ),
    );
  }
}

/// 이유 하나를 적는 작은 흰 알약("주변 가게 3곳뿐").
class ReasonPill extends StatelessWidget {
  const ReasonPill(this.text, {super.key, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999), border: Border.all(color: AppTheme.line)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 13, color: AppTheme.ink2), const SizedBox(width: 4)],
          Text(text, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppTheme.ink2, fontWeight: FontWeight.w600)),
        ]),
      );
}

/// 같은 업종 밀집 경고 한 줄: "⚠ 카페 밀집 지역 [100m 안 카페 4곳] [저가커피 3곳]".
/// 점수는 그대로 두고, 모델이 보지 못하는 경쟁을 따로 알린다. [Crowd.crowded] 일 때만 쓴다.
class CrowdLine extends StatelessWidget {
  const CrowdLine({super.key, required this.name, required this.crowd});

  final String name;
  final Crowd crowd;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(10, 6, 8, 6),
      decoration: BoxDecoration(color: AppTheme.warnSoft, borderRadius: BorderRadius.circular(10)),
      child: Wrap(spacing: 6, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.groups_2_outlined, size: 15, color: AppTheme.warn),
          const SizedBox(width: 5),
          Text('$name 밀집 지역', style: t.labelMedium?.copyWith(color: AppTheme.warn, fontWeight: FontWeight.w800)),
        ]),
        for (final r in crowd.reasons) ReasonPill(r),
      ]),
    );
  }
}
