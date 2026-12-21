import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../domain/entities/favorite_place.dart';
import '../../domain/entities/place_query.dart';
import '../../util/lat_lng.dart';

/// 즐겨찾기 목록(기기 안).
class FavoritesNotifier extends AsyncNotifier<List<FavoritePlace>> {
  @override
  Future<List<FavoritePlace>> build() => ref.read(favoriteRepositoryProvider).load();

  bool contains(PlaceQuery q) => state.value?.any((f) => f.id == q.key) ?? false;

  FavoritePlace? find(PlaceQuery q) {
    for (final f in state.value ?? const <FavoritePlace>[]) {
      if (f.id == q.key) return f;
    }
    return null;
  }

  Future<void> add(PlaceQuery q, {required String name, LatLng? position, String? region}) async {
    final f = FavoritePlace(query: q, name: name, position: position, region: region, savedAt: DateTime.now());
    state = AsyncData(await ref.read(favoriteRepositoryProvider).save(f));
  }

  Future<void> remove(PlaceQuery q) async {
    state = AsyncData(await ref.read(favoriteRepositoryProvider).remove(q.key));
  }

  /// 있으면 빼고 없으면 넣는다. 넣었으면 true.
  Future<bool> toggle(PlaceQuery q, {required String name, LatLng? position, String? region}) async {
    if (contains(q)) {
      await remove(q);
      return false;
    }
    await add(q, name: name, position: position, region: region);
    return true;
  }

  Future<void> rename(PlaceQuery q, String name) async {
    final f = find(q);
    final n = name.trim();
    if (f == null || n.isEmpty) return;
    state = AsyncData(await ref.read(favoriteRepositoryProvider).save(f.copyWith(name: n)));
  }
}

final favoritesProvider = AsyncNotifierProvider<FavoritesNotifier, List<FavoritePlace>>(FavoritesNotifier.new);

/// 이 자리가 즐겨찾기인가(별 표시).
final isFavoriteProvider = Provider.family<bool, String>(
  (ref, key) => ref.watch(favoritesProvider).value?.any((f) => f.id == key) ?? false,
);
