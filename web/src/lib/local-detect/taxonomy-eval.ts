// 실행: npx tsx src/lib/local-detect/taxonomy-eval.ts
// 분류표(taxonomy.ts) 반영 평가. 전부 더미 문장이며 실제 상담 내용은 쓰지 않는다.
import assert from "node:assert/strict";
import type { Code } from "../../detect/types";
import { detect } from "./index";
import { splitTerms, TAXONOMY, WHITELIST, type TermCode } from "./taxonomy";

let checks = 0;
const failures: string[] = [];
const check = (ok: boolean, message: string) => { checks += 1; if (!ok) failures.push(message); };
const find = (text: string, code: Code) => detect(text).find((result) => result.code === code);

// 1. 모든 용어가 자기 코드로 감지된다. strong 은 후보, weak 은 단독이면 참고(후보 아님).
let strongCount = 0;
let weakCount = 0;
for (const { code, strong, weak } of TAXONOMY) {
  for (const term of splitTerms(strong)) {
    strongCount += 1;
    const hit = find(`${term}.`, code);
    check(hit?.kind === "candidate" && !hit.flags.includes("NEGATED"), `strong 용어가 후보로 잡히지 않음: ${code} ${term}`);
  }
  for (const term of splitTerms(weak)) {
    weakCount += 1;
    const hit = find(`${term}.`, code);
    check(hit?.kind === "reference", `weak 용어는 단독이면 참고여야 함: ${code} ${term} → ${hit?.kind ?? "감지 안 됨"}`);
  }
}

// 2. 화이트리스트 문구만 있는 문장은 그 코드의 후보를 만들지 않는다
let whitelistCount = 0;
for (const [code, list] of Object.entries(WHITELIST) as [TermCode | "MUL", string][]) {
  for (const phrase of splitTerms(list)) {
    whitelistCount += 1;
    const hit = find(`${phrase}.`, code);
    check(!hit || hit.kind !== "candidate" || hit.flags.includes("NEGATED"), `화이트리스트가 후보로 잡힘: ${code} ${phrase}`);
  }
}

// 3. 같은 문장에서 용어와 화이트리스트가 만나면 후보로 올리지 않고 "부정문 · 확인 필요" 참고로 남긴다(버리지 않는다)
for (const [term, phrase, code] of [
  ["신체학대 정황", "신체학대 정황 없음", "PHY"],
  ["골절 이력", "체육 수업 중 부상", "PHY"],
  ["귀가 거부", "귀가 희망함", "EMO"],
  ["성추행 피해 진술", "성교육 실시함", "SEX"],
  ["진료 미실시", "병원 진료 완료", "NEG"],
  ["유기 정황", "유기 정황 없음", "ABD"],
] as const) {
  const hit = find(`${term} ${phrase}`, code);
  check(hit !== undefined && hit.kind === "reference" && hit.flags.includes("NEGATED"), `화이트리스트와 같은 문장: 참고+부정 표시여야 함 (${term} / ${phrase}) → ${JSON.stringify(hit && [hit.kind, hit.flags])}`);
}

// 4. 용어 뒤의 부정, 과거 표현
for (const text of ["타박상 소견 없음.", "골절 이력은 없다고 했다.", "구타 이력은 전혀 없음.", "발길질 사실을 부인함."]) {
  check(find(text, "PHY")?.flags.includes("NEGATED") === true, `부정 표시가 없음: ${text}`);
}
check(find("예전에 손찌검이 있었다고 했다.", "PHY")?.flags.includes("PAST") === true, "과거 표시가 없음");

// 5. 복합 학대: 직접 적은 표현, 서로 다른 코드 용어 두 개(자동 파생), 부정/화이트리스트
check(find("중복학대 정황.", "MUL")?.kind === "candidate", "중복학대 정황이 MUL 후보가 아님");
check(find("복합 학대 정황 부인.", "MUL") === undefined || find("복합 학대 정황 부인.", "MUL")?.flags.includes("NEGATED") === true, "복합 학대 부인이 후보로 잡힘");
check(find("중복학대 해당 없음.", "MUL") === undefined, "중복학대 해당 없음이 MUL 로 잡힘");
check(find("신체적 체벌이 있었다.\n야간 홀로 방치되었다고 했다.", "MUL")?.kind === "candidate", "서로 다른 코드 용어 2개에서 MUL 이 파생되지 않음");
check(find("신체적 체벌이 있었다.\n신체학대 징후 없음.", "MUL") === undefined, "한 코드뿐인데 MUL 이 파생됨");

// 6. 일상·오탐 대조군: 후보가 하나도 없어야 한다
const DAILY = [
  "오늘 학교에서 급식이 맛있었다고 했다.", "주말에 친구와 놀이터에서 즐겁게 놀았다고 했다.", "체육 수업 중 부상으로 보건실에 다녀왔다고 했다.",
  "축구 중 충돌로 무릎이 조금 까졌다고 했다.", "예방접종 후 부종이 있었으나 병원 처치 흔적이 있다.", "아토피 피부 병변으로 연고를 바르고 있다.",
  "정형외과 물리치료 중이라고 했다.", "성교육 실시함. 경계 존중 교육을 들었다고 했다.", "지역아동센터 이용 중이며 돌봄이 잘 이루어진다.",
  "시험 불안 호소. 성적 저하로 인한 걱정이 크다고 했다.", "게임 시간 약속 조율 과정에서 이야기를 나눴다.", "보호자 휴대폰 방전으로 연락 지연이 있었다.",
  "맞벌이로 인한 일시적 부재가 있으나 돌봄서비스를 이용 중이다.", "감기로 인한 결석이었고 병원 진료 완료.", "형제간 사소한 다툼이 있었다고 했다.",
];
for (const text of DAILY) {
  const candidates = detect(text).filter(({ kind }) => kind === "candidate").map(({ code }) => code);
  check(candidates.length === 0, `일상 문장에서 후보가 나옴: ${text} → ${candidates}`);
}

console.log(`분류표 용어 ${strongCount + weakCount}개(strong ${strongCount}, weak ${weakCount}), 화이트리스트 ${whitelistCount}개, 일상 대조 ${DAILY.length}건 포함 ${checks}개 검사`);
if (failures.length) {
  console.log(`실패 ${failures.length}건:\n${failures.slice(0, 40).join("\n")}`);
}
assert.equal(failures.length, 0, "분류표 평가 실패");
console.log("분류표 평가 통과");
