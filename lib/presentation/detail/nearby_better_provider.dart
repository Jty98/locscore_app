import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../domain/entities/nearby_better.dart';
import '../../domain/entities/place_query.dart';

typedef NearbyArgs = ({PlaceQuery place, String bizCode});

/// 같은 업종으로 근처에 더 유리한 자리(상세 화면 아래). 화면을 떠나면 버린다.
final nearbyBetterProvider = FutureProvider.autoDispose.family<NearbyBetter, NearbyArgs>(
  (ref, a) => ref.read(getNearbyBetterProvider)(a.place, a.bizCode),
);
