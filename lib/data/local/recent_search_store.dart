import 'package:shared_preferences/shared_preferences.dart';

/// 최근 검색한 주소(기기 안에만, 서버로 보내지 않음).
class RecentSearchStore {
  RecentSearchStore(this._prefs);

  final SharedPreferencesAsync _prefs;
  static const _key = 'recent_addresses';
  static const max = 8;

  Future<List<String>> load() async => await _prefs.getStringList(_key) ?? const [];

  Future<List<String>> add(String address) async {
    final a = address.trim();
    final list = [a, ...(await load()).where((e) => e != a)].take(max).toList();
    await _prefs.setStringList(_key, list);
    return list;
  }

  Future<void> clear() => _prefs.remove(_key);
}
