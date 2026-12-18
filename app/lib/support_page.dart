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

/// 상담 지원의 번호 한 칸. 큰 번호, 이름, 언제 쓰는지 순서로 보여 준다.
class _ContactTile extends StatelessWidget {
  const _ContactTile({required this.contact});

  final Contact contact;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => showContactSheet(context, contact),
        child: Ink(
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: scheme.primary.withValues(alpha: 0.14),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        contact.number,
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                    Icon(Icons.phone, size: 18, color: scheme.primary),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  contact.title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(contact.when, style: textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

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
      appBar: AppBar(title: const Text('상담 지원')),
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
                    HaruFace(kind: _faceKindForPersona(persona), size: 56),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            '나랑 이야기할래?',
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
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
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (hint.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Text(hint, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: 12),
          // 2열 격자. 글씨가 커져도 한 줄 안의 두 칸 높이가 같게 맞춰진다.
          for (int i = 0; i < contacts.length; i += 2) ...<Widget>[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(child: _ContactTile(contact: contacts[i])),
                  const SizedBox(width: 12),
                  Expanded(
                    child: i + 1 < contacts.length
                        ? _ContactTile(contact: contacts[i + 1])
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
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
