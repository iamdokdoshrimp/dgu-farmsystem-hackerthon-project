// 실행: npx tsx src/lib/api/cards.test.ts
// 일지 원문(note)은 상담사용 sessions 에 저장하지만(AGENTS.md D-13), 앱이 읽는 카드에는 절대 들어가지 않는지 확인한다.
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";

let passed = 0;
const test = (name: string, fn: () => void) => { fn(); passed += 1; console.log("통과:", name); };
const src = readFileSync(new URL("./index.ts", import.meta.url), "utf8");

test("sessions 에는 setDoc 으로 note 와 감지 결과를 저장한다(계약 C)", () => {
  const save = src.slice(src.indexOf("export async function saveSession"), src.indexOf("export async function approveSession"));
  const written = save.slice(save.indexOf("setDoc(ref, {"), save.indexOf("});", save.indexOf("setDoc(ref, {")));
  assert.ok(written.length > 0, "setDoc 블록을 찾지 못함");
  for (const field of ["clientId", "note", "createdAt", "detected", "approved", "status"]) {
    assert.ok(new RegExp(`\\b${field}\\b`).test(written), `${field} 가 저장되지 않음`);
  }
});

test("앱으로 가는 카드에는 cat, level, createdAt, read 만 있다(원문·내부 코드 금지)", () => {
  const card = src.match(/addDoc\(cards, \{([^}]*)\}\)/)?.[1] ?? "";
  assert.equal(card.replace(/\s/g, ""), "cat,level,createdAt:serverTimestamp(),read:false");
});

test("카드 컬렉션(app_feed)에 쓰는 곳은 승인 함수 하나뿐이다", () => {
  const writes = src.match(/addDoc\(|setDoc\(|updateDoc\(/g) ?? [];
  assert.equal(writes.length, 3, "쓰기 호출 위치가 바뀜: 카드에 note 가 들어가지 않는지 다시 확인");
  const approve = src.slice(src.indexOf("export async function approveSession"), src.indexOf("function toSession"));
  assert.ok(!/\bnote\b/.test(approve.replace(/\/\/.*|\/\*[\s\S]*?\*\//g, "")), "승인 함수에서 note 를 다룸");
});

test("상담사의 안내 카드(actions.ts)도 같은 4개 필드만 쓰고 원문을 다루지 않는다", () => {
  const actions = readFileSync(new URL("./actions.ts", import.meta.url), "utf8").replace(/\/\/.*|\/\*[\s\S]*?\*\//g, "");
  const card = actions.match(/"cards"\), \{([^}]*)\}\)/)?.[1] ?? "";
  assert.equal(card.replace(/\s/g, ""), "cat,level,createdAt:serverTimestamp(),read:false");
  assert.ok(!/\bnote\b/.test(actions), "actions.ts 에서 note 를 다룸");
  assert.equal((actions.match(/updateDoc\(/g) ?? []).length, 1);
  assert.ok(/updateDoc\(doc\(db, "alerts", alertId\), \{ handled: true \}\)/.test(actions), "alerts 는 handled 만 바꿔야 함");
});

console.log(`\n${passed}개 통과`);
