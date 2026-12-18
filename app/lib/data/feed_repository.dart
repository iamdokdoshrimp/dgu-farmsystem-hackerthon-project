import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/feed_card.dart';

abstract class FeedRepository {
  Stream<List<FeedCard>> watch();
}

class FirestoreFeedRepository implements FeedRepository {
  // 비공개 필드는 named 인자로 initializing formal 을 쓸 수 없어 직접 대입한다.
  FirestoreFeedRepository({FirebaseFirestore? firestore})
      // ignore: prefer_initializing_formals
      : _firestore = firestore;

  final FirebaseFirestore? _firestore;

  @override
  Stream<List<FeedCard>> watch() {
    try {
      final FirebaseFirestore firestore = _firestore ?? FirebaseFirestore.instance;

      return firestore
          .collection('app_feed')
          .doc('demo-child-01')
          .collection('cards')
          .snapshots()
          .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
        final List<FeedCard> cards = snapshot.docs
            .map((QueryDocumentSnapshot<Map<String, dynamic>> doc) {
          return FeedCard.fromMap(doc.id, doc.data());
        }).toList();

        cards.sort(_compareByCreatedAtDescNullFirst);
        return cards;
      });
    } catch (e, st) {
      return Stream<List<FeedCard>>.error(e, st);
    }
  }

  int _compareByCreatedAtDescNullFirst(FeedCard a, FeedCard b) {
    final DateTime? aTime = a.createdAt;
    final DateTime? bTime = b.createdAt;

    if (aTime == null && bTime == null) {
      return 0;
    }
    if (aTime == null) {
      return -1;
    }
    if (bTime == null) {
      return 1;
    }
    return bTime.compareTo(aTime);
  }
}

class FakeFeedRepository implements FeedRepository {
  @override
  Stream<List<FeedCard>> watch() {
    final StreamController<List<FeedCard>> controller =
        StreamController<List<FeedCard>>();

    controller.onListen = () {
      final DateTime now = DateTime.now();
      final List<FeedCard> initial = <FeedCard>[
        FeedCard(
          id: 'fake-001',
          cat: 'mind',
          level: 2,
          createdAt: now.subtract(const Duration(minutes: 5)),
        ),
        FeedCard(
          id: 'fake-002',
          cat: 'school',
          level: 1,
          createdAt: now.subtract(const Duration(minutes: 20)),
        ),
      ];

      controller.add(initial);

      Future<void>.delayed(const Duration(seconds: 8), () {
        if (controller.isClosed) {
          return;
        }
        final List<FeedCard> updated = <FeedCard>[
          FeedCard(
            id: 'fake-003',
            cat: 'safety',
            level: 3,
            createdAt: DateTime.now(),
          ),
          ...initial,
        ];
        controller.add(updated);
      });
    };

    controller.onCancel = () {
      controller.close();
    };

    return controller.stream;
  }
}

FeedRepository createFeedRepository() {
  const bool useFake = bool.fromEnvironment('USE_FAKE_FEED');
  if (useFake) {
    return FakeFeedRepository();
  }
  return FirestoreFeedRepository();
}
