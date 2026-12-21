import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../domain/entities/area_hint.dart';
import '../../domain/entities/place_query.dart';
import 'store_area_notifier.dart';

/// 이 자리의 면적 기본값(/v1/area_hint). 못 받거나 늦으면 null — 점수 조회를 막지 않는다.
final areaHintProvider = FutureProvider.autoDispose.family<AreaHint?, PlaceQuery>((ref, place) async {
  try {
    return await ref.read(getAreaHintProvider)(place).timeout(const Duration(seconds: 4));
  } catch (_) {
    return null;
  }
});

/// "면적 없이 보기"를 고른 자리(key, 최근 것이 앞). 기기에 기억한다.
class AreaAutoOffNotifier extends AsyncNotifier<List<String>> {
  /// 기억하는 자리 수(넘으면 오래된 것부터 잊는다).
  static const maxPlaces = 100;

  @override
  Future<List<String>> build() async {
    try {
      return await ref.read(storeAreaStoreProvider).loadAutoOff();
    } catch (_) {
      return const []; // 저장소를 못 읽어도 앱은 그대로
    }
  }

  Future<void> set(PlaceQuery place, {required bool off}) async {
    final rest = [for (final k in state.value ?? const <String>[]) if (k != place.key) k];
    final next = (off ? [place.key, ...rest] : rest).take(maxPlaces).toList(growable: false);
    state = AsyncData(next);
    try {
      await ref.read(storeAreaStoreProvider).saveAutoOff(next);
    } catch (_) {}
  }
}

final areaAutoOffProvider = AsyncNotifierProvider<AreaAutoOffNotifier, List<String>>(AreaAutoOffNotifier.new);

/// 이보다 작은 기본값은 자동으로 넣지 않는다(백화점 매대처럼 3.3㎡ 기록이 많은 건물). 입력 창에 참고로만 보인다.
const minAutoAreaM2 = 10.0;

/// 이 자리 조회에 보낼 면적. [auto] = 사용자가 넣지 않아 기본값으로 채운 값.
/// [off] = 기본값이 있지만 사용자가 "면적 없이 보기"를 골라 쓰지 않음.
typedef PlaceArea = ({double? m2, bool auto, bool off, AreaHint? hint});

/// 사용자가 넣은 면적이 있으면 그 값(기본값은 부르지 않음), 없으면 이 자리의 기본값.
final placeAreaProvider = FutureProvider.autoDispose.family<PlaceArea, PlaceQuery>((ref, place) async {
  final user = await ref.watch(storeAreaProvider.future);
  if (user != null) return (m2: user, auto: false, off: false, hint: null);
  final hint = await ref.watch(areaHintProvider(place).future);
  final found = hint != null && hint.found && !hint.largeStore && (hint.areaM2 ?? 0) >= minAutoAreaM2;
  final m2 = found ? StoreAreaNotifier.clean(hint.areaM2) : null;
  if (m2 != null && (await ref.watch(areaAutoOffProvider.future)).contains(place.key)) {
    return (m2: null, auto: false, off: true, hint: hint);
  }
  return (m2: m2, auto: m2 != null, off: false, hint: hint);
});
