import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../domain/entities/place_photo.dart';
import '../../util/lat_lng.dart';

/// 자리 사진 정보 전체(열쇠 → 정보). 그림은 [placeThumbProvider]·[placePhotoFullProvider] 로 읽는다.
class PlacePhotosNotifier extends AsyncNotifier<Map<String, PlacePhoto>> {
  @override
  Future<Map<String, PlacePhoto>> build() => ref.read(photoRepositoryProvider).loadAll();

  /// 사진을 저장한다. 앱에서 바로 찍었고 위치 권한이 이미 있으면 현장(150m 안)인지 표시한다.
  Future<void> save(String placeKey, Uint8List original, {required bool fromCamera, LatLng? placePosition}) async {
    bool? onSite;
    if (fromCamera && placePosition != null) {
      final here = await ref.read(deviceLocationProvider).quick(askPermission: false);
      if (here != null) onSite = distanceMeters(here, placePosition) <= PlacePhoto.onSiteMeters;
    }
    final p = await ref.read(photoRepositoryProvider).save(placeKey, original, fromCamera: fromCamera, onSite: onSite);
    if (!ref.mounted) return;
    state = AsyncData({...?state.value, placeKey: p});
  }

  Future<void> remove(String placeKey) async {
    await ref.read(photoRepositoryProvider).remove(placeKey);
    if (!ref.mounted) return;
    state = AsyncData({...?state.value}..remove(placeKey));
  }
}

final placePhotosProvider =
    AsyncNotifierProvider<PlacePhotosNotifier, Map<String, PlacePhoto>>(PlacePhotosNotifier.new);

/// 이 자리 사진 정보. 없으면 null.
final placePhotoProvider = Provider.family<PlacePhoto?, String>(
  (ref, key) => ref.watch(placePhotosProvider.select((s) => s.value?[key])),
);

/// 목록용 작은 그림. 사진이 바뀌면 다시 읽는다.
final placeThumbProvider = FutureProvider.autoDispose.family<Uint8List?, String>((ref, key) async {
  if (ref.watch(placePhotoProvider(key)) == null) return null;
  return ref.read(photoRepositoryProvider).thumb(key);
});

/// 크게 보는 그림.
final placePhotoFullProvider = FutureProvider.autoDispose.family<Uint8List?, String>((ref, key) async {
  if (ref.watch(placePhotoProvider(key)) == null) return null;
  return ref.read(photoRepositoryProvider).full(key);
});
