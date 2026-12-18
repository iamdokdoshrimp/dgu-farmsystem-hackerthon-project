// 스플래시 색 상수와, 로고 뒤에서 퍼지는 파동 링·색 점 그리기.
import 'dart:math' as math;

import 'package:flutter/material.dart';

class BrandColors {
  const BrandColors._();

  static const Color blue = Color(0xFF7DB9E8);
  static const Color orange = Color(0xFFE8A75B);
  static const Color green = Color(0xFF7DC252);
  static const Color pink = Color(0xFFF29DB7);

  // 글자용으로 조금 진하게 한 색(흰 배경 위에서 읽히도록).
  static const Color orangeInk = Color(0xFFC46F1A);
  static const Color greenInk = Color(0xFF3F8A22);
  static const Color pinkInk = Color(0xFFD14F7E);
}

class _Particle {
  const _Particle(this.angle, this.distance, this.size, this.color, this.delay);

  final double angle; // 도
  final double distance;
  final double size;
  final Color color;
  final double delay;
}

const List<_Particle> _particles = <_Particle>[
  _Particle(-80, 150, 9, BrandColors.orange, 0.00),
  _Particle(-45, 175, 7, BrandColors.pink, 0.02),
  _Particle(-10, 160, 10, BrandColors.green, 0.01),
  _Particle(25, 180, 7, BrandColors.blue, 0.03),
  _Particle(60, 150, 9, BrandColors.orange, 0.02),
  _Particle(95, 170, 8, BrandColors.pink, 0.00),
  _Particle(130, 155, 10, BrandColors.green, 0.03),
  _Particle(165, 180, 7, BrandColors.blue, 0.01),
  _Particle(200, 160, 9, BrandColors.orange, 0.02),
  _Particle(235, 175, 8, BrandColors.pink, 0.00),
  _Particle(265, 150, 10, BrandColors.green, 0.03),
  _Particle(300, 170, 7, BrandColors.blue, 0.01),
  _Particle(-115, 120, 6, BrandColors.pink, 0.04),
  _Particle(15, 125, 6, BrandColors.orange, 0.04),
  _Particle(150, 120, 6, BrandColors.green, 0.05),
  _Particle(245, 125, 6, BrandColors.blue, 0.05),
];

/// 로고 뒤에서 퍼지는 파동 링과 색깔 점. t 는 0~1.
class BurstPainter extends CustomPainter {
  const BurstPainter({required this.t, required this.center});

  final double t;
  final Offset center;

  static const List<Color> _ringColors = <Color>[
    BrandColors.blue,
    BrandColors.orange,
    BrandColors.pink,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < _ringColors.length; i++) {
      final double p = ((t - (0.28 + i * 0.07)) / 0.40).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) {
        continue;
      }
      final double radius = 60 + 260 * Curves.easeOutCubic.transform(p);
      final double a = 1 - p;
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = _ringColors[i].withValues(alpha: 0.14 * a),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = _ringColors[i].withValues(alpha: 0.5 * a),
      );
    }

    for (final _Particle d in _particles) {
      final double p = ((t - 0.28 - d.delay) / 0.42).clamp(0.0, 1.0);
      if (p <= 0 || p >= 1) {
        continue;
      }
      final double rad = d.angle * math.pi / 180;
      final double dist = d.distance * Curves.easeOutCubic.transform(p);
      final Offset pos = center + Offset(math.cos(rad), math.sin(rad)) * dist;
      final double alpha = p < 0.7 ? 1.0 : (1 - p) / 0.3;
      canvas.drawCircle(
        pos,
        d.size * (1 - p * 0.5),
        Paint()..color = d.color.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(BurstPainter old) => old.t != t || old.center != center;
}
