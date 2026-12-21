import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/data/cache/memory_cache.dart';

void main() {
  test('10분 지나면 버린다', () {
    var now = DateTime(2026, 12, 14, 10);
    final c = MemoryCache<int>(now: () => now);
    c.put('a', 1);
    now = now.add(const Duration(minutes: 9));
    expect(c.get('a'), 1);
    now = now.add(const Duration(minutes: 2));
    expect(c.get('a'), isNull);
  });

  test('가장 오래된 것부터 밀어낸다', () {
    final c = MemoryCache<int>(maxEntries: 2);
    c.put('a', 1);
    c.put('b', 2);
    c.put('c', 3);
    expect(c.get('a'), isNull);
    expect(c.get('c'), 3);
  });
}
