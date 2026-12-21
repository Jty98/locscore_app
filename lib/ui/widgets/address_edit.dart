import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/address_suggestion.dart';
import '../../presentation/search/full_address.dart';
import '../../util/debounce.dart';
import 'section_card.dart';

/// 주소 수정 창. 고친 주소(4자 이상)를 돌려준다. 닫으면 null.
/// 층·호까지 쓰면 서버가 그 층·호실 기록으로 면적 기본값을 찾는다("상계로3길 21, 2층 201호").
Future<String?> showAddressEditSheet(BuildContext context, {String initial = ''}) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => _AddressEditSheet(initial: initial),
    );

/// 자리 화면의 "주소 수정" 단추.
class AddressEditButton extends StatelessWidget {
  const AddressEditButton({super.key, required this.initial, required this.onChanged});

  final String initial;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => TextButton.icon(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(0, 32),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.compact,
        ),
        icon: const Icon(Icons.edit_location_alt_outlined, size: 16),
        label: const Text('주소 수정'),
        onPressed: () async {
          final next = await showAddressEditSheet(context, initial: initial);
          if (next != null && next != initial.trim()) onChanged(next);
        },
      );
}

class _AddressEditSheet extends ConsumerStatefulWidget {
  const _AddressEditSheet({required this.initial});

  final String initial;

  @override
  ConsumerState<_AddressEditSheet> createState() => _AddressEditSheetState();
}

class _AddressEditSheetState extends ConsumerState<_AddressEditSheet> {
  late final _text = TextEditingController(text: widget.initial);
  final _debouncer = Debouncer(const Duration(milliseconds: 300));
  List<AddressSuggestion> _items = const [];
  int _seq = 0;

  @override
  void dispose() {
    _debouncer.cancel();
    _text.dispose();
    super.dispose();
  }

  String get _value => _text.text.trim();
  bool get _ok => _value.length >= 4;

  void _onChanged(String q) {
    setState(() {});
    final query = q.trim();
    if (query.length < 2) {
      _debouncer.cancel();
      setState(() => _items = const []);
      return;
    }
    _debouncer(() async {
      final seq = ++_seq;
      try {
        final items = await ref.read(suggestAddressProvider)(query);
        if (mounted && seq == _seq) setState(() => _items = items.take(5).toList(growable: false));
      } catch (_) {
        if (mounted && seq == _seq) setState(() => _items = const []); // 도움말은 없어도 입력은 된다
      }
    });
  }

  /// 시·구 없이 친 주소는 도움말 후보가 하나뿐이면 전체 주소로 바꿔 돌려준다(층·호는 그대로).
  Future<void> _submit() async {
    _debouncer.cancel();
    final full = await ref.read(fullAddressProvider)(_value);
    if (mounted) Navigator.of(context).pop(full);
  }

  void _pick(AddressSuggestion s) {
    _debouncer.cancel();
    _seq++;
    setState(() {
      _text.text = s.address;
      _text.selection = TextSelection.collapsed(offset: s.address.length);
      _items = const [];
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppTheme.pad, 0, AppTheme.pad, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('주소 수정', style: t.titleLarge),
          const SizedBox(height: 4),
          Text('주소를 고치면 그 주소로 다시 분석해요.', style: t.bodyMedium?.copyWith(color: AppTheme.ink2)),
          const SizedBox(height: 14),
          TextField(
            controller: _text,
            autofocus: true,
            minLines: 1,
            maxLines: 2,
            textInputAction: TextInputAction.search,
            onChanged: _onChanged,
            onSubmitted: (_) => _ok ? _submit() : null,
            decoration: InputDecoration(
              hintText: '예: 세종대로 110, 2층 201호',
              suffixIcon: _text.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: '지우기',
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () => setState(() {
                        _text.clear();
                        _items = const [];
                      }),
                    ),
            ),
          ),
          for (final s in _items)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.place_outlined, size: 18, color: AppTheme.ink3),
              title: Text(s.address, maxLines: 2, overflow: TextOverflow.ellipsis),
              onTap: () => _pick(s),
            ),
          const SizedBox(height: 8),
          const Caption('층·호까지 쓰면 그 층·호실 가게 기록으로 면적 기본값을 찾아요. 예: "…로 21, 2층 201호"'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: _ok ? _submit : null, child: const Text('이 주소로 다시 분석')),
          ),
        ]),
      ),
    );
  }
}
