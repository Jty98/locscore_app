import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../domain/entities/place_query.dart';
import '../../domain/entities/place_score.dart';
import '../area/place_area_provider.dart';

/// 한 자리 · 모든 업종(/v1/compare). 실패는 core Failure.
class CompareNotifier extends AsyncNotifier<PlaceScore> {
  CompareNotifier(this.place);

  final PlaceQuery place;

  @override
  Future<PlaceScore> build() async {
    // 예정 면적(넣은 값, 없으면 이 자리의 기본값)이 바뀌면 다시 부른다.
    final area = await ref.watch(placeAreaProvider(place).future);
    return ref.read(comparePlaceProvider)(place, areaM2: area.m2);
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(comparePlaceProvider)(place, areaM2: ref.read(placeAreaProvider(place)).value?.m2));
  }
}

final compareProvider =
    AsyncNotifierProvider.autoDispose.family<CompareNotifier, PlaceScore, PlaceQuery>(CompareNotifier.new);
