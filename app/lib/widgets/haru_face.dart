import 'dart:math' as math;

import 'package:flutter/material.dart';

enum FaceKind {
  friendly,
  cheerful,
  calm,
  steady,
  mood1,
  mood2,
  mood3,
  mood4,
  mood5,
}

class HaruFace extends StatelessWidget {
  const HaruFace({
    super.key,
    required this.kind,
    this.size = 64,
    this.semanticsLabel,
  });

  final FaceKind kind;
  final double size;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final Widget painted = CustomPaint(
      size: Size.square(size),
      painter: _HaruFacePainter(kind: kind),
    );

    if (semanticsLabel != null) {
      return Semantics(
        label: semanticsLabel!,
        child: painted,
      );
    }

    return ExcludeSemantics(child: painted);
  }
}

class _HaruFacePainter extends CustomPainter {
  const _HaruFacePainter({required this.kind});

  final FaceKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final double s = math.min(size.width, size.height);
    final Offset c = Offset(size.width / 2, size.height / 2);

    _drawPetals(canvas, c, s);
    _drawFace(canvas, c, s);
    _drawExpression(canvas, c, s);

    if (kind == FaceKind.cheerful) {
      _drawCheerfulSparkles(canvas, c, s);
    }
  }

  void _drawPetals(Canvas canvas, Offset c, double s) {
    final Color petalColor = _petalColor(kind);
    final Paint paint = Paint()..color = petalColor;
    final double distance = s * 0.31;
    final double w = s * 0.22;
    final double h = s * 0.35;

    for (int i = 0; i < 8; i++) {
      final double angle = (math.pi / 4) * i;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(angle);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(0, -distance),
          width: w,
          height: h,
        ),
        paint,
      );
      canvas.restore();
    }
  }

  void _drawFace(Canvas canvas, Offset c, double s) {
    final double r = s * 0.23;

    final Paint face = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          const Color(0xFFFFECB3),
          const Color(0xFFFFD54F),
        ],
        stops: const <double>[0.25, 1.0],
      ).createShader(Rect.fromCircle(center: c, radius: r));

    canvas.drawCircle(c, r, face);

    final Paint border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.018
      ..color = const Color(0xFFE0A93A).withValues(alpha: 0.55);

    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      math.pi * 0.18,
      math.pi * 0.64,
      false,
      border,
    );
  }

  void _drawExpression(Canvas canvas, Offset c, double s) {
    switch (kind) {
      case FaceKind.friendly:
        _drawFriendly(canvas, c, s);
      case FaceKind.cheerful:
        _drawCheerful(canvas, c, s);
      case FaceKind.calm:
        _drawCalm(canvas, c, s);
      case FaceKind.steady:
        _drawSteady(canvas, c, s);
      case FaceKind.mood1:
        _drawMood1(canvas, c, s);
      case FaceKind.mood2:
        _drawMood2(canvas, c, s);
      case FaceKind.mood3:
        _drawMood3(canvas, c, s);
      case FaceKind.mood4:
        _drawMood4(canvas, c, s);
      case FaceKind.mood5:
        _drawMood5(canvas, c, s);
    }
  }

  Color _petalColor(FaceKind kind) {
    switch (kind) {
      case FaceKind.cheerful:
        return const Color(0xFFFFAB91);
      case FaceKind.calm:
        return const Color(0xFF9FA8DA);
      case FaceKind.steady:
        return const Color(0xFF4DB6AC);
      case FaceKind.friendly:
      case FaceKind.mood1:
      case FaceKind.mood2:
      case FaceKind.mood3:
      case FaceKind.mood4:
      case FaceKind.mood5:
        return const Color(0xFFF48FB1);
    }
  }

  Paint _linePaint(double s, {Color? color}) {
    return Paint()
      ..color = color ?? const Color(0xFF4E342E)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = s * 0.028;
  }

  void _drawDotEyes(Canvas canvas, Offset c, double s) {
    final Paint eye = Paint()..color = const Color(0xFF4E342E);
    final double r = s * 0.022;
    canvas.drawCircle(Offset(c.dx - s * 0.075, c.dy - s * 0.03), r, eye);
    canvas.drawCircle(Offset(c.dx + s * 0.075, c.dy - s * 0.03), r, eye);
  }

  void _drawSmile(Canvas canvas, Offset c, double s, {double width = 0.16, double depth = 0.08}) {
    final Path path = Path()
      ..moveTo(c.dx - s * width / 2, c.dy + s * 0.06)
      ..quadraticBezierTo(
        c.dx,
        c.dy + s * (0.06 + depth),
        c.dx + s * width / 2,
        c.dy + s * 0.06,
      );
    canvas.drawPath(path, _linePaint(s));
  }

  void _drawBlush(Canvas canvas, Offset c, double s) {
    final Paint blush = Paint()..color = const Color(0xFFF48FB1).withValues(alpha: 0.35);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx - s * 0.11, c.dy + s * 0.02),
        width: s * 0.08,
        height: s * 0.04,
      ),
      blush,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx + s * 0.11, c.dy + s * 0.02),
        width: s * 0.08,
        height: s * 0.04,
      ),
      blush,
    );
  }

  void _drawFriendly(Canvas canvas, Offset c, double s) {
    _drawDotEyes(canvas, c, s);
    _drawSmile(canvas, c, s, width: 0.18, depth: 0.06);
    _drawBlush(canvas, c, s);
  }

  void _drawCheerful(Canvas canvas, Offset c, double s) {
    final Paint p = _linePaint(s);
    final Path leftEye = Path()
      ..moveTo(c.dx - s * 0.125, c.dy - s * 0.01)
      ..quadraticBezierTo(c.dx - s * 0.075, c.dy - s * 0.07, c.dx - s * 0.025, c.dy - s * 0.01);
    final Path rightEye = Path()
      ..moveTo(c.dx + s * 0.025, c.dy - s * 0.01)
      ..quadraticBezierTo(c.dx + s * 0.075, c.dy - s * 0.07, c.dx + s * 0.125, c.dy - s * 0.01);
    canvas.drawPath(leftEye, p);
    canvas.drawPath(rightEye, p);

    final Rect mouthRect = Rect.fromCenter(
      center: Offset(c.dx, c.dy + s * 0.08),
      width: s * 0.19,
      height: s * 0.14,
    );
    final Paint mouthPaint = Paint()..color = const Color(0xFF5D4037);
    canvas.drawArc(mouthRect, 0, math.pi, true, mouthPaint);

    final Rect tongueRect = Rect.fromCenter(
      center: Offset(c.dx, c.dy + s * 0.12),
      width: s * 0.1,
      height: s * 0.06,
    );
    final Paint tongue = Paint()..color = const Color(0xFFF48FB1);
    canvas.drawArc(tongueRect, 0, math.pi, true, tongue);
  }

  void _drawCalm(Canvas canvas, Offset c, double s) {
    final Paint p = _linePaint(s);
    final Rect left = Rect.fromCenter(
      center: Offset(c.dx - s * 0.075, c.dy - s * 0.015),
      width: s * 0.09,
      height: s * 0.055,
    );
    final Rect right = Rect.fromCenter(
      center: Offset(c.dx + s * 0.075, c.dy - s * 0.015),
      width: s * 0.09,
      height: s * 0.055,
    );
    canvas.drawArc(left, 0, math.pi, false, p);
    canvas.drawArc(right, 0, math.pi, false, p);

    _drawSmile(canvas, c, s, width: 0.12, depth: 0.035);
    _drawBlush(canvas, c, s);
  }

  void _drawSteady(Canvas canvas, Offset c, double s) {
    _drawDotEyes(canvas, c, s);
    final Paint brow = _linePaint(s);
    canvas.drawLine(
      Offset(c.dx - s * 0.13, c.dy - s * 0.09),
      Offset(c.dx - s * 0.04, c.dy - s * 0.1),
      brow,
    );
    canvas.drawLine(
      Offset(c.dx + s * 0.04, c.dy - s * 0.1),
      Offset(c.dx + s * 0.13, c.dy - s * 0.09),
      brow,
    );

    final Path smile = Path()
      ..moveTo(c.dx - s * 0.05, c.dy + s * 0.065)
      ..quadraticBezierTo(c.dx + s * 0.015, c.dy + s * 0.09, c.dx + s * 0.07, c.dy + s * 0.05);
    canvas.drawPath(smile, _linePaint(s));
  }

  void _drawMood1(Canvas canvas, Offset c, double s) {
    final Paint brow = _linePaint(s);
    canvas.drawLine(
      Offset(c.dx - s * 0.13, c.dy - s * 0.1),
      Offset(c.dx - s * 0.05, c.dy - s * 0.075),
      brow,
    );
    canvas.drawLine(
      Offset(c.dx + s * 0.05, c.dy - s * 0.075),
      Offset(c.dx + s * 0.13, c.dy - s * 0.1),
      brow,
    );

    final Paint eye = _linePaint(s);
    final Path leftEye = Path()
      ..moveTo(c.dx - s * 0.11, c.dy - s * 0.02)
      ..quadraticBezierTo(c.dx - s * 0.075, c.dy, c.dx - s * 0.04, c.dy - s * 0.02);
    final Path rightEye = Path()
      ..moveTo(c.dx + s * 0.04, c.dy - s * 0.02)
      ..quadraticBezierTo(c.dx + s * 0.075, c.dy, c.dx + s * 0.11, c.dy - s * 0.02);
    canvas.drawPath(leftEye, eye);
    canvas.drawPath(rightEye, eye);

    final Path mouth = Path()
      ..moveTo(c.dx - s * 0.08, c.dy + s * 0.09)
      ..quadraticBezierTo(c.dx, c.dy + s * 0.05, c.dx + s * 0.08, c.dy + s * 0.09);
    canvas.drawPath(mouth, _linePaint(s));

    final Path tear = Path()
      ..moveTo(c.dx + s * 0.12, c.dy + s * 0.005)
      ..quadraticBezierTo(c.dx + s * 0.145, c.dy + s * 0.05, c.dx + s * 0.115, c.dy + s * 0.08)
      ..quadraticBezierTo(c.dx + s * 0.095, c.dy + s * 0.05, c.dx + s * 0.12, c.dy + s * 0.005);
    final Paint tearPaint = Paint()..color = const Color(0xFF64B5F6);
    canvas.drawPath(tear, tearPaint);
  }

  void _drawMood2(Canvas canvas, Offset c, double s) {
    final Paint brow = _linePaint(s);
    canvas.drawLine(
      Offset(c.dx - s * 0.13, c.dy - s * 0.09),
      Offset(c.dx - s * 0.055, c.dy - s * 0.105),
      brow,
    );
    canvas.drawLine(
      Offset(c.dx + s * 0.055, c.dy - s * 0.105),
      Offset(c.dx + s * 0.13, c.dy - s * 0.09),
      brow,
    );

    _drawDotEyes(canvas, c, s);

    final Path mouth = Path()
      ..moveTo(c.dx - s * 0.07, c.dy + s * 0.08)
      ..quadraticBezierTo(c.dx - s * 0.035, c.dy + s * 0.06, c.dx, c.dy + s * 0.08)
      ..quadraticBezierTo(c.dx + s * 0.035, c.dy + s * 0.1, c.dx + s * 0.07, c.dy + s * 0.08);
    canvas.drawPath(mouth, _linePaint(s));
  }

  void _drawMood3(Canvas canvas, Offset c, double s) {
    _drawDotEyes(canvas, c, s);
    final Paint p = _linePaint(s);
    canvas.drawLine(
      Offset(c.dx - s * 0.065, c.dy + s * 0.075),
      Offset(c.dx + s * 0.065, c.dy + s * 0.075),
      p,
    );
  }

  void _drawMood4(Canvas canvas, Offset c, double s) {
    _drawDotEyes(canvas, c, s);
    _drawSmile(canvas, c, s, width: 0.14, depth: 0.045);
  }

  void _drawMood5(Canvas canvas, Offset c, double s) {
    final Paint p = _linePaint(s);
    final Path leftEye = Path()
      ..moveTo(c.dx - s * 0.125, c.dy - s * 0.01)
      ..quadraticBezierTo(c.dx - s * 0.075, c.dy - s * 0.07, c.dx - s * 0.025, c.dy - s * 0.01);
    final Path rightEye = Path()
      ..moveTo(c.dx + s * 0.025, c.dy - s * 0.01)
      ..quadraticBezierTo(c.dx + s * 0.075, c.dy - s * 0.07, c.dx + s * 0.125, c.dy - s * 0.01);
    canvas.drawPath(leftEye, p);
    canvas.drawPath(rightEye, p);

    _drawSmile(canvas, c, s, width: 0.22, depth: 0.1);
    _drawBlush(canvas, c, s);
  }

  void _drawCheerfulSparkles(Canvas canvas, Offset c, double s) {
    final List<Offset> points = <Offset>[
      Offset(c.dx - s * 0.31, c.dy - s * 0.2),
      Offset(c.dx + s * 0.31, c.dy - s * 0.2),
      Offset(c.dx - s * 0.29, c.dy + s * 0.22),
      Offset(c.dx + s * 0.29, c.dy + s * 0.22),
    ];
    for (final Offset p in points) {
      _drawSparkle(canvas, p, s * 0.025);
    }
  }

  void _drawSparkle(Canvas canvas, Offset center, double r) {
    final Paint paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.8
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFFFFF176);

    canvas.drawLine(
      Offset(center.dx - r, center.dy),
      Offset(center.dx + r, center.dy),
      paint,
    );
    canvas.drawLine(
      Offset(center.dx, center.dy - r),
      Offset(center.dx, center.dy + r),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _HaruFacePainter oldDelegate) {
    return oldDelegate.kind != kind;
  }
}
