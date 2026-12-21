import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locscore_app/data/dto/locscore_dto.dart';
import 'package:locscore_app/data/mappers/score_mapper.dart';
import 'package:locscore_app/ui/widgets/map_sheet.dart';
import 'package:locscore_app/ui/widgets/rent_card.dart';

void main() {
  testWidgets('임대료 카드: 상권 평균 · 시도·전국 비교 · 안내·출처 (좁은 화면에서 넘치지 않음)', (t) async {
    final j = jsonDecode(File('test/fixtures/compare_rent_inside.json').readAsStringSync()) as Map<String, dynamic>;
    final rent = ScoreMapper.place(CompareOutDto.fromJson(j)).rent!;
    await t.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(child: RentCard(rent: rent)))));
    expect(find.text('52.5만원'), findsOneWidget);
    expect(find.textContaining('서울 평균'), findsOneWidget);
    expect(find.textContaining('이 건물의 임대료는 아닙니다'), findsOneWidget);
    expect(find.textContaining('한국부동산원'), findsOneWidget);
    await t.tap(find.text('중대형'));
    await t.pump();
    expect(find.text('52.5만원'), findsNothing);
    expect(t.takeException(), isNull);
  });

  test('핀 세로 위치: 창이 높을수록 위로, 화면 가운데를 넘지 않는다', () {
    final a = MapSheet.focusY(height: 800, top: 100, extent: 0.58);
    final b = MapSheet.focusY(height: 800, top: 100, extent: 0.2);
    expect(a, closeTo((100 + 336) / 2 / 800, 1e-9));
    expect(b, greaterThan(a));
    expect(b, lessThanOrEqualTo(0.5));
    expect(MapSheet.focusY(height: 800, top: 100, extent: 0.95), greaterThan(0.05));
  });
}
