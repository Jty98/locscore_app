import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../domain/entities/place_comparison.dart';
import '../../domain/entities/place_query.dart';
import '../area/store_area_notifier.dart';
import '../favorites/favorites_notifier.dart';

/// 여러 곳 비교 인자: 자리 key 목록과(있으면) 이름. 주소창 /multi?p=…&n=… 와 같은 모양.
class MultiArgs {
  const MultiArgs(this.keys, [this.names = const []]);

  final List<String> keys;
  final List<String> names;

  List<PlaceQuery> get queries => keys.map(PlaceQuery.fromKey).whereType<PlaceQuery>().toList();

  @override
  bool operator ==(Object other) => other is MultiArgs && other.keys.join('\n') == keys.join('\n') && other.names.join('\n') == names.join('\n');

  @override
  int get hashCode => Object.hash(keys.join('\n'), names.join('\n'));
}

/// 이름 정하기: 주소창 이름 → 즐겨찾기 이름 → 입력 주소 → 서버가 찾은 도로명·지번 → "시군구 · 지도에서 선택한 자리 n".
class MultiCompareNotifier extends AsyncNotifier<PlaceComparison> {
  MultiCompareNotifier(this.args);

  final MultiArgs args;

  @override
  Future<PlaceComparison> build() async => _load(await ref.watch(storeAreaProvider.future));

  /// 모든 자리에 같은 면적을 보낸다(면적 넣은 자리와 안 넣은 자리를 섞지 않는다).
  Future<PlaceComparison> _load(double? area) async {
    final favs = await ref.read(favoritesProvider.future).catchError((_) => const <Never>[]);
    final byKey = {for (final f in favs) f.id: f.name};
    final queries = args.queries;
    final input = [
      for (var i = 0; i < queries.length; i++)
        (
          query: queries[i],
          name: (i < args.names.length && args.names[i].trim().isNotEmpty)
              ? args.names[i].trim()
              : byKey[queries[i].key] ?? (queries[i] is AddressQuery ? queries[i].label : ''),
        ),
    ];
    final c = await ref.read(compareManyProvider)(input, areaM2: area);
    var n = 0;
    return PlaceComparison([
      for (final p in c.places)
        p.name.isNotEmpty
            ? p
            : ComparedPlace(
                index: p.index,
                query: p.query,
                name: p.result?.matchedAddress ??
                    p.result?.jibun ??
                    '${p.result?.sgg == null ? '' : '${p.result!.sgg} · '}지도에서 선택한 자리 ${++n}',
                result: p.result,
                error: p.error,
              ),
    ]);
  }

  Future<void> reload() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => _load(ref.read(storeAreaProvider).value));
  }
}

final multiCompareProvider =
    AsyncNotifierProvider.autoDispose.family<MultiCompareNotifier, PlaceComparison, MultiArgs>(MultiCompareNotifier.new);
