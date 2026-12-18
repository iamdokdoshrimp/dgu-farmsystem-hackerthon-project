enum GrowthStage { seed, sprout, flower }

const int sproutWater = 4;
const int sproutSun = 10;
const int flowerWater = 12;
const int flowerSun = 30;

class GrowthState {
  const GrowthState({
    this.water = 0,
    this.sun = 0,
    this.butterflies = 0,
  });

  final int water;
  final int sun;
  final int butterflies;

  GrowthStage get stage {
    if (water >= flowerWater && sun >= flowerSun) {
      return GrowthStage.flower;
    }
    if (water >= sproutWater && sun >= sproutSun) {
      return GrowthStage.sprout;
    }
    return GrowthStage.seed;
  }

  int? get nextWater {
    switch (stage) {
      case GrowthStage.seed:
        return sproutWater;
      case GrowthStage.sprout:
        return flowerWater;
      case GrowthStage.flower:
        return null;
    }
  }

  int? get nextSun {
    switch (stage) {
      case GrowthStage.seed:
        return sproutSun;
      case GrowthStage.sprout:
        return flowerSun;
      case GrowthStage.flower:
        return null;
    }
  }

  double get waterRatio {
    final int? target = nextWater;
    if (target == null || target <= 0) {
      return 1.0;
    }
    final double ratio = water / target;
    if (ratio < 0) {
      return 0;
    }
    if (ratio > 1) {
      return 1;
    }
    return ratio;
  }

  double get sunRatio {
    final int? target = nextSun;
    if (target == null || target <= 0) {
      return 1.0;
    }
    final double ratio = sun / target;
    if (ratio < 0) {
      return 0;
    }
    if (ratio > 1) {
      return 1;
    }
    return ratio;
  }

  String get characterName {
    switch (stage) {
      case GrowthStage.seed:
        return '움이';
      case GrowthStage.sprout:
        return '싹이';
      case GrowthStage.flower:
        return '봄이';
    }
  }

  factory GrowthState.fromMap(Map<String, dynamic>? m) {
    int safeInt(dynamic value) {
      if (value is int) {
        return value < 0 ? 0 : value;
      }
      if (value is num) {
        final int v = value.toInt();
        return v < 0 ? 0 : v;
      }
      return 0;
    }

    if (m == null) {
      return const GrowthState();
    }

    return GrowthState(
      water: safeInt(m['water']),
      sun: safeInt(m['sun']),
      butterflies: safeInt(m['butterflies']),
    );
  }
}
