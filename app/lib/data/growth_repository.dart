import 'dart:async';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../models/growth.dart';

abstract class GrowthRepository {
  Stream<GrowthState> watch();
}

abstract class GrowthActions {
  Future<void> recordCounseling(); // 물방울 +1
  Future<void> recordProgress(); // 물방울 +1
  Future<void> recordGoalAchieved(); // 물방울 +2, 나비 +1
  Future<int> earnSun(int amount); // 하루 한도 3 안에서 실제로 올라간 개수
  Future<void> resetForDemo(); // 데모 초기화
}

class GrowthData {
  const GrowthData({
    this.water = 0,
    this.sun = 0,
    this.butterflies = 0,
    this.sunDay = '',
    this.sunToday = 0,
  });

  final int water;
  final int sun;
  final int butterflies;
  final String sunDay;
  final int sunToday;

  GrowthData copyWith({
    int? water,
    int? sun,
    int? butterflies,
    String? sunDay,
    int? sunToday,
  }) {
    return GrowthData(
      water: water ?? this.water,
      sun: sun ?? this.sun,
      butterflies: butterflies ?? this.butterflies,
      sunDay: sunDay ?? this.sunDay,
      sunToday: sunToday ?? this.sunToday,
    );
  }
}

abstract class GrowthStore {
  Future<GrowthData> load();
  Future<void> save(GrowthData data);
}

class MemoryGrowthStore implements GrowthStore {
  MemoryGrowthStore([GrowthData? initial]) : _data = initial ?? const GrowthData();

  GrowthData _data;

  @override
  Future<GrowthData> load() async => _data;

  @override
  Future<void> save(GrowthData data) async {
    _data = data;
  }
}

class PrefsGrowthStore implements GrowthStore {
  static const String _waterKey = 'growth_water';
  static const String _sunKey = 'growth_sun';
  static const String _butterfliesKey = 'growth_butterflies';
  static const String _sunDayKey = 'growth_sun_day';
  static const String _sunTodayKey = 'growth_sun_today';

  @override
  Future<GrowthData> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();

    int safeInt(String key) {
      final Object? raw = prefs.get(key);
      if (raw is! int || raw < 0) {
        return 0;
      }
      return raw;
    }

    String safeString(String key) {
      final Object? raw = prefs.get(key);
      if (raw is! String) {
        return '';
      }
      return raw;
    }

    return GrowthData(
      water: safeInt(_waterKey),
      sun: safeInt(_sunKey),
      butterflies: safeInt(_butterfliesKey),
      sunDay: safeString(_sunDayKey),
      sunToday: safeInt(_sunTodayKey),
    );
  }

  @override
  Future<void> save(GrowthData data) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_waterKey, data.water);
    await prefs.setInt(_sunKey, data.sun);
    await prefs.setInt(_butterfliesKey, data.butterflies);
    await prefs.setString(_sunDayKey, data.sunDay);
    await prefs.setInt(_sunTodayKey, data.sunToday);
  }
}

class LocalGrowthRepository implements GrowthRepository, GrowthActions {
  LocalGrowthRepository({GrowthStore? store, DateTime Function()? now})
      : _store = store ?? PrefsGrowthStore(),
        _now = now ?? DateTime.now;

  GrowthStore _store;
  final DateTime Function() _now;

  final StreamController<GrowthState> _updates =
      StreamController<GrowthState>.broadcast();

  late final Stream<GrowthState> _watchStream = Stream<GrowthState>.multi(
    _onListen,
    isBroadcast: true,
  );

  GrowthData _data = const GrowthData();
  bool _loaded = false;
  Future<void>? _loadingFuture;

  @override
  Stream<GrowthState> watch() => _watchStream;

