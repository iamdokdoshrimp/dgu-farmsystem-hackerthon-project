import 'dart:async';

import 'package:flutter/material.dart';

import 'chatbot/chatbot_screen.dart';
import 'data/feed_repository.dart';
import 'data/growth_repository.dart';
import 'data/persona_repository.dart';
import 'data/report_repository.dart';
import 'disguise_page.dart';
import 'emergency_sheet.dart';
import 'growth_card.dart';
import 'models/age_band.dart';
import 'models/categories.dart';
import 'models/feed_card.dart';
import 'models/feed_merge.dart';
import 'mood_row.dart';
import 'persona/persona.dart';
import 'persona/persona_picker.dart';
import 'resources_page.dart';
import 'widgets/haru_face.dart';

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.repository,
    this.growthRepository,
    this.reportRepository,
    this.personaRepository,
    this.persona = Persona.friendly,
    this.ageBand = AgeBand.highElem,
    this.onCatsChanged,
  });

  final FeedRepository? repository;
  final GrowthRepository? growthRepository;
  final ReportRepository? reportRepository;
  final PersonaRepository? personaRepository;
  final Persona persona;
  final AgeBand ageBand;
  final ValueChanged<List<String>>? onCatsChanged;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final FeedRepository _feedRepository;
  late final ReportRepository _report;
  late final PersonaRepository _personaRepository;

  final List<String> _cats = <String>[];

  StreamSubscription<List<FeedCard>>? _feedSubscription;

  List<FeedCard> _cards = <FeedCard>[];
  String? _feedErrorMessage;

  @override
  void initState() {
    super.initState();
    _feedRepository = widget.repository ?? createFeedRepository();
    _report = widget.reportRepository ?? createReportRepository();
    _personaRepository = widget.personaRepository ?? createPersonaRepository();

    _feedSubscription = _feedRepository.watch().listen(
      (List<FeedCard> cards) {
        final List<String> nextCats = _extractCats(cards);
        if (!mounted) {
          return;
        }
        setState(() {
          _cards = cards;
          _feedErrorMessage = null;
          _cats
            ..clear()
            ..addAll(nextCats);
        });
        widget.onCatsChanged?.call(List<String>.unmodifiable(nextCats));
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Feed subscribe error: $error');
        debugPrint('$stackTrace');
        if (!mounted) {
          return;
        }
        setState(() {
          _feedErrorMessage = '소식을 불러오지 못했어요. 잠시 뒤 다시 확인해 주세요';
        });
      },
    );
  }

  @override
  void dispose() {
    _feedSubscription?.cancel();
    super.dispose();
  }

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

  List<String> _extractCats(List<FeedCard> cards) {
    final Set<String> catSet = <String>{};
    for (final FeedCard card in cards) {
      catSet.add(card.cat);
    }
    return catSet.toList();
  }

  String _formatDateTime(DateTime dateTime) {
    final String month = '${dateTime.month}';
    final String day = '${dateTime.day}';
    final String hour = dateTime.hour.toString().padLeft(2, '0');
    final String minute = dateTime.minute.toString().padLeft(2, '0');
    return '$month월 $day일 $hour:$minute';
  }

  Color _levelStripColor(int level) {
    switch (level) {
      case 3:
        return const Color(0xFFE28A8A);
      case 2:
        return const Color(0xFFE8B07D);
      default:
        return const Color(0xFFE7CF85);
    }
  }

  Widget _buildTalkCard(Persona persona) {
    final String name = personaInfo(persona).name;

    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ChatbotScreen(
                cats: _cats,
                onCrisis: () {
                  unawaited(_report.sendCrisisAlert());
                },
                onMood: (int mood) {
                  unawaited(_report.sendCheckin(mood));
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
                    Text('$name랑 이야기해요'),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildFeedWidgets() {
    if (_feedErrorMessage != null) {
      return <Widget>[
        const SizedBox(height: 8),
        Center(
          child: Text(
            _feedErrorMessage!,
            textAlign: TextAlign.center,
          ),
        ),
      ];
    }

    final List<FeedCard> mergedCards = mergeByCategory(_cards);

    if (mergedCards.isEmpty) {
      return const <Widget>[
        SizedBox(height: 8),
        Center(
          child: Text(
            '아직 새로운 소식이 없어요',
            textAlign: TextAlign.center,
          ),
        ),
      ];
    }

    final TextTheme textTheme = Theme.of(context).textTheme;
    return <Widget>[
      const SizedBox(height: 8),
      for (int index = 0; index < mergedCards.length; index++) ...<Widget>[
        _FeedTile(
          card: mergedCards[index],
          stripColor: _levelStripColor(mergedCards[index].level),
          textTheme: textTheme,
          formatDateTime: _formatDateTime,
        ),
        if (index != mergedCards.length - 1) const SizedBox(height: 12),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final Persona persona = widget.persona;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '말투 바꾸기',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PersonaPickerPage(
                  repository: _personaRepository,
                  initial: persona,
                ),
              ),
            );
          },
          icon: HaruFace(
            kind: _faceKindForPersona(persona),
            size: 32,
            semanticsLabel: null,
          ),
        ),
        title: const Text('하루'),
        actions: <Widget>[
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DisguisePage(),
                ),
              );
            },
            icon: const Icon(Icons.wb_sunny_outlined),
            tooltip: '날씨',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          GrowthCard(
            repository: widget.growthRepository,
            speech: greetingFor(persona, DateTime.now()),
          ),
          const SizedBox(height: 12),
          MoodRow(
            onPick: (int mood) {
              unawaited(_report.sendCheckin(mood));
            },
          ),
          const SizedBox(height: 12),
          _buildTalkCard(persona),
          ..._buildFeedWidgets(),
        ],
      ),
    );
  }
}

class _FeedTile extends StatelessWidget {
  const _FeedTile({
    required this.card,
    required this.stripColor,
    required this.textTheme,
    required this.formatDateTime,
  });

  final FeedCard card;
  final Color stripColor;
  final TextTheme textTheme;
  final String Function(DateTime) formatDateTime;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          if (card.cat == 'emergency') {
            showEmergencySheet(context);
            return;
          }

          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => ResourcesPage(cat: card.cat),
            ),
          );
        },
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Container(
                width: 8,
                decoration: BoxDecoration(
                  color: stripColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(14),
                    bottomLeft: Radius.circular(14),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        catLabel(card.cat),
                        style: textTheme.titleMedium,
                      ),
                      if (card.count >= 2) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          '소식 ${card.count}개',
                          style: textTheme.labelSmall,
                        ),
                      ],
                      if (card.createdAt != null) ...<Widget>[
                        const SizedBox(height: 6),
                        Text(
                          formatDateTime(card.createdAt!),
                          style: textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
