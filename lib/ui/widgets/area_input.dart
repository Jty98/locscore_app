import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/area_hint.dart';
import '../../domain/entities/place_query.dart';
import '../../presentation/area/place_area_provider.dart';
import '../../presentation/area/store_area_notifier.dart';
import '../../presentation/common/score_texts.dart';
import 'section_card.dart';

/// 예정 면적 알약. 넣었으면 "45㎡ 기준", 아니면 "가게 크기 입력". 누르면 입력 창.
/// [place] 를 주면 사용자가 넣지 않았을 때 그 자리의 면적 기본값을 "42㎡ 기준 (자동)"으로 보인다.
class AreaChip extends ConsumerWidget {
  const AreaChip({super.key, this.compact = false, this.place});

  final PlaceQuery? place;

  /// 좁은 자리: 평 환산을 빼고 "45㎡ 기준"만.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pa = place == null ? null : ref.watch(placeAreaProvider(place!)).value;
    // 자리를 열면 면적 기본값을 한 번 받아 둔다(넣은 값이 있어도 입력 창에서 참고로 보인다).
    if (place != null) ref.watch(areaHintProvider(place!));
    final area = ref.watch(storeAreaProvider).value ?? pa?.m2;
    final auto = ref.watch(storeAreaProvider).value == null && (pa?.auto ?? false);
    final t = Theme.of(context).textTheme;
    final on = area != null;
    final pyeong = ref.watch(areaUnitProvider);
    return Material(
      color: on ? AppTheme.brandSoft : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: on ? AppTheme.seed.withValues(alpha: 0.35) : AppTheme.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showAreaSheet(context, place: place),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.straighten_rounded, size: 16, color: on ? AppTheme.seed : AppTheme.ink2),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                on
                    ? '${pyeong ? ScoreTexts.areaPyeong(area) : (compact || auto ? ScoreTexts.areaM2(area) : ScoreTexts.areaBoth(area))} 기준${auto ? ' (자동)' : ''}'
                    : '가게 크기 입력',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.labelMedium?.copyWith(color: on ? AppTheme.seed : AppTheme.ink2, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 4),
            Icon(on ? Icons.edit_rounded : Icons.add_rounded, size: 14, color: on ? AppTheme.seed : AppTheme.ink2),
            // ㎡ ↔ 평: 알약 안의 작은 바꾸기 버튼(입력 창을 열지 않고 단위만 바꾼다).
            if (on) ...[const SizedBox(width: 6), const AreaUnitToggle(dense: true)],
          ]),
        ),
      ),
    );
  }
}

/// ㎡ ↔ 평 보기 전환. 고른 단위는 기기에 기억하고, 면적이 나오는 곳(알약·크기 띠 이름)이 함께 바뀐다.
class AreaUnitToggle extends ConsumerWidget {
  const AreaUnitToggle({super.key, this.dense = false});

  /// 알약 안: 아이콘만.
  final bool dense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pyeong = ref.watch(areaUnitProvider);
    final tip = pyeong ? '㎡로 보기' : '평으로 보기';
    void toggle() => ref.read(areaUnitProvider.notifier).set(!pyeong);
    if (dense) {
      return Tooltip(
        message: tip,
        child: InkResponse(
          onTap: toggle,
          radius: 16,
          child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: AppTheme.seed.withValues(alpha: 0.14), shape: BoxShape.circle),
            child: const Icon(Icons.swap_horiz_rounded, size: 14, color: AppTheme.seed),
          ),
        ),
      );
    }
    return TextButton.icon(
      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), minimumSize: const Size(0, 32), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      onPressed: toggle,
      icon: const Icon(Icons.swap_horiz_rounded, size: 16),
      label: Text(tip),
    );
  }
}

/// 예정 면적 입력 창: 숫자 · ㎡/평 · 자주 쓰는 크기.
/// [place] 를 주면 그 자리의 면적 기본값을 칸에 채워 보인다(사용자가 넣은 값이 없을 때).
Future<void> showAreaSheet(BuildContext context, {PlaceQuery? place}) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => _AreaSheet(place: place),
    );

class _AreaSheet extends ConsumerStatefulWidget {
  const _AreaSheet({this.place});

  final PlaceQuery? place;

  @override
  ConsumerState<_AreaSheet> createState() => _AreaSheetState();
}

class _AreaSheetState extends ConsumerState<_AreaSheet> {
  static const _presetsPyeong = [10, 15, 20, 30];
  final _text = TextEditingController();
  late bool _pyeong = ref.read(areaUnitProvider);

  @override
  void initState() {
    super.initState();
    final m2 = ref.read(storeAreaProvider).value;
    if (m2 != null) {
      _text.text = _show(_pyeong ? m2 / m2PerPyeong : m2);
      if (widget.place != null) _hint = ref.read(areaHintProvider(widget.place!)).value;
    } else if (widget.place != null) {
      // 사용자가 넣은 값이 없으면 이 자리의 기본값을 채운다(회색 + '자동'). 고치면 보통 글씨로.
      final pa = ref.read(placeAreaProvider(widget.place!)).value;
      _hint = pa?.hint;
      _off = pa?.off ?? false;
      if (pa != null && pa.auto && pa.m2 != null) {
        _auto = true;
        _text.text = _showAuto(pa.m2!);
      }
    }
  }

  /// 칸 값이 자동으로 채운 기본값 그대로인가.
  bool _auto = false;

  /// 이 자리에서 "면적 없이 보기"를 골라 둔 상태(기본값은 있음).
  bool _off = false;
  AreaHint? _hint;

