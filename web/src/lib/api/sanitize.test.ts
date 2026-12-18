// 실행: npx tsx src/lib/api/sanitize.test.ts
// 상담 원문이 서버(Firestore)로 가지 않는다는 원칙(D-2, D-3)을 지키는지 확인한다. 더미 일지만 쓴다.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import { detect } from "../local-detect";
import { stripEvidence } from "./sanitize";

const NOTE = "아이가 요즘 밤마다 악몽을 꾼다고 했다. 부모가 소리를 지르고 물건을 던졌다고 말했다. 죽고 싶다는 말은 한 적이 없다.";
let passed = 0;
const test = (name: string, fn: () => void) => { fn(); passed += 1; console.log("통과:", name); };

const detected = detect(NOTE);

test("더미 일지에서 후보와 근거 문장이 실제로 나온다(검사 대상이 비어 있지 않다)", () => {
  assert.ok(detected.length > 0, "후보가 없음");
  assert.ok(detected.some((c) => c.evidence.length > 0), "근거가 없음");
});

test("서버용 후보에는 원문 조각이 하나도 남지 않는다", () => {
  const stripped = JSON.stringify(stripEvidence(detected));
  for (const c of detected) for (const e of c.evidence) {
    assert.ok(!stripped.includes(e.text), `근거 문장이 남아 있음: ${e.text}`);
  }
  for (const piece of ["악몽", "소리를 지르고", "물건을 던졌다", "죽고 싶다는"]) {
    assert.ok(!stripped.includes(piece), `원문 조각이 남아 있음: ${piece}`);
  }
});

test("코드·단계·점수·표시는 그대로 남는다", () => {
  const stripped = stripEvidence(detected);
  assert.equal(stripped.length, detected.length);
  stripped.forEach((c, i) => {
    assert.equal(c.code, detected[i].code);
    assert.equal(c.level, detected[i].level);
    assert.equal(c.score, detected[i].score);
    assert.deepEqual(c.flags, detected[i].flags);
    assert.deepEqual(c.evidence, []);
  });
});

test("원본 후보는 바뀌지 않는다(브라우저 화면의 근거 표시가 유지된다)", () => {
  stripEvidence(detected);
  assert.ok(detected.some((c) => c.evidence.length > 0));
});

test("Firestore 에 쓰는 코드에 note 나 원문이 들어가지 않았다(소스 검사)", () => {
  const src = readFileSync(new URL("./index.ts", import.meta.url), "utf8");
  const save = src.slice(src.indexOf("export async function saveSession"), src.indexOf("export async function approveSession"));
  const written = save.slice(save.indexOf("setDoc(ref, {"), save.indexOf("});", save.indexOf("setDoc(ref, {")));
  assert.ok(written.length > 0, "setDoc 블록을 찾지 못함");
  assert.ok(!/\bnote\b/.test(written), "setDoc 에 note 가 들어 있음");
  assert.ok(written.includes("stripEvidence"), "근거 제거 함수를 거치지 않음");
  assert.ok(!/addDoc\(collection\(db, "sessions"\)/.test(src), "sessions 에 addDoc 로 직접 쓰는 코드가 있음");
  // 앱으로 가는 카드에는 cat, level, createdAt, read 만 있어야 한다
  const card = src.match(/addDoc\(cards, \{([^}]*)\}\)/)?.[1] ?? "";
  assert.equal(card.replace(/\s/g, ""), "cat,level,createdAt:serverTimestamp(),read:false");
});

console.log(`\n${passed}개 통과`);
