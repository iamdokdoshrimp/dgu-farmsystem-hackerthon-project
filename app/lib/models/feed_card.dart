import 'package:cloud_firestore/cloud_firestore.dart';

class FeedCard {
  const FeedCard({
    required this.id,
    required this.cat,
    required this.level,
    required this.createdAt,
    this.count = 1,
  });

  final String id;
  final String cat;
  final int level;
  final DateTime? createdAt;
  final int count;

  factory FeedCard.fromMap(String id, Map<String, dynamic> data) {
    final dynamic catRaw = data['cat'];
    final String cat = catRaw is String ? catRaw : '$catRaw';

    final dynamic levelRaw = data['level'];
    final int level;
    if (levelRaw is num) {
      level = levelRaw.toInt();
    } else {
      level = 1;
    }

    final dynamic createdAtRaw = data['createdAt'];
    final DateTime? createdAt =
        createdAtRaw is Timestamp ? createdAtRaw.toDate() : null;

    return FeedCard(
      id: id,
      cat: cat,
      level: level,
      createdAt: createdAt,
    );
  }
}
