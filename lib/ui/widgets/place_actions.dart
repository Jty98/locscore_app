import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/entities/place_query.dart';
import '../../presentation/favorites/favorites_notifier.dart';
import '../../presentation/multi/compare_tray_notifier.dart';
import '../../util/lat_lng.dart';
import '../router.dart';

/// 즐겨찾기 별 버튼.
class FavoriteButton extends ConsumerWidget {
  const FavoriteButton({super.key, required this.query, required this.name, this.position, this.region});

  final PlaceQuery query;
  final String name;
  final LatLng? position;
  final String? region;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(isFavoriteProvider(query.key));
    return IconButton(
      tooltip: on ? '즐겨찾기에서 삭제' : '즐겨찾기에 추가',
      icon: Icon(on ? Icons.star_rounded : Icons.star_outline_rounded, color: on ? Colors.amber.shade700 : null),
      onPressed: () async {
        final added =
            await ref.read(favoritesProvider.notifier).toggle(query, name: name, position: position, region: region);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text(added ? '즐겨찾기에 추가했어요' : '즐겨찾기에서 삭제했어요'),
            duration: const Duration(milliseconds: 1600),
            persist: false,
            action: added ? SnackBarAction(label: '목록 보기', onPressed: () => context.push(LocscorePaths.favorites)) : null,
          ));
      },
    );
  }
}

/// 비교에 추가 버튼.
class AddToCompareButton extends ConsumerWidget {
  const AddToCompareButton({super.key, required this.query, required this.name, this.position});

  final PlaceQuery query;
  final String name;
  final LatLng? position;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tray = ref.watch(compareTrayProvider);
    final inTray = tray.any((t) => t.query.key == query.key);
    return IconButton(
      tooltip: inTray ? '비교 목록에서 삭제' : '비교에 추가',
      icon: Icon(inTray ? Icons.playlist_add_check_rounded : Icons.playlist_add_rounded),
      onPressed: () {
        final n = ref.read(compareTrayProvider.notifier);
        if (inTray) {
          n.remove(query);
          return;
        }
        final r = n.add(query, name: name, position: position);
        showTraySnack(context, ref, r);
      },
    );
  }
}

/// 담은 결과 안내 + 바로 비교.
void showTraySnack(BuildContext context, WidgetRef ref, TrayAdd r) {
  final tray = ref.read(compareTrayProvider);
  final msg = switch (r) {
    TrayAdd.added => '비교 목록에 추가했어요 (${tray.length}/${CompareTrayNotifier.max})',
    TrayAdd.duplicate => '이미 추가한 자리예요',
    TrayAdd.full => '최대 ${CompareTrayNotifier.max}곳까지 비교할 수 있어요',
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      // 버튼이 있는 안내는 기본값이 '닫을 때까지 유지'라 오래 남는다 → 잠깐만 보이고 사라지게.
      duration: const Duration(milliseconds: 1600),
      persist: false,
      dismissDirection: DismissDirection.horizontal,
      action: tray.length >= 2
          ? SnackBarAction(
              label: '비교하기',
              onPressed: () => context.push(multiLocation([for (final t in tray) (query: t.query, name: t.nameForLink)])),
            )
          : null,
    ));
}
