import 'dart:async';

import 'package:flutter/material.dart';

import 'chatbot/chatbot_screen.dart';
import 'contact_sheet.dart';
import 'data/contacts.dart';
import 'data/report_repository.dart';
import 'models/age_band.dart';
import 'models/growth.dart';
import 'persona/persona.dart';
import 'widgets/haru_face.dart';

class SupportPage extends StatelessWidget {
  const SupportPage({
    super.key,
    required this.band,
    required this.persona,
    required this.cats,
    this.stage = GrowthStage.seed,
    required this.report,
    required this.onChangeBand,
    this.extraSections = const <Widget>[],
  });

  final AgeBand band;
  final Persona persona;
  final List<String> cats;
  final GrowthStage stage;
  final ReportRepository report;
  final VoidCallback onChangeBand;
  final List<Widget> extraSections;

  FaceKind _faceKindForPersona(Persona p) {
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

  @override
  Widget build(BuildContext context) {
    final List<Contact> contacts = contactsFor(band);
    final String hint = contactsHint(band);
    final String personaName = personaInfo(persona).name;

    return Scaffold(
      appBar: AppBar(
        title: const Text('상담 지원'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
        children: <Widget>[
          Material(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChatbotScreen(
                      cats: cats,
                      stage: stage,
                      onCrisis: () {
                        unawaited(report.sendCrisisAlert());
                      },
                      onMood: (int mood) {
                        unawaited(report.sendCheckin(mood));
                      },
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: <Widget>[
                    HaruFace(
                      kind: _faceKindForPersona(persona),
                      size: 56,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '나랑 이야기할래?',
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text('$personaName랑 이야기해요'),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '전화·문자로 이야기할 수 있는 곳',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          if (hint.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(hint, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 10),
          for (final Contact c in contacts) ...<Widget>[
            Card(
              child: ListTile(
                title: Text('${c.number} ${c.title}'),
                subtitle: Text(c.when),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showContactSheet(context, c),
              ),
            ),
            const SizedBox(height: 8),
          ],
          ...extraSections,
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('내 나이대 바꾸기'),
            subtitle: Text(ageBandLabel(band)),
            trailing: const Icon(Icons.chevron_right),
            onTap: onChangeBand,
          ),
        ],
      ),
    );
  }
}
