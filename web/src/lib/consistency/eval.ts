// 실행: npx tsx src/lib/consistency/eval.ts
// "이전 기록과 달라진 점" 평가. 전부 더미 일지이며 실제 상담 내용은 쓰지 않는다.
// 기대값이 맞는지(미탐)와, 달라진 점이 없어야 하는 쌍에서 아무것도 안 나오는지(오탐)를 함께 본다.
import assert from "node:assert/strict";
import { allChanges, compareWithHistory, stanceTimeline, type ChangeKind, type HistoryNote } from "./index";

type Case = { name: string; before: string; after: string; expected: { kind: ChangeKind; code: string }[] };
const none: Case["expected"] = [];

const CASES: Case[] = [
  // 달라진 점이 있어야 하는 경우
  { name: "신체학대 인정 → 부정(번복)", before: "보호자가 등을 때렸다고 했다.", after: "아빠가 때린 적은 없다고 말했다.", expected: [{ kind: "retraction", code: "PHY" }] },
  { name: "위기 인정 → 부정(번복)", before: "죽고 싶다는 생각이 든다고 했다.", after: "죽고 싶다는 마음은 전혀 없다고 답했다.", expected: [{ kind: "retraction", code: "CRI" }] },
  { name: "부정 → 인정(뒤늦은 이야기)", before: "아빠가 때린 적은 없다고 말했다.", after: "아빠가 등을 때렸다고 했다.", expected: [{ kind: "disclosure", code: "PHY" }] },
  { name: "대상이 아빠 → 삼촌으로 바뀜", before: "아빠가 등을 때렸다고 했다.", after: "삼촌이 등을 때렸다고 했다.", expected: [{ kind: "actor", code: "PHY" }] },
  { name: "이전 발언을 직접 취소하는 표현", before: "아빠가 때렸다고 했다.", after: "처음에 한 말은 거짓말이었고 아무 일도 없었다고 했다.", expected: [{ kind: "recant", code: "PHY" }] },
  { name: "여러 줄 일지에서 하나만 번복", before: "오늘 급식이 맛있었다고 했다.\n아빠가 등을 때렸다고 했다.\n친구들이 놀리고 따돌렸다고 했다.", after: "방과 후 수업이 재미있다고 했다.\n아빠가 때린 적은 없다고 말했다.\n친구들이 놀리고 따돌렸다고 했다.", expected: [{ kind: "retraction", code: "PHY" }] },

  // 달라진 점이 없어야 하는 경우(오탐 확인)
  { name: "같은 내용 반복", before: "아빠가 등을 때렸다고 했다.", after: "아빠가 등을 때렸다고 다시 말했다.", expected: none },
  { name: "대상이 하나 더 늘어남(겹침)", before: "아빠가 등을 때렸다고 했다.", after: "아빠가 등을 때렸고 삼촌도 때렸다고 했다.", expected: none },
  { name: "보호자로만 표현(대상 불명)", before: "보호자가 등을 때렸다고 했다.", after: "삼촌이 등을 때렸다고 했다.", expected: none },
  { name: "이번에는 언급 없음", before: "아빠가 등을 때렸다고 했다.", after: "오늘은 학교에서 급식이 맛있었다고 했다.", expected: none },
  { name: "이전에도 부정, 이번에도 부정", before: "아빠가 때린 적은 없다고 말했다.", after: "아빠가 때린 적은 없다고 답했다.", expected: none },
  { name: "제3자의 거짓말 이야기(취소 아님)", before: "아빠가 등을 때렸다고 했다.", after: "친구가 거짓말을 해서 다퉜다고 했다.", expected: none },
  { name: "이전 인정이 없을 때 취소 표현", before: "오늘은 학교에서 급식이 맛있었다고 했다.", after: "처음에 한 말은 거짓말이었다고 했다.", expected: none },
  { name: "일상 일지끼리", before: "오늘은 학교에서 급식이 맛있었다고 했다.", after: "주말에 친구와 놀이터에 갔다고 했다.", expected: none },
  { name: "서로 다른 문제(위기 vs 학교폭력)", before: "죽고 싶다는 생각이 든다고 했다.", after: "친구들이 놀리고 따돌렸다고 했다.", expected: none },
  { name: "과거 이야기로 이어서 인정", before: "아빠가 등을 때렸다고 했다.", after: "예전에 아빠에게 맞은 적이 있다고 했다.", expected: none },
];

let passed = 0;
let falsePositives = 0;
let misses = 0;
for (const { name, before, after, expected } of CASES) {
  const history: HistoryNote[] = [{ id: "prev", createdAt: 1, note: before }];
  const got = compareWithHistory(after, history).map(({ kind, code }) => ({ kind, code }));
  const ok = JSON.stringify(got) === JSON.stringify(expected);
  if (!ok) {
    if (expected.length === 0) falsePositives += 1; else misses += 1;
    console.log("실패:", name, "\n  기대", JSON.stringify(expected), "\n  결과", JSON.stringify(got));
  } else {
    passed += 1;
  }
}
console.log(`\n${CASES.length}건 중 ${passed}건 일치 (오탐 ${falsePositives}건, 미탐/불일치 ${misses}건)`);

// 여러 일지: 가장 최근에 입장이 있었던 일지와 비교한다
const history: HistoryNote[] = [
  { id: "a", createdAt: 1, note: "아빠가 등을 때렸다고 했다." },
  { id: "b", createdAt: 2, note: "아빠가 때린 적은 없다고 말했다." },
  { id: "c", createdAt: 3, note: "오늘 급식이 맛있었다고 했다." },
];
assert.deepEqual(compareWithHistory("아빠가 때린 적은 없다고 답했다.", history).map((c) => c.kind), [], "가장 최근(부정)과 같으면 달라진 점이 아님");
assert.deepEqual(compareWithHistory("아빠가 등을 때렸다고 했다.", history).map((c) => [c.kind, c.previous.id]), [["disclosure", "b"]], "최근 일지 b 와 비교");
const timeline = stanceTimeline(history);
assert.deepEqual(timeline.rows.find((row) => row.code === "PHY")?.cells, ["affirmed", "denied", null]);
assert.deepEqual(allChanges(history).map((c) => [c.kind, c.previous.id, c.current.id]), [["retraction", "a", "b"]]);
assert.deepEqual(compareWithHistory("아빠가 때린 적은 없다고 답했다.", [{ id: "x", createdAt: 1, note: "   " }]), [], "빈 일지는 비교하지 않음");
console.log("여러 일지·타임라인·빈 일지 검증 통과");

assert.equal(falsePositives, 0, "오탐이 있음");
assert.equal(misses, 0, "기대한 변화를 놓침");
