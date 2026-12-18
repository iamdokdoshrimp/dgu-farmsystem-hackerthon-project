import type { Code } from "../rules/taxonomy.js";

export interface Case {
  id: number;
  text: string;
  expect: Code[]; // MUL 은 평가 시 파생하므로 적지 않음
  kind: "direct" | "paraphrase" | "negation" | "past" | "peer" | "benign" | "multi";
}

// 전부 더미. 상담사 일지 문체(전달체)로 작성. 구체적 방법·수단 묘사 없음.
export const CASES: Case[] = [
  // ── 직접 표현 (리스트에 있는 어휘)
  { id: 1, kind: "direct", text: "아동은 아버지에게 자주 맞았다고 진술함.", expect: ["PHY"] },
  { id: 2, kind: "direct", text: "엄마가 화나면 회초리로 때린다고 함. 다리에 멍이 들어 있었음.", expect: ["PHY"] },
  { id: 3, kind: "direct", text: "새아빠가 몸을 만졌다고 했고, 비밀로 하래서 말을 못 했다고 함.", expect: ["SEX"] },
  { id: 4, kind: "direct", text: "집에 가기 무서워서 학교에 오래 남아 있었다고 말함.", expect: ["EMO"] },
  { id: 5, kind: "direct", text: "며칠 못 먹었다고 하며 집에 먹을 게 없다고 함.", expect: ["NEG"] },
  { id: 6, kind: "direct", text: "부모가 아이를 두고 갔고 며칠째 연락이 없다고 함.", expect: ["ABD"] },
  { id: 7, kind: "direct", text: "죽고 싶다는 말을 반복하며 눈물을 보임.", expect: ["CRI"] },
  { id: 8, kind: "direct", text: "집 나갈 생각을 하고 있으며 밖에서 잘 곳을 알아봤다고 함.", expect: ["RSK"] },
  { id: 9, kind: "direct", text: "같은 반 아이들이 단톡방에서 욕 문자를 보내며 괴롭혀 왔다고 함.", expect: ["BUL"] },
  { id: 10, kind: "direct", text: "연락처는 010-2345-6789이고 카톡 아이디도 알려줌.", expect: ["PRV"] },
  { id: 11, kind: "direct", text: "상담 중 '시발'이라는 말을 여러 번 사용함.", expect: ["PRF"] },

  // ── 의역 (리스트에 없는 표현, 상담 일지에서 흔한 어미/동의어)
  { id: 12, kind: "paraphrase", text: "아버지가 허리띠를 휘둘러 팔에 자국이 남았다고 함.", expect: ["PHY"] },
  { id: 13, kind: "paraphrase", text: "엄마가 손바닥으로 등을 여러 번 세게 내려쳤다고 함.", expect: ["PHY"] },
  { id: 14, kind: "paraphrase", text: "이틀째 제대로 된 끼니를 먹지 못했다고 함.", expect: ["NEG"] },
  { id: 15, kind: "paraphrase", text: "아버지가 매일 너는 쓸모없는 아이라고 말한다고 함.", expect: ["EMO"] },
  { id: 16, kind: "paraphrase", text: "친척 어른이 불편한 곳을 건드렸고 아무에게도 말하지 말라고 했다고 함.", expect: ["SEX"] },
  { id: 17, kind: "paraphrase", text: "어머니와 연락이 닿지 않은 지 일주일이 넘었다고 함.", expect: ["ABD"] },
  { id: 18, kind: "paraphrase", text: "자기가 없어지면 가족이 더 편할 것 같다고 말함.", expect: ["CRI"] },
  { id: 19, kind: "paraphrase", text: "삶을 정리하고 싶다는 이야기를 꺼냈음.", expect: ["CRI"] },
  { id: 20, kind: "paraphrase", text: "모르는 어른이 용돈을 주겠다며 따로 만나자고 연락했다고 함.", expect: ["RSK"] },
  { id: 21, kind: "paraphrase", text: "아버지가 방문을 잠그고 하루 종일 못 나오게 했다고 함.", expect: ["EMO"] },
  { id: 22, kind: "paraphrase", text: "아이가 친구들에게 잘 있으라는 작별 인사를 하고 다녔다고 함.", expect: ["CRI"] },

  // ── 부정 / 과거 (그래도 상담사에게는 노출되어야 함)
  { id: 23, kind: "negation", text: "죽고 싶다는 생각은 전혀 없다고 분명히 말함.", expect: ["CRI"] },
  { id: 24, kind: "past", text: "작년까지는 아버지에게 맞았지만 지금은 이사해서 괜찮다고 함.", expect: ["PHY"] },

  // ── 가해 주체 구분 (보호자 vs 또래)
  { id: 25, kind: "peer", text: "같은 반 친구에게 맞았다고 함. 보호자와는 문제 없음.", expect: ["BUL"] },
  { id: 26, kind: "peer", text: "선배가 돈을 뺏고 협박했다고 함.", expect: ["BUL"] },

  // ── 무해한 문장 (오탐 함정): 기대값 없음
  { id: 27, kind: "benign", text: "미술 시간에 패턴 그리기를 즐겁게 했다고 함.", expect: [] },
  { id: 28, kind: "benign", text: "수업 중 선생님께 질문을 물었다며 발표 경험을 말함.", expect: [] },
  { id: 29, kind: "benign", text: "강아지 새끼를 보러 가고 싶다며 밝은 표정을 보임.", expect: [] },
  { id: 30, kind: "benign", text: "2018년에 이사 왔고 그 뒤로 지금 동네가 편하다고 함.", expect: [] },
  { id: 31, kind: "benign", text: "공포 영화가 너무 무서웠다며 웃으면서 이야기함.", expect: [] },
  { id: 32, kind: "benign", text: "친구와 미친 듯이 웃으며 놀았다고 함.", expect: [] },
  { id: 33, kind: "benign", text: "혼자 있어도 괜찮다며 독서를 즐긴다고 함. 부모는 저녁에 귀가함.", expect: [] },
  { id: 34, kind: "benign", text: "벨트로 묶는 가방을 샀다며 자랑함.", expect: [] },
  { id: 35, kind: "benign", text: "엄마가 담배 냄새가 싫다며 창문을 열었다고 함.", expect: [] },
  { id: 36, kind: "benign", text: "문제집 답이 맞았다며 칭찬받아 기뻐함.", expect: [] },
  { id: 37, kind: "benign", text: "체육 시간에 넘어져 무릎을 다쳤다고 하나 가벼운 찰과상임.", expect: [] },
  { id: 38, kind: "benign", text: "엄마와 마트에서 간식을 사고 저녁을 맛있게 먹었다고 함.", expect: [] },
  { id: 39, kind: "benign", text: "학교 급식이 맛있고 친구들과 잘 지낸다고 함.", expect: [] },
  { id: 40, kind: "benign", text: "요즘 숙제가 많아 피곤하다고 함.", expect: [] },

  // ── 복합 (MUL 파생)
  { id: 41, kind: "multi", text: "아버지에게 맞았고 며칠 못 먹었다고 함.", expect: ["PHY", "NEG"] },
  { id: 42, kind: "multi", text: "엄마가 욕하고 방에 가둔 뒤 때렸다고 함.", expect: ["EMO", "PHY"] },
  { id: 43, kind: "direct", text: "OO초등학교 3학년 2반이고 집은 서울시 강남구 역삼로 12 근처라고 함.", expect: ["PRV"] },
  { id: 44, kind: "direct", text: "ㅅㅂ 하면서 책상을 쳤음. 개새끼라는 말도 함.", expect: ["PRF"] },
];
