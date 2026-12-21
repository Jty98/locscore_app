import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// 층 의존 규칙(가이드 4-1): ui → presentation → domain ← data, 모두 → core·util.
// domain 은 순수 Dart(Flutter·dio 금지). ui 는 data 를 직접 부르지 않는다.

final _import = RegExp(r'''^import\s+['"]([^'"]+)['"]''', multiLine: true);

String _layerOf(String path) => path.split('/').first;

Iterable<(String file, String layer, String target)> _imports() sync* {
  for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
    final rel = f.path.substring('lib/'.length);
    final dir = File(rel).parent.path;
    for (final m in _import.allMatches(f.readAsStringSync())) {
      final t = m.group(1)!;
      String target;
      if (t.startsWith('package:locscore_app/')) {
        target = t.substring('package:locscore_app/'.length);
      } else if (t.startsWith('package:') || t.startsWith('dart:')) {
        target = t;
      } else {
        target = Uri.parse('$dir/').resolve(t).path;
      }
      yield (rel, _layerOf(rel), target);
    }
  }
}

void main() {
  final all = _imports().toList();

  test('domain 은 순수 Dart (Flutter·dio·riverpod 금지, 바깥 층 금지)', () {
    final bad = all.where((e) =>
        e.$2 == 'domain' &&
        (e.$3.startsWith('package:flutter') ||
            e.$3.startsWith('package:dio') ||
            e.$3.contains('riverpod') ||
            e.$3.startsWith('dart:ui') ||
            ['data', 'presentation', 'ui', 'core'].contains(_layerOf(e.$3))));
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('data 는 presentation·ui 를 모른다', () {
    final bad = all.where((e) => e.$2 == 'data' && ['presentation', 'ui'].contains(_layerOf(e.$3)));
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('presentation 은 ui·data 를 모르고 dio 를 쓰지 않는다', () {
    final bad = all.where((e) =>
        e.$2 == 'presentation' && (['ui', 'data'].contains(_layerOf(e.$3)) || e.$3.startsWith('package:dio')));
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('ui 는 data 를 직접 부르지 않는다', () {
    final bad = all.where((e) => e.$2 == 'ui' && (_layerOf(e.$3) == 'data' || e.$3.startsWith('package:dio')));
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('util 은 아무 층에도 기대지 않는다', () {
    final bad = all.where((e) => e.$2 == 'util' && ['core', 'data', 'domain', 'presentation', 'ui'].contains(_layerOf(e.$3)));
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('core 는 di 만 data·domain 을 연결한다(화면은 모른다)', () {
    final bad = all.where((e) =>
        e.$2 == 'core' &&
        (['presentation', 'ui'].contains(_layerOf(e.$3)) ||
            (!e.$1.startsWith('core/di/') && ['data', 'domain'].contains(_layerOf(e.$3)))));
    expect(bad, isEmpty, reason: bad.join('\n'));
  });
}
