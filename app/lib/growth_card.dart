import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'data/growth_repository.dart';
import 'models/growth.dart';

class GrowthCard extends StatefulWidget {
  const GrowthCard({super.key, this.repository, this.speech});

  final GrowthRepository? repository;
  final String? speech;

  @override
  State<GrowthCard> createState() => _GrowthCardState();
}

class _GrowthCardState extends State<GrowthCard> with TickerProviderStateMixin {
  late final GrowthRepository _repository;
  StreamSubscription<GrowthState>? _subscription;

  GrowthState _state = const GrowthState();
  bool _hasReceivedFirstValue = false;

  String? _temporaryMessage;
  Timer? _messageTimer;

  bool _isHappy = false;
  Timer? _happyTimer;
  DateTime? _happyUntil;

  double _prevWaterRatio = 0;
  double _prevSunRatio = 0;

  late final AnimationController _waterBounceController;
  late final AnimationController _sunBounceController;
  late final Animation<double> _waterIconScale;
  late final Animation<double> _sunIconScale;

  bool get _demoToolsEnabled =>
      const bool.fromEnvironment('DEMO_TOOLS') && _repository is GrowthActions;

  GrowthActions? get _growthActions =>
      _repository is GrowthActions ? _repository as GrowthActions : null;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? createGrowthRepository();

