import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../core/error/failure.dart';
import '../../domain/entities/address_suggestion.dart';
import '../../domain/entities/biz_type.dart';
import '../../util/debounce.dart';
import '../../util/lat_lng.dart';

/// 찾기 화면 상태.
class SearchState {
  const SearchState({
    this.query = '',
    this.suggestions = const [],
    this.loadingSuggestions = false,
    this.suggestError,
    this.recent = const [],
    this.bizCode,
    this.locating = false,
    this.locationError,
    this.multiMode = false,
  });

  final String query;
  final List<AddressSuggestion> suggestions;
  final bool loadingSuggestions;
  final String? suggestError;
  final List<String> recent;

  /// 내 업종(기기에 기억). 자리 결과 맨 위·여러 곳 비교·지도 레이어가 이 업종부터 보여 준다.
  final String? bizCode;
  final bool locating;
  final String? locationError;

  /// 여러 곳 비교 모드: 지도·주소로 고른 자리를 바로 열지 않고 비교 목록에 담는다.
  final bool multiMode;

  SearchState copyWith({
    String? query,
    List<AddressSuggestion>? suggestions,
    bool? loadingSuggestions,
    String? Function()? suggestError,
    List<String>? recent,
    String? Function()? bizCode,
    bool? locating,
    String? Function()? locationError,
    bool? multiMode,
  }) =>
      SearchState(
        query: query ?? this.query,
        suggestions: suggestions ?? this.suggestions,
        loadingSuggestions: loadingSuggestions ?? this.loadingSuggestions,
        suggestError: suggestError != null ? suggestError() : this.suggestError,
        recent: recent ?? this.recent,
        bizCode: bizCode != null ? bizCode() : this.bizCode,
        locating: locating ?? this.locating,
        locationError: locationError != null ? locationError() : this.locationError,
        multiMode: multiMode ?? this.multiMode,
      );
}

class SearchNotifier extends Notifier<SearchState> {
  static const debounce = Duration(milliseconds: 300);

  late final Debouncer _debouncer;
  int _seq = 0;

  @override
  SearchState build() {
    _debouncer = Debouncer(debounce);
    ref.onDispose(_debouncer.cancel);
    _loadRecent();
    _loadBiz();
    return const SearchState();
  }

  Future<void> _loadRecent() async {
    try {
      final r = await ref.read(recentSearchStoreProvider).load();
      if (ref.mounted) state = state.copyWith(recent: r);
    } catch (_) {/* 저장소 없음 — 무시 */}
  }

  /// 입력할 때마다 — 300ms 쉬고 도움말을 부른다. 늦게 온 옛 응답은 버린다.
  void onQueryChanged(String q) {
    state = state.copyWith(query: q, suggestError: () => null);
    if (q.trim().length < 2) {
      _seq++;
      _debouncer.cancel();
      state = state.copyWith(suggestions: const [], loadingSuggestions: false);
      return;
    }
    _debouncer(() => _fetch(q));
  }

  Future<void> _fetch(String q) async {
    final my = ++_seq;
    state = state.copyWith(loadingSuggestions: true);
    try {
      final items = await ref.read(suggestAddressProvider)(q);
      if (!ref.mounted || my != _seq) return;
      state = state.copyWith(suggestions: items, loadingSuggestions: false);
    } on Failure catch (f) {
      if (!ref.mounted || my != _seq) return;
      state = state.copyWith(suggestions: const [], loadingSuggestions: false, suggestError: () => f.message);
    }
  }

  void clearSuggestions() {
    _seq++;
    _debouncer.cancel();
    state = state.copyWith(suggestions: const [], loadingSuggestions: false);
  }

  void setMultiMode(bool on) => state = state.copyWith(multiMode: on);

  Future<void> _loadBiz() async {
    try {
      final b = await ref.read(storeAreaStoreProvider).loadBiz();
      // 그 사이 사용자가 고른 게 있으면 그대로 둔다.
      if (ref.mounted && b != null && state.bizCode == null) state = state.copyWith(bizCode: () => b);
    } catch (_) {/* 저장소 없음 — 무시 */}
  }

  void selectBiz(String? code) {
    state = state.copyWith(bizCode: () => code);
    ref.read(storeAreaStoreProvider).saveBiz(code).catchError((Object _) {});
  }

  /// 조회할 주소를 정했을 때(최근 검색에 넣는다).
  Future<void> remember(String address) async {
    try {
      final r = await ref.read(recentSearchStoreProvider).add(address);
      if (ref.mounted) state = state.copyWith(recent: r);
    } catch (_) {}
  }

  Future<void> clearRecent() async {
    try {
      await ref.read(recentSearchStoreProvider).clear();
    } catch (_) {}
    state = state.copyWith(recent: const []);
  }

  /// 앱 시작 때 지도 첫 위치(내 위치). 실패해도 조용히 null — 지도는 서울시청에서 시작한다.
  Future<LatLng?> initialCenter() async {
    final p = await ref.read(deviceLocationProvider).quick();
    if (p == null) return null;
    // 우리나라 밖(해외·에뮬레이터 기본 위치)이면 쓰지 않는다.
    if (p.lat < 33 || p.lat > 38.9 || p.lon < 124.5 || p.lon > 132) return null;
    return p;
  }

  /// 내 위치. 실패하면 null 과 함께 locationError.
  Future<LatLng?> locateMe() async {
    state = state.copyWith(locating: true, locationError: () => null);
    try {
      final p = await ref.read(deviceLocationProvider).current();
      if (ref.mounted) state = state.copyWith(locating: false);
      return p;
    } on Failure catch (f) {
      if (ref.mounted) state = state.copyWith(locating: false, locationError: () => f.message);
      return null;
    }
  }
}

final searchProvider = NotifierProvider<SearchNotifier, SearchState>(SearchNotifier.new);

/// 업종 목록(/v1/biz_types). 한 번 받으면 앱이 도는 동안 둔다.
final bizTypesProvider = FutureProvider<List<BizType>>((ref) => ref.read(getBizTypesProvider)());
