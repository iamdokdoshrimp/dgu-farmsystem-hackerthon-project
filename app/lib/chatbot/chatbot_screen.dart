// 챗봇 화면. AI 모델 없이 templates.json 문구와 버튼만으로 동작한다.
// - 외부 API/AI 호출 없음
// - 글 입력창이 없다. 버튼만 눌러서 대화한다.
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/growth.dart';
import '../theme/stage_theme.dart';
import 'chatbot_data.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({
    super.key,
    required this.cats,
    required this.onCrisis,
    this.onMood,
    this.stage = GrowthStage.seed,
  });
  final List<String> cats; // 현재 받은 카테고리 키 목록. 예: ["mind","school"]
  final VoidCallback onCrisis; // 위기 단어가 입력되면 호출
  final ValueChanged<int>? onMood; // 오늘 기분을 골랐을 때 1~5 로 호출(기록용, 없어도 된다)
  final GrowthStage stage; // 캐릭터 단계. 이름과 화면 색을 정한다

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

// ---------------------------------------------------------------- 말풍선 모델

enum _Sender { bot, child }

class _Message {
  const _Message.text(this.sender, this.text)
    : resource = null,
      calls = const [];
  const _Message.calls(this.text, this.calls)
    : sender = _Sender.bot,
      resource = null;
  const _Message.resource(this.resource)
    : sender = _Sender.bot,
      text = '',
      calls = const [];

  final _Sender sender;
  final String text;
  final Resource? resource;
  final List<CallAction> calls;
}

class _Choice {
  const _Choice(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;
}

// ---------------------------------------------------------------- 상태

class _ChatbotScreenState extends State<ChatbotScreen> {
  ChatbotData? _data;
  final _messages = <_Message>[];
  List<_Choice> _choices = const [];
  final _pendingNudges = <String>[];

  final _scroll = ScrollController();

  Templates get _t => _data!.templates;

