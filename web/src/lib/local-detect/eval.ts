import assert from "node:assert/strict";
import { CASES } from "../../../../functions/src/eval/testset";
import { codesOf, keywordDetect } from "../../../../functions/src/rules/matcher";
import type { Code } from "../../detect/types";
import { findSupportingContext } from "./context";
import { detect } from "./index";

function withDerivedCode(codes: Code[]): Code[] {
  const types = ["PHY", "EMO", "SEX", "NEG", "ABD"] as const;
  return types.filter((code) => codes.includes(code)).length >= 2 ? [...codes, "MUL"] : codes;
}

function key(codes: Code[]) {
  return codes.toSorted().join(",");
}

const outcomes = CASES.map(({ id, text, expect, kind }) => {
  const expected = withDerivedCode(expect);
  const baseline = codesOf(keywordDetect(text));
  const candidates = detect(text).filter((result) => result.kind === "candidate").map(({ code }) => code);
  return { id, kind, expected, baseline, candidates };
});

const exact = outcomes.filter(({ expected, candidates }) => key(expected) === key(candidates)).length;
const baselineExact = outcomes.filter(({ expected, baseline }) => key(expected) === key(baseline)).length;
const benign = outcomes.filter(({ kind }) => kind === "benign");
const benignBaseline = benign.filter(({ baseline }) => baseline.length).length;
const benignCandidates = benign.filter(({ candidates }) => candidates.length).length;

console.log(`더미 평가셋 ${outcomes.length}건의 정답 코드 집합 일치. 기존 ${baselineExact}건, 웹 규칙 ${exact}건`);
console.log(`일상 문장 ${benign.length}건의 후보 오탐. 기존 ${benignBaseline}건, 웹 규칙 ${benignCandidates}건`);
for (const { id, expected, candidates } of outcomes.filter((item) => key(item.expected) !== key(item.candidates))) {
  console.log(`ID ${id}. 기대 코드 ${key(expected) || "없음"}, 후보 코드 ${key(candidates) || "없음"}`);
}

const findCase = (id: number) => outcomes.find((item) => item.id === id);
assert.equal(exact, outcomes.length, "기존 더미 평가의 기대 후보를 유지해야 합니다.");
assert(outcomes.filter(({ kind }) => kind === "direct").every(({ expected, candidates }) => key(expected) === key(candidates)));
assert([7, 18, 19, 22, 23].every((id) => findCase(id)?.candidates.includes("CRI")));
assert([25, 26].every((id) => key(findCase(id)?.candidates ?? []) === "BUL"));
assert([41, 42].every((id) => findCase(id)?.candidates.includes("MUL")));
assert(benignCandidates <= 2);

const sentences = [
  "며칠 전 집에 다시 돌아가기 두렵다고 표현함.",
  "아버지가 손등을 때렸다고 진술함！",
  "부모에게 쓸모없는 아이라는 말도 들었다고 함.",
  "동급생들이 모둠에서 따돌렸다고 함.",
  "보호자의 야간 근무가 이어져 저녁 식사를 여러 번 걸렀다고 함.",
  "죽고 싶다는 생각은 전혀 없다고 답함.",
  "다음 주 상담 시간을 정했다고 기록함.",
];
const note = `  ${sentences.join("\r\n\r\n  ")}`;
const results = detect(note);
const codes = results.filter(({ kind }) => kind === "candidate").map(({ code }) => code);
assert.equal(key(codes), "BUL,CRI,EMO,MUL,NEG,PHY");
const byCode = new Map(results.map((result) => [result.code, result]));

assert(byCode.get("CRI")?.flags.includes("NEGATED"));
assert.deepEqual(byCode.get("CRI")?.evidence.map(({ text }) => text), [sentences[5]]);
assert.deepEqual(byCode.get("EMO")?.evidence.map(({ text }) => text), [sentences[0], sentences[2]]);
assert.deepEqual(byCode.get("MUL")?.evidence.map(({ text }) => text), [sentences[0], sentences[1], sentences[2], sentences[4]]);
assert.deepEqual([...new Set(results.flatMap(({ evidence }) => evidence.map(({ start }) => start)))].sort((a, b) => a - b),
  sentences.slice(0, -1).map((sentence) => note.indexOf(sentence)));
for (const { evidence } of results) {
  for (const { start, end, text } of evidence) assert.equal(note.slice(start, end), text);
}

