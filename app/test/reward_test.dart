import 'package:flutter_test/flutter_test.dart';
import 'package:haru/data/growth_repository.dart';
import 'package:haru/data/reward_repository.dart';
import 'package:haru/models/growth.dart';

// 실행: flutter test --dart-define=USE_FAKE_FEED=true
// 상담사가 웹에서 준 물방울·햇살이 앱의 성장 데이터에 한 번만 반영되는지 확인한다.

RewardEvent _event(String id, String kind, [int minute = 0]) =>
    RewardEvent(id: id, kind: kind, createdAt: DateTime(2026, 12, 19, 10, minute));

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 50));

void main() {
  late LocalGrowthRepository growth;
  late FakeRewardFeed feed;
  late MemoryAppliedRewardStore applied;
  late RewardSync sync;

  Future<GrowthState> now() => growth.watch().first;

  setUp(() {
    growth = LocalGrowthRepository(store: MemoryGrowthStore(), now: () => DateTime(2026, 12, 19));
    feed = FakeRewardFeed();
    applied = MemoryAppliedRewardStore();
    sync = RewardSync(feed: feed, actions: growth, store: applied)..start();
  });

  tearDown(() => sync.dispose());

  test('상담 참여는 물방울 1개', () async {
    await _settle();
    feed.emit([_event('a', rewardCounseling)]);
    await _settle();
    final s = await now();
    expect([s.water, s.sun, s.butterflies], [1, 0, 0]);
  });

  test('목표 진전은 물방울 1개, 목표 달성은 물방울 2개와 나비 1마리', () async {
    await _settle();
    feed.emit([_event('a', rewardProgress, 1), _event('b', rewardGoal, 2)]);
    await _settle();
    final s = await now();
    expect([s.water, s.butterflies], [3, 1]);
  });

  test('프로그램 완료는 햇살 1개', () async {
    await _settle();
    feed.emit([_event('a', rewardProgram)]);
    await _settle();
    expect((await now()).sun, 1);
  });

  test('같은 보상을 다시 받아도 한 번만 적용된다', () async {
    await _settle();
    feed.emit([_event('a', rewardCounseling)]);
    await _settle();
    feed.emit([_event('a', rewardCounseling), _event('b', rewardCounseling, 1)]);
    await _settle();
    feed.emit([_event('a', rewardCounseling), _event('b', rewardCounseling, 1)]);
    await _settle();
    expect((await now()).water, 2);
  });

  test('앱을 다시 켜도(적용 기록이 남아 있으면) 이미 받은 보상은 다시 적용되지 않는다', () async {
    await _settle();
    feed.emit([_event('a', rewardCounseling)]);
    await _settle();
    await sync.dispose();

    final second = FakeRewardFeed([_event('a', rewardCounseling), _event('b', rewardProgress, 1)]);
    final restarted = RewardSync(feed: second, actions: growth, store: applied)..start();
    await _settle();
    expect((await now()).water, 2); // a 는 건너뛰고 b 만 새로 반영
    await restarted.dispose();
  });

  test('알 수 없는 종류는 무시한다', () async {
    await _settle();
    feed.emit([_event('a', 'unknown'), _event('b', '')]);
    await _settle();
    final s = await now();
    expect([s.water, s.sun, s.butterflies], [0, 0, 0]);
    expect(await applied.load(), isEmpty);
  });

  test('햇살은 하루 한도(3개)를 넘으면 반영하지 않고, 기록하지 않아 나중에 다시 시도한다', () async {
    await _settle();
    feed.emit([for (var i = 0; i < 4; i++) _event('s$i', rewardProgram, i)]);
    await _settle();
    expect((await now()).sun, 3);
    expect(await applied.load(), ['s0', 's1', 's2']); // s3 는 한도 때문에 보류

    // 다음 날이 되면 보류된 햇살이 반영된다
    final nextDay = LocalGrowthRepository(
      store: MemoryGrowthStore(const GrowthData(sun: 3, sunDay: '2026-12-19', sunToday: 3)),
      now: () => DateTime(2026, 12, 20),
    );
    final laterSync = RewardSync(
      feed: FakeRewardFeed([for (var i = 0; i < 4; i++) _event('s$i', rewardProgram, i)]),
      actions: nextDay,
      store: applied,
    )..start();
    await _settle();
    expect((await nextDay.watch().first).sun, 4);
    await laterSync.dispose();
  });

  test('적용 기록은 maxRemembered 개까지만 기억한다', () async {
    final small = MemoryAppliedRewardStore();
    final limited = RewardSync(feed: feed, actions: growth, store: small, maxRemembered: 3)..start();
    await _settle();
    feed.emit([for (var i = 0; i < 5; i++) _event('r$i', rewardProgress, i)]);
    await _settle();
    expect(await small.load(), ['r2', 'r3', 'r4']);
    await limited.dispose();
  });

  test('피드에서 오류가 나도 이후 보상은 계속 받는다', () async {
    final broken = _BrokenFeed();
    final robust = RewardSync(feed: broken, actions: growth, store: MemoryAppliedRewardStore())..start();
    await _settle();
    broken.fail();
    broken.emit([_event('z', rewardCounseling)]);
    await _settle();
    expect((await now()).water, 1);
    await robust.dispose();
  });
}

class _BrokenFeed implements RewardFeed {
  final FakeRewardFeed _inner = FakeRewardFeed();
  bool _failed = false;

  void fail() => _failed = true;
  void emit(List<RewardEvent> events) => _inner.emit(events);

  @override
  Stream<List<RewardEvent>> watch() async* {
    if (_failed) {
      throw StateError('권한 없음');
    }
    yield* _inner.watch();
  }
}
