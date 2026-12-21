import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';

/// 1평 = 3.3058㎡
const m2PerPyeong = 3.3058;

/// 서버가 받는 범위(0 초과 10,000㎡ 이하).
const maxAreaM2 = 10000.0;

/// 예정 면적(㎡). null = 안 넣음(점수는 입지만 본 값).
/// 기기에 기억해 두고, 자리 조회·여러 곳 비교에 늘 같이 보낸다 — 바꾸면 열려 있는 결과가 다시 불린다.
class StoreAreaNotifier extends AsyncNotifier<double?> {
  @override
  Future<double?> build() async {
    try {
      return clean(await ref.read(storeAreaStoreProvider).load());
    } catch (_) {
      return null; // 저장소를 못 읽어도 앱은 그대로(면적 없이)
    }
  }

  Future<void> set(double? m2) async {
    final v = clean(m2);
    state = AsyncData(v);
    try {
      await ref.read(storeAreaStoreProvider).save(v);
    } catch (_) {}
  }

  /// 소수 한 자리로. 범위를 벗어나면 null.
  static double? clean(double? m2) {
    if (m2 == null || m2.isNaN || m2 <= 0 || m2 > maxAreaM2) return null;
    final v = (m2 * 10).round() / 10;
    return v <= 0 ? null : v;
  }
}

final storeAreaProvider = AsyncNotifierProvider<StoreAreaNotifier, double?>(StoreAreaNotifier.new);

/// 입력 단위를 평으로 쓰는가(기억).
class AreaUnitNotifier extends Notifier<bool> {
  @override
  bool build() {
    () async {
      try {
        final v = await ref.read(storeAreaStoreProvider).loadUsesPyeong();
        if (ref.mounted) state = v;
      } catch (_) {}
    }();
    return false;
  }

  void set(bool usesPyeong) {
    state = usesPyeong;
    ref.read(storeAreaStoreProvider).saveUsesPyeong(usesPyeong).catchError((_) {});
  }
}

final areaUnitProvider = NotifierProvider<AreaUnitNotifier, bool>(AreaUnitNotifier.new);
