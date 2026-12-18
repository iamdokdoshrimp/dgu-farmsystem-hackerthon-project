import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haru/chatbot/chatbot_screen.dart';
import 'package:haru/data/feed_repository.dart';
import 'package:haru/data/growth_repository.dart';
import 'package:haru/data/report_repository.dart';
import 'package:haru/home_page.dart';

// 실행: flutter test --dart-define=USE_FAKE_FEED=true
void main() {
  group('AlertThrottle', () {
    test('처음은 허용하고, 창 안에서는 막고, 지나면 다시 허용한다', () {
      var t = DateTime(2026, 12, 18, 10);
      final throttle = AlertThrottle(window: const Duration(seconds: 30), now: () => t);
      expect(throttle.allow(), isTrue);
      t = t.add(const Duration(seconds: 10));
      expect(throttle.allow(), isFalse);
      t = t.add(const Duration(seconds: 20));
      expect(throttle.allow(), isTrue);
    });
  });

  group('FakeReportRepository', () {
    test('1~5 밖의 기분은 기록하지 않는다', () async {
      final r = FakeReportRepository();
      for (final m in [0, 1, 5, 6, -1]) {
        await r.sendCheckin(m);
      }
      expect(r.checkins, [1, 5]);
    });

    test('위기 알림은 연속으로 보내도 한 번만 센다', () async {
      final r = FakeReportRepository();
      await r.sendCrisisAlert();
      await r.sendCrisisAlert();
      expect(r.alertCount, 1);
    });
  });

  group('FirestoreReportRepository (Firebase 미연결 상태)', () {
    test('Firebase 가 없어도 예외 없이 조용히 끝난다', () async {
      final r = FirestoreReportRepository();
      await r.sendCheckin(3);
      await r.sendCrisisAlert();
    });
  });

  Future<void> bigView(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  testWidgets('홈의 기분 이모지를 누르면 체크인이 기록되고 고마워요가 나온다', (tester) async {
    await bigView(tester);
    final report = FakeReportRepository();
    await tester.pumpWidget(MaterialApp(
      home: HomePage(
        repository: FakeFeedRepository(),
        growthRepository: LocalGrowthRepository(store: MemoryGrowthStore()),
        reportRepository: report,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('오늘 기분은 어때요?'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('기분 2'));
    await tester.pump();
    expect(report.checkins, [2]);
    expect(find.text('고마워요'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('오늘 기분은 어때요?'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
  });

  testWidgets('홈의 "지금 힘들어요" 버튼은 알림을 보내지 않는다', (tester) async {
    await bigView(tester);
    final report = FakeReportRepository();
    await tester.pumpWidget(MaterialApp(
      home: HomePage(
        repository: FakeFeedRepository(),
        growthRepository: LocalGrowthRepository(store: MemoryGrowthStore()),
        reportRepository: report,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('지금 힘들어요'));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(report.alertCount, 0);
    await tester.pump(const Duration(seconds: 9));
  });

  testWidgets('챗봇에서 기분을 고르면 onMood 로 1~5 가 전달된다', (tester) async {
    await bigView(tester);
    await tester.runAsync(() async {
      for (final f in ['templates', 'resources', 'crisis_words']) {
        await rootBundle.loadString('assets/$f.json');
      }
    });
    final moods = <int>[];
    await tester.pumpWidget(MaterialApp(
      home: ChatbotScreen(cats: const [], onCrisis: () {}, onMood: moods.add),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('오늘 기분 말하기'));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    await tester.tap(find.widgetWithText(ActionChip, '🙂'));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(moods, [4]);
  });
}
