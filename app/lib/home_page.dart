import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
import 'models/growth.dart';
import 'mood_row.dart';
import 'persona/persona.dart';
import 'persona/persona_picker.dart';
import 'resources_page.dart';
import 'theme/stage_theme.dart';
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
    this.stage = GrowthStage.seed,
    this.onCatsChanged,
  });

  final FeedRepository? repository;
  final GrowthRepository? growthRepository;
  final ReportRepository? reportRepository;
  final PersonaRepository? personaRepository;
  final Persona persona;
  final AgeBand ageBand;
  final GrowthStage stage; // 헤더·카드 색과 인사말의 캐릭터 이름을 정한다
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

  List<Widget> _buildFeedWidgets(StageTheme theme) {
    if (_feedErrorMessage != null) {
      return <Widget>[
        const SizedBox(height: 22),
        Center(child: Text(_feedErrorMessage!, textAlign: TextAlign.center)),
      ];
    }

    final List<FeedCard> mergedCards = mergeByCategory(_cards);

    if (mergedCards.isEmpty) {
      return const <Widget>[
        SizedBox(height: 22),
        Center(child: Text('아직 새로운 소식이 없어요', textAlign: TextAlign.center)),
      ];
    }

    final TextTheme textTheme = Theme.of(context).textTheme;
    return <Widget>[
      const SizedBox(height: 22),
      Text(
        '새로 온 안내 ${mergedCards.length}개',
        style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 12),
      for (int index = 0; index < mergedCards.length; index++) ...<Widget>[
        _FeedTile(
          card: mergedCards[index],
          stripColor: _levelStripColor(mergedCards[index].level),
          textTheme: textTheme,
          formatDateTime: _formatDateTime,
          theme: theme,
        ),
        if (index != mergedCards.length - 1) const SizedBox(height: 12),
      ],
    ];
  }

  static const List<String> _weekdays = <String>[
    '월요일',
    '화요일',
    '수요일',
    '목요일',
    '금요일',
    '토요일',
    '일요일',
  ];

  String _characterName(GrowthStage stage) {
    switch (stage) {
      case GrowthStage.seed:
        return '움이';
      case GrowthStage.sprout:
        return '싹이';
      case GrowthStage.flower:
        return '봄이';
    }
  }

  Widget _headerIcon({
    required String tooltip,
    required VoidCallback onPressed,
    required Widget icon,
  }) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.18),
        foregroundColor: Colors.white,
        minimumSize: const Size(44, 44),
      ),
      icon: icon,
    );
  }

  Widget _buildHeader(StageTheme theme, Persona persona) {
    final DateTime now = DateTime.now();
    final String date =
        '${now.month}월 ${now.day}일 ${_weekdays[now.weekday - 1]}';
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.header,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 12,
        20,
        64, // 아래 캐릭터 카드가 이 만큼 겹쳐 올라온다
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  date,
                  style: textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _headerIcon(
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
                  size: 28,
                  semanticsLabel: null,
                ),
              ),
              const SizedBox(width: 8),
              _headerIcon(
                tooltip: '날씨',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DisguisePage(),
                    ),
                  );
                },
                icon: const Icon(Icons.wb_sunny_outlined),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${_characterName(widget.stage)}랑\n오늘 뭐 할까?',
            style: textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Persona persona = widget.persona;
    final StageTheme theme = StageTheme.of(widget.stage);
    final EdgeInsets inset = MediaQuery.paddingOf(context);

    // 진한 헤더 위라 상태바(시간·배터리)를 흰색으로 둔다.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            _buildHeader(theme, persona),
            // 헤더 위로 48 만큼 겹쳐 올린다. 아래 여백(바·챗봇 버튼이 가리는 만큼)도 같이 둔다.
            Transform.translate(
              offset: const Offset(0, -48),
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, inset.bottom + 96),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    GrowthCard(
                      repository: widget.growthRepository,
                      speech: greetingFor(persona, DateTime.now()),
                    ),
                    const SizedBox(height: 14),
                    MoodRow(
                      onPick: (int mood) {
                        unawaited(_report.sendCheckin(mood));
                      },
                    ),
                    ..._buildFeedWidgets(theme),
                  ],
                ),
              ),
            ),
          ],
        ),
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
    required this.theme,
  });

  final FeedCard card;
  final Color stripColor; // 소식의 급한 정도를 알려 주는 작은 점 색
  final TextTheme textTheme;
  final String Function(DateTime) formatDateTime;
  final StageTheme theme;

  IconData _iconFor(String cat) {
    switch (cat) {
      case 'emergency':
        return Icons.support_agent;
      case 'safety':
        return Icons.shield_outlined;
      case 'mind':
        return Icons.favorite_border;
      case 'school':
        return Icons.school_outlined;
      case 'life':
        return Icons.home_outlined;
      default:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: theme.card,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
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
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: <Widget>[
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    Icon(_iconFor(card.cat), color: theme.accent, size: 26),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: stripColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      catLabel(card.cat),
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (card.count >= 2) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        '소식 ${card.count}개',
                        style: textTheme.labelMedium?.copyWith(
                          color: theme.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    if (card.createdAt != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        formatDateTime(card.createdAt!),
                        style: textTheme.bodySmall?.copyWith(
                          color: theme.accent,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: theme.accent),
            ],
          ),
        ),
      ),
    );
  }
}
