import '../../domain/entities/place_query.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/favorite_place.dart';
import '../../domain/usecases/compare_many.dart';
import '../../presentation/favorites/favorites_notifier.dart';
import '../router.dart';
import '../widgets/failure_view.dart';
import '../widgets/place_photo.dart';
import '../widgets/section_card.dart';

/// 즐겨찾기: 골라서 여러 곳 비교, 이름 바꾸기, 빼기.
class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  final _selected = <String>{};
  static const _max = CompareMany.maxPlaces;

  void _toggle(FavoritePlace f) {
    setState(() {
      if (!_selected.remove(f.id)) {
        if (_selected.length >= _max) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('최대 $_max곳까지 비교할 수 있어요')));
          return;
        }
        _selected.add(f.id);
      }
    });
  }

  void _compare(List<FavoritePlace> all) {
    final chosen = all.where((f) => _selected.contains(f.id)).toList();
    context.push(multiLocation([for (final f in chosen) (query: f.query, name: f.name)]));
  }

  Future<void> _rename(FavoritePlace f) async {
    final c = TextEditingController(text: f.name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('이름 변경'),
        content: TextField(
          controller: c,
          autofocus: true,
          maxLength: 30,
          decoration: const InputDecoration(hintText: '예: 역 앞 1층 자리'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('취소')),
          FilledButton(onPressed: () => Navigator.pop(context, c.text), child: const Text('저장')),
        ],
      ),
    );
    c.dispose();
    if (name != null) await ref.read(favoritesProvider.notifier).rename(f.query, name);
  }

  @override
  Widget build(BuildContext context) {
    final favs = ref.watch(favoritesProvider);
    final list = favs.value ?? const <FavoritePlace>[];
    _selected.removeWhere((id) => !list.any((f) => f.id == id));
    return Scaffold(
      appBar: AppBar(
        title: const Text('즐겨찾기'),
        actions: [
          if (list.length >= 2)
            TextButton(
              onPressed: () => setState(() {
                _selected
                  ..clear()
                  ..addAll(list.take(_max).map((f) => f.id));
              }),
              child: Text(list.length > _max ? '처음 $_max곳 선택' : '전체 선택'),
            ),
        ],
      ),
      body: favs.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => FailureView(error: e, onRetry: () => ref.invalidate(favoritesProvider)),
        data: (list) => list.isEmpty
            ? const _Empty()
            : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), children: [
                Caption(list.length < 2
                    ? '누르면 분석 결과로 이동해요. 2곳 이상 저장하면 비교할 수 있어요.'
                    : '비교할 자리를 2~$_max곳 선택하세요. 누르면 분석 결과로 이동해요.'),
                const SizedBox(height: 8),
                for (final f in list) _FavoriteTile(
                  f: f,
                  selected: _selected.contains(f.id),
                  onSelect: () => _toggle(f),
                  onOpen: () => context.push(compareLocation(f.query)),
                  onRename: () => _rename(f),
                  onRemove: () => ref.read(favoritesProvider.notifier).remove(f.query),
                ),
              ]),
      ),
      bottomNavigationBar: list.length < 2
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: _selected.length >= 2 ? () => _compare(list) : null,
                  icon: const Icon(Icons.compare_arrows),
                  label: Text(_selected.length >= 2 ? '선택한 ${_selected.length}곳 비교하기' : '2곳 이상 선택하세요 (${_selected.length}/$_max)'),
                ),
              ),
            ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({
    required this.f,
    required this.selected,
    required this.onSelect,
    required this.onOpen,
    required this.onRename,
    required this.onRemove,
  });

  final FavoritePlace f;
  final bool selected;
  final VoidCallback onSelect, onOpen, onRename, onRemove;

  @override
  Widget build(BuildContext context) {
    // 주소로 담은 자리는 주소 한 줄(지역이 이미 들어 있음), 지도에서 선택한 자리는 지역만(좌표는 보이지 않는다).
    final sub = f.query is AddressQuery
        ? (f.name != f.query.label ? f.query.label : (f.region ?? ''))
        : (f.region ?? '지도에서 선택한 자리');
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.only(left: 4, right: 4),
        leading: Row(mainAxisSize: MainAxisSize.min, children: [
          Checkbox(value: selected, onChanged: (_) => onSelect()),
          PlaceThumb(placeKey: f.id, size: 44, placeholder: true),
        ]),
        title: Text(f.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: sub.isEmpty ? null : Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis),
        onTap: onOpen,
        trailing: PopupMenuButton<String>(
          onSelected: (v) => switch (v) {
            'rename' => onRename(),
            'remove' => onRemove(),
            _ => onOpen(),
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'open', child: Text('이 자리 분석하기')),
            PopupMenuItem(value: 'rename', child: Text('이름 변경')),
            PopupMenuItem(value: 'remove', child: Text('즐겨찾기에서 삭제')),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.star_outline_rounded, size: 48),
            SizedBox(height: 12),
            Text('아직 즐겨찾기한 자리가 없어요', textAlign: TextAlign.center),
            SizedBox(height: 6),
            Caption('자리 분석 화면 위쪽의 별 버튼을 누르면 여기에 저장돼요.\n저장한 자리끼리 한 번에 비교할 수 있어요.'),
          ]),
        ),
      );
}
