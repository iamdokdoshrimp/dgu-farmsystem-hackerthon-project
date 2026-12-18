import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haru/chatbot/chatbot_screen.dart';
import 'package:haru/chatbot/text_matcher.dart';

// 테스트가 임시 목록이 아니라 실제 앱이 쓰는 위기 단어 파일을 그대로 읽는다.
final List<String> _crisis = (jsonDecode(File('assets/crisis_words.json').readAsStringSync()) as List)
    .whereType<String>()
    .map((w) => w.replaceAll(RegExp(r'\s'), ''))
    .where((w) => w.isNotEmpty)
    .toList();

// assets 읽기는 실제 파일 I/O 라서 가짜 시간 밖에서 기다려야 한다.
// assets 읽기는 실제 파일 I/O 라서, 위젯을 띄우기 전에 실제 시간에서 미리 읽어 캐시를 데운다.
Future<void> _warmUp(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final f in ['templates', 'resources', 'crisis_words']) {
      await rootBundle.loadString('assets/$f.json');
    }
  });
}

Future<void> _loaded(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<int> _pump(WidgetTester tester, List<String> cats) async {
  var crisisCalls = 0;
  await _warmUp(tester);
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: ChatbotScreen(cats: cats, onCrisis: () => crisisCalls++),
  ));
  await _loaded(tester);
  return crisisCalls;
}

Future<void> _type(WidgetTester tester, String s) async {
  await tester.enterText(find.byType(TextField), s);
  await tester.tap(find.byIcon(Icons.send));
  await tester.pumpAndSettle(const Duration(milliseconds: 300));
}