  void _onListen(MultiStreamController<GrowthState> controller) {
    bool initialSent = false;
    final List<GrowthState> pending = <GrowthState>[];

    final StreamSubscription<GrowthState> subscription = _updates.stream.listen(
      (GrowthState state) {
        if (initialSent) {
          controller.add(state);
        } else {
          pending.add(state);
        }
      },
      onError: controller.addError,
    );

    unawaited(() async {
      await _ensureLoaded();
      if (controller.isClosed) {
        await subscription.cancel();
        return;
      }

      controller.add(_toState(_data));
      initialSent = true;

      for (final GrowthState state in pending) {
        if (controller.isClosed) {
          break;
        }
        controller.add(state);
      }
      pending.clear();
    }());

    controller.onCancel = () {
      return subscription.cancel();
    };
  }

  Future<void> _ensureLoaded() async {
    if (_loaded) {
      return;
    }
    final Future<void>? existing = _loadingFuture;
    if (existing != null) {
      await existing;
      return;
    }

    final Future<void> loading = _loadOnce();
    _loadingFuture = loading;
    await loading;
    _loadingFuture = null;
  }

  Future<void> _loadOnce() async {
    try {
      final GrowthData loaded = await _store.load();
      _data = _normalize(loaded);
      _loaded = true;
    } catch (_) {
      const GrowthData empty = GrowthData();
      _data = empty;
      _store = MemoryGrowthStore(empty);
      _loaded = true;
    }
  }

  GrowthData _normalize(GrowthData data) {
    int nonNegative(int v) => v < 0 ? 0 : v;
    return GrowthData(
      water: nonNegative(data.water),
      sun: nonNegative(data.sun),
      butterflies: nonNegative(data.butterflies),
      sunDay: data.sunDay,
      sunToday: nonNegative(data.sunToday),
    );
  }

  GrowthState _toState(GrowthData data) {
    return GrowthState(
      water: data.water,
      sun: data.sun,
      butterflies: data.butterflies,
    );
  }

  Future<void> _commit(GrowthData next) async {
    _data = _normalize(next);
    _updates.add(_toState(_data));
    await _safeSave(_data);
  }

  Future<void> _safeSave(GrowthData data) async {
    try {
      await _store.save(data);
    } catch (_) {
      // 저장 실패 시에도 메모리 값은 유지한다.
    }
  }

  String _formatDay(DateTime date) {
    final String y = '${date.year}';
    final String m = date.month.toString().padLeft(2, '0');
    final String d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  Future<void> recordCounseling() async {
    try {
      await _ensureLoaded();
      final GrowthData cur = _data;
      await _commit(cur.copyWith(water: cur.water + 1));
    } catch (_) {}
  }

  @override
  Future<void> recordProgress() async {
    try {
      await _ensureLoaded();
      final GrowthData cur = _data;
      await _commit(cur.copyWith(water: cur.water + 1));
    } catch (_) {}
  }

  @override
  Future<void> recordGoalAchieved() async {
    try {
      await _ensureLoaded();
      final GrowthData cur = _data;
      await _commit(
        cur.copyWith(
          water: cur.water + 2,
          butterflies: cur.butterflies + 1,
        ),
      );
    } catch (_) {}
  }

  @override
  Future<int> earnSun(int amount) async {
    if (amount <= 0) {
      return 0;
    }

    try {
      await _ensureLoaded();

      GrowthData cur = _data;
      final String today = _formatDay(_now());
      if (cur.sunDay != today) {
        cur = cur.copyWith(sunDay: today, sunToday: 0);
      }

      final int remaining = math.max(0, 3 - cur.sunToday);
      final int granted = math.max(0, math.min(amount, remaining));

      if (granted > 0) {
        await _commit(
          cur.copyWith(
            sun: cur.sun + granted,
            sunToday: cur.sunToday + granted,
          ),
        );
      }

      return granted;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<void> resetForDemo() async {
    try {
      await _ensureLoaded();
      await _commit(const GrowthData());
    } catch (_) {}
  }
}

GrowthRepository createGrowthRepository() {
  return LocalGrowthRepository();
}
