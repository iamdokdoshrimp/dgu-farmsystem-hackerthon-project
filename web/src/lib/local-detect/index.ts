import { BASE_LEVEL } from "../../detect/categories";
import type { Candidate, Code, Evidence, Flag } from "../../detect/types";
import { dismissesDisclosure } from "./context";
import { GUARDIAN, mentionContext, sentenceContext } from "./mentions";
import { ALONE_FOR_DAYS, DEPARTED_AND_ALONE, LEFT_HOME, ORDINARY_DEPARTURE, PRIVACY_PATTERNS, RULES, type RuleCode } from "./rules";
import { sameParagraph, splitSentences } from "./sentences";
import { addMultiFromTerms, matchTerms } from "./terms";

const ABUSE_CODES = new Set<Code>(["PHY", "EMO", "SEX", "NEG", "ABD"]);
const PEER_ACTION_CODES = new Set<Code>(["PHY", "EMO", "SEX"]);
const CANDIDATE_SCORE = 3;
const RULE_CODES = Object.keys(RULES) as RuleCode[];

type Hit = { evidence: Evidence; score: number; strong: boolean; flags: Flag[]; pastOnly: boolean; countsForMulti?: boolean };
type Cue = (typeof RULES)[RuleCode]["strong"][number];
type Mention = ReturnType<typeof mentionContext> & { cue: Cue; points: number };
type Hits = Map<Code, Map<number, Hit>>;

function matchCues({ text, scopes }: ReturnType<typeof sentenceContext>, cue: Cue): RegExpExecArray[] {
  return Array.from(text.matchAll(new RegExp(cue.pattern.source, "gu"))).filter((match) => {
    if (!cue.exclude) return true;
    const start = match.index;
    const end = start + match[0].length;
    const lowerBound = scopes.find((scope) => start < scope.end)?.start ?? 0;
    const upperBound = scopes.find((scope) => end <= scope.end)?.end ?? text.length;
    return !cue.exclude.test(text.slice(Math.max(lowerBound, start - 14), Math.min(upperBound, end + 12)));
  });
}

function addHit(results: Hits, code: Code, hit: Hit) {
  const hits = results.get(code) ?? new Map<number, Hit>();
  const previous = hits.get(hit.evidence.start);
  if (previous) {
    previous.score = Math.max(previous.score, hit.score);
    previous.strong ||= hit.strong;
    previous.pastOnly &&= hit.pastOnly;
    previous.countsForMulti ||= hit.countsForMulti;
    previous.flags = [...new Set([...previous.flags, ...hit.flags])];
    return;
  }
  hits.set(hit.evidence.start, hit);
  results.set(code, hits);
}

function mentionScore(code: Code, mentions: Mention[]): number {
  const cues = new Map(mentions.map(({ cue, points }) => [cue, points]));
  const actorBonus = mentions.some(({ cue, role }) => cue.actorBonus !== false &&
    ((ABUSE_CODES.has(code) && role === "guardian") || (code === "BUL" && role === "peer"))) ? 2 : 0;
  return [...cues.values()].reduce((score, points) => score + points, actorBonus);
}

function affirmativeContext(context: ReturnType<typeof sentenceContext>, phrase: RegExp, voice?: "active") {
  const match = phrase.exec(context.text);
  if (!match) return;
  const mention = mentionContext(context, match.index, match.index + match[0].length, voice);
  return !mention.denied && !mention.thirdParty ? mention : undefined;
}

function collectCandidates(results: Hits): Candidate[] {
  const candidates: Candidate[] = [];
  const multiSources: Hit[][] = [];

  for (const [code, byPosition] of results) {
    const hits = [...byPosition.values()].sort((first, second) => first.evidence.start - second.evidence.start);
    const score = hits.reduce((highest, hit) => Math.max(highest, hit.score), 0);
    const strong = hits.some((hit) => hit.strong);
    const pastOnly = hits.every((hit) => hit.pastOnly);
    const base = BASE_LEVEL[code];
    const level = (base === 0 ? 0 : Math.max(1, base - Number(pastOnly) - Number(!strong))) as Candidate["level"];
    const candidate: Candidate = {
      code,
      kind: score >= CANDIDATE_SCORE ? "candidate" : "reference",
      level,
      score,
      flags: [...new Set(hits.flatMap((hit) => hit.flags))],
      evidence: hits.map((hit) => hit.evidence),
    };
    candidates.push(candidate);
    const qualifying = hits.filter((hit) => hit.countsForMulti);
    if (ABUSE_CODES.has(code) && candidate.kind === "candidate" && qualifying.length) {
      multiSources.push(qualifying);
    }
  }

  if (multiSources.length >= 2) {
    const hits = multiSources.flat();
    const evidence = new Map(hits.map(({ evidence }) => [evidence.start, evidence] as const));
    candidates.push({
      code: "MUL",
      kind: "candidate",
      level: BASE_LEVEL.MUL,
      score: hits.reduce((highest, hit) => Math.max(highest, hit.score), 0),
      flags: [...new Set(hits.flatMap(({ flags }) => flags))],
      evidence: [...evidence.values()].sort((first, second) => first.start - second.start),
    });
  }

  return candidates.sort((first, second) => second.level - first.level || second.score - first.score);
}

