import { BASE_LEVEL } from "./categories";
import {
  GUARDIANS, GUARDIAN_BONUS, PEERS, RULE_CODES, scoreSentence, type Hit,
} from "./scorer";
import { splitSentences, type Sentence } from "./sentences";
import { ABUSE_CODES } from "./taxonomy";
import type { Candidate, Code, Evidence, Flag } from "./types";

/**
 * 감지 엔진 v1 — 순수 TypeScript 규칙 엔진. 외부 호출·라이브러리 없음. 브라우저 안에서만 동작한다.
 *
 *  1. 문장 나누기 + 원문 위치 보존 (sentences.ts)
 *  2. 정규화 / strong(+3)·weak(+1) 사전 / 제외어 (rules.ts, scorer.ts)
 *  3. 주체어: 보호자 → 학대 계열 +2 / 또래만 → BUL 로 이동 / 둘 다 없으면 UNKNOWN_ACTOR
 *  4. 코드 점수 = 문장 점수의 최댓값. 3 이상 candidate, 1~2 reference
 *  5. CRI 는 strong 단서가 하나라도 있으면 candidate (부정문이어도 노출, 절대 버리지 않음)
 *  6. 플래그 NEGATED / PAST, 등급 조정, MUL 파생, PRV·PRF
 */

interface Acc {
  score: number;
  strong: boolean;
  negated: boolean;
  past: boolean;
  unknownActor: boolean;
  evidence: Evidence[];
}

function addHit(acc: Partial<Record<Code, Acc>>, code: Code, hit: Hit, s: Sentence) {
  const cur = (acc[code] ??= { score: 0, strong: false, negated: false, past: false, unknownActor: false, evidence: [] });
  cur.score = Math.max(cur.score, hit.score); // 코드 점수 = 문장 점수의 최댓값
  cur.strong ||= hit.strong;
  cur.negated ||= hit.negated;
  cur.past ||= hit.past;
  cur.unknownActor ||= hit.unknownActor;
  if (!cur.evidence.some((e) => e.start === s.start && e.end === s.end)) {
    cur.evidence.push({ start: s.start, end: s.end, text: s.text });
  }
}

/** 한 문장의 코드별 결과에 주체어 규칙을 적용한다 (보호자 / 또래 / 불명) */
function applyActor(hits: Partial<Record<Code, Hit>>, norm: string) {
  const hasGuardian = GUARDIANS.some((w) => norm.includes(w));
  const hasPeer = PEERS.some((w) => norm.includes(w));

  for (const code of ABUSE_CODES) {
    const h = hits[code];
    if (!h) continue;
    if (hasGuardian) {
      h.score += GUARDIAN_BONUS;
    } else if (hasPeer) {
      // 또래만 있고 보호자 말이 없으면 학대 계열이 아니라 BUL 에 점수를 준다
      const bul = hits.BUL;
      hits.BUL = bul
        ? {
            score: bul.score + h.score,
            strong: bul.strong || h.strong,
            negated: bul.negated || h.negated,
            past: bul.past || h.past,
            unknownActor: false,
          }
        : { ...h, unknownActor: false };
      delete hits[code];
    } else {
      h.unknownActor = true;
    }
  }
}

function build(code: Code, kind: Candidate["kind"], a: Acc): Candidate {
  const flags: Flag[] = [];
  if (a.negated) flags.push("NEGATED");
  if (a.past) flags.push("PAST");
  if (a.unknownActor) flags.push("UNKNOWN_ACTOR");

  let level: number = BASE_LEVEL[code];
  // CRI 는 안전을 위해 등급을 낮추지 않는다. PRV·PRF 는 항상 0.
  if (level > 0 && code !== "CRI") {
    if (!a.strong) level -= 1; // weak 단서만 걸린 코드
    if (a.past) level -= 1;    // 과거 이야기
    level = Math.max(1, level);
  }
  return {
    code,
    kind,
    level: level as Candidate["level"],
    score: a.score,
    flags,
    evidence: [...a.evidence].sort((x, y) => x.start - y.start),
  };
}

export function detect(note: string): Candidate[] {
  if (!note || !note.trim()) return [];
  const acc: Partial<Record<Code, Acc>> = {};

  for (const sentence of splitSentences(note)) {
    const hits: Partial<Record<Code, Hit>> = {};
    for (const code of RULE_CODES) {
      const h = scoreSentence(code, sentence);
      if (h) hits[code] = h;
    }
    applyActor(hits, sentence.norm);
    for (const [code, h] of Object.entries(hits) as [Code, Hit][]) addHit(acc, code, h, sentence);
  }

  const result: Candidate[] = [];
  for (const [code, a] of Object.entries(acc) as [Code, Acc][]) {
    // CRI 예외: strong 단서가 하나라도 있으면 점수와 무관하게 candidate (부정문이어도 노출)
    const kind: Candidate["kind"] = a.score >= 3 || (code === "CRI" && a.strong) ? "candidate" : "reference";
    result.push(build(code, kind, a));
  }

  // MUL 파생: 학대 5종 중 2개 이상이 candidate
  const abuse = result.filter((c) => ABUSE_CODES.includes(c.code) && c.kind === "candidate");
  if (abuse.length >= 2) {
    const evidence: Evidence[] = [];
    for (const c of abuse) {
      for (const e of c.evidence) {
        if (!evidence.some((x) => x.start === e.start && x.end === e.end)) evidence.push(e);
      }
    }
    result.push({
      code: "MUL",
      kind: "candidate",
      level: BASE_LEVEL.MUL,
      score: abuse.reduce((s, c) => s + c.score, 0),
      flags: [],
      evidence: evidence.sort((x, y) => x.start - y.start),
    });
  }

  // 정렬: level 높은 순 → score 높은 순
  return result.sort((x, y) => y.level - x.level || y.score - x.score);
}
