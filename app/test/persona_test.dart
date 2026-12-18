import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haru/data/persona_repository.dart';
import 'package:haru/persona/persona.dart';
import 'package:haru/persona/persona_picker.dart';
import 'package:haru/widgets/haru_face.dart';

const _forbidden = ['학대', '자살', '폭력', '피해', '완성', '졸업', '다 나았', '시들', '연속'];

void main() {
  group('말투 문구', () {
    test('4종 모두 있고 사용자가 정한 문구를 그대로 쓴다', () {
      expect(allPersonas.length, 4);
      expect(personaInfo(Persona.friendly).name, '다정한 친구');
      expect(personaInfo(Persona.friendly).lines.greetingMorning, '좋은 아침이야! 오늘 기분은 어때?');
      expect(personaInfo(Persona.cheerful).lines.skipped, '괜찮아괜찮아! 미션은 내일도 기다리고 있어!');
      expect(personaInfo(Persona.calm).lines.praise, '잘했어. 차분하게 해냈네.');
      expect(personaInfo(Persona.steady).lines.beforeCounseling, '내일 선생님 만나는 날이다. 하고 싶은 말 있으면 미리 정리해 둬도 돼.');
    });

    test('아침(12시 전)과 그 외 시간의 인사가 다르다(다정한 친구)', () {
      expect(greetingFor(Persona.friendly, DateTime(2026, 12, 18, 9)), '좋은 아침이야! 오늘 기분은 어때?');
      expect(greetingFor(Persona.friendly, DateTime(2026, 12, 18, 15)), '오늘도 만나서 반가워!');
    });

    test('어떤 문구에도 금지 단어가 없다', () {
      for (final p in allPersonas) {
        final i = personaInfo(p);
        final all = [i.name, i.summary, i.ageHint, i.lines.greetingMorning, i.lines.greetingOther, i.lines.program, i.lines.praise, i.lines.skipped, i.lines.beforeCounseling].join(' ');
        for (final w in _forbidden) {
          expect(all.contains(w), isFalse, reason: '${p.name}: $w');
        }
      }
    });
  });

  group('PersonaRepository', () {
    test('고른 적이 없으면 null, 고르면 저장되고 알려 준다', () async {
      final store = MemoryPersonaStore();
      final repo = LocalPersonaRepository(store: store);
      final seen = <Persona?>[];
      final sub = repo.watch().listen(seen.add);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await repo.select(Persona.calm);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(seen, [null, Persona.calm]);
      expect(await store.load(), 'calm');
      await sub.cancel();
    });

    test('저장돼 있던 값을 다시 읽는다', () async {
      final store = MemoryPersonaStore();
      await store.save('steady');
      final repo = LocalPersonaRepository(store: store);
      expect(await repo.watch().first, Persona.steady);
    });

    test('모르는 값이 저장돼 있으면 null 로 본다', () async {
      final store = MemoryPersonaStore();
      await store.save('???');
      expect(await LocalPersonaRepository(store: store).watch().first, isNull);
    });
  });

  group('선택 화면', () {
    testWidgets('4개 카드가 보이고, 고르기 전에는 버튼이 비활성이며, 고르면 저장된다', (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final repo = LocalPersonaRepository(store: MemoryPersonaStore());
      await tester.pumpWidget(MaterialApp(home: PersonaPickerPage(repository: repo, firstRun: true)));
      await tester.pump(const Duration(milliseconds: 50));
      for (final p in allPersonas) {
        expect(find.text(personaInfo(p).name), findsOneWidget);
      }
      final button = find.widgetWithText(FilledButton, '이 친구로 할래요');
      expect(tester.widget<FilledButton>(button).onPressed, isNull);
      await tester.tap(find.text('신나는 친구'));
      await tester.pump();
      expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 50));
      // 위젯 테스트의 가짜 시간 밖에서 실제로 읽는다(그 안에서 await 하면 끝나지 않는다).
      final saved = await tester.runAsync(() => repo.watch().first);
      expect(saved, Persona.cheerful);
    });
  });

  testWidgets('얼굴 9종이 모두 오류 없이 그려진다', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Wrap(children: [for (final k in FaceKind.values) HaruFace(kind: k, size: 48)])),
    ));
    expect(tester.takeException(), isNull);
    expect(find.byType(HaruFace), findsNWidgets(FaceKind.values.length));
  });
}
