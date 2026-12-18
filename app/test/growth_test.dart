import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

// 게이지는 시맨틱 라벨('물방울 3 / 4')로, 장식은 Wrap 의 자식 개수로 찾는다.
Finder _gauge(String label) =>
    find.byWidgetPredicate((w) => w is Semantics && w.properties.label == label);

int _decorationCount(WidgetTester tester) {
  final finder = find.byKey(const ValueKey<String>('sun-decorations'));
  return finder.evaluate().isEmpty ? 0 : tester.widget<Wrap>(finder).children.length;
}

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
      expect(_gauge('물방울 3 / 4'), findsOneWidget);
      expect(_gauge('햇살 9 / 10'), findsOneWidget);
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

    testWidgets('씨앗 단계는 씨앗 그림을 쓰고, 누르면 웃는 얼굴로 바뀐다', (tester) async {
      await _pump(tester, const GrowthState());
      expect(_asset('seed_smile'), findsOneWidget);
      await tester.tap(_asset('seed_smile'));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_asset('seed_happy'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(_asset('seed_smile'), findsOneWidget);
    });

    testWidgets('나비는 첫 마리만 원래 색이고 나머지는 색이 바뀐다', (tester) async {
      await _pump(tester, const GrowthState(water: 12, sun: 30, butterflies: 3));
      final filtered = find.descendant(of: find.byType(GrowthCard), matching: find.byType(ColorFiltered));
      expect(filtered, findsNWidgets(2));
    });

    testWidgets('꽃 단계에서 햇살이 30을 넘어 쌓이면 5개당 장식 이미지가 하나씩 생긴다(최대 6개)', (tester) async {
      final repo = await _pump(tester, const GrowthState(water: 12, sun: 34));
      expect(_decorationCount(tester), 0);
      repo.controller.add(const GrowthState(water: 12, sun: 35));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_decorationCount(tester), 1);
      repo.controller.add(const GrowthState(water: 12, sun: 55));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_decorationCount(tester), 5);
      repo.controller.add(const GrowthState(water: 12, sun: 500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_decorationCount(tester), 6);
      expect(find.textContaining('🌿'), findsNothing); // 이모지는 쓰지 않는다
      expect(find.textContaining('💧'), findsNothing);
    });

    testWidgets('꽃 단계에서도 물방울·햇살 게이지가 보이고 모은 개수를 숫자로만 보여준다', (tester) async {
      await _pump(tester, const GrowthState(water: 14, sun: 34));
      expect(_gauge('물방울 14'), findsOneWidget);
      expect(_gauge('햇살 34'), findsOneWidget);
      expect(find.textContaining('/'), findsNothing); // 꽃 단계에는 목표 숫자가 없다
    });

    testWidgets('데모 도구는 DEMO_TOOLS 가 꺼져 있으면 길게 눌러도 열리지 않는다', (tester) async {
      final repo = LocalGrowthRepository(store: MemoryGrowthStore());
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: GrowthCard(repository: repo))));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.longPress(find.text('움이'));
      await tester.pumpAndSettle();
      expect(find.text('데모 도구'), findsNothing);
    }, skip: const bool.fromEnvironment('DEMO_TOOLS'));

    testWidgets('데모 도구(DEMO_TOOLS)로 값을 올리면 게이지와 알림이 바뀌고 햇살은 하루 3개까지', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532); // 휴대폰 크기
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final repo = LocalGrowthRepository(store: MemoryGrowthStore());
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: GrowthCard(repository: repo))));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('0 / 4'), findsOneWidget);

      Future<void> use(String label) async {
        await tester.longPress(find.byType(GestureDetector).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 300));
      }

      await use('상담 참여 (물방울 +1)');
      expect(find.text('1 / 4'), findsOneWidget);
      expect(find.text('선생님이 물방울을 줬어!'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await use('프로그램 완료 (햇살 +1)');
      }
      expect(find.text('3 / 10'), findsOneWidget);
      await use('하고 싶은 말 카드 (햇살 +1)'); // 4번째는 한도 초과
      expect(find.text('3 / 10'), findsOneWidget);
      expect(find.text('오늘 받을 수 있는 햇살은 모두 받았어. 내일 또 만나자!'), findsOneWidget);
      await use('처음부터 다시 (데모 초기화)');
      expect(find.text('0 / 4'), findsOneWidget);
      await tester.pump(const Duration(seconds: 6));
    }, skip: !const bool.fromEnvironment('DEMO_TOOLS'));
  });

  group('로컬 저장소(LocalGrowthRepository)', () {
    LocalGrowthRepository make({GrowthStore? store, DateTime Function()? now}) =>
        LocalGrowthRepository(store: store ?? MemoryGrowthStore(), now: now);

    Future<GrowthState> latest(LocalGrowthRepository r) => r.watch().first;

    test('처음에는 모두 0 이다', () async {
      final s = await latest(make());
      expect((s.water, s.sun, s.butterflies), (0, 0, 0));
    });

    test('물방울 규칙: 참여 +1, 진전 +1, 달성 +2 와 나비 +1', () async {
      final r = make();
      await r.recordCounseling();
      expect((await latest(r)).water, 1);
      await r.recordProgress();
      expect((await latest(r)).water, 2);
      await r.recordGoalAchieved();
      final s = await latest(r);
      expect((s.water, s.butterflies), (4, 1));
    });

    test('햇살은 하루 3개까지만 받고 다음 날 다시 받는다', () async {
      var now = DateTime(2026, 12, 18, 10);
      final r = make(now: () => now);
      expect(await r.earnSun(1), 1);
      expect(await r.earnSun(1), 1);
      expect(await r.earnSun(1), 1);
      expect(await r.earnSun(1), 0);
      expect((await latest(r)).sun, 3);
      now = DateTime(2026, 12, 18, 23, 59);
      expect(await r.earnSun(1), 0); // 같은 날
      now = DateTime(2026, 12, 19, 0, 1);
      expect(await r.earnSun(5), 3); // 한도 안에서만
      expect((await latest(r)).sun, 6);
    });

    test('0 이하 값은 아무것도 바꾸지 않는다', () async {
      final r = make();
      expect(await r.earnSun(0), 0);
      expect(await r.earnSun(-2), 0);
      expect((await latest(r)).sun, 0);
    });

    test('값은 줄어들지 않고 데모 초기화만 0 으로 되돌린다', () async {
      final r = make();
      await r.recordGoalAchieved();
      await r.earnSun(2);
      var prev = await latest(r);
      for (var i = 0; i < 3; i++) {
        await r.recordCounseling();
        await r.earnSun(1);
        final now = await latest(r);
        expect(now.water >= prev.water && now.sun >= prev.sun && now.butterflies >= prev.butterflies, isTrue);
        prev = now;
      }
      await r.resetForDemo();
      final s = await latest(r);
      expect((s.water, s.sun, s.butterflies), (0, 0, 0));
    });

    test('구독하면 현재 값을 먼저 받고 이후 변화도 받는다(여러 곳에서 구독 가능)', () async {
      final r = make();
      await r.recordCounseling();
      final a = <int>[];
      final b = <int>[];
      final subA = r.watch().listen((s) => a.add(s.water));
      final subB = r.watch().listen((s) => b.add(s.water));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await r.recordCounseling();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(a, [1, 2]);
      expect(b, [1, 2]);
      await subA.cancel();
      await subB.cancel();
    });

    test('기기에 저장되어 앱을 다시 켜도 이어진다', () async {
      SharedPreferences.setMockInitialValues({});
      final first = LocalGrowthRepository(now: () => DateTime(2026, 12, 18));
      await first.recordGoalAchieved();
      await first.earnSun(2);
      final restarted = LocalGrowthRepository(now: () => DateTime(2026, 12, 18));
      final s = await latest(restarted);
      expect((s.water, s.sun, s.butterflies), (2, 2, 1));
      expect(await restarted.earnSun(5), 1); // 오늘 한도(3) 가 이어진다
    });

    test('저장된 값이 이상해도(문자열, 음수) 0 으로 보정한다', () async {
      SharedPreferences.setMockInitialValues({
        'growth_water': 'abc',
        'growth_sun': -5,
        'growth_butterflies': 2,
      });
      final s = await latest(LocalGrowthRepository());
      expect((s.water, s.sun, s.butterflies), (0, 0, 2));
    });

    test('불러오기에 실패해도 앱은 멈추지 않고 메모리로 이어간다', () async {
      final r = make(store: _BrokenStore(failLoad: true));
      expect((await latest(r)).water, 0);
      await r.recordCounseling();
      expect((await latest(r)).water, 1);
    });

    test('저장에 실패해도 화면 값은 올라간다', () async {
      final r = make(store: _BrokenStore(failSave: true));
      await r.recordGoalAchieved();
      final s = await latest(r);
      expect((s.water, s.butterflies), (2, 1));
    });
  });
}

class _BrokenStore implements GrowthStore {
  _BrokenStore({this.failLoad = false, this.failSave = false});
  final bool failLoad;
  final bool failSave;

  @override
  Future<GrowthData> load() async {
    if (failLoad) throw StateError('load 실패');
    return const GrowthData();
  }

  @override
  Future<void> save(GrowthData data) async {
    if (failSave) throw StateError('save 실패');
  }
}
