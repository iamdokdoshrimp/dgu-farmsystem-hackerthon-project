// 챗봇이 쓰는 데이터(문구·기관·위기 단어)를 assets 에서 읽는다.
// 파일은 수시로 바뀌므로, 어떤 파일이 깨져도 앱이 죽지 않게 모두 안전하게 파싱한다.
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

const _templatesPath = 'assets/templates.json';
const _resourcesPath = 'assets/resources.json';
const _crisisWordsPath = 'assets/crisis_words.json';

/// 도움 메뉴 버튼 순서와 같은 카테고리 키 (templates.help_menu.buttons 순서).
const helpMenuCats = ['mind', 'school', 'life', 'safety'];

class CallAction {
  const CallAction(this.label, this.tel);
  final String label;
  final String tel;
}

class Resource {
  const Resource({
    required this.id,
    required this.cat,
    required this.name,
    required this.phone,
    required this.url,
    required this.address,
  });

  final String id;
  final String cat;
  final String name;
  final String phone;
  final String url;
  final String address;
}

class EmergencyTemplate {
  const EmergencyTemplate(this.text, this.actions);
  final String text;
  final List<CallAction> actions;

  /// templates.json 을 읽지 못했을 때만 쓰는 안전용 기본값.
  /// 위기 안내는 어떤 경우에도 보여야 하므로 이것 하나만 코드에 둔다.
  /// (templates.json 의 emergency 와 같은 내용으로 유지할 것)
  static const fallback = EmergencyTemplate(
    '많이 힘들었겠어요. 지금 바로 이야기할 수 있는 곳이 있어요. 아래 버튼을 누르면 전화가 연결돼요.',
    [CallAction('상담 전화 109', '109'), CallAction('긴급 112', '112')],
  );
}

class Templates {
  Templates(this._raw);

  final Map<String, dynamic> _raw;

  /// 'a.b.c' 경로의 문자열. 없거나 형식이 다르면 빈 문자열.
  String text(String path) {
    final v = _get(path);
    return v is String ? v : '';
  }

  /// 'a.b' 경로의 문자열 목록. 없거나 형식이 다르면 빈 목록.
  List<String> list(String path) {
    final v = _get(path);
    if (v is! List) return const [];
    return v.map((e) => e is String ? e : '').toList();
  }

  /// 'a.b' 경로의 전화 버튼 목록. 없거나 형식이 다르면 빈 목록.
  List<CallAction> callActions(String path) {
    final rawActions = _get(path);
    final actions = <CallAction>[];
    if (rawActions is List) {
      for (final a in rawActions) {
        if (a is Map && a['label'] is String && a['tel'] is String) {
          actions.add(CallAction(a['label'] as String, a['tel'] as String));
        }
      }
    }
    return actions;
  }

  EmergencyTemplate get emergency {
    final text = this.text('emergency.text');
    final actions = callActions('emergency.actions');
    if (text.isEmpty || actions.isEmpty) return EmergencyTemplate.fallback;
    return EmergencyTemplate(text, actions);
  }

  dynamic _get(String path) {
    dynamic cur = _raw;
    for (final key in path.split('.')) {
      if (cur is Map && cur.containsKey(key)) {
        cur = cur[key];
      } else {
        return null;
      }
    }
    return cur;
  }
}

class ChatbotData {
  ChatbotData({
    required this.templates,
    required this.resources,
    required this.crisisWords,
  });

  final Templates templates;
  final List<Resource> resources;
  final List<String> crisisWords;

  List<Resource> resourcesFor(String cat) =>
      resources.where((r) => r.cat == cat).toList();

  static Future<ChatbotData> load() async {
    final results = await Future.wait([
      _loadJson(_templatesPath),
      _loadJson(_resourcesPath),
      _loadJson(_crisisWordsPath),
    ]);
    return ChatbotData(
      templates: Templates(
        results[0] is Map<String, dynamic>
            ? results[0] as Map<String, dynamic>
            : <String, dynamic>{},
      ),
      resources: _parseResources(results[1]),
      crisisWords: _parseWords(results[2]),
    );
  }

  static Future<dynamic> _loadJson(String path) async {
    try {
      return jsonDecode(await rootBundle.loadString(path));
    } catch (_) {
      // 파일이 없거나 JSON 이 깨졌을 때: 앱이 죽지 않도록 null 로 처리
      return null;
    }
  }

  static List<Resource> _parseResources(dynamic raw) {
    if (raw is! List) return const [];
    final out = <Resource>[];
    for (final e in raw) {
      if (e is! Map) continue;
      String s(String k) => e[k] is String ? (e[k] as String).trim() : '';
      if (s('name').isEmpty || s('cat').isEmpty) continue;
      out.add(
        Resource(
          id: s('id'),
          cat: s('cat'),
          name: s('name'),
          phone: s('phone'),
          url: s('url'),
          address: s('address'),
        ),
      );
    }
    return out;
  }

  static List<String> _parseWords(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<String>()
        .map((w) => w.replaceAll(RegExp(r'\s'), ''))
        .where((w) => w.isNotEmpty)
        .toSet()
        .toList();
  }
}
