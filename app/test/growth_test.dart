import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haru/data/growth_repository.dart';
import 'package:haru/growth_card.dart';
import 'package:haru/models/growth.dart';

class _ControlledGrowth implements GrowthRepository {
  final StreamController<GrowthState> controller = StreamController<GrowthState>();
  @override
  Stream<GrowthState> watch() => controller.stream;
}

Finder _asset(String part) => find.byWidgetPredicate(
      (w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName.contains(part),
    );

Future<_ControlledGrowth> _pump(WidgetTester tester, GrowthState first) async {
  final repo = _ControlledGrowth();
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: GrowthCard(repository: repo))));
  repo.controller.add(first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 700));
  addTearDown(repo.controller.close);
  return repo;
}

void main() {
  group('성장 규칙(GrowthState)', () {
    test('두 재료가 모두 채워져야 다음 단계로 간다', () {
      expect(const GrowthState(water: 3, sun: 9).stage, GrowthStage.seed);
      expect(const GrowthState(water: 4, sun: 10).stage, GrowthStage.sprout);
      expect(const GrowthState(water: 4, sun: 9).stage, GrowthStage.seed);
      expect(const GrowthState(water: 99, sun: 0).stage, GrowthStage.seed);
      expect(const GrowthState(water: 12, sun: 29).stage, GrowthStage.sprout);
      expect(const GrowthState(water: 12, sun: 30).stage, GrowthStage.flower);
    });

    test('게이지 비율은 다음 목표 기준이고 0~1 로 자른다', () {
      const seed = GrowthState(water: 3, sun: 9);
      expect(seed.waterRatio, closeTo(0.75, 1e-9));
      expect(seed.sunRatio, closeTo(0.9, 1e-9));
      const sprout = GrowthState(water: 4, sun: 10);
      expect(sprout.nextWater, 12);
      expect(sprout.nextSun, 30);
      expect(sprout.waterRatio, closeTo(4 / 12, 1e-9));
      const over = GrowthState(water: 50, sun: 1);
      expect(over.waterRatio <= 1.0, isTrue);
      const flower = GrowthState(water: 12, sun: 30);
      expect(flower.nextWater, isNull);
      expect(flower.waterRatio, 1.0);
    });

    test('이름', () {
      expect(const GrowthState().characterName, '움이');
      expect(const GrowthState(water: 4, sun: 10).characterName, '싹이');
      expect(const GrowthState(water: 12, sun: 30).characterName, '봄이');
    });

    test('fromMap 은 이상한 값에도 예외 없이 0 으로 보정한다', () {
      expect(GrowthState.fromMap(null).water, 0);
      final s = GrowthState.fromMap({'water': '5', 'sun': -3, 'butterflies': 2.7});
      expect(s.water, 0);
      expect(s.sun, 0);
      expect(s.butterflies, 2);
      final ok = GrowthState.fromMap({'water': 5, 'sun': 7, 'butterflies': 1});
      expect((ok.water, ok.sun, ok.butterflies), (5, 7, 1));
    });
  });

  group('성장 카드', () {
    testWidgets('움이 단계: 이름, 문구, 게이지 숫자를 보여준다', (tester) async {
      await _pump(tester, const GrowthState(water: 3, sun: 9));
      expect(find.text('움이'), findsOneWidget);
      expect(find.text('오늘도 만나서 반가워!'), findsOneWidget);
      expect(find.text('3 / 4'), findsOneWidget);
      expect(find.text('9 / 10'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
    });

    testWidgets('목표를 넘는 값은 목표까지만 표시한다', (tester) async {
      await _pump(tester, const GrowthState(water: 9, sun: 2));
      expect(find.text('4 / 4'), findsOneWidget);
      expect(find.text('2 / 10'), findsOneWidget);
    });

    testWidgets('앱을 처음 열 때(첫 값)는 알림이 뜨지 않는다', (tester) async {
      await _pump(tester, const GrowthState(water: 3, sun: 9));
      expect(find.text('선생님이 물방울을 줬어!'), findsNothing);
    });

    testWidgets('물방울이 늘면 알림이 뜨고 4초 뒤 사라진다', (tester) async {
      final repo = await _pump(tester, const GrowthState(water: 2, sun: 9));
      repo.controller.add(const GrowthState(water: 3, sun: 9));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('선생님이 물방울을 줬어!'), findsOneWidget);
      expect(find.text('3 / 4'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(find.text('선생님이 물방울을 줬어!'), findsNothing);
      expect(find.text('오늘도 만나서 반가워!'), findsOneWidget);
    });

    testWidgets('단계가 오르면 이름이 바뀌고 성장 알림이 우선한다', (tester) async {
      final repo = await _pump(tester, const GrowthState(water: 3, sun: 9));
      repo.controller.add(const GrowthState(water: 4, sun: 10));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('싹이'), findsOneWidget);
      expect(find.text('새싹이 조금 더 자랐어!'), findsOneWidget);
      expect(find.text('선생님이 물방울을 줬어!'), findsNothing);
      expect(find.text('4 / 12'), findsOneWidget);
      expect(find.text('10 / 30'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('꽃 단계: 게이지 없이 나비만 보여준다', (tester) async {
      await _pump(tester, const GrowthState(water: 12, sun: 30, butterflies: 3));
      expect(find.text('봄이'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(_asset('butterfly'), findsNWidgets(3));
    });

    testWidgets('나비가 12마리를 넘으면 +N 으로 줄인다', (tester) async {
      await _pump(tester, const GrowthState(water: 12, sun: 30, butterflies: 15));
      expect(_asset('butterfly'), findsNWidgets(12));
      expect(find.text('+3'), findsOneWidget);
    });

    testWidgets('나비가 없으면 안내 한 줄만 보여준다', (tester) async {
      await _pump(tester, const GrowthState(water: 12, sun: 30));
      expect(find.text('꽃이 활짝 피어 있어요'), findsOneWidget);
      expect(_asset('butterfly'), findsNothing);
    });

    testWidgets('캐릭터를 누르면 잠깐 웃는 얼굴로 바뀐다', (tester) async {
      await _pump(tester, const GrowthState(water: 4, sun: 10));
      expect(_asset('sprout_smile'), findsOneWidget);
      await tester.tap(_asset('sprout_smile'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_asset('sprout_happy'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(_asset('sprout_smile'), findsOneWidget);
    });

    testWidgets('스트림 오류가 나도 지금 값을 그대로 둔다', (tester) async {
      final repo = await _pump(tester, const GrowthState(water: 3, sun: 9));
      repo.controller.addError(Exception('연결 끊김'));
      await tester.pump();
      expect(find.text('3 / 4'), findsOneWidget);
      expect(find.text('움이'), findsOneWidget);
    });

    testWidgets('어느 단계에서도 금지 문구가 화면에 없다', (tester) async {
      final repo = await _pump(tester, const GrowthState(water: 3, sun: 9));
      for (final s in const [
        GrowthState(water: 4, sun: 10),
        GrowthState(water: 12, sun: 30, butterflies: 2),
      ]) {
        repo.controller.add(s);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        for (final w in ['완성', '졸업', '다 나았', '시들', '연속', '학대', '자살', '폭력', '피해']) {
          expect(find.textContaining(w), findsNothing, reason: '"$w" 노출');
        }
        await tester.pump(const Duration(seconds: 5));
      }
    });

    testWidgets('가짜 저장소는 화면이 사라지면 타이머를 남기지 않는다', (tester) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: GrowthCard(repository: FakeGrowthRepository()))));
      await tester.pump();
      expect(find.text('3 / 4'), findsOneWidget);
      await tester.pumpWidget(const MaterialApp(home: SizedBox()));
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('가짜 저장소: 8초 뒤 싹이로 자란다', (tester) async {
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: GrowthCard(repository: FakeGrowthRepository()))));
      await tester.pump();
      expect(find.text('움이'), findsOneWidget);
      await tester.pump(const Duration(seconds: 9));
      expect(find.text('싹이'), findsOneWidget);
      expect(find.text('새싹이 조금 더 자랐어!'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
