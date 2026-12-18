import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

abstract class ReportRepository {
  Future<void> sendCheckin(int mood);
  Future<void> sendCrisisAlert();
  Future<void> sendMessage(String key);
}

class AlertThrottle {
  AlertThrottle({
    this.window = const Duration(seconds: 30),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Duration window;
  final DateTime Function() _now;

  DateTime? _lastAllowedAt;

  bool allow() {
    final DateTime current = _now();
    final DateTime? last = _lastAllowedAt;
    if (last == null || current.difference(last) >= window) {
      _lastAllowedAt = current;
      return true;
    }
    return false;
  }
}

const Set<String> _allowedMessageKeys = <String>{'help', 'meet', 'talk', 'tired'};

/// 오프라인이어도 앱이 멈추지 않게 기다리지 않고 보낸다. 실패는 조용히 삼킨다(내용은 남기지 않는다).
void _fireAndForget(String collection, Map<String, dynamic> data) {
  try {
    unawaited(
      FirebaseFirestore.instance
          .collection(collection)
          .add(data)
          .timeout(const Duration(seconds: 5))
          .then<void>((_) {})
          .catchError((Object _) {
        debugPrint('전송 실패');
      }),
    );
  } catch (_) {
    debugPrint('전송 실패');
  }
}

class FirestoreReportRepository implements ReportRepository {
  FirestoreReportRepository({AlertThrottle? throttle})
      : _throttle = throttle ?? AlertThrottle();

  static const String _clientId = 'demo-child-01';

  final AlertThrottle _throttle;

  @override
  Future<void> sendCheckin(int mood) {
    if (mood >= 1 && mood <= 5) {
      _fireAndForget('checkins', <String, dynamic>{
        'clientId': _clientId,
        'mood': mood,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return Future<void>.value();
  }

  @override
  Future<void> sendCrisisAlert() {
    if (_throttle.allow()) {
      _fireAndForget('alerts', <String, dynamic>{
        'clientId': _clientId,
        'createdAt': FieldValue.serverTimestamp(),
        'handled': false,
      });
    }
    return Future<void>.value();
  }

  @override
  Future<void> sendMessage(String key) {
    if (_allowedMessageKeys.contains(key)) {
      _fireAndForget('requests', <String, dynamic>{
        'clientId': _clientId,
        'key': key,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    return Future<void>.value();
  }
}

class FakeReportRepository implements ReportRepository {
  FakeReportRepository({AlertThrottle? throttle})
      : _throttle = throttle ?? AlertThrottle();

  final List<int> checkins = <int>[];
  int alertCount = 0;
  final List<String> messages = <String>[];

  final AlertThrottle _throttle;

  @override
  Future<void> sendCheckin(int mood) {
    if (mood >= 1 && mood <= 5) {
      checkins.add(mood);
    }
    return Future<void>.value();
  }

  @override
  Future<void> sendCrisisAlert() {
    if (_throttle.allow()) {
      alertCount += 1;
    }
    return Future<void>.value();
  }

  @override
  Future<void> sendMessage(String key) {
    if (_allowedMessageKeys.contains(key)) {
      messages.add(key);
    }
    return Future<void>.value();
  }
}

ReportRepository createReportRepository() {
  const bool useFake = bool.fromEnvironment('USE_FAKE_FEED');
  if (useFake) {
    return FakeReportRepository();
  }
  return FirestoreReportRepository();
}
