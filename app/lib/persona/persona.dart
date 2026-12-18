enum Persona { friendly, cheerful, calm, steady }

class PersonaLines {
  const PersonaLines({
    required this.greetingMorning,
    required this.greetingOther,
    required this.program,
    required this.praise,
    required this.skipped,
    required this.beforeCounseling,
  });

  final String greetingMorning;
  final String greetingOther;
  final String program;
  final String praise;
  final String skipped;
  final String beforeCounseling;
}

class PersonaInfo {
  const PersonaInfo({
    required this.persona,
    required this.name,
    required this.summary,
    required this.ageHint,
    required this.lines,
  });

  final Persona persona;
  final String name;
  final String summary;
  final String ageHint;
  final PersonaLines lines;
}

const List<Persona> allPersonas = <Persona>[
  Persona.friendly,
  Persona.cheerful,
  Persona.calm,
  Persona.steady,
];

PersonaInfo personaInfo(Persona p) {
  switch (p) {
    case Persona.friendly:
      return const PersonaInfo(
        persona: Persona.friendly,
        name: '다정한 친구',
        summary: '따뜻하고 편한 반말로 이야기해요.',
        ageHint: '초등 저학년~고학년',
        lines: PersonaLines(
          greetingMorning: '좋은 아침이야! 오늘 기분은 어때?',
          greetingOther: '오늘도 만나서 반가워!',
          program: '오늘은 같이 해 볼 게 있어. 한번 볼래?',
          praise: '끝까지 해냈네! 조금 더 자랐어.',
          skipped: '오늘은 쉬어도 괜찮아. 내일 또 만나자.',
          beforeCounseling: '내일은 선생님 만나는 날이야. 하고 싶은 말 있으면 카드로 골라 볼래?',
        ),
      );
    case Persona.cheerful:
      return const PersonaInfo(
        persona: Persona.cheerful,
        name: '신나는 친구',
        summary: '밝고 에너지가 넘쳐요. 놀이처럼 해요.',
        ageHint: '미취학~초등 저학년',
        lines: PersonaLines(
          greetingMorning: '짜잔! 오늘도 만났다! 반가워!',
          greetingOther: '짜잔! 오늘도 만났다! 반가워!',
          program: '오늘의 미션 도착! 같이 해 보자!',
          praise: '우와, 미션 성공! 최고야!',
          skipped: '괜찮아괜찮아! 미션은 내일도 기다리고 있어!',
          beforeCounseling: '내일은 선생님이랑 만나는 날! 두근두근!',
        ),
      );
    case Persona.calm:
      return const PersonaInfo(
        persona: Persona.calm,
        name: '조용한 친구',
        summary: '천천히, 차분하게 말해요. 말수가 적어요.',
        ageHint: '모든 나이',
        lines: PersonaLines(
          greetingMorning: '안녕. 오늘도 와 줘서 고마워.',
          greetingOther: '안녕. 오늘도 와 줘서 고마워.',
          program: '오늘 할 건 하나야. 천천히 해 보자.',
          praise: '잘했어. 차분하게 해냈네.',
          skipped: '오늘은 그냥 쉬자. 나는 여기 있을게.',
          beforeCounseling: '내일 선생님 만나는 날이야. 준비 안 해도 괜찮아.',
        ),
      );
    case Persona.steady:
      return const PersonaInfo(
        persona: Persona.steady,
        name: '든든한 언니·형',
        summary: '편하게 말하는 든든한 말투예요.',
        ageHint: '초등 고학년~청소년',
        lines: PersonaLines(
          greetingMorning: '왔구나. 오늘 하루 어떻게 시작했어?',
          greetingOther: '왔구나. 오늘 하루 어땠어?',
          program: '오늘 할 거 하나 있어. 5분이면 끝나. 해 볼래?',
          praise: '오, 오늘도 했네. 꾸준한 거 진짜 대단한 거야.',
          skipped: '못 한 날도 있지. 신경 쓰지 말고 내일 하자.',
          beforeCounseling: '내일 선생님 만나는 날이다. 하고 싶은 말 있으면 미리 정리해 둬도 돼.',
        ),
      );
  }
}

String greetingFor(Persona p, DateTime now) {
  final PersonaLines lines = personaInfo(p).lines;
  if (now.hour < 12) {
    return lines.greetingMorning;
  }
  return lines.greetingOther;
}
