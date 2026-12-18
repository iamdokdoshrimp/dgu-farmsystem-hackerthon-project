import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haru/home_page.dart';

// 실행: flutter test --dart-define=USE_FAKE_FEED=true
void phoneView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('카드가 목록에 보이고 실시간으로 추가된다', (tester) async {
    phoneView(tester);
    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('마음 돌봄'), findsOneWidget);
    expect(find.text('학교 생활 도움'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('안전을 지켜주는 곳'), findsOneWidget);
  });

  testWidgets('카드를 누르면 해당 카테고리 기관 목록이 열린다', (tester) async {
    phoneView(tester);
    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('마음 돌봄'));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.text('(테스트) 청소년 상담 전화 1388'), findsOneWidget);
    expect(find.text('전화'), findsWidgets);
    expect(find.text('(테스트) 학교 생활 상담 센터'), findsNothing); // 다른 카테고리는 안 나온다
    await tester.pump(const Duration(seconds: 9)); // 가짜 피드 타이머 정리
  });

  testWidgets('긴급 버튼을 누르면 109/112 시트가 열린다', (tester) async {
    phoneView(tester);
    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('지금 힘들어요'));
    await tester.pumpAndSettle(const Duration(milliseconds: 300));
    expect(find.text('마음 상담 전화 109'), findsOneWidget);
    expect(find.text('긴급 전화 112'), findsOneWidget);
    await tester.pump(const Duration(seconds: 9));
  });
}
