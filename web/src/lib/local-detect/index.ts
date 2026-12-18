import { BASE_LEVEL } from "../../detect/categories";
import type { Candidate, Code, Evidence, Flag } from "../../detect/types";
import { dismissesDisclosure } from "./context";
import { PRIVACY_PATTERNS, RULES, type RuleCode } from "./rules";
import { normalize, sameParagraph, splitSentences } from "./sentences";

const ABUSE_CODES = new Set<Code>(["PHY", "EMO", "SEX", "NEG", "ABD"]);
const PEER_ACTION_CODES = new Set<Code>(["PHY", "EMO", "SEX"]);
const GUARDIAN = /엄마|아빠|어머니|아버지|부모|보호자|할머니|할아버지|삼촌|이모|고모|친척|양육자/u;
const PEER = /친구|선배|후배|같은반|반아이|동급생|또래|학우/u;
const TIME_REFERENCE = /(과거|이전에는|예전|작년|재작년|어릴|그때|지난(?:해|달|주))|현재|지금|오늘|요즘|최근/gu;
const DENIAL = /^(?:(?:을|를)?(?:다는|단|는|은|한|할|하고싶은)?(?:생각|마음|의도|충동|말|사실|경험|적)(?:은|는|이|가|을|를|도)?|(?:지는|진|지|은|는|이|가))?(?:전혀|별로|한번도)?(?:없|않|아니|안했|안한다)/u;
const CANDIDATE_SCORE = 3;
const RULE_CODES = Object.keys(RULES) as RuleCode[];

type Hit = { evidence: Evidence; score: number; strong: boolean; flags: Flag[]; pastOnly: boolean };
type Cue = (typeof RULES)[RuleCode]["strong"][number];

function matchCues(text: string, cue: Cue, guardian: boolean): RegExpExecArray[] {
  if (cue.requiresGuardian && !guardian) return [];
  return Array.from(text.matchAll(new RegExp(cue.pattern.source, "gu"))).filter((match) => {
    const start = match.index;
    const vicinity = text.slice(Math.max(0, start - 14), start + match[0].length + 7);
    return !cue.exclude?.test(vicinity);
  });
}

function addHit(results: Map<Code, Hit[]>, code: Code, hit: Hit) {
  const hits = results.get(code) ?? [];
  const previous = hits.at(-1);
  if (previous?.evidence.start === hit.evidence.start) {
    previous.score = Math.max(previous.score, hit.score);
    previous.strong ||= hit.strong;
    previous.pastOnly &&= hit.pastOnly;
    previous.flags = [...new Set([...previous.flags, ...hit.flags])];
    return;
  }
  hits.push(hit);
  results.set(code, hits);
}

function collectCandidates(results: Map<Code, Hit[]>): Candidate[] {
  const candidates: Candidate[] = [];

  for (const [code, hits] of results) {
    const score = hits.reduce((highest, hit) => Math.max(highest, hit.score), 0);
    const strong = hits.some((hit) => hit.strong);
    const pastOnly = hits.every((hit) => hit.pastOnly);
    const base = BASE_LEVEL[code];
    const level = (base === 0 ? 0 : Math.max(1, base - Number(pastOnly) - Number(!strong))) as Candidate["level"];
    candidates.push({
      code,
      kind: score >= CANDIDATE_SCORE ? "candidate" : "reference",
      level,
      score,
      flags: [...new Set(hits.flatMap((hit) => hit.flags))],
      evidence: hits.map((hit) => hit.evidence),
    });
  }

  const abuse = candidates.filter(({ code, kind }) => ABUSE_CODES.has(code) && kind === "candidate");
  if (abuse.length >= 2) {
    const evidence = new Map(abuse.flatMap((candidate) => candidate.evidence.map((range) => [range.start, range] as const)));
    candidates.push({
      code: "MUL",
      kind: "candidate",
      level: BASE_LEVEL.MUL,
      score: Math.max(...abuse.map(({ score }) => score)),
      flags: [...new Set(abuse.flatMap(({ flags }) => flags))],
      evidence: [...evidence.values()].sort((first, second) => first.start - second.start),
    });
  }

  return candidates.sort((first, second) => second.level - first.level || second.score - first.score);
}

export function detect(note: string): Candidate[] {
  const results = new Map<Code, Hit[]>();
  const sentences = splitSentences(note);
  const abuseStarts = new Set<number>();

  for (const [index, evidence] of sentences.entries()) {
    const text = normalize(evidence.text);
    const guardian = GUARDIAN.test(text);
    const peer = PEER.test(text);
    const times = Array.from(text.matchAll(TIME_REFERENCE));

    if (PRIVACY_PATTERNS.some((pattern) => pattern.test(evidence.text))) {
      addHit(results, "PRV", { evidence, score: CANDIDATE_SCORE, strong: true, flags: [], pastOnly: false });
    }

    for (const code of RULE_CODES) {
      const rule = RULES[code];
      const strong = rule.strong.map((cue) => matchCues(text, cue, guardian)).filter((matches) => matches.length > 0);
      const weak = rule.weak.map((cue) => matchCues(text, cue, guardian)).filter((matches) => matches.length > 0);
      if (strong.length === 0 && weak.length === 0) continue;

      const abuse = ABUSE_CODES.has(code);
      const rerouteToPeer = peer && !guardian && PEER_ACTION_CODES.has(code);
      const resultCode = rerouteToPeer ? "BUL" : code;
      const actorBonus = (abuse && guardian) || (code === "BUL" && peer) ? 2 : 0;
      const flags: Flag[] = [];
      const mentions = [...strong, ...weak].flat().map((match) => {
        const end = match.index + match[0].length;
        const following = text.slice(end, end + 30);
        const time = times.findLast((marker) => marker.index <= match.index);
        return { denied: DENIAL.test(following), past: Boolean(time?.[1]) };
      });
      const past = mentions.some((mention) => mention.past);
      if (mentions.some((mention) => mention.denied)) flags.push("NEGATED");
      if (past) flags.push("PAST");
      if (abuse && !guardian && !rerouteToPeer) flags.push("UNKNOWN_ACTOR");

      const score = strong.length * CANDIDATE_SCORE + weak.length + actorBonus;
      if (abuse && !rerouteToPeer && score >= CANDIDATE_SCORE && mentions.some((mention) => !mention.denied)) {
        abuseStarts.add(evidence.start);
      }
      addHit(results, resultCode, {
        evidence,
        score,
        strong: strong.length > 0,
        flags,
        pastOnly: past && mentions.every((mention) => mention.past || mention.denied),
      });
    }

    if (guardian && dismissesDisclosure(text) && sentences.slice(Math.max(0, index - 2), index + 1)
      .some((nearby) => abuseStarts.has(nearby.start) && sameParagraph(note, nearby, evidence))) {
      addHit(results, "EMO", { evidence, score: CANDIDATE_SCORE, strong: true, flags: [], pastOnly: false });
    }
  }

  return collectCandidates(results);
}
