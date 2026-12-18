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
  });

  final FeedRepository? repository;
  final GrowthRepository? growthRepository;
  final ReportRepository? reportRepository;
  final PersonaRepository? personaRepository;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final FeedRepository _feedRepository;
  late final ReportRepository _report;
  late final PersonaRepository _personaRepository;
  final List<String> _cats = <String>[];

  StreamSubscription<List<FeedCard>>? _feedSubscription;
  StreamSubscription<Persona?>? _personaSubscription;

  List<FeedCard> _cards = <FeedCard>[];
  String? _feedErrorMessage;
  Persona? _selectedPersona;

  Persona get _effectivePersona => _selectedPersona ?? Persona.friendly;

  @override
  void initState() {
    super.initState();
    _feedRepository = widget.repository ?? createFeedRepository();
    _report = widget.reportRepository ?? createReportRepository();
    _personaRepository = widget.personaRepository ?? createPersonaRepository();

    _feedSubscription = _feedRepository.watch().listen(
      (List<FeedCard> cards) {
        if (!mounted) {
          return;
        }
        setState(() {
          _cards = cards;
          _feedErrorMessage = null;
          _cats
            ..clear()
            ..addAll(_extractCats(cards));
        });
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

    _personaSubscription = _personaRepository.watch().listen(
      (Persona? p) {
        if (!mounted) {
          return;
        }
        setState(() {
          _selectedPersona = p;
        });
      },
      onError: (_, _) {},
    );
  }

  @override
  void dispose() {
    _feedSubscription?.cancel();
    _personaSubscription?.cancel();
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

  Widget _buildFeedArea(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    if (_feedErrorMessage != null) {
      return Center(
        child: Text(
          _feedErrorMessage!,
          textAlign: TextAlign.center,
        ),
      );
    }

    final List<FeedCard> mergedCards = mergeByCategory(_cards);

    if (mergedCards.isEmpty) {
      return const Center(
        child: Text(
          '아직 새로운 소식이 없어요',
          textAlign: TextAlign.center,
        ),
      );
    }

    return ListView.separated(
      itemCount: mergedCards.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (BuildContext context, int index) {
        final FeedCard card = mergedCards[index];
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
                      color: _levelStripColor(card.level),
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
                              _formatDateTime(card.createdAt!),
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Persona persona = _effectivePersona;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: '말투 바꾸기',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PersonaPickerPage(
                  repository: _personaRepository,
                  initial: _selectedPersona,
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
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(
                  builder: (_) => const DisguisePage(),
                ),
                (Route<dynamic> route) => false,
              );
            },
            icon: const Icon(Icons.wb_sunny_outlined),
            tooltip: '날씨',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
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
            Expanded(child: _buildFeedArea(context)),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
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
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                child: const Text('이야기하기'),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () {
              showEmergencySheet(context);
            },
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(60),
              backgroundColor: const Color(0xFFFF8A65),
              foregroundColor: const Color(0xFF3E2723),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
            child: const Text('지금 힘들어요'),
          ),
        ),
      ),
    );
  }
}
