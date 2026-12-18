import '../models/age_band.dart';

enum ContactAction { call, sms, kakaoGuide }

class Contact {
  const Contact({
    required this.id,
    required this.number,
    required this.title,
    required this.when,
    required this.hours,
    this.smsNumber,
    this.kakaoGuide,
    this.note,
  });

  final String id;
  final String number;
  final String title;
  final String when;
  final String hours;
  final String? smsNumber;
  final String? kakaoGuide;
  final String? note;
}

const List<Contact> allContacts = <Contact>[
  Contact(
    id: '112',
    number: '112',
    title: '경찰',
    when: '지금 위험할 때',
    hours: '24시간',
  ),
  Contact(
    id: '1388',
    number: '1388',
    title: '청소년상담 1388',
    when: '고민이 있을 때, 가출, 학교 일, 우울, 불안',
    hours: '24시간',
    smsNumber: '1388',
    kakaoGuide: "카카오톡에서 '청소년상담1388'을 검색해 채널을 추가한 뒤 고민을 보내면 돼요.",
    note: '9살부터 쓸 수 있어요.',
  ),
  Contact(
    id: '109',
    number: '109',
    title: '마음 상담 전화',
    when: '너무 힘들 때',
    hours: '24시간',
    smsNumber: '109',
    kakaoGuide: '카카오톡과 문자(109)로도 이야기할 수 있어요. 109 전화처럼 24시간 열려 있어요.',
  ),
  Contact(
    id: '129',
    number: '129',
    title: '보건복지상담센터',
    when: '신고하기 전에 먼저 상담하고 싶을 때',
    hours: '24시간',
  ),
  Contact(
    id: '117',
    number: '117',
    title: '117 신고센터',
    when: '학교에서 힘든 일이 있을 때',
    hours: '24시간',
    smsNumber: '#0117',
    note: '전화는 국번 없이 117, 문자는 #0117 로 보낼 수 있어요.',
  ),
];

Contact contactById(String id) {
  for (final Contact c in allContacts) {
    if (c.id == id) {
      return c;
    }
  }
  return allContacts.first;
}

enum BarSlot { teacher, c112, c1388, c109, more }

class BarItem {
  const BarItem({
    required this.slot,
    required this.label,
    this.sub,
  });

  final BarSlot slot;
  final String label;
  final String? sub;
}

List<BarItem> barFor(AgeBand band) {
  switch (band) {
    case AgeBand.preschool:
      return const <BarItem>[
        BarItem(slot: BarSlot.teacher, label: '우리 선생님'),
        BarItem(slot: BarSlot.c112, label: '112', sub: '무서울 때'),
      ];
    case AgeBand.lowElem:
      return const <BarItem>[
        BarItem(slot: BarSlot.teacher, label: '우리 선생님'),
        BarItem(slot: BarSlot.c112, label: '112', sub: '지금 위험해요'),
        BarItem(slot: BarSlot.more, label: '더 보기'),
      ];
    case AgeBand.highElem:
      return const <BarItem>[
        BarItem(slot: BarSlot.teacher, label: '선생님'),
        BarItem(slot: BarSlot.c112, label: '112', sub: '위험해요'),
        BarItem(slot: BarSlot.c1388, label: '1388', sub: '고민 있어요'),
        BarItem(slot: BarSlot.c109, label: '109', sub: '너무 힘들어요'),
        BarItem(slot: BarSlot.more, label: '더 보기'),
      ];
    case AgeBand.teen:
      return const <BarItem>[
        BarItem(slot: BarSlot.teacher, label: '선생님'),
        BarItem(slot: BarSlot.c112, label: '112', sub: '긴급'),
        BarItem(slot: BarSlot.c1388, label: '1388', sub: '고민 상담'),
        BarItem(slot: BarSlot.c109, label: '109', sub: '너무 힘들 때'),
        BarItem(slot: BarSlot.more, label: '다른 곳'),
      ];
  }
}

List<Contact> contactsFor(AgeBand band) {
  switch (band) {
    case AgeBand.preschool:
      return <Contact>[
        contactById('112'),
        contactById('129'),
      ];
    case AgeBand.lowElem:
      return <Contact>[
        contactById('112'),
        contactById('129'),
        contactById('109'),
      ];
    case AgeBand.highElem:
    case AgeBand.teen:
      return <Contact>[
        contactById('112'),
        contactById('1388'),
        contactById('109'),
        contactById('129'),
        contactById('117'),
      ];
  }
}

String contactsHint(AgeBand band) {
  switch (band) {
    case AgeBand.preschool:
      return '';
    case AgeBand.lowElem:
      return '더 보기: 129 · 109';
    case AgeBand.highElem:
      return '더 보기: 117 · 129 · 문자 상담';
    case AgeBand.teen:
      return '';
  }
}
