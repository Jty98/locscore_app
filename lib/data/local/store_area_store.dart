import 'package:shared_preferences/shared_preferences.dart';

/// 내 조건: 예정 면적(㎡)·입력 단위·내 업종. 기기 안에만 기억한다.
class StoreAreaStore {
  StoreAreaStore(this._prefs);

  /// 저장소를 쓸 수 없는 환경이면 null — 기억하지 않을 뿐 앱은 그대로 돈다.
  final SharedPreferencesAsync? _prefs;
  static const _key = 'store_area_m2';
  static const _unitKey = 'store_area_unit_pyeong';

  Future<double?> load() async => _prefs?.getDouble(_key);

  Future<void> save(double? m2) async => m2 == null ? _prefs?.remove(_key) : _prefs?.setDouble(_key, m2);

  Future<bool> loadUsesPyeong() async => await _prefs?.getBool(_unitKey) ?? false;

  Future<void> saveUsesPyeong(bool v) async => _prefs?.setBool(_unitKey, v);

  static const _autoOffKey = 'area_auto_off_places';

  /// "면적 없이 보기"를 고른 자리 key 들(최근 것이 앞).
  Future<List<String>> loadAutoOff() async => await _prefs?.getStringList(_autoOffKey) ?? const [];

  Future<void> saveAutoOff(List<String> keys) async =>
      keys.isEmpty ? _prefs?.remove(_autoOffKey) : _prefs?.setStringList(_autoOffKey, keys);

  static const _bizKey = 'my_biz_code';

  Future<String?> loadBiz() async => _prefs?.getString(_bizKey);

  Future<void> saveBiz(String? code) async => code == null ? _prefs?.remove(_bizKey) : _prefs?.setString(_bizKey, code);
}
