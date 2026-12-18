import { GUARDIAN_WORDS, NEGATION_WORDS, PAST_WORDS, PEER_WORDS, RULES } from "./rules";
import { normalize, type Sentence } from "./sentences";
import { PRV_PATTERNS } from "./taxonomy";
import type { Code } from "./types";

/** 한 문장에서 한 코드가 얻은 결과 */
export interface Hit {
  score: number;
  strong: boolean;   // strong 단서가 하나라도 있는가
  negated: boolean;  // 단서 뒤 8글자 안에 부정어 → 플래그만 붙인다 (버리지 않는다)
  past: boolean;
  unknownActor: boolean;
}

export const STRONG_POINT = 3;
export const WEAK_POINT = 1;
export const GUARDIAN_BONUS = 2;
const NEGATION_WINDOW = 8;

const prep = (words: string[]) => [...new Set(words.map(normalize).filter((w) => w.length > 0))];

interface PreparedRule { strong: string[]; weak: string[]; exclude: string[] }

const PREPARED: Partial<Record<Code, PreparedRule>> = {};
for (const [code, rule] of Object.entries(RULES) as [Code, PreparedRule][]) {
  PREPARED[code] = { strong: prep(rule.strong), weak: prep(rule.weak), exclude: prep(rule.exclude) };
}

export const RULE_CODES = Object.keys(RULES) as Code[];
export const GUARDIANS = prep(GUARDIAN_WORDS);
export const PEERS = prep(PEER_WORDS);
const PASTS = prep(PAST_WORDS);
const NEGATIONS = prep(NEGATION_WORDS);

/** 단서(word) 뒤 8글자 안에 부정어가 있는가 */
function isNegated(norm: string, word: string): boolean {
  let from = 0;
  for (;;) {
    const idx = norm.indexOf(word, from);
    if (idx < 0) return false;
    const after = norm.slice(idx + word.length, idx + word.length + NEGATION_WINDOW);
    if (NEGATIONS.some((n) => after.includes(n))) return true;
    from = idx + 1;
  }
}

/**
 * 한 문장에서 한 코드의 점수를 구한다. 단서가 없으면 null.
 * 제외어(exclude)가 있으면 그 문장의 해당 코드 단서는 무효. 단, CRI 는 절대 무효화하지 않는다.
 */
export function scoreSentence(code: Code, sentence: Sentence): Hit | null {
  const rule = PREPARED[code];
  if (!rule) return null;
  const { norm } = sentence;

  if (code !== "CRI" && rule.exclude.some((x) => norm.includes(x))) return null;

  const strongHits = rule.strong.filter((w) => norm.includes(w));
  const weakHits = rule.weak.filter((w) => norm.includes(w) && !strongHits.some((s) => s.includes(w)));
  let score = strongHits.length * STRONG_POINT + weakHits.length * WEAK_POINT;
  let strong = strongHits.length > 0;

  if (code === "PRV") {
    // PRV 는 정규식 패턴도 함께 본다 (공백 제거 전 원문 문장에 적용)
    const matched = PRV_PATTERNS.filter((p) => p.re.test(sentence.text)).length;
    if (matched > 0) {
      score += matched * STRONG_POINT;
      strong = true;
    }
  }
  if (score <= 0) return null;

  const negated = [...strongHits, ...weakHits].some((w) => isNegated(norm, w));
  const past = PASTS.some((p) => norm.includes(p));
  return { score, strong, negated, past, unknownActor: false };
}
