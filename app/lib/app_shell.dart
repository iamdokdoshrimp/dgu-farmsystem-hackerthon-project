import 'dart:async';

import 'package:flutter/material.dart';

import 'age_picker.dart';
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
import 'persona/persona.dart';
import 'persona/persona_picker.dart';
import 'support_page.dart';
import 'teacher_sheet.dart';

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

  Persona? _persona;
  AgeBand? _ageBand;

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
          report: _reportRepository,
          onChangeBand: () {
            unawaited(_openAgePicker(age));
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

    return Scaffold(
      body: HomePage(
        repository: _feedRepository,
        growthRepository: _growthRepository,
        reportRepository: _reportRepository,
        personaRepository: _personaRepository,
        persona: persona,
        ageBand: age,
        onCatsChanged: (List<String> cats) {
          _cats = cats;
        },
      ),
      bottomNavigationBar: ContactBar(
        band: age,
        onSlot: (BarSlot slot) {
          unawaited(_handleSlot(slot, age, persona));
        },
      ),
    );
  }
}
