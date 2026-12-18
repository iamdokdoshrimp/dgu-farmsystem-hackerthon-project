import 'package:flutter/material.dart';

import 'data/contacts.dart';
import 'models/age_band.dart';

class ContactBar extends StatelessWidget {
  const ContactBar({super.key, required this.band, required this.onSlot});

  final AgeBand band;
  final ValueChanged<BarSlot> onSlot;

  @override
  Widget build(BuildContext context) {
    final List<BarItem> items = barFor(band);
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Material(
          elevation: 8,
          color: scheme.surface,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(8),
            // 타일 높이를 맞춘다(내용이 많은 타일 기준). 바 자체는 내용만큼만 차지한다.
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  for (final BarItem item in items)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _ContactTile(
                          item: item,
                          onTap: () => onSlot(item.slot),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({required this.item, required this.onTap});

  final BarItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ({IconData icon, Color bg, Color fg}) style = _styleFor(item.slot);

    return Semantics(
      button: true,
      excludeSemantics: true, // 안쪽 글자와 합쳐져 같은 말을 두 번 읽지 않게 한다
      label: '${item.label} ${item.sub ?? ''}'.trim(),
      child: Material(
        color: style.bg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 64),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(style.icon, color: style.fg, size: 20),
                  const SizedBox(height: 4),
                  // 좁은 타일에서 글자가 어색하게 줄바꿈되지 않게, 한 줄로 두고 필요하면 줄여서 맞춘다.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: style.fg,
                      ),
                    ),
                  ),
                  if (item.sub != null && item.sub!.isNotEmpty)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        item.sub!,
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: style.fg),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  ({IconData icon, Color bg, Color fg}) _styleFor(BarSlot slot) {
    switch (slot) {
      case BarSlot.teacher:
        return (
          icon: Icons.volunteer_activism,
          bg: const Color(0xFFE3EDFB),
          fg: const Color(0xFF1F4E8C),
        );
      case BarSlot.c112:
        return (
          icon: Icons.warning_amber_rounded,
          bg: const Color(0xFFFFE0D6),
          fg: const Color(0xFF7A2E17),
        );
      case BarSlot.c1388:
        return (
          icon: Icons.chat_bubble_outline,
          bg: ThemeData().colorScheme.surfaceContainerHighest,
          fg: ThemeData().colorScheme.onSurface,
        );
      case BarSlot.c109:
        return (
          icon: Icons.phone,
          bg: ThemeData().colorScheme.surfaceContainerHighest,
          fg: ThemeData().colorScheme.onSurface,
        );
      case BarSlot.more:
        return (
          icon: Icons.more_horiz,
          bg: ThemeData().colorScheme.surfaceContainerHighest,
          fg: ThemeData().colorScheme.onSurface,
        );
    }
  }
}
