// 챗봇 화면. AI 모델 없이 templates.json 문구와 버튼, 단어 매칭만으로 동작한다.
// - 외부 API/AI 호출 없음
// - 아이가 입력한 글은 저장·전송·로그 출력하지 않는다 (화면의 말풍선으로만 잠깐 보임)
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'chatbot_data.dart';
import 'text_matcher.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({
    super.key,
    required this.cats,
    required this.onCrisis,
    this.onMood,
  });
  final List<String> cats; // 현재 받은 카테고리 키 목록. 예: ["mind","school"]
  final VoidCallback onCrisis; // 위기 단어가 입력되면 호출
  final ValueChanged<int>? onMood; // 오늘 기분을 골랐을 때 1~5 로 호출(기록용, 없어도 된다)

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

  final _input = TextEditingController();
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
    _input.dispose();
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
      ..addAll(cats.where((c) =>
          c != 'emergency' && _t.text('nudge.$c').isNotEmpty));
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

  /// 메인 버튼 3개 (오늘 기분 / 도움받을 곳 / 지금 힘들어요).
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
    _setChoices([
      for (var i = 0; i < labels.length && i < actions.length; i++)
        _Choice(labels[i], () => actions[i](labels[i])),
    ]);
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

  // 글 입력 처리 — 순서: 위기 단어 → 카테고리 단어 → 모름
  void _onSubmit() {
    final text = _input.text.trim();
    _input.clear();
    if (text.isEmpty || _data == null) return;
    _child(text);

    final result = classifyInput(text, _data!.crisisWords);
    switch (result) {
      case CrisisResult():
        _showEmergency();
        widget.onCrisis();
        _showMainMenu();
      case CategoryResult(:final cats):
        for (final c in cats) {
          _showResources(c);
        }
        _showMainMenu();
      case UnknownResult():
        _bot(_t.text('unknown.text'));
        _showMainMenu('unknown.buttons');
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
    setState(() => _choices = choices.where((c) => c.label.isNotEmpty).toList());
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

  @override
  Widget build(BuildContext context) {
    final data = _data;
    return Scaffold(
      appBar: AppBar(
        title: Text(data == null ? '' : data.templates.text('title')),
      ),
      body: data == null
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.all(12),
                      itemCount: _messages.length,
                      itemBuilder: (context, i) => _buildMessage(_messages[i]),
                    ),
                  ),
                  if (_choices.isNotEmpty) _buildChoices(),
                  _buildInput(),
                ],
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        decoration: BoxDecoration(
          color: isBot ? scheme.surfaceContainerHighest : scheme.primaryContainer,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isBot ? 4 : 16),
            bottomRight: Radius.circular(isBot ? 16 : 4),
          ),
        ),
        child: content,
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
                  onPressed: () => _open(Uri(
                    scheme: 'tel',
                    path: r.phone.replaceAll(RegExp(r'[^0-9+]'), ''),
                  )),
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

  Widget _buildChoices() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (final c in _choices)
            ActionChip(
              label: Text(c.label, style: const TextStyle(fontSize: 15)),
              onPressed: c.onTap,
            ),
        ],
      ),
    );
  }

  Widget _buildInput() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _onSubmit(),
              // 아이가 쓴 글이 키보드 사전·자동완성에 남지 않게 한다.
              enableSuggestions: false,
              autocorrect: false,
              enableIMEPersonalizedLearning: false,
              decoration: InputDecoration(
                hintText: _t.text('input_hint'),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            onPressed: _onSubmit,
            icon: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }
}