export function detect(note: string): Candidate[] {
  const results: Hits = new Map();
  const sentences = splitSentences(note);
  const contexts = sentences.map(({ text }) => sentenceContext(text));
  const abuseStarts = new Set<number>();
  const multiAux: Evidence[] = []; // "복합 학대"를 직접 적은 문장
  let multiAuxDenied = true;

  for (const [index, evidence] of sentences.entries()) {
    const context = contexts[index];
    const { text } = context;
    const guardian = GUARDIAN.test(text);
    const byCode = new Map<Code, Mention[]>();

    if (PRIVACY_PATTERNS.some((pattern) => pattern.test(evidence.text))) {
      addHit(results, "PRV", { evidence, score: CANDIDATE_SCORE, strong: true, flags: [], pastOnly: false });
    }

    for (const code of RULE_CODES) {
      const rule = RULES[code];
      for (const [cues, points] of [[rule.strong, CANDIDATE_SCORE], [rule.weak, 1]] as const) {
        for (const cue of cues) {
          for (const match of matchCues(context, cue)) {
            const mention = mentionContext(context, match.index, match.index + match[0].length, cue.voice);
            if (code === "ABD") mention.role ??= mention.associate;
            if (code === "CRI" && mention.subject && mention.subject !== "child") mention.thirdParty = true;
            const resultCode = PEER_ACTION_CODES.has(code) && mention.role === "peer" && !mention.thirdParty ? "BUL" : code;
            const existing = byCode.get(resultCode) ?? [];
            existing.push({ ...mention, cue, points });
            byCode.set(resultCode, existing);
          }
        }
      }
    }

    for (const [code, mentions] of byCode) {
      const personal = mentions.filter((mention) => !mention.thirdParty);
      const scoreable = code === "CRI" || !personal.length ? mentions : personal;
      const rawScore = mentionScore(code, scoreable);
      const score = personal.length || code === "CRI" ? rawScore : Math.min(2, rawScore);
      const affirmative = personal.filter((mention) => !mention.denied);
      const countsForMulti = ABUSE_CODES.has(code) && mentionScore(code, affirmative) >= CANDIDATE_SCORE;
      const flags: Flag[] = [];
      const past = mentions.some((mention) => mention.past);
      if (mentions.some((mention) => mention.denied)) flags.push("NEGATED");
      if (past) flags.push("PAST");
      if (mentions.some(({ thirdParty, role }) => thirdParty || (ABUSE_CODES.has(code) && (!role || role === "child")))) {
        flags.push("UNKNOWN_ACTOR");
      }

      if (countsForMulti) abuseStarts.add(evidence.start);
      addHit(results, code, {
        evidence,
        score,
        strong: scoreable.some(({ points }) => points >= CANDIDATE_SCORE),
        flags,
        pastOnly: past && (personal.length ? personal : mentions).every((mention) => mention.past || mention.denied),
        countsForMulti,
      });
    }

    // 분류표의 임상 용어(taxonomy.ts)
    const terms = matchTerms(evidence.text);
    for (const hit of terms.hits) {
      if (hit.countsForMulti) abuseStarts.add(evidence.start);
      addHit(results, hit.code, { evidence, score: hit.score, strong: hit.strong, flags: hit.flags, pastOnly: hit.pastOnly, countsForMulti: hit.countsForMulti });
    }
    if (terms.multiAux) {
      multiAux.push(evidence);
      multiAuxDenied &&= terms.multiAux.denied;
    }

    const previous = sentences[index - 1];
    const prior = contexts[index - 1];
    const nearbyDeparture = previous && sameParagraph(note, previous, evidence) && !ORDINARY_DEPARTURE.test(prior.text)
      ? affirmativeContext(prior, LEFT_HOME, "active") : undefined;
    const sameSentence = affirmativeContext(context, DEPARTED_AND_ALONE, "active");
    const adjacent = nearbyDeparture?.role === "guardian" ? affirmativeContext(context, ALONE_FOR_DAYS) : undefined;
    if ((sameSentence?.role === "guardian" || adjacent) && !ORDINARY_DEPARTURE.test(text)) {
      const pastOnly = sameSentence?.role === "guardian" ? sameSentence.past : Boolean(adjacent?.past || nearbyDeparture?.past);
      const details = { score: CANDIDATE_SCORE, strong: true, flags: pastOnly ? ["PAST" as const] : [], pastOnly, countsForMulti: true };
      addHit(results, "ABD", { ...details, evidence });
      if (adjacent) addHit(results, "ABD", { ...details, evidence: previous });
      abuseStarts.add(evidence.start);
    }

    if (guardian && dismissesDisclosure(text) && sentences.slice(Math.max(0, index - 2), index + 1)
      .some((nearby) => abuseStarts.has(nearby.start) && sameParagraph(note, nearby, evidence))) {
      addHit(results, "EMO", { evidence, score: CANDIDATE_SCORE, strong: true, flags: [], pastOnly: false, countsForMulti: true });
    }
  }

  return addMultiFromTerms(collectCandidates(results), multiAux, multiAuxDenied, BASE_LEVEL.MUL);
}