void main() {
  group('입력 분류(classifyInput)', () {
    test('위기 단어가 카테고리 단어보다 먼저 잡힌다', () {
      expect(classifyInput('학교 가기 싫고 죽고 싶어', _crisis), isA<CrisisResult>());
    });
    test('띄어쓰기가 있어도 위기 단어를 잡는다', () {
      expect(classifyInput('자 살 하고 싶다', _crisis), isA<CrisisResult>());
    });
    test('카테고리 단어', () {
      expect(classifyInput('친구가 따돌려요', _crisis), isA<CategoryResult>());
    });
    test('모르는 말', () {
      expect(classifyInput('오늘 날씨 좋다', _crisis), isA<UnknownResult>());
    });
    test('빈 입력', () {
      expect(classifyInput('   ', _crisis), isA<UnknownResult>());
    });
  });

  group('오탐과 재현율 확인', () {
    for (final s in ['죄송해요 ㅈㅅ', '밑줄을 그었어', '나같은건 처음 봐', '선 하나 그었어']) {
      test('"$s" 는 위기로 잡히지 않는다', () {
        expect(classifyInput(s, _crisis), isNot(isA<CrisisResult>()));
      });
    }
    for (final s in ['죽고 싶어', '손목을 그었어', '팔을 긋고 싶어', '나같은건 없어도 돼', '자살하고 싶다', '사라지고 싶어']) {
      test('"$s" 는 위기로 잡힌다', () {
        expect(classifyInput(s, _crisis), isA<CrisisResult>());
      });
    }
    for (final s in ['잠깐만요', '돈가스 먹었어', '밥 먹었어', '옷 샀어']) {
      test('"$s" 는 카테고리로 잡히지 않는다', () {
        expect(classifyInput(s, _crisis), isA<UnknownResult>());
      });
    }
    final expected = <String, String>{
      '요즘 잠이 안 와요': 'mind',
      '잠을 못 자요': 'mind',
      '밥을 못 먹었어': 'life',
      '며칠째 굶었어': 'life',
      '돈이 없어요': 'life',
      '입을 옷이 없어': 'life',
      '악몽을 꿨어': 'mind',
    };
    expected.forEach((s, cat) {
      test('"$s" -> $cat', () {
        final r = classifyInput(s, _crisis);
        expect(r, isA<CategoryResult>());
        expect((r as CategoryResult).cats, contains(cat));
      });
    });
  });

  group('챗봇 화면', () {
    testWidgets('카드가 없으면 인사와 메인 버튼 3개를 보여준다', (tester) async {
      await _pump(tester, []);
      expect(find.textContaining('AI 도우미'), findsOneWidget);
      expect(find.text('오늘 기분 말하기'), findsOneWidget);
      expect(find.text('도움받을 곳 찾기'), findsOneWidget);
      expect(find.text('지금 힘들어요'), findsOneWidget);
    });

    testWidgets('위기 단어를 입력하면 고정 긴급 안내가 나오고 onCrisis 가 호출된다', (tester) async {
      var calls = 0;
      await _warmUp(tester);
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        home: ChatbotScreen(cats: const [], onCrisis: () => calls++),
      ));
      await _loaded(tester);
      await _type(tester, '너무 힘들어서 죽고 싶어');
      expect(calls, 1);
      expect(find.textContaining('지금 바로 이야기할 수 있는 곳'), findsOneWidget);
      expect(find.text('상담 전화 109'), findsOneWidget);
      expect(find.text('긴급 112'), findsOneWidget);
    });

    testWidgets('"지금 힘들어요" 버튼도 긴급 안내를 보여준다', (tester) async {
      await _pump(tester, []);
      await tester.tap(find.text('지금 힘들어요'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.text('상담 전화 109'), findsOneWidget);
    });

    testWidgets('mind 카드가 있으면 먼저 권유하고 "볼래요"를 누르면 기관을 보여준다', (tester) async {
      await _pump(tester, ['mind']);
      expect(find.textContaining('AI 도우미'), findsOneWidget);
      expect(find.textContaining('소개해도 될까요'), findsOneWidget);
      await tester.tap(find.text('볼래요'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.textContaining('마음 돌봄'), findsWidgets);
      expect(find.textContaining('(테스트)'), findsWidgets);
    });

    testWidgets('emergency 카드면 권유 없이 바로 긴급 안내', (tester) async {
      await _pump(tester, ['emergency']);
      expect(find.text('상담 전화 109'), findsOneWidget);
      expect(find.textContaining('소개해도 될까요'), findsNothing);
    });

    testWidgets('같은 카테고리가 중복으로 와도 권유는 한 번만', (tester) async {
      await _pump(tester, ['mind', 'mind', 'mind']);
      expect(find.textContaining('소개해도 될까요'), findsOneWidget);
    });

    testWidgets('모르는 말은 안내 문구와 버튼으로 이어진다', (tester) async {
      await _pump(tester, []);
      await _type(tester, '오늘 날씨 좋다');
      expect(find.textContaining('잘 알아듣지 못했어요'), findsOneWidget);
      expect(find.text('도움받을 곳 찾기'), findsOneWidget);
    });

    testWidgets('도움받을 곳 → 카테고리 버튼으로 기관이 나온다', (tester) async {
      await _pump(tester, []);
      await tester.tap(find.text('도움받을 곳 찾기'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      await tester.tap(find.text('학교 생활 도움'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.textContaining('(테스트) 학교 생활'), findsWidgets);
    });

    testWidgets('화면 어디에도 금지 단어가 보이지 않는다', (tester) async {
      await _pump(tester, ['mind', 'school', 'life', 'safety']);
      for (var i = 0; i < 4; i++) {
        final later = find.widgetWithText(ActionChip, '나중에요');
        if (later.evaluate().isNotEmpty) {
          await tester.tap(later);
          await tester.pumpAndSettle(const Duration(milliseconds: 300));
        }
      }
      await tester.tap(find.text('도움받을 곳 찾기'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      await tester.tap(find.text('안전을 지켜주는 곳'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      await tester.tap(find.text('지금 힘들어요'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      for (final w in ['학대', '자살', '폭력', '피해', '자해']) {
        expect(find.textContaining(w), findsNothing, reason: '"$w" 가 화면에 보임');
      }
    });
  });
}
