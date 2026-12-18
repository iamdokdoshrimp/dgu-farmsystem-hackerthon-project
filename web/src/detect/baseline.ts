import { ABUSE_CODES, KEYWORDS, PRV_PATTERNS } from "./taxonomy";
import type { Code } from "./types";

// 비교용 '기존 방식(v0)'. 로직은 고치지 않는다.
export type Hits = Partial<Record<Code, string[]>>;

const norm = (s: string) => s.replace(/\s+/g, "").toLowerCase();

/** 화이트리스트(키워드/패턴) 매칭. 형태소 분석 없는 단순 부분 문자열 비교. */
export function keywordDetect(text: string): Hits {
  const flat = norm(text);
  const hits: Hits = {};
  const add = (code: Code, hit: string) => (hits[code] ??= []).push(hit);

  for (const [code, groups] of Object.entries(KEYWORDS) as [Code, Record<string, string[]>][]) {
    for (const words of Object.values(groups)) {
      for (const w of words) if (flat.includes(norm(w))) add(code, w);
    }
  }
  for (const { group, re } of PRV_PATTERNS) {
    const m = text.match(re);
    if (m) add("PRV", `${group}:${m[0]}`);
  }
  // MUL 파생: 학대 5종 중 2개 이상
  if (ABUSE_CODES.filter((c) => hits[c]?.length).length >= 2) add("MUL", "derived");
  return hits;
}

export const codesOf = (h: Hits): Code[] =>
  (Object.keys(h) as Code[]).filter((c) => h[c]?.length);