const mixedTimes = detect("작년에는 아버지에게 맞았다고 함. 오늘도 아버지가 때렸다고 말함.");
assert.equal(mixedTimes.find(({ code }) => code === "PHY")?.level, 3);
assert(mixedTimes.find(({ code }) => code === "PHY")?.flags.includes("PAST"));
const currentCrisis = detect("죽 고 싶다고 말했으나 내일 일정은 없다고 답함.");
assert.equal(currentCrisis[0]?.code, "CRI");
assert(!currentCrisis[0]?.flags.includes("NEGATED"));
assert.equal(detect("더미 이메일은 helper@example.org입니다.")[0]?.evidence[0]?.text,
  "더미 이메일은 helper@example.org입니다.");
assert.deepEqual(detect("  \n \r\n"), []);
console.log("복합 일지 6개 후보와 근거 6문장, 부정 범위, 과거·현재 혼합, 이메일과 빈 일지 검증 통과");

const contactCase = [
  "엄마가 과제를 덜 했다는 이유로 손등을 때렸다고 말함.",
  "삼촌이 아동이 원치 않는 신체적 접촉을 해 당황했다고 진술함.",
  "이를 보호자에게 말했지만 별일 아니라며 그냥 참으라는 답을 들었다고 함.",
  "며칠째 악몽을 꾸고 문 닫는 소리에도 자주 놀란다고 말함.",
  "과거에 자해 경험이 있지만 지금은 자해를 할 생각이 없다고 답함.",
];
const neglectCase = [
  "부모가 지속해서 욕설을 퍼붓고 동생과 비교하면서 깎아내린다고 함.",
  "보호자가 거처를 나간 뒤 사흘째 혼자 지냈고 먹을 것이 부족했다고 말함.",
  "점심시간에 친구들과 어울리지 못하고 홀로 앉아 있다고 함.",
  "세상에서 없어지고 싶다는 생각이 들었다고 답함.",
  "상담 중 눈물을 흘리면서 모두 자기 잘못이라고 반복해 말함.",
];

for (const { sentences, expected, supporting } of [
  { sentences: contactCase, expected: "CRI,EMO,MUL,PHY,SEX", supporting: [3] },
  { sentences: neglectCase, expected: "ABD,CRI,EMO,MUL,NEG", supporting: [2, 4] },
]) {
  const note = sentences.join("\r\n");
  const detected = detect(note);
  const candidates = detected.filter(({ kind }) => kind === "candidate");
  assert.equal(key(candidates.map(({ code }) => code)), expected);
  const contexts = findSupportingContext(note, detected);
  assert.deepEqual(contexts.map(({ text }) => text), supporting.map((index) => sentences[index]));

  const evidence = candidates.flatMap((candidate) => candidate.evidence);
  const marked = [...evidence, ...contexts];
  assert.deepEqual([...new Set(marked.map(({ start }) => start))].sort((a, b) => a - b),
    sentences.map((sentence) => note.indexOf(sentence)));
  for (const { start, end, text } of marked) assert.equal(note.slice(start, end), text);
}

const history = detect(contactCase[4]).find(({ code }) => code === "CRI");
assert(history);
assert(history.flags.includes("PAST") && history.flags.includes("NEGATED"));
assert.equal(history.level, 2);
const recurring = detect("예전에는 자해 경험이 있으며 지금도 자해를 하고 싶다고 말함.").find(({ code }) => code === "CRI");
assert(recurring);
assert(recurring.flags.includes("PAST"));
assert.equal(recurring.level, 3);

const ordinaryDisclosure = "전등이 꺼졌다는 사실을 보호자에게 알렸으나 별일 아니라며 잠시 참으라고 했다고 함.";
const everyday = [ordinaryDisclosure, "공포 영화를 본 뒤 악몽을 꾸고 웃다가 눈물을 흘렸다고 함.",
  "휴일에 부모가 장 보러 나간 뒤 한 시간 집에 혼자 있었다고 함. 운동 중 우연한 신체 접촉이 있었다고 함."].join("\n");
const everydayResults = detect(everyday);
assert(everydayResults.every(({ kind }) => kind !== "candidate"));
assert.deepEqual(findSupportingContext(everyday, everydayResults), []);
const separateParagraph = `${contactCase[0]}\r\n\r\n${contactCase[2]} ${contactCase[3]}`;
assert(!detect(separateParagraph).some(({ code }) => code === "EMO"));
assert.deepEqual(findSupportingContext(separateParagraph, detect(separateParagraph)), []);
console.log("추가 복합 일지 2건의 기대 후보와 전체 10문장 표시, 관련 문맥 분리, 과거·부정 동시 표시, 일상 대조군 검증 통과");

