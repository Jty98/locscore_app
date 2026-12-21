import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../domain/entities/biz_score.dart';
import '../../domain/entities/place_query.dart';
import '../area/place_area_provider.dart';

typedef DetailArgs = ({PlaceQuery place, String bizCode});

/// 업종 상세. 비교 결과가 캐시에 있으면 다시 부르지 않고, 없으면 /v1/score.
class DetailNotifier extends AsyncNotifier<BizScore> {
  DetailNotifier(this.args);

  final DetailArgs args;

  @override
  Future<BizScore> build() async {
    final area = await ref.watch(placeAreaProvider(args.place).future);
    return ref.read(getBizScoreProvider)(args.place, args.bizCode, areaM2: area.m2);
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(getBizScoreProvider)(args.place, args.bizCode, areaM2: ref.read(placeAreaProvider(args.place)).value?.m2));
  }
}

final detailProvider = AsyncNotifierProvider.autoDispose.family<DetailNotifier, BizScore, DetailArgs>(DetailNotifier.new);