    _waterBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _sunBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _waterIconScale = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.0, end: 1.3).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 50,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.3, end: 1.0).chain(
          CurveTween(curve: Curves.easeInOut),
        ),
        weight: 50,
      ),
    ]).animate(_waterBounceController);

    _sunIconScale = TweenSequence<double>(<TweenSequenceItem<double>>[
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.0, end: 1.3).chain(
          CurveTween(curve: Curves.easeOut),
        ),
        weight: 50,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 1.3, end: 1.0).chain(
          CurveTween(curve: Curves.easeInOut),
        ),
        weight: 50,
      ),
    ]).animate(_sunBounceController);

    _subscription = _repository.watch().listen(
      _onGrowthState,
      // 오류가 나도 지금까지 받은 값은 그대로 둔다(성장은 뒤로 가지 않는다).
      onError: (_, _) {},
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _messageTimer?.cancel();
    _happyTimer?.cancel();
    _waterBounceController.dispose();
    _sunBounceController.dispose();
    super.dispose();
  }

  void _onGrowthState(GrowthState next) {
    final GrowthState prev = _state;
    final bool stageChanged = next.stage != prev.stage;
    final double oldWaterRatio = stageChanged ? 0 : prev.waterRatio;
    final double oldSunRatio = stageChanged ? 0 : prev.sunRatio;
    final double newWaterRatio = next.waterRatio;
    final double newSunRatio = next.sunRatio;

    if (!_hasReceivedFirstValue) {
      _hasReceivedFirstValue = true;
      _updateState(next);
      return;
    }

    _updateState(next);

    if (newWaterRatio > oldWaterRatio) {
      _waterBounceController.forward(from: 0);
    }
    if (newSunRatio > oldSunRatio) {
      _sunBounceController.forward(from: 0);
    }

    String? notice;
    if (next.stage.index > prev.stage.index) {
      if (next.stage == GrowthStage.sprout) {
        notice = '새싹이 조금 더 자랐어!';
      } else if (next.stage == GrowthStage.flower) {
        notice = '꽃이 활짝 피었어!';
      }
    } else if (next.water > prev.water) {
      notice = '선생님이 물방울을 줬어!';
    }

    if (notice != null) {
      _showTemporaryNotice(notice);
    }
  }

  void _updateState(GrowthState next) {
    // 단계가 바뀌면 새 목표를 향해 0부터 차오르게 한다(게이지가 줄어드는 모습을 보이지 않는다).
    final bool stageChanged = next.stage != _state.stage;
    final double oldWaterRatio = stageChanged ? 0 : _state.waterRatio;
    final double oldSunRatio = stageChanged ? 0 : _state.sunRatio;
    setState(() {
      _prevWaterRatio = oldWaterRatio;
      _prevSunRatio = oldSunRatio;
      _state = next;
    });
  }

  void _showTemporaryNotice(String message) {
    _messageTimer?.cancel();
    setState(() {
      _temporaryMessage = message;
    });
    _setHappyFor(const Duration(seconds: 4));

    _messageTimer = Timer(const Duration(seconds: 4), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _temporaryMessage = null;
      });
    });
  }

  void _setHappyFor(Duration duration) {
    final DateTime now = DateTime.now();
    final DateTime target = now.add(duration);

    if (_happyUntil == null || target.isAfter(_happyUntil!)) {
      _happyUntil = target;
    }

    final Duration remain = _happyUntil!.difference(now);
    _happyTimer?.cancel();

    if (!_isHappy) {
      setState(() {
        _isHappy = true;
      });
    }

    _happyTimer = Timer(remain, () {
      if (!mounted) {
        return;
      }
      setState(() {
        _isHappy = false;
        _happyUntil = null;
      });
    });
  }

  Future<void> _openDemoTools() async {
    if (!_demoToolsEnabled) {
      return;
    }
    final GrowthActions? actions = _growthActions;
    if (actions == null) {
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const SizedBox(height: 8),
                const Text(
                  '데모 도구',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                ListTile(
                  title: const Text('상담 참여 (물방울 +1)'),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await actions.recordCounseling();
                  },
                ),
                ListTile(
                  title: const Text('목표 진전 (물방울 +1)'),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await actions.recordProgress();
                  },
                ),
                ListTile(
                  title: const Text('목표 달성 (물방울 +2, 나비 +1)'),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await actions.recordGoalAchieved();
                  },
                ),
                ListTile(
                  title: const Text('프로그램 완료 (햇살 +1)'),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    final int granted = await actions.earnSun(1);
                    if (!mounted) {
                      return;
                    }
                    if (granted == 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('오늘 받을 수 있는 햇살은 모두 받았어. 내일 또 만나자!'),
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  title: const Text('하고 싶은 말 카드 (햇살 +1)'),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    final int granted = await actions.earnSun(1);
                    if (!mounted) {
                      return;
                    }
                    if (granted == 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('오늘 받을 수 있는 햇살은 모두 받았어. 내일 또 만나자!'),
                        ),
                      );
                    }
                  },
                ),
                ListTile(
                  title: const Text('처음부터 다시 (데모 초기화)'),
                  onTap: () async {
                    Navigator.of(sheetContext).pop();
                    await actions.resetForDemo();
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  String get _defaultBubbleText {
    switch (_state.stage) {
      case GrowthStage.seed:
        return '오늘도 만나서 반가워!';
      case GrowthStage.sprout:
        return '오늘은 쉬어도 괜찮아. 내일 또 만나자.';
      case GrowthStage.flower:
        return '지금도 잘 피어 있어. 같이 있어서 좋아.';
    }
  }

  String _characterPath() {
    switch (_state.stage) {
      case GrowthStage.seed:
        return _isHappy
            ? 'assets/characters/seed_happy.png'
            : 'assets/characters/seed_smile.png';
      case GrowthStage.sprout:
        return _isHappy
            ? 'assets/characters/sprout_happy.png'
            : 'assets/characters/sprout_smile.png';
      case GrowthStage.flower:
        return _isHappy
            ? 'assets/characters/flower_happy.png'
            : 'assets/characters/flower_smile.png';
    }
  }

  Widget _safeAsset({
    required String path,
    required double width,
    required double height,
    required IconData fallbackIcon,
  }) {
    return Image.asset(
      path,
      width: width,
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) {
        return SizedBox(
          width: width,
          height: height,
          child: Icon(fallbackIcon, size: math.min(width, height)),
        );
      },
    );
  }

  Widget _buildCharacter() {
    const double size = 96;
    return GestureDetector(
      onTap: () {
        _setHappyFor(const Duration(milliseconds: 1500));
      },
      onLongPress: _demoToolsEnabled ? _openDemoTools : null,
      child: SizedBox(
        width: 96,
        height: 96,
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            switchInCurve: Curves.easeOutBack,
            switchOutCurve: Curves.easeIn,
            transitionBuilder: (Widget child, Animation<double> animation) {
              return ScaleTransition(scale: animation, child: child);
            },
            child: SizedBox(
              key: ValueKey<String>(
                '${_state.stage.name}-${_isHappy ? 'happy' : 'smile'}',
              ),
              width: size,
              height: size,
              child: _safeAsset(
                path: _characterPath(),
                width: size,
                height: size,
                fallbackIcon: Icons.local_florist,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilledGauge({
    required double begin,
    required double end,
    required Color color,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: begin, end: end),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double value, Widget? child) {
        final double clampedValue;
        if (value < 0) {
          clampedValue = 0;
        } else if (value > 1) {
          clampedValue = 1;
        } else {
          clampedValue = value;
        }

        return SizedBox(
          height: 12,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Stack(
              children: <Widget>[
                Container(color: Colors.white),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: clampedValue,
                    child: Container(
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          height: 1.2,
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildGaugeRow({
    required String semanticsLabel,
    required String iconPath,
    required IconData fallbackIcon,
    required Color color,
    required int current,
    required int? target,
    required double begin,
    required double end,
    required Animation<double> iconScale,
    required bool showTotalOnly,
  }) {
    final int safeTarget = target ?? 0;
    final int shownCurrent = safeTarget > 0 ? math.min(current, safeTarget) : 0;
    final String semanticsText = showTotalOnly
        ? '$semanticsLabel $current'
        : '$semanticsLabel $shownCurrent / $safeTarget';

    final TextTheme textTheme = Theme.of(context).textTheme;
    final String shortLabel = semanticsLabel == '물방울' ? '물' : semanticsLabel;

    return Semantics(
      label: semanticsText,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              AnimatedBuilder(
                animation: iconScale,
                builder: (BuildContext context, Widget? child) {
                  return Transform.scale(
                    scale: iconScale.value,
                    child: child,
                  );
                },
                child: _safeAsset(
                  path: iconPath,
                  width: 22,
                  height: 22,
                  fallbackIcon: fallbackIcon,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                shortLabel,
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                showTotalOnly ? '$current' : '$shownCurrent / $safeTarget',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _buildFilledGauge(begin: begin, end: end, color: color),
        ],
      ),
    );
  }

  List<double> _hueRotationMatrix(double degrees) {
    final double radians = degrees * math.pi / 180.0;
    final double c = math.cos(radians);
    final double s = math.sin(radians);

    return <double>[
      0.213 + c * 0.787 - s * 0.213,
      0.715 - c * 0.715 - s * 0.715,
      0.072 - c * 0.072 + s * 0.928,
      0,
      0,
      0.213 - c * 0.213 + s * 0.143,
      0.715 + c * 0.285 + s * 0.140,
      0.072 - c * 0.072 - s * 0.283,
      0,
      0,
      0.213 - c * 0.213 - s * 0.787,
      0.715 - c * 0.715 + s * 0.715,
      0.072 + c * 0.928 + s * 0.072,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
    ];
  }

  Widget _buildButterfly(int i) {
    final Widget asset = _safeAsset(
      path: 'assets/characters/butterfly.png',
      width: 36,
      height: 36,
      fallbackIcon: Icons.flutter_dash,
    );

    if (i == 0) {
      return asset;
    }

    final double degrees = ((i * 47) % 360).toDouble();
    return ColorFiltered(
      colorFilter: ColorFilter.matrix(_hueRotationMatrix(degrees)),
      child: asset,
    );
  }

  Widget _buildSunDecoration() {
    if (_state.sun <= 30) {
      return const SizedBox.shrink();
    }

    final int count = math.min(6, (_state.sun - 30) ~/ 5);
    if (count <= 0) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        key: const ValueKey<String>('sun-decorations'),
        spacing: 6,
        runSpacing: 6,
        children: <Widget>[
          for (int i = 0; i < count; i++)
            _safeAsset(
              path: i.isEven
                  ? 'assets/characters/water.png'
                  : 'assets/characters/sun.png',
              width: 22,
              height: 22,
              fallbackIcon: i.isEven ? Icons.water_drop : Icons.wb_sunny,
            ),
        ],
      ),
    );
  }

  Widget _buildFlowerBody() {
    final int total = _state.butterflies;
    Widget content;

    if (total <= 0) {
      content = const Text('꽃이 활짝 피어 있어요');
    } else {
      final int visibleCount = math.min(total, 12);
      final int rest = total - visibleCount;

      content = Wrap(
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (int i = 0; i < visibleCount; i++) _buildButterfly(i),
          if (rest > 0)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Center(
                child: Text(
                  '+$rest',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[content, _buildSunDecoration()],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String bubbleText = _temporaryMessage ?? widget.speech ?? _defaultBubbleText;

    final bool isFlower = _state.stage == GrowthStage.flower;
    final int? nextWater = _state.nextWater;
    final int? nextSun = _state.nextSun;

    final String? goalLabel = switch (_state.stage) {
      GrowthStage.seed => '새싹까지',
      GrowthStage.sprout => '꽃까지',
      GrowthStage.flower => null,
    };

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(28),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 20, 16),
      child: Column(
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              _buildCharacter(),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Text(
                          _state.characterName,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: scheme.primary,
                          ),
                        ),
                        if (goalLabel != null) ...<Widget>[
                          const Spacer(),
                          Text(
                            goalLabel,
                            style: textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (isFlower || nextWater != null)
                      _buildGaugeRow(
                        semanticsLabel: '물방울',
                        iconPath: 'assets/characters/water.png',
                        fallbackIcon: Icons.water_drop,
                        color: const Color(0xFF5B9BD5),
                        current: _state.water,
                        target: isFlower ? null : nextWater,
                        begin: _prevWaterRatio,
                        end: isFlower ? 1.0 : _state.waterRatio,
                        iconScale: _waterIconScale,
                        showTotalOnly: isFlower,
                      ),
                    const SizedBox(height: 10),
                    if (isFlower || nextSun != null)
                      _buildGaugeRow(
                        semanticsLabel: '햇살',
                        iconPath: 'assets/characters/sun.png',
                        fallbackIcon: Icons.wb_sunny,
                        color: const Color(0xFFE8B83A),
                        current: _state.sun,
                        target: isFlower ? null : nextSun,
                        begin: _prevSunRatio,
                        end: isFlower ? 1.0 : _state.sunRatio,
                        iconScale: _sunIconScale,
                        showTotalOnly: isFlower,
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(bubbleText, style: textTheme.bodyMedium),
          ),
          if (isFlower) ...<Widget>[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: _buildFlowerBody(),
            ),
          ],
        ],
      ),
    );
  }
}
