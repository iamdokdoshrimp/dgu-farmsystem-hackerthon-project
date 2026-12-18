import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haru/splash_screen.dart';

const _nameKey = ValueKey<String>('splash-name');

void main() {
  group('스플래시', () {
    testWidgets('이름이 올라오고, 끝나면 사라지고 아래 화면만 남는다', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SplashGate(child: Text('본문'))),
      );
      // 아래 화면은 처음부터 만들어져 있다(로딩 시간을 겹친다)
      expect(find.text('본문'), findsOneWidget);
      expect(find.byKey(_nameKey), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.byKey(_nameKey), findsOneWidget);
      expect(find.text('그'), findsOneWidget);
      expect(find.text('로'), findsOneWidget);
      expect(find.text('미'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1200));
      expect(find.byKey(_nameKey), findsNothing);
      expect(find.text('본문'), findsOneWidget);
    });

    testWidgets('스플래시가 떠 있는 동안에는 아래 화면이 눌리지 않는다', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: SplashGate(
            child: Center(
              child: GestureDetector(
                onTap: () => taps++,
                child: const SizedBox(width: 200, height: 200, child: Text('본문')),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      // 본문 글자 자리를 눌러도 스플래시가 가리고 있어 전달되지 않는다.
      await tester.tap(find.text('본문'), warnIfMissed: false);
      expect(taps, 0);
      await tester.pump(const Duration(milliseconds: 2400));
      await tester.tap(find.text('본문'));
      expect(taps, 1);
    });

    testWidgets('모션 줄이기 설정이면 움직임 없이 이름만 보이다 사라진다', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

      await tester.pumpWidget(
        const MaterialApp(home: SplashGate(child: Text('본문'))),
      );
      await tester.pump();
      // 시작하자마자 이름이 이미 보인다
      expect(find.text('미'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.byKey(_nameKey), findsNothing);
    });
  });
}
