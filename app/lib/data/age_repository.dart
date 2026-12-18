import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/age_band.dart';

abstract class AgeRepository {
  Stream<AgeBand?> watch();
  Future<void> select(AgeBand band);
}

abstract class AgeStore {
  Future<String?> load();
  Future<void> save(String value);
}

class MemoryAgeStore implements AgeStore {
  MemoryAgeStore([this._value]);

  String? _value;

  @override
  Future<String?> load() async => _value;

  @override
  Future<void> save(String value) async {
    _value = value;
  }
}

class PrefsAgeStore implements AgeStore {
  static const String _key = 'age_band';

  @override
  Future<String?> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key);
  }

  @override
  Future<void> save(String value) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, value);
  }
}

class LocalAgeRepository implements AgeRepository {
  LocalAgeRepository({AgeStore? store}) : _store = store ?? PrefsAgeStore();

  AgeStore _store;
  AgeBand? _current;

  bool _loaded = false;
  Future<void>? _loadingFuture;

  final StreamController<AgeBand?> _updates = StreamController<AgeBand?>.broadcast();

  late final Stream<AgeBand?> _watchStream = Stream<AgeBand?>.multi(
    _onListen,
    isBroadcast: true,
  );

  @override
  Stream<AgeBand?> watch() => _watchStream;

  void _onListen(MultiStreamController<AgeBand?> controller) {
    bool initialSent = false;
    final List<AgeBand?> pending = <AgeBand?>[];

    final StreamSubscription<AgeBand?> subscription = _updates.stream.listen(
      (AgeBand? value) {
        if (initialSent) {
          controller.add(value);
        } else {
          pending.add(value);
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

      controller.add(_current);
      initialSent = true;

      for (final AgeBand? value in pending) {
        if (controller.isClosed) {
          break;
        }
        controller.add(value);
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
      final String? raw = await _store.load();
      _current = _parseAgeBand(raw);
      _loaded = true;
    } catch (_) {
      _store = MemoryAgeStore();
      _current = null;
      _loaded = true;
    }
  }

  AgeBand? _parseAgeBand(String? raw) {
    if (raw == null) {
      return null;
    }
    for (final AgeBand band in AgeBand.values) {
      if (band.name == raw) {
        return band;
      }
    }
    return null;
  }

  @override
  Future<void> select(AgeBand band) async {
    await _ensureLoaded();

    _current = band;
    _updates.add(_current);

    try {
      await _store.save(band.name);
    } catch (_) {
      // 저장 실패여도 화면 값은 유지한다.
    }
  }
}

AgeRepository createAgeRepository() {
  return LocalAgeRepository();
}
