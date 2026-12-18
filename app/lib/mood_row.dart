import 'dart:async';

import 'package:flutter/material.dart';

import 'widgets/haru_face.dart';

class MoodRow extends StatefulWidget {
  const MoodRow({super.key, required this.onPick});

  final ValueChanged<int> onPick;

  @override
  State<MoodRow> createState() => _MoodRowState();
}

class _MoodRowState extends State<MoodRow> {
  static const List<FaceKind> _kinds = <FaceKind>[
    FaceKind.mood1,
    FaceKind.mood2,
    FaceKind.mood3,
    FaceKind.mood4,
    FaceKind.mood5,
  ];

  int? _selectedMood;
  bool _showThanks = false;
  Timer? _timer;

  String get _message => _showThanks ? '고마워요' : '오늘 기분은 어때요?';

  void _pick(int mood) {
    widget.onPick(mood);

    _timer?.cancel();
    setState(() {
      _selectedMood = mood;
      _showThanks = true;
    });

    _timer = Timer(const Duration(seconds: 3), () {
      if (!mounted) {
        return;
      }
      setState(() {
        _showThanks = false;
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            _message,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List<Widget>.generate(_kinds.length, (int index) {
              final int mood = index + 1;
              final bool selected = _selectedMood == mood;
              return Semantics(
                label: '기분 $mood',
                selected: selected,
                button: true,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: selected ? scheme.primaryContainer : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: TextButton(
                    onPressed: () => _pick(mood),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: HaruFace(
                      kind: _kinds[index],
                      size: 40,
                      semanticsLabel: null,
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
