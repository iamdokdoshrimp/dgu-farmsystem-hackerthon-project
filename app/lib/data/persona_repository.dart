import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../persona/persona.dart';

abstract class PersonaRepository {
  Stream<Persona?> watch();
  Future<void> select(Persona p);
}

abstract class PersonaStore {
  Future<String?> load();
  Future<void> save(String value);
}

class MemoryPersonaStore implements PersonaStore {
  MemoryPersonaStore([this._value]);

  String? _value;

  @override
  Future<String?> load() async => _value;

  @override
  Future<void> save(String value) async {
    _value = value;
  }
}

class PrefsPersonaStore implements PersonaStore {
  static const String _key = 'persona';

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

class LocalPersonaRepository implements PersonaRepository {
  LocalPersonaRepository({PersonaStore? store}) : _store = store ?? PrefsPersonaStore();

  PersonaStore _store;
  Persona? _current;

  bool _loaded = false;
  Future<void>? _loadingFuture;

  final StreamController<Persona?> _updates = StreamController<Persona?>.broadcast();

  late final Stream<Persona?> _watchStream = Stream<Persona?>.multi(
    _onListen,
    isBroadcast: true,
  );

  @override
  Stream<Persona?> watch() => _watchStream;

  void _onListen(MultiStreamController<Persona?> controller) {
    bool initialSent = false;
    final List<Persona?> pending = <Persona?>[];

    final StreamSubscription<Persona?> subscription = _updates.stream.listen(
      (Persona? value) {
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

      for (final Persona? value in pending) {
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
      _current = _parsePersona(raw);
      _loaded = true;
    } catch (_) {
      _store = MemoryPersonaStore();
      _current = null;
      _loaded = true;
    }
  }

  Persona? _parsePersona(String? raw) {
    if (raw == null) {
      return null;
    }
    for (final Persona p in Persona.values) {
      if (p.name == raw) {
        return p;
      }
    }
    return null;
  }

  @override
  Future<void> select(Persona p) async {
    await _ensureLoaded();

    _current = p;
    _updates.add(_current);

    try {
      await _store.save(p.name);
    } catch (_) {
      // 저장 실패여도 화면 값은 유지한다.
    }
  }
}

PersonaRepository createPersonaRepository() {
  return LocalPersonaRepository();
}
