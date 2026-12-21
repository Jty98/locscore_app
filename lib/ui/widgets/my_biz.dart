import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../presentation/search/search_notifier.dart';
import 'section_card.dart';

/// "내 업종" 알약. 정했으면 "내 업종 카페", 아니면 "내 업종 정하기". 누르면 고르는 창.
/// 정해 두면 자리 결과 맨 위와 여러 곳 비교가 그 업종부터 보여 준다(기기에 기억).
class MyBizChip extends ConsumerWidget {
  const MyBizChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = ref.watch(searchProvider.select((s) => s.bizCode));
    final types = ref.watch(bizTypesProvider).value ?? const [];
    final name = types.where((b) => b.code == code).firstOrNull?.name;
    final on = code != null;
    final t = Theme.of(context).textTheme;
    return Material(
      color: on ? AppTheme.brandSoft : Colors.white,
      shape: StadiumBorder(side: BorderSide(color: on ? AppTheme.seed.withValues(alpha: 0.35) : AppTheme.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showMyBizSheet(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.storefront_rounded, size: 16, color: on ? AppTheme.seed : AppTheme.ink2),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                on ? '내 업종 ${name ?? ''}'.trim() : '내 업종 선택',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.labelMedium?.copyWith(color: on ? AppTheme.seed : AppTheme.ink2, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 4),
            Icon(on ? Icons.edit_rounded : Icons.add_rounded, size: 14, color: on ? AppTheme.seed : AppTheme.ink2),
          ]),
        ),
      ),
    );
  }
}

Future<void> showMyBizSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (context) => Consumer(builder: (context, ref, _) {
        final t = Theme.of(context).textTheme;
        final code = ref.watch(searchProvider.select((s) => s.bizCode));
        final types = ref.watch(bizTypesProvider).value ?? const [];
        void pick(String? c) {
          ref.read(searchProvider.notifier).selectBiz(c);
          Navigator.of(context).pop();
        }

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppTheme.pad, 0, AppTheme.pad, 20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('내 업종', style: t.titleLarge),
              const SizedBox(height: 4),
              Text('선택해 두면 어느 자리든 이 업종 결과를 먼저 보여 드려요.', style: t.bodyMedium?.copyWith(color: AppTheme.ink2)),
              const SizedBox(height: 16),
              if (types.isEmpty)
                const Caption('업종 목록을 불러오지 못했어요.')
              else
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final b in types)
                    ChoiceChip(label: Text(b.name), selected: b.code == code, onSelected: (_) => pick(b.code)),
                ]),
              if (code != null) ...[
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(onPressed: () => pick(null), child: const Text('선택 안 함')),
                ),
              ],
            ]),
          ),
        );
      }),
    );
