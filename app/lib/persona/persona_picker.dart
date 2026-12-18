import 'package:flutter/material.dart';

import '../data/persona_repository.dart';
import '../widgets/haru_face.dart';
import 'persona.dart';

class PersonaPickerPage extends StatefulWidget {
  const PersonaPickerPage({
    super.key,
    required this.repository,
    this.initial,
    this.firstRun = false,
  });

  final PersonaRepository repository;
  final Persona? initial;
  final bool firstRun;

  @override
  State<PersonaPickerPage> createState() => _PersonaPickerPageState();
}

class _PersonaPickerPageState extends State<PersonaPickerPage> {
  Persona? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initial;
  }

  FaceKind _kindForPersona(Persona p) {
    switch (p) {
      case Persona.friendly:
        return FaceKind.friendly;
      case Persona.cheerful:
        return FaceKind.cheerful;
      case Persona.calm:
        return FaceKind.calm;
      case Persona.steady:
        return FaceKind.steady;
    }
  }

  Future<void> _confirm() async {
    final Persona? selected = _selected;
    if (selected == null) {
      return;
    }

    await widget.repository.select(selected);

    if (!mounted) {
      return;
    }
    if (!widget.firstRun) {
      Navigator.of(context).pop();
    }
  }

  Widget _buildCard(Persona p) {
    final PersonaInfo info = personaInfo(p);
    final bool selected = _selected == p;
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return Semantics(
      label: '${info.name}, ${info.summary}',
      selected: selected,
      button: true,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            setState(() {
              _selected = p;
            });
          },
          child: Ink(
            decoration: BoxDecoration(
              color: selected ? scheme.primaryContainer : scheme.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: scheme.primary.withValues(alpha: selected ? 0.3 : 0.12),
                  blurRadius: selected ? 12 : 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Stack(
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      HaruFace(kind: _kindForPersona(p), size: 72),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              info.name,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(info.summary),
                            const SizedBox(height: 4),
                            Text(
                              '추천: ${info.ageHint}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(info.lines.greetingOther),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (selected)
                    Positioned(
                      top: 0,
                      right: 0,
                      child: Icon(
                        Icons.check_circle,
                        color: scheme.primary,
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

  @override
  Widget build(BuildContext context) {
    final bool enabled = _selected != null;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.firstRun,
        title: const Text('누구랑 이야기할래?'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
        children: <Widget>[
          const Text('마음에 드는 친구를 골라 봐. 언제든 바꿀 수 있어.'),
          const SizedBox(height: 12),
          for (final Persona p in allPersonas) ...<Widget>[
            _buildCard(p),
            const SizedBox(height: 10),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: enabled ? _confirm : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(56),
              shape: const StadiumBorder(),
            ),
            child: const Text('이 친구로 할래요'),
          ),
        ),
      ),
    );
  }
}
