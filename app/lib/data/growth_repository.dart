import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/growth.dart';

abstract class GrowthRepository {
  Stream<GrowthState> watch();
}

class FirestoreGrowthRepository implements GrowthRepository {
  @override
  Stream<GrowthState> watch() {
    try {
      final FirebaseFirestore firestore = FirebaseFirestore.instance;
      return firestore
          .collection('app_feed')
          .doc('demo-child-01')
          .snapshots()
          .map((DocumentSnapshot<Map<String, dynamic>> snapshot) {
        final Map<String, dynamic>? data = snapshot.data();
        if (data == null) {
          return const GrowthState();
        }

        final dynamic rawGrowth = data['growth'];
        if (rawGrowth is Map<String, dynamic>) {
          return GrowthState.fromMap(rawGrowth);
        }
        if (rawGrowth is Map) {
          return GrowthState.fromMap(Map<String, dynamic>.from(rawGrowth));
        }
        return const GrowthState();
      });
    } catch (e, st) {
      return Stream<GrowthState>.error(e, st);
    }
  }
}

class FakeGrowthRepository implements GrowthRepository {
  @override
  Stream<GrowthState> watch() {
    final StreamController<GrowthState> controller =
        StreamController<GrowthState>();
    Timer? timer;

    controller.onListen = () {
      controller.add(const GrowthState(water: 3, sun: 9));
      timer = Timer(const Duration(seconds: 8), () {
        if (!controller.isClosed) {
          controller.add(const GrowthState(water: 4, sun: 10));
        }
      });
    };

    controller.onCancel = () async {
      timer?.cancel();
      if (!controller.isClosed) {
        await controller.close();
      }
    };

    return controller.stream;
  }
}

GrowthRepository createGrowthRepository() {
  const bool useFake = bool.fromEnvironment('USE_FAKE_FEED');
  if (useFake) {
    return FakeGrowthRepository();
  }
  return FirestoreGrowthRepository();
}