  @override
  void initState() {
    super.initState();
    ChatbotData.load().then((data) {
      if (!mounted) return;
      setState(() => _data = data);
      _start();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ 대화 흐름

  void _start() {
    final cats = <String>[];
    for (final c in widget.cats) {
      if (!cats.contains(c)) cats.add(c);
    }

    if (cats.isEmpty) {
      // 1) 일반 시작: 인사 + 메인 버튼
      _bot(_t.text('greeting.text'));
      _showMainMenu();
      return;
    }

    // 카드 기반 선제 안내: AI 도우미 고지를 먼저 한다.
    _bot(_t.text('intro.text'));
    if (cats.contains('emergency')) {
      // emergency 는 nudge 없이 곧바로 고정 긴급 안내
      _showEmergency();
    }
    _pendingNudges
      ..clear()
      ..addAll(
        cats.where((c) => c != 'emergency' && _t.text('nudge.$c').isNotEmpty),
      );
    _nextNudgeOrMenu();
  }

  void _nextNudgeOrMenu() {
    if (_pendingNudges.isEmpty) {
      _showMainMenu();
      return;
    }
    final cat = _pendingNudges.removeAt(0);
    _bot(_t.text('nudge.$cat'));
    _setChoices([
      _Choice(_t.text('nudge_buttons.yes'), () {
        _child(_t.text('nudge_buttons.yes'));
        _showResources(cat);
        _nextNudgeOrMenu();
      }),
      _Choice(_t.text('nudge_buttons.later'), () {
        _child(_t.text('nudge_buttons.later'));
        _bot(_t.text('later.text'));
        _nextNudgeOrMenu();
      }),
    ]);
  }

  /// 메인 버튼. 한 줄에 놓고 좌우로 밀어서 본다.
  /// 앞 3개(오늘 기분 / 도움받을 곳 / 지금 힘들어요)에 이어
  /// 분야별 도움 4개, 전화번호 보기, 숨 고르기, 고마워요를 붙인다.
  /// 버튼 문구는 JSON 에서, 동작은 순서로 정한다.
  void _showMainMenu([String path = 'greeting.buttons']) {
    _pendingNudges.clear();
    final labels = _t.list(path);
    final actions = <void Function(String)>[
      _onMood,
      _onHelpMenu,
      (label) {
        _child(label);
        _showEmergency();
        _showMainMenu();
      },
    ];
    final choices = <_Choice>[
      for (var i = 0; i < labels.length && i < actions.length; i++)
        _Choice(labels[i], () => actions[i](labels[i])),
    ];

    // 분야별 도움: 도움받을 곳 메뉴를 거치지 않고 바로 연다.
    final helpLabels = _t.list('help_menu.buttons');
    for (var i = 0; i < helpLabels.length && i < helpMenuCats.length; i++) {
      choices.add(
        _Choice(helpLabels[i], () {
          _child(helpLabels[i]);
          _showResources(helpMenuCats[i]);
          _showMainMenu();
        }),
      );
    }

    final callsLabel = _t.text('quick.calls_label');
    final callActions = _t.callActions('quick.calls_actions');
    if (callsLabel.isNotEmpty && callActions.isNotEmpty) {
      choices.add(
        _Choice(callsLabel, () {
          _child(callsLabel);
          _add(_Message.calls(_t.text('quick.calls_text'), callActions));
          _showMainMenu();
        }),
      );
    }

    final breatheLabel = _t.text('quick.breathe_label');
    if (breatheLabel.isNotEmpty) {
      choices.add(
        _Choice(breatheLabel, () {
          _child(breatheLabel);
          _bot(_t.text('quick.breathe_text'));
          _showMainMenu();
        }),
      );
    }

    final thanksLabel = _t.text('quick.thanks_label');
    if (thanksLabel.isNotEmpty) {
      choices.add(
        _Choice(thanksLabel, () {
          _child(thanksLabel);
          _bot(_t.text('quick.thanks_text'));
          _showMainMenu();
        }),
      );
    }

    _setChoices(choices);
  }

  // 2) 오늘 기분 말하기
  void _onMood(String label) {
    _child(label);
    _bot(_t.text('mood.question'));
    final options = _t.list('mood.options');
    final replies = _t.list('mood.replies');
    _setChoices([
      for (var i = 0; i < options.length; i++)
        _Choice(options[i], () {
          _child(options[i]);
          if (i < replies.length) _bot(replies[i]);
          if (i < 5) widget.onMood?.call(i + 1);
          _showMainMenu();
        }),
    ]);
  }

  // 3) 도움받을 곳 찾기
  void _onHelpMenu(String label) {
    _child(label);
    _bot(_t.text('help_menu.text'));
    final labels = _t.list('help_menu.buttons');
    _setChoices([
      for (var i = 0; i < labels.length && i < helpMenuCats.length; i++)
        _Choice(labels[i], () {
          _child(labels[i]);
          _showResources(helpMenuCats[i]);
          _showMainMenu();
        }),
    ]);
  }

  // 4) 지금 힘들어요 / 위기 단어 — 항상 같은 고정 문구
  void _showEmergency() {
    final e = _t.emergency;
    _add(_Message.calls(e.text, e.actions));
  }

  void _showResources(String cat) {
    final list = _data!.resourcesFor(cat);
    if (list.isEmpty) {
      _bot(_t.text('resources.empty'));
      return;
    }
    final name = _t.text('categories.$cat');
    _bot(_t.text('resources.intro').replaceAll('{category}', name));
    for (final r in list) {
      _add(_Message.resource(r));
    }
  }

  // ------------------------------------------------------------ 헬퍼

  void _bot(String text) {
    if (text.isNotEmpty) _add(_Message.text(_Sender.bot, text));
  }

  void _child(String text) {
    if (text.isNotEmpty) _add(_Message.text(_Sender.child, text));
  }

  void _add(_Message m) {
    setState(() => _messages.add(m));
    _scrollToEnd();
  }

  void _setChoices(List<_Choice> choices) {
    setState(
      () => _choices = choices.where((c) => c.label.isNotEmpty).toList(),
    );
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _open(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      // 웹/에뮬레이터에서 전화가 안 걸려도 앱은 그대로 둔다.
    }
  }

  // ------------------------------------------------------------ 화면

  String get _characterName {
    switch (widget.stage) {
      case GrowthStage.seed:
        return '움이';
      case GrowthStage.sprout:
        return '싹이';
      case GrowthStage.flower:
        return '봄이';
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final theme = StageTheme.of(widget.stage);

    // 이 화면은 홈 위에 새로 열리므로, 홈과 같은 단계 색을 여기서 다시 입힌다.
    return Theme(
      data: theme.apply(Theme.of(context)),
      child: Scaffold(
        backgroundColor: theme.soft,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          // 테두리 대신 아래쪽 그림자만 둔다.
          flexibleSpace: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: theme.header.withValues(alpha: 0.14),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
          ),
          titleSpacing: 0,
          title: Row(
            children: [
              Image.asset(
                theme.characterAsset,
                width: 40,
                height: 40,
                errorBuilder: (_, _, _) =>
                    const SizedBox(width: 40, height: 40),
              ),
              const SizedBox(width: 10),
              Text(
                _characterName,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (data != null) ...[
                const SizedBox(width: 8),
                Text(
                  data.templates.text('title'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: theme.accent,
                  ),
                ),
              ],
            ],
          ),
        ),
        body: data == null
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                        itemCount: _messages.length,
                        itemBuilder: (context, i) =>
                            _buildMessage(_messages[i]),
                      ),
                    ),
                    if (_choices.isNotEmpty) _buildChoices(theme),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildMessage(_Message m) {
    final scheme = Theme.of(context).colorScheme;
    final isBot = m.sender == _Sender.bot;

    Widget content;
    if (m.resource != null) {
      content = _buildResourceCard(m.resource!);
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(m.text, style: const TextStyle(fontSize: 16, height: 1.4)),
          if (m.calls.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in m.calls)
                  FilledButton.icon(
                    onPressed: () => _open(Uri(scheme: 'tel', path: c.tel)),
                    icon: const Icon(Icons.call),
                    label: Text(c.label),
                  ),
              ],
            ),
          ],
        ],
      );
    }

