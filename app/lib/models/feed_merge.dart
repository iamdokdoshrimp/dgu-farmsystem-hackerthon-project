import 'feed_card.dart';

List<FeedCard> mergeByCategory(List<FeedCard> cards) {
  final Map<String, _MergedState> grouped = <String, _MergedState>{};

  for (final FeedCard card in cards) {
    final _MergedState? current = grouped[card.cat];
    if (current == null) {
      grouped[card.cat] = _MergedState(
        latestCard: card,
        maxLevel: card.level,
        count: 1,
      );
      continue;
    }

    grouped[card.cat] = _MergedState(
      latestCard: _isNewer(card, current.latestCard) ? card : current.latestCard,
      maxLevel: card.level > current.maxLevel ? card.level : current.maxLevel,
      count: current.count + 1,
    );
  }

  final List<FeedCard> merged = grouped.values.map((state) {
    return FeedCard(
      id: state.latestCard.id,
      cat: state.latestCard.cat,
      level: state.maxLevel,
      createdAt: state.latestCard.createdAt,
      count: state.count,
    );
  }).toList();

  merged.sort(_compareMergedCards);
  return merged;
}

int _compareMergedCards(FeedCard a, FeedCard b) {
  final int byLevelDesc = b.level.compareTo(a.level);
  if (byLevelDesc != 0) {
    return byLevelDesc;
  }

  final int byCreatedAtDescNullFirst =
      _compareCreatedAtDescNullFirst(a.createdAt, b.createdAt);
  if (byCreatedAtDescNullFirst != 0) {
    return byCreatedAtDescNullFirst;
  }

  return a.cat.compareTo(b.cat);
}

int _compareCreatedAtDescNullFirst(DateTime? a, DateTime? b) {
  if (a == null && b == null) {
    return 0;
  }
  if (a == null) {
    return -1;
  }
  if (b == null) {
    return 1;
  }
  return b.compareTo(a);
}

bool _isNewer(FeedCard candidate, FeedCard currentLatest) {
  return _compareCreatedAtDescNullFirst(
        candidate.createdAt,
        currentLatest.createdAt,
      ) <
      0;
}

class _MergedState {
  const _MergedState({
    required this.latestCard,
    required this.maxLevel,
    required this.count,
  });

  final FeedCard latestCard;
  final int maxLevel;
  final int count;
}
