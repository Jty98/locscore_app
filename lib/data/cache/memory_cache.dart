/// 짧은 메모리 캐시. 같은 위치·같은 data_date 는 결과가 같다(서버도 max-age=600).
class MemoryCache<V> {
  MemoryCache({this.ttl = const Duration(minutes: 10), this.maxEntries = 50, DateTime Function()? now})
      : _now = now ?? DateTime.now;

  final Duration ttl;
  final int maxEntries;
  final DateTime Function() _now;
  final _map = <String, (DateTime, V)>{};

  V? get(String key) {
    final hit = _map[key];
    if (hit == null) return null;
    if (_now().difference(hit.$1) > ttl) {
      _map.remove(key);
      return null;
    }
    return hit.$2;
  }

  void put(String key, V value) {
    _map.remove(key);
    if (_map.length >= maxEntries) _map.remove(_map.keys.first);
    _map[key] = (_now(), value);
  }

  void clear() => _map.clear();
}