    return Align(
      alignment: isBot ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        decoration: BoxDecoration(
          color: isBot ? Colors.white : scheme.primary,
          borderRadius: BorderRadius.circular(22),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: scheme.primary.withValues(alpha: isBot ? 0.12 : 0.22),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: isBot
            ? content
            : DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.white),
                child: content,
              ),
      ),
    );
  }

  Widget _buildResourceCard(Resource r) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          r.name,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        if (r.address.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(r.address, style: const TextStyle(fontSize: 14)),
        ],
        if (r.phone.isNotEmpty || r.url.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (r.phone.isNotEmpty)
                FilledButton.tonalIcon(
                  onPressed: () => _open(
                    Uri(
                      scheme: 'tel',
                      path: r.phone.replaceAll(RegExp(r'[^0-9+]'), ''),
                    ),
                  ),
                  icon: const Icon(Icons.call),
                  label: Text('${_t.text('resources.call')} ${r.phone}'),
                ),
              if (r.url.isNotEmpty && Uri.tryParse(r.url) != null)
                OutlinedButton.icon(
                  onPressed: () => _open(Uri.parse(r.url)),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(_t.text('resources.site')),
                ),
            ],
          ),
        ],
      ],
    );
  }

  /// 아래 빠른 답변 줄. 한 줄에 놓고 좌우로 밀어서 본다.
  /// 배경은 대화 영역과 같은 색으로 둬서 혼자 흰 띠로 보이지 않게 한다.
  Widget _buildChoices(StageTheme theme) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: theme.soft,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        // 위아래 여백은 칩 그림자가 잘리지 않게 둔다.
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        child: Row(
          children: [
            for (var i = 0; i < _choices.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              ActionChip(
                label: Text(
                  _choices[i].label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
                backgroundColor: Colors.white,
                side: BorderSide.none,
                elevation: 3,
                pressElevation: 1,
                shadowColor: scheme.primary.withValues(alpha: 0.4),
                surfaceTintColor: Colors.transparent,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                onPressed: _choices[i].onTap,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
