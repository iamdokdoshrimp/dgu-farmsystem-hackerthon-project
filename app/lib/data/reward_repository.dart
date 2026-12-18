import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'growth_repository.dart';

/// 상담사가 웹에서 준 성장 보상(물방울·햇살)을 받아 앱의 성장 데이터에 반영한다.
/// 웹은 `app_feed/demo-child-01/rewards` 에 `{kind, createdAt}` 만 쓰고, 앱이 읽어서 적용한다.
/// 같은 보상이 두 번 적용되지 않도록, 적용한 문서 ID 를 기기에 기록한다.

/// 웹과 정한 보상 종류(kind). 이 외의 값은 무시한다.
const String rewardCounseling = 'counseling'; // 상담 참여: 물방울 +1
const String rewardProgress = 'progress'; // 목표 진전: 물방울 +1
const String rewardGoal = 'goal'; // 목표 달성: 물방울 +2, 나비 +1
const String rewardProgram = 'program'; // 프로그램 완료: 햇살 +1 (하루 한도 안에서)

const Set<String> rewardKinds = <String>{
  rewardCounseling,
  rewardProgress,
  rewardGoal,
  rewardProgram,
};

class RewardEvent {
  const RewardEvent({required this.id, required this.kind, this.createdAt});

  final String id;
  final String kind;
  final DateTime? createdAt;
}

abstract class RewardFeed {
  Stream<List<RewardEvent>> watch();
}

class FirestoreRewardFeed implements RewardFeed {
  @override
  Stream<List<RewardEvent>> watch() {
    try {
      return FirebaseFirestore.instance
          .collection('app_feed')
          .doc('demo-child-01')
          .collection('rewards')
          .snapshots()
          .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
        final List<RewardEvent> events = <RewardEvent>[];
        for (final QueryDocumentSnapshot<Map<String, dynamic>> doc in snapshot.docs) {
          final Map<String, dynamic> data = doc.data();
          final Object? kind = data['kind'];
          if (kind is! String || !rewardKinds.contains(kind)) {
            continue; // 알 수 없는 종류는 건너뛴다
          }
          final Object? ts = data['createdAt'];
          events.add(RewardEvent(
            id: doc.id,
            kind: kind,
            createdAt: ts is Timestamp ? ts.toDate() : null,
          ));
        }
        return events;
      });
    } catch (e, st) {
      return Stream<List<RewardEvent>>.error(e, st);
    }
  }
}

/// 테스트·가짜 모드용. 넣어 준 보상 목록을 그대로 흘려보낸다.
class FakeRewardFeed implements RewardFeed {
  FakeRewardFeed([List<RewardEvent> initial = const <RewardEvent>[]]) {
    _controller.onListen = () => _controller.add(initial);
  }

  final StreamController<List<RewardEvent>> _controller =
      StreamController<List<RewardEvent>>.broadcast();

  void emit(List<RewardEvent> events) => _controller.add(events);

  @override
  Stream<List<RewardEvent>> watch() => _controller.stream;
}

abstract class AppliedRewardStore {
  Future<List<String>> load();
  Future<void> save(List<String> ids);
}

class MemoryAppliedRewardStore implements AppliedRewardStore {
  MemoryAppliedRewardStore([List<String>? initial]) : _ids = List<String>.of(initial ?? <String>[]);

  List<String> _ids;

  @override
  Future<List<String>> load() async => List<String>.of(_ids);

  @override
  Future<void> save(List<String> ids) async {
    _ids = List<String>.of(ids);
  }
}

class PrefsAppliedRewardStore implements AppliedRewardStore {
  static const String _key = 'growth_applied_rewards';

  @override
  Future<List<String>> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? <String>[];
  }

  @override
  Future<void> save(List<String> ids) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, ids);
  }
}

class RewardSync {
  RewardSync({
    required RewardFeed feed,
    required GrowthActions actions,
    AppliedRewardStore? store,
    this.maxRemembered = 300,
  })  // 비공개 필드는 named 인자로 initializing formal 을 쓸 수 없어 직접 대입한다.
      // ignore: prefer_initializing_formals
      : _feed = feed,
        // ignore: prefer_initializing_formals
        _actions = actions,
        _store = store ?? PrefsAppliedRewardStore();

  final RewardFeed _feed;
  final GrowthActions _actions;
  final AppliedRewardStore _store;

  /// 기억해 둘 적용 기록 수. 넘으면 오래된 것부터 잊는다.
  final int maxRemembered;

  StreamSubscription<List<RewardEvent>>? _subscription;
  List<String>? _applied;
  Future<void> _queue = Future<void>.value();

  void start() {
    _subscription ??= _feed.watch().listen(
      (List<RewardEvent> events) {
        // 이전 처리가 끝난 뒤 순서대로 처리해서, 같은 보상이 겹쳐 적용되지 않게 한다.
        _queue = _queue.then((_) => _process(events));
      },
      // 오류(오프라인, 권한 등)가 나도 앱은 그대로 동작한다.
      onError: (_, _) {},
    );
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
    await _queue;
  }

  Future<void> _process(List<RewardEvent> events) async {
    try {
      final List<String> applied = _applied ??= await _store.load();
      final List<RewardEvent> sorted = List<RewardEvent>.of(events)
        ..sort((RewardEvent a, RewardEvent b) {
          final DateTime? x = a.createdAt;
          final DateTime? y = b.createdAt;
          if (x == null && y == null) {
            return 0;
          }
          if (x == null) {
            return 1; // 아직 시각이 확정되지 않은 것은 뒤로
          }
          if (y == null) {
            return -1;
          }
          return x.compareTo(y);
        });

      for (final RewardEvent event in sorted) {
        if (applied.contains(event.id)) {
          continue;
        }
        if (!await _apply(event.kind)) {
          continue; // 적용하지 못한 것(예: 오늘 햇살 한도)은 기록하지 않아 나중에 다시 시도한다
        }
        applied.add(event.id);
        if (applied.length > maxRemembered) {
          applied.removeRange(0, applied.length - maxRemembered);
        }
        await _store.save(applied);
      }
    } catch (_) {
      // 저장 실패 등은 조용히 넘긴다. 다음 변경 때 다시 시도한다.
    }
  }

  Future<bool> _apply(String kind) async {
    switch (kind) {
      case rewardCounseling:
        await _actions.recordCounseling();
        return true;
      case rewardProgress:
        await _actions.recordProgress();
        return true;
      case rewardGoal:
        await _actions.recordGoalAchieved();
        return true;
      case rewardProgram:
        return (await _actions.earnSun(1)) > 0;
    }
    return false;
  }
}

RewardFeed createRewardFeed() {
  const bool useFake = bool.fromEnvironment('USE_FAKE_FEED');
  if (useFake) {
    return FakeRewardFeed();
  }
  return FirestoreRewardFeed();
}