  /// 평은 소수 첫째 자리까지.
  String _showAuto(double m2) => _pyeong ? (m2 / m2PerPyeong).toStringAsFixed(1) : _show(m2);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  static String _show(double v) => v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  /// 입력값을 ㎡ 로. 비었거나 범위를 벗어나면 null.
  double? get _m2 {
    final v = double.tryParse(_text.text.trim());
    if (v == null || v <= 0) return null;
    final m2 = _pyeong ? v * m2PerPyeong : v;
    return m2 > maxAreaM2 ? null : m2;
  }

  void _setUnit(bool pyeong) {
    if (pyeong == _pyeong) return;
    final m2 = _m2;
    setState(() {
      _pyeong = pyeong;
      if (m2 != null) _text.text = pyeong ? (m2 / m2PerPyeong).toStringAsFixed(1) : _show((m2 * 10).round() / 10);
    });
    ref.read(areaUnitProvider.notifier).set(pyeong);
  }

  /// 이 자리의 자동 기본값을 끄거나(면적 없이 보기) 다시 켠다.
  void _setAutoOff(bool off) {
    ref.read(areaAutoOffProvider.notifier).set(widget.place!, off: off).ignore();
    Navigator.of(context).pop();
  }

  Future<void> _apply(double? m2) async {
    await ref.read(storeAreaProvider.notifier).set(m2);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final saved = ref.watch(storeAreaProvider).value;
    final m2 = _m2;
    final other = m2 == null ? null : (_pyeong ? '${_show((m2 * 10).round() / 10)}㎡' : '${(m2 / m2PerPyeong).toStringAsFixed(1)}평');
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppTheme.pad, 0, AppTheme.pad, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('가게 크기', style: t.titleLarge),
          const SizedBox(height: 4),
          Text('입력하면 가게 크기까지 반영한 점수를 보여 드려요.', style: t.bodyMedium?.copyWith(color: AppTheme.ink2)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _text,
                autofocus: saved == null && !_auto,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')), LengthLimitingTextInputFormatter(7)],
                onChanged: (_) => setState(() => _auto = false),
                onSubmitted: (_) => m2 == null ? null : _apply(m2),
                style: t.headlineSmall?.copyWith(color: _auto ? AppTheme.ink3 : null),
                decoration: InputDecoration(
                  hintText: _pyeong ? '예: 13' : '예: 45',
                  suffixText: '${_pyeong ? '평' : '㎡'}${_auto ? ' · 자동' : ''}',
                  helperText: other == null ? ' ' : '= $other',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [ButtonSegment(value: false, label: Text('㎡')), ButtonSegment(value: true, label: Text('평'))],
                selected: {_pyeong},
                onSelectionChanged: (s) => _setUnit(s.first),
              ),
            ),
          ]),
          // 기본값 안내(빼지 말 것): 어느 가게들의 면적인지 · 지금과 다를 수 있음 · 자료 기준일
          if (_auto && _hint != null) ...[
            Caption(ScoreTexts.areaHintLine(_hint!)),
            if (ScoreTexts.areaHintDates(_hint!) case final d?) Caption(d),
            const SizedBox(height: 12),
          ] else if (saved == null && _off && _hint?.areaM2 != null) ...[
            const Caption('이 자리는 면적 없이 보고 있어요.'),
            const SizedBox(height: 4),
            ActionChip(
              avatar: const Icon(Icons.auto_awesome_rounded, size: 16),
              label: Text('이 건물 기본값 ${ScoreTexts.areaM2(_hint!.areaM2!)} 넣기'),
              onPressed: () => _setAutoOff(false),
            ),
            const SizedBox(height: 12),
          ] else if ((_hint?.found ?? false) && _hint!.areaM2 != null) ...[
            // 직접 넣은 값이 있거나 기본값이 너무 작을 때: 자동으로 넣지 않고 이 건물 기록을 참고로만 보인다.
            Caption(ScoreTexts.areaHintFact(_hint!)),
            if (saved == null && _hint!.largeStore)
              Caption(_hint!.note.isNotEmpty ? _hint!.note : ScoreTexts.areaHintLargeStore)
            else if (saved == null && _hint!.areaM2! < minAutoAreaM2)
              const Caption(ScoreTexts.areaHintTooSmall),
            const SizedBox(height: 4),
            ActionChip(
              avatar: const Icon(Icons.auto_awesome_rounded, size: 16),
              label: Text('${ScoreTexts.areaM2(_hint!.areaM2!)} 넣기'),
              onPressed: () => setState(() => _text.text = _showAuto(_hint!.areaM2!)),
            ),
            const SizedBox(height: 12),
          ] else if (saved == null && _hint != null && !_hint!.found) ...[
            const Caption(ScoreTexts.areaHintNone),
            const SizedBox(height: 12),
          ],
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final p in _presetsPyeong)
              ActionChip(
                label: Text('$p평'),
                onPressed: () => setState(() {
                  _auto = false;
                  _text.text = _show(_pyeong ? p.toDouble() : (p * m2PerPyeong * 10).round() / 10);
                }),
              ),
          ]),
          const SizedBox(height: 12),
          const Caption('약국·노래연습장은 평균 크기 기준으로만 계산돼요.'),
          const SizedBox(height: 16),
          Row(children: [
            if (saved != null) ...[
              Expanded(child: OutlinedButton(onPressed: () => _apply(null), child: const Text('입력 지우기'))),
              const SizedBox(width: 10),
            ] else if (_auto && widget.place != null) ...[
              Expanded(
                flex: 2,
                child: OutlinedButton(onPressed: () => _setAutoOff(true), child: const FittedBox(child: Text('면적 없이 보기'))),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              flex: 2,
              child: FilledButton(onPressed: m2 == null ? null : () => _apply(m2), child: const Text('적용')),
            ),
          ]),
        ]),
      ),
    );
  }
}
