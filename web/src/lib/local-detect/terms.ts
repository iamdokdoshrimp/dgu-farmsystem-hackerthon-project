import type { Candidate, Evidence, Flag } from "../../detect/types";
import { normalize } from "./sentences";
import { MUL_TERMS, splitTerms, TAXONOMY, WHITELIST, type TermCode } from "./taxonomy";

// 분류표의 임상 용어(taxonomy.ts)를 문장에서 찾는다. 서술형 문장 패턴(rules.ts)이 놓치는 기록체 표현을 보완한다.
// 공백·특수문자를 뺀 문장(normalize)과 같은 방식으로 정규화한 용어를 부분 문자열로 찾는다.

type Tier = "strong" | "weak";
type Entry = { code: TermCode; term: string; tier: Tier };

const ENTRIES: Entry[] = TAXONOMY.flatMap(({ code, strong, weak }) => [
  ...splitTerms(strong).map((term): Entry => ({ code, term: normalize(term), tier: "strong" })),
  ...splitTerms(weak).map((term): Entry => ({ code, term: normalize(term), tier: "weak" })),
]).toSorted((a, b) => b.term.length - a.term.length); // 긴 용어를 먼저 찾아서, 짧은 용어가 긴 용어 안에서 또 세어지지 않게 한다

const WHITE = (Object.entries(WHITELIST) as [TermCode | "MUL", string][])
  .flatMap(([code, list]) => splitTerms(list).map((term) => ({ code, term: normalize(term) })));
const MUL_ENTRIES = splitTerms(MUL_TERMS).map(normalize);

// 용어 바로 뒤에 부정이 이어지는 경우("타박상 소견 없음", "골절 이력은 없다", "체벌 사실을 부인")
const DENIED_AFTER = /^(?:은|는|이|가|도|을|를)?(?:소견|흔적|징후|정황|사실|이력|의심|여부)?(?:은|는|이|가|도|을|를)?(?:전혀|별로|특별히|아직)?(?:없|아니|않|미관찰|미발견|부인|해당없|확인되지|보이지)/u;
const PAST_BEFORE = /예전|과거|작년|재작년|지난|이전에는|어릴때|그때/u;

export type TermHit = {
  code: TermCode;
  score: number;
  strong: boolean;
  flags: Flag[];
  pastOnly: boolean;
  countsForMulti: boolean;
};

function occurrences(text: string, term: string): number[] {
  const found: number[] = [];
  for (let at = text.indexOf(term); at !== -1; at = text.indexOf(term, at + term.length)) found.push(at);
  return found;
}

/** 한 문장에서 코드별로 분류표 용어 단서를 모은다. */
export function matchTerms(sentence: string): { hits: TermHit[]; multiAux?: { denied: boolean } } {
  const text = normalize(sentence);
  const taken: [number, number][] = []; // 이미 센 위치(더 긴 용어 안의 짧은 용어를 다시 세지 않기 위해)
  const perCode = new Map<TermCode, { strong: number; weak: number; denied: number; affirmed: number; past: number }>();

  for (const { code, term, tier } of ENTRIES) {
    for (const start of occurrences(text, term)) {
      const end = start + term.length;
      if (taken.some(([from, to]) => start < to && end > from)) continue;
      taken.push([start, end]);
      const stat = perCode.get(code) ?? { strong: 0, weak: 0, denied: 0, affirmed: 0, past: 0 };
      const denied = DENIED_AFTER.test(text.slice(end, end + 12));
      stat[tier] += 1;
      stat[denied ? "denied" : "affirmed"] += 1;
      if (PAST_BEFORE.test(text.slice(Math.max(0, start - 14), start))) stat.past += 1;
      perCode.set(code, stat);
    }
  }

  const hits: TermHit[] = [];
  for (const [code, stat] of perCode) {
    const whitelisted = WHITE.some((entry) => entry.code === code && text.includes(entry.term));
    const flags: Flag[] = [];
    // 화이트리스트는 단서를 버리지 않고 낮춘다: 참고 수준(점수 2 이하)으로 내리고 "부정문 · 확인 필요"로 표시한다(D-6)
    if (whitelisted || stat.denied > 0) flags.push("NEGATED");
    if (stat.past > 0) flags.push("PAST");
    const rawScore = stat.strong > 0 ? 3 : Math.min(2, stat.weak);
    const score = whitelisted ? Math.min(2, rawScore) : rawScore;
    hits.push({
      code, score, flags,
      strong: stat.strong > 0 && !whitelisted,
      pastOnly: stat.past > 0 && stat.past >= stat.strong + stat.weak,
      countsForMulti: stat.strong > 0 && stat.affirmed > 0 && !whitelisted,
    });
  }

  const multi = MUL_ENTRIES.find((term) => text.includes(term));
  const multiBlocked = WHITE.some((entry) => entry.code === "MUL" && text.includes(entry.term));
  return { hits, multiAux: multi && !multiBlocked ? { denied: DENIED_AFTER.test(text.slice(text.indexOf(multi) + multi.length, text.indexOf(multi) + multi.length + 12)) } : undefined };
}

/** "복합 학대"를 직접 적은 문장이 있으면 MUL 후보를 만들거나 근거를 보탠다. */
export function addMultiFromTerms(candidates: Candidate[], evidence: Evidence[], denied: boolean, baseLevel: Candidate["level"]): Candidate[] {
  if (!evidence.length) return candidates;
  const existing = candidates.find(({ code }) => code === "MUL");
  const flags: Flag[] = denied ? ["NEGATED"] : [];
  if (existing) {
    const merged = new Map([...existing.evidence, ...evidence].map((item) => [item.start, item] as const));
    existing.evidence = [...merged.values()].toSorted((a, b) => a.start - b.start);
    existing.flags = [...new Set([...existing.flags, ...flags])];
    return candidates;
  }
  const multi: Candidate = { code: "MUL", kind: "candidate", level: baseLevel, score: 3, flags, evidence };
  return [...candidates, multi]
    .toSorted((first, second) => second.level - first.level || second.score - first.score);
}
