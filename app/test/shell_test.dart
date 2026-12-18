import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haru/app_shell.dart';
import 'package:haru/data/age_repository.dart';
import 'package:haru/data/contacts.dart';
import 'package:haru/data/feed_repository.dart';
import 'package:haru/data/growth_repository.dart';
import 'package:haru/data/persona_repository.dart';
import 'package:haru/data/report_repository.dart';
import 'package:haru/models/age_band.dart';

// 실행: flutter test --dart-define=USE_FAKE_FEED=true
const _forbidden = ['학대', '자살', '폭력', '피해', '완성', '졸업', '다 나았', '시들', '연속'];

Future<FakeReportRepository> _pumpShell(
  WidgetTester tester, {
  String? persona,
  String? age,
}) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.runAsync(() async {
    for (final f in ['templates', 'resources', 'crisis_words']) {
      await rootBundle.loadString('assets/$f.json');
    }
  });
  final report = FakeReportRepository();
  await tester.pumpWidget(MaterialApp(
    home: AppShell(
      feedRepository: FakeFeedRepository(),
      growthRepository: LocalGrowthRepository(store: MemoryGrowthStore()),
      personaRepository: LocalPersonaRepository(store: MemoryPersonaStore(persona)),
      ageRepository: LocalAgeRepository(store: MemoryAgeStore(age)),
      reportRepository: report,
    ),
  ));
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
  return report;
}

Future<void> _drain(WidgetTester tester) => tester.pump(const Duration(seconds: 9)); // 가짜 피드 타이머

void main() {
  group('연령별 하단 바 구성(barFor)', () {
    List<String> labels(AgeBand b) => barFor(b).map((e) => '${e.label}${e.sub == null ? '' : ' ${e.sub}'}').toList();

    test('6살 이하: 선생님과 112 두 개뿐', () {
      expect(labels(AgeBand.preschool), ['우리 선생님', '112 무서울 때']);
    });
    test('7~8살: 선생님, 112, 더 보기', () {
      expect(labels(AgeBand.lowElem), ['우리 선생님', '112 지금 위험해요', '더 보기']);
    });
    test('9~12살: 선생님, 112, 1388, 109, 더 보기', () {
      expect(labels(AgeBand.highElem), ['선생님', '112 위험해요', '1388 고민 있어요', '109 너무 힘들어요', '더 보기']);
    });
    test('13살 이상: 마지막은 다른 곳', () {
      expect(labels(AgeBand.teen), ['선생님', '112 긴급', '1388 고민 상담', '109 너무 힘들 때', '다른 곳']);
    });
  });

  group('연령별 상담처 목록(contactsFor)', () {
    List<String> ids(AgeBand b) => contactsFor(b).map((c) => c.id).toList();

    test('9살 미만에게는 1388 대신 129 를 보여 준다', () {
      expect(ids(AgeBand.preschool), ['112', '129']);
      expect(ids(AgeBand.lowElem), ['112', '129', '109']);
      expect(ids(AgeBand.preschool).contains('1388'), isFalse);
      expect(ids(AgeBand.lowElem).contains('1388'), isFalse);
    });
    test('9살부터는 1388 이 들어간다', () {
      expect(ids(AgeBand.highElem), ['112', '1388', '109', '129', '117']);
      expect(ids(AgeBand.teen), ['112', '1388', '109', '129', '117']);
    });
    test('상담처 문구에 금지 단어가 없다', () {
      for (final c in allContacts) {
        final all = [c.number, c.title, c.when, c.hours, c.kakaoGuide ?? '', c.note ?? ''].join(' ');
        for (final w in _forbidden) {
          expect(all.contains(w), isFalse, reason: '${c.id}: $w');
        }
      }
    });
    test('문자 번호: 117 은 #0117, 1388 과 109 는 자기 번호', () {
      expect(contactById('117').smsNumber, '#0117');
      expect(contactById('1388').smsNumber, '1388');
      expect(contactById('109').smsNumber, '109');
      expect(contactById('112').smsNumber, isNull);
    });
  });

  group('첫 실행 흐름', () {
    testWidgets('말투 → 나이대를 차례로 고르면 홈과 하단 바가 나온다', (tester) async {
      await _pumpShell(tester);
      expect(find.text('누구랑 이야기할래?'), findsOneWidget);
      await tester.tap(find.text('조용한 친구'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, '이 친구로 할래요'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('몇 살이야?'), findsOneWidget);
      await tester.tap(find.text('9~12살'));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, '이걸로 할래요'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300)); // 홈이 만들어진 뒤 가짜 피드의 첫 값을 받는다
      expect(find.text('오늘 기분은 어때요?'), findsOneWidget);
      expect(find.text('112'), findsOneWidget);
      await _drain(tester);
    });
  });

  group('하단 바', () {
    testWidgets('112 를 누르면 전화하기 시트가 열리고 위기 알림은 가지 않는다', (tester) async {
      final report = await _pumpShell(tester, persona: 'friendly', age: 'highElem');
      await tester.tap(find.text('112'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.text('112 경찰'), findsOneWidget);
      expect(find.text('전화하기'), findsOneWidget);
      expect(find.text('문자 보내기'), findsNothing); // 112 는 문자 없음
      expect(report.alertCount, 0);
      await _drain(tester);
    });

    testWidgets('1388 시트에는 전화·문자·카카오톡이 모두 있다', (tester) async {
      await _pumpShell(tester, persona: 'friendly', age: 'highElem');
      await tester.tap(find.text('1388'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.text('전화하기'), findsOneWidget);
      expect(find.text('문자 보내기'), findsOneWidget);
      expect(find.text('카카오톡으로 상담'), findsOneWidget);
      await tester.tap(find.text('카카오톡으로 상담'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.textContaining('청소년상담1388'), findsOneWidget);
      await _drain(tester);
    });

    testWidgets('6살 이하에게는 1388 과 더 보기가 보이지 않는다', (tester) async {
      await _pumpShell(tester, persona: 'cheerful', age: 'preschool');
      expect(find.text('112'), findsOneWidget);
      expect(find.textContaining('1388'), findsNothing);
      expect(find.text('더 보기'), findsNothing);
      await _drain(tester);
    });

    testWidgets('선생님 버튼: 하고 싶은 말을 고르면 키만 전달된다', (tester) async {
      final report = await _pumpShell(tester, persona: 'friendly', age: 'highElem');
      await tester.tap(find.text('선생님'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.text('선생님께 하고 싶은 말'), findsOneWidget);
      await tester.tap(find.text('도와주세요'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(report.messages, ['help']);
      await _drain(tester);
    });

    testWidgets('더 보기 → 상담 지원 화면에 이야기하기와 상담처 목록이 있고 금지 단어가 없다', (tester) async {
      await _pumpShell(tester, persona: 'steady', age: 'lowElem');
      await tester.tap(find.text('더 보기'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.text('상담 지원'), findsOneWidget);
      expect(find.text('나랑 이야기할래?'), findsOneWidget);
      expect(find.text('129'), findsOneWidget);
      expect(find.text('보건복지상담센터'), findsOneWidget);
      expect(find.textContaining('1388'), findsNothing); // 9살 미만
      expect(find.text('내 나이대 바꾸기'), findsOneWidget);
      final texts = tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '').join(' ');
      for (final w in _forbidden) {
        expect(texts.contains(w), isFalse, reason: w);
      }
      await _drain(tester);
    });
  });
}
