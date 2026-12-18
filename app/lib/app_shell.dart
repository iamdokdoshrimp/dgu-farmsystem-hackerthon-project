import 'dart:async';

import 'package:flutter/material.dart';

import 'age_picker.dart';
import 'chatbot/chatbot_screen.dart';
import 'contact_bar.dart';
import 'contact_sheet.dart';
import 'data/age_repository.dart';
import 'data/contacts.dart';
import 'data/feed_repository.dart';
import 'data/growth_repository.dart';
import 'data/persona_repository.dart';
import 'data/report_repository.dart';
import 'data/reward_repository.dart';
import 'home_page.dart';
import 'models/age_band.dart';
import 'models/growth.dart';
import 'persona/persona.dart';
import 'persona/persona_picker.dart';
import 'support_page.dart';
import 'teacher_sheet.dart';
import 'theme/stage_theme.dart';

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    this.feedRepository,
    this.growthRepository,
    this.personaRepository,
    this.ageRepository,
    this.reportRepository,
    this.rewardFeed,
  });

  final FeedRepository? feedRepository;
  final GrowthRepository? growthRepository;
  final PersonaRepository? personaRepository;
  final AgeRepository? ageRepository;
  final ReportRepository? reportRepository;
  final RewardFeed? rewardFeed;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final FeedRepository _feedRepository;
  late final GrowthRepository _growthRepository;
  late final PersonaRepository _personaRepository;
  late final AgeRepository _ageRepository;
  late final ReportRepository _reportRepository;
  RewardSync? _rewardSync;

  StreamSubscription<Persona?>? _personaSub;
  StreamSubscription<AgeBand?>? _ageSub;
  StreamSubscription<GrowthState>? _growthSub;

  Persona? _persona;
  AgeBand? _ageBand;
  GrowthStage _stage = GrowthStage.seed;

  bool _personaReady = false;
  bool _ageReady = false;

  List<String> _cats = const <String>[];

  @override
  void initState() {
    super.initState();
    _feedRepository = widget.feedRepository ?? createFeedRepository();
    _growthRepository = widget.growthRepository ?? createGrowthRepository();
    _personaRepository = widget.personaRepository ?? createPersonaRepository();
    _ageRepository = widget.ageRepository ?? createAgeRepository();
    _reportRepository = widget.reportRepository ?? createReportRepository();

    // 상담사가 웹에서 준 물방울·햇살을 성장 데이터에 반영한다.
    final Object growth = _growthRepository;
    if (growth is GrowthActions) {
      _rewardSync = RewardSync(
        feed: widget.rewardFeed ?? createRewardFeed(),
        actions: growth,
      )..start();
    }

    // 캐릭터 단계(움이→싹이→봄이)에 맞춰 화면 색을 바꾼다. 오류가 나도 지금 색을 유지한다.
    _growthSub = _growthRepository.watch().listen(
      (GrowthState value) {
        if (!mounted || value.stage == _stage) {
          return;
        }
        setState(() {
          _stage = value.stage;
        });
      },
      onError: (_, _) {},
    );

    _personaSub = _personaRepository.watch().listen(
      (Persona? value) {
        if (!mounted) {
          return;
        }
        setState(() {
          _persona = value;
          _personaReady = true;
        });
      },
      onError: (_, _) {
        if (!mounted) {
          return;
        }
        setState(() {
          _personaReady = true;
        });
      },
    );

    _ageSub = _ageRepository.watch().listen(
      (AgeBand? value) {
        if (!mounted) {
          return;
        }
        setState(() {
          _ageBand = value;
          _ageReady = true;
        });
      },
      onError: (_, _) {
        if (!mounted) {
          return;
        }
        setState(() {
          _ageReady = true;
        });
      },
    );
  }

  @override
  void dispose() {
    _personaSub?.cancel();
    _ageSub?.cancel();
    _growthSub?.cancel();
    unawaited(_rewardSync?.dispose());
    super.dispose();
  }

  Future<void> _openAgePicker(AgeBand current) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AgePickerPage(
          repository: _ageRepository,
          initial: current,
        ),
      ),
    );
  }

  Future<void> _openSupport(AgeBand age, Persona persona) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SupportPage(
          band: age,
          persona: persona,
          cats: _cats,
          stage: _stage,
          report: _reportRepository,
          onChangeBand: () {
            unawaited(_openAgePicker(age));
          },
        ),
      ),
    );
  }

  Future<void> _openChatbot() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatbotScreen(
          cats: _cats,
          stage: _stage,
          onCrisis: () {
            unawaited(_reportRepository.sendCrisisAlert());
          },
          onMood: (int mood) {
            unawaited(_reportRepository.sendCheckin(mood));
          },
        ),
      ),
    );
  }

  Future<void> _handleSlot(BarSlot slot, AgeBand age, Persona persona) async {
    switch (slot) {
      case BarSlot.teacher:
        await showTeacherSheet(
          context,
          onSend: (String key) {
            unawaited(_reportRepository.sendMessage(key));
          },
        );
      case BarSlot.c112:
        await showContactSheet(context, contactById('112'));
      case BarSlot.c1388:
        await showContactSheet(context, contactById('1388'));
      case BarSlot.c109:
        await showContactSheet(context, contactById('109'));
      case BarSlot.more:
        await _openSupport(age, persona);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_personaReady || !_ageReady) {
      return ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: const SizedBox.expand(),
      );
    }

    final Persona? persona = _persona;
    if (persona == null) {
      return PersonaPickerPage(
        repository: _personaRepository,
        firstRun: true,
      );
    }

    final AgeBand? age = _ageBand;
    if (age == null) {
      return AgePickerPage(
        repository: _ageRepository,
        firstRun: true,
      );
    }

    final StageTheme theme = StageTheme.of(_stage);

    // extendBody: 본문이 떠 있는 바 뒤까지 이어져서, 바 둘레 여백으로 본문이 비친다.
    return Theme(
      data: theme.apply(Theme.of(context)),
      child: Scaffold(
        extendBody: true,
        body: HomePage(
          repository: _feedRepository,
          growthRepository: _growthRepository,
          reportRepository: _reportRepository,
          personaRepository: _personaRepository,
          persona: persona,
          ageBand: age,
          stage: _stage,
          onCatsChanged: (List<String> cats) {
            _cats = cats;
          },
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        floatingActionButton: _ChatbotButton(
          theme: theme,
          onPressed: () {
            unawaited(_openChatbot());
          },
        ),
        bottomNavigationBar: ContactBar(
          band: age,
          onSlot: (BarSlot slot) {
            unawaited(_handleSlot(slot, age, persona));
          },
        ),
      ),
    );
  }
}

/// 오른쪽 아래 챗봇 버튼. 떠 있는 하단 바 위쪽에 자리 잡는다.
class _ChatbotButton extends StatelessWidget {
  const _ChatbotButton({required this.theme, required this.onPressed});

  final StageTheme theme;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '이야기하기',
      excludeSemantics: true,
      child: SizedBox(
        width: 76,
        height: 76,
        child: Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            Positioned.fill(
              child: Material(
                color: theme.header,
                shape: const CircleBorder(),
                elevation: 6,
                shadowColor: Colors.black54,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onPressed,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Image.asset(
                      theme.characterAsset,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.chat_bubble, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: -2,
              right: -2,
              child: IgnorePointer(
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: theme.header.withValues(alpha: 0.35),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.chat_bubble_outline,
                    size: 15,
                    color: theme.header,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