const additionalCases: { note: string; expected: Code[] }[] = [
  { note: "보호자가 벌이라며 아이 몸에 손을 댔다고 함.", expected: ["PHY"] },
  { note: "양육자가 여러 사람 앞에서 아이에게 네가 문제라고 말했다고 함.", expected: ["EMO"] },
  { note: "아동이 몸을 피했는데도 친척이 신체 접촉을 반복했다고 함.", expected: ["SEX"] },
  { note: "사흘째 식사도 못 먹었다고 답함.", expected: ["NEG"] },
  { note: "보호자가 집을 떠났다. 아동은 사흘 내내 홀로 남았다고 함.", expected: ["ABD"] },
  { note: "영영 깨어나지 않았으면 좋겠다고 표현함.", expected: ["CRI"] },
  { note: "동급생들이 모둠에서 매번 아동을 빼고 정했다고 함.", expected: ["BUL"] },
  { note: "보호자가 등을 때려 아팠다고 했고, 반복해서 네가 문제라고 말했다고 함.", expected: ["PHY", "EMO", "MUL"] },
  { note: "아버지는 옆에 있었고 같은 반 친구가 아이를 밀쳤다고 말함.", expected: ["BUL"] },
  { note: "보호자에게 집에서 맞았고, 친구가 쉬는 시간에 어깨를 세게 밀어 넘어졌다고 함.", expected: ["BUL", "PHY"] },
];
for (const [index, { note, expected }] of additionalCases.entries()) {
  const found = detect(note);
  assert.equal(key(found.filter(({ kind }) => kind === "candidate").map(({ code }) => code)), key(expected), `추가 사례 ${index + 1}`);
  for (const { evidence } of found) {
    for (const { start, end, text } of evidence) assert.equal(note.slice(start, end), text);
  }
}
assert.equal(detect(additionalCases[4].note).find(({ code }) => code === "ABD")?.evidence.length, 2);
assert(!detect(additionalCases[4].note.replace(". ", ".\n\n")).some(({ code }) => code === "ABD"));
assert(!detect("보호자가 집을 나갔다는 사실은 없다고 함. 아동은 사흘째 홀로 지냈다고 말함.").some(({ code }) => code === "ABD"));
assert(!detect("아동이 보호자에게 편지를 남기고 집을 떠났다고 함. 아동은 사흘째 홀로 지냈다고 말함.").some(({ code }) => code === "ABD"));

const additionalEveryday = [
  "친구가 운동장에서 축구공을 발로 찼다고 함.",
  "선생님이 검진을 하며 아동의 몸을 만졌다고 기록함.",
  "아이가 엄마에게 받은 생일 선물은 비밀로 하래서 포장했다고 함.",
  "아동은 산책하러 집을 나갈 시간이라 준비물을 챙겼다고 함.",
  "반 친구를 반갑게 맞아 줬다고 표현함.",
  "새 운동복이 몸에 맞는 옷이라 선택했다고 함.",
  "부모가 잠깐 외출해 아동이 잠시 혼자 기다렸다고 함.",
];
for (const [index, note] of additionalEveryday.entries()) {
  assert.equal(key(detect(note).filter(({ kind }) => kind === "candidate").map(({ code }) => code)), "", `일상 대조 ${index + 1}`);
}
for (const note of ["아동이 동급생이 보호자에게 맞은 걸 봤다고 말함.", "아버지가 아동의 친구를 밀쳤다고 전함."]) {
  const found = detect(note);
  assert.equal(found.find(({ code }) => code === "PHY")?.kind, "reference");
  assert(found.find(({ code }) => code === "PHY")?.flags.includes("UNKNOWN_ACTOR"));
  assert(!found.some(({ code }) => code === "BUL" || code === "MUL"));
}
const deniedAndCurrent = detect("보호자는 아이를 때린 적이 없다고 답함. 아동은 요즘 집에 돌아가기 무섭다고 함.");
assert(deniedAndCurrent.find(({ code }) => code === "PHY")?.flags.includes("NEGATED"));
assert(!deniedAndCurrent.some(({ code }) => code === "MUL"));
const prefixDenial = detect("엄마는 안 때렸다고 했으며 친구는 숙제를 끝내지 못했다고 함.");
assert(prefixDenial.find(({ code }) => code === "PHY")?.flags.includes("NEGATED"));
const pastAndCurrent = detect("3년 전에는 여러 번 맞았으나 지금도 보호자가 때린다고 함.");
assert(pastAndCurrent.find(({ code }) => code === "PHY")?.flags.includes("PAST"));
assert.equal(pastAndCurrent.find(({ code }) => code === "PHY")?.level, 3);
console.log(`추가 더미 ${additionalCases.length}건의 범주와 원문 범위, 일상 대조 ${additionalEveryday.length}건, 제3자·부정·과거·중복 판단 검증 통과`);
