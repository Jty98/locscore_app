import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/place_query.dart';
import '../../domain/usecases/compare_many.dart';
import '../../util/lat_lng.dart';

/// 비교할 자리 담기(지도·주소·즐겨찾기에서). 앱이 도는 동안만.
class TrayItem {
  const TrayItem({required this.query, required this.name, this.position, this.autoName = false});

  final PlaceQuery query;
  final String name;
  final LatLng? position;

  /// 이름을 앱이 붙였음(지도에서 선택한 자리) → 비교 화면에서 지역 이름으로 바꾼다.
  final bool autoName;

  /// 여러 곳 비교 주소에 넣을 이름(자동 이름이면 null).
  String? get nameForLink => autoName ? null : name;
}

enum TrayAdd { added, duplicate, full }

class CompareTrayNotifier extends Notifier<List<TrayItem>> {
  static const max = CompareMany.maxPlaces;

  @override
  List<TrayItem> build() => const [];

  bool contains(PlaceQuery q) => state.any((t) => t.query.key == q.key);

  TrayAdd add(PlaceQuery q, {String? name, LatLng? position}) {
    if (contains(q)) return TrayAdd.duplicate;
    if (state.length >= max) return TrayAdd.full;
    state = [...state, TrayItem(query: q, name: name ?? _defaultName(q), position: position, autoName: name == null && q is CoordQuery)];
    return TrayAdd.added;
  }

  void remove(PlaceQuery q) => state = state.where((t) => t.query.key != q.key).toList();

  void clear() => state = const [];

  /// 지도로 고른 자리는 번호로 부른다(주소는 결과가 오면 지역 이름으로 바뀐다).
  String _defaultName(PlaceQuery q) => switch (q) {
        AddressQuery(:final address) => address,
        CoordQuery() => '지도에서 선택한 자리 ${state.where((t) => t.query is CoordQuery).length + 1}',
      };
}

final compareTrayProvider = NotifierProvider<CompareTrayNotifier, List<TrayItem>>(CompareTrayNotifier.new);
