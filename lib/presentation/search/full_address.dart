import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/di/providers.dart';
import '../../domain/entities/address_suggestion.dart';

/// 직접 친 주소를 서버가 찾을 수 있는 전체 주소('시도 시군구 도로명 번호')로 바꾼다.
///
/// 서버 주소 키가 '시군구|도로명 번호'라 "명동8나길 51"·"중구 명동8나길 51"은 404 다(같은 도로명·'중구'가 여러 곳).
/// 주소 도움말 후보 중 건물번호까지 같은 것이 **하나뿐**일 때만 그 주소로 바꾸고, 층·호 등 뒷부분은 그대로 붙인다.
/// 여럿이거나 없으면 null — 친 그대로 보내고, 404 면 "추천 주소에서 선택" 안내가 뜬다.
String? fullAddressFrom(String typed, List<AddressSuggestion> items) {
  final m = splitAddress(typed);
  if (m == null) return null;
  final base = _norm(m.base);
  final hits = {
    for (final s in items)
      if (s.hasBuildingNumber && (_norm(s.address) == base || _norm(s.address).endsWith(' $base'))) _norm(s.address),
  };
  if (hits.length != 1) return null;
  final full = hits.single;
  if (full == base) return null; // 이미 전체 주소
  return '$full${m.rest}';
}

/// "명동8나길 51, 2층 201호" → (base: "명동8나길 51", rest: ", 2층 201호"). 건물번호가 없으면 null.
({String base, String rest})? splitAddress(String typed) {
  final m = RegExp(r'^(.*?[가-힣A-Za-z]\s*\d+(?:-\d+)?)(?=$|[\s,])(.*)$').firstMatch(typed.trim());
  return m == null ? null : (base: m.group(1)!, rest: m.group(2)!);
}

String _norm(String s) => s.replaceAll(RegExp(r'\s+'), ' ').trim();

/// 도움말을 한 번 불러 [fullAddressFrom] 을 적용한다. 실패·지연이면 친 그대로.
final fullAddressProvider = Provider<Future<String> Function(String)>((ref) => (typed) async {
      final split = splitAddress(typed);
      if (split == null) return typed.trim();
      try {
        final items = await ref.read(suggestAddressProvider)(split.base).timeout(const Duration(seconds: 3));
        return fullAddressFrom(typed, items) ?? typed.trim();
      } catch (_) {
        return typed.trim();
      }
    });
