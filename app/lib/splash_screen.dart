// 그로미 스플래시. 앱이 뜨는 동안 로고가 튀어 오르고 색 점·파동이 퍼진 뒤 이름이 올라온다.
// - 시작 프레임은 네이티브 런치 화면(흰 배경 + 로고, 140x153)과 같은 크기·자리라 끊김이 없다.
// - 아래 화면(child)은 처음부터 만들어 두고, 끝나면 스플래시만 걷어낸다(로딩 시간을 겹친다).
// - 모션 줄이기(접근성) 설정이면 움직임 없이 이름이 보이는 장면만 잠깐 보여 준다.
import 'package:flutter/material.dart';

import 'splash_art.dart';

class SplashGate extends StatefulWidget {
  const SplashGate({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 2600),
  });

  final Widget child;
  final Duration duration;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((AnimationStatus status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _done = true;
          });
        }
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      // 움직임 없이 이름이 보이는 장면에서 시작해 서서히 사라진다.
      _controller.value = 0.75;
      _controller.animateTo(
        1.0,
        duration: const Duration(milliseconds: 900),
        curve: Curves.linear,
      );
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        widget.child,
        if (!_done)
          AbsorbPointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (BuildContext context, Widget? _) {
                final double t = _controller.value;
                final double fade = 1 -
                    Curves.easeIn.transform(((t - 0.86) / 0.14).clamp(0.0, 1.0));
                return Opacity(opacity: fade, child: SplashArt(t: t));
              },
            ),
          ),
      ],
    );
  }
}
