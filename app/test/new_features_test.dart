import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haru/data/feed_repository.dart';
import 'package:haru/home_page.dart';
import 'package:haru/models/feed_card.dart';
import 'package:haru/models/feed_merge.dart';

class _StaticFeed implements FeedRepository {
  _StaticFeed(this.cards);
  final List<FeedCard> cards;

  @override
  Stream<List<FeedCard>> watch() => Stream<List<FeedCard>>.value(cards);
}

FeedCard _card(String id, String cat, int level, DateTime? at) =>
    FeedCard(id: id, cat: cat, level: level, createdAt: at);

Future<void> _pumpHome(WidgetTester tester, List<FeedCard> cards) async {
  await tester.pumpWidget(MaterialApp(home: HomePage(repository: _StaticFeed(cards))));
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  group('mergeByCategory', () {
    test('같은 카테고리는 1장으로 합치고 level 은 최댓값, 최신 카드 기준으로 만든다', () {
      final List<FeedCard> merged = mergeByCategory(<FeedCard>[
        _card('m1', 'mind', 1, DateTime(2026, 12, 18, 9)),
        _card('m2', 'mind', 2, DateTime(2026, 12, 18, 10)),
        _card('s1', 'safety', 3, null), // null 은 방금 생성된 것 = 가장 최신
        _card('c1', 'school', 1, DateTime(2026, 12, 18, 8)),
      ]);

      expect(merged.map((c) => c.cat).toList(), <String>['safety', 'mind', 'school']);
      final FeedCard mind = merged.firstWhere((c) => c.cat == 'mind');
      expect(mind.count, 2);
      expect(mind.level, 2);
      expect(mind.id, 'm2');
      expect(merged.firstWhere((c) => c.cat == 'safety').count, 1);
    });

    test('level 이 같으면 최신 카드가 위로 온다', () {
      final List<FeedCard> merged = mergeByCategory(<FeedCard>[
        _card('a', 'mind', 2, DateTime(2026, 12, 18, 9)),
        _card('b', 'life', 2, DateTime(2026, 12, 18, 11)),
      ]);
      expect(merged.map((c) => c.cat).toList(), <String>['life', 'mind']);
    });

    test('빈 목록이면 빈 목록', () {
      expect(mergeByCategory(<FeedCard>[]), isEmpty);
    });
  });

  group('홈 화면', () {
    testWidgets('같은 카테고리 카드가 여러 장이면 1장으로 합쳐 개수를 보여준다', (tester) async {
      await _pumpHome(tester, <FeedCard>[
        _card('1', 'mind', 1, DateTime(2026, 12, 18, 9)),
        _card('2', 'mind', 2, DateTime(2026, 12, 18, 10)),
        _card('3', 'mind', 1, DateTime(2026, 12, 18, 11)),
      ]);
      expect(find.text('마음 돌봄'), findsOneWidget);
      expect(find.text('소식 3개'), findsOneWidget);
    });

    testWidgets('카드가 1장이면 개수를 표시하지 않는다', (tester) async {
      await _pumpHome(tester, <FeedCard>[_card('1', 'school', 1, DateTime(2026, 12, 18, 9))]);
      expect(find.text('학교 생활 도움'), findsOneWidget);
      expect(find.textContaining('소식 '), findsNothing);
    });

    testWidgets('긴급 카드를 누르면 기관 목록이 아니라 109/112 시트가 바로 열린다', (tester) async {
      await _pumpHome(tester, <FeedCard>[_card('1', 'emergency', 3, DateTime(2026, 12, 18, 9))]);
      await tester.tap(find.text('지금 이야기할 수 있는 곳'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.text('마음 상담 전화 109'), findsOneWidget);
      expect(find.text('긴급 전화 112'), findsOneWidget);
      expect(find.text('(테스트) 마음 상담 전화 109'), findsNothing);
    });

    testWidgets('일반 카드는 여전히 기관 목록으로 이동한다', (tester) async {
      await _pumpHome(tester, <FeedCard>[_card('1', 'life', 2, DateTime(2026, 12, 18, 9))]);
      await tester.tap(find.text('생활 지원'));
      await tester.pumpAndSettle(const Duration(milliseconds: 300));
      expect(find.text('(테스트) 복지 상담 전화 129'), findsOneWidget);
    });
  });

  group('홈 머리글', () {
    testWidgets('날씨 아이콘(가짜 화면 진입)이 없다', (tester) async {
      await _pumpHome(tester, <FeedCard>[_card('1', 'mind', 2, DateTime(2026, 12, 18, 9))]);
      expect(find.byTooltip('날씨'), findsNothing);
      expect(find.byIcon(Icons.wb_sunny_outlined), findsNothing);
    });
  });
}
