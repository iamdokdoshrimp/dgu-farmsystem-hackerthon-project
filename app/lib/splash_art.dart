// 스플래시 그림: 로고(움찔·튕김·기울임), 이름 글자, 뒤에서 퍼지는 파동.
// t 는 0~1 로 흘러가는 시간이고, 모든 움직임이 t 하나로 정해진다(테스트·되감기 쉬움).
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'splash_burst.dart';

const double _logoWidth = 140;
const double _logoHeight = 153;
const double _lift = 34; // 이름이 들어갈 자리를 만들려고 로고가 올라가는 높이

final TweenSequence<double> _scaleSeq = TweenSequence<double>(
  <TweenSequenceItem<double>>[
    TweenSequenceItem<double>(tween: ConstantTween<double>(1.0), weight: 12),
    // 움찔: 살짝 눌린다
    TweenSequenceItem<double>(
      tween: Tween<double>(begin: 1.0, end: 0.82)
          .chain(CurveTween(curve: Curves.easeInOut)),
      weight: 14,
    ),
    // 튕김: 탄성 있게 돌아온다
    TweenSequenceItem<double>(
      tween: Tween<double>(begin: 0.82, end: 1.0)
          .chain(CurveTween(curve: Curves.elasticOut)),
      weight: 34,
    ),
    TweenSequenceItem<double>(tween: ConstantTween<double>(1.0), weight: 40),
  ],
);

class SplashArt extends StatelessWidget {
  const SplashArt({super.key, required this.t});

  final double t;

  static const String _name = '그로미';
  static const List<Color> _nameColors = <Color>[
    BrandColors.orangeInk,
    BrandColors.greenInk,
    BrandColors.pinkInk,
  ];

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints box) {
          final double hopP = ((t - 0.26) / 0.2).clamp(0.0, 1.0);
          final double hop = -22 * math.sin(math.pi * hopP);
          final double lift = _lift *
              Curves.easeOutCubic.transform(((t - 0.26) / 0.3).clamp(0.0, 1.0));
          final double wobbleP = ((t - 0.26) / 0.34).clamp(0.0, 1.0);
          final double tilt =
              math.sin(wobbleP * math.pi * 3) * 0.06 * (1 - wobbleP);
          final double scale = _scaleSeq.transform(t.clamp(0.0, 1.0));

          final Offset center =
              Offset(box.maxWidth / 2, box.maxHeight / 2 - lift);

          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: CustomPaint(painter: BurstPainter(t: t, center: center)),
              ),
              Positioned(
                left: center.dx - _logoWidth / 2,
                top: center.dy - _logoHeight / 2 + hop,
                width: _logoWidth,
                height: _logoHeight,
                child: Transform.rotate(
                  angle: tilt,
                  child: Transform.scale(
                    scale: scale,
                    child: Image.asset(
                      'assets/brand/logo.png',
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      semanticLabel: '그로미',
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: box.maxHeight / 2 + 62,
                child: Row(
                  key: const ValueKey<String>('splash-name'),
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    for (int i = 0; i < _name.length; i++)
                      _NameLetter(
                        letter: _name[i],
                        color: _nameColors[i % _nameColors.length],
                        p: ((t - (0.50 + i * 0.06)) / 0.16).clamp(0.0, 1.0),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _NameLetter extends StatelessWidget {
  const _NameLetter({
    required this.letter,
    required this.color,
    required this.p,
  });

  final String letter;
  final Color color;
  final double p;

  @override
  Widget build(BuildContext context) {
    final double rise = (1 - Curves.easeOutBack.transform(p)) * 22;
    return Opacity(
      opacity: Curves.easeOut.transform(p),
      child: Transform.translate(
        offset: Offset(0, rise),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Text(
            letter,
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.w800,
              color: color,
              decoration: TextDecoration.none,
              height: 1.1,
            ),
          ),
        ),
      ),
    );
  }
}
