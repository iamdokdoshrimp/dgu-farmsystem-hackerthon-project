import { BASE_LEVEL } from "../../detect/categories";
import type { Code } from "../../detect/types";
import { detect } from "../local-detect";
import { normalize, splitSentences } from "../local-detect/sentences";

// "이전 기록과 달라진 점" 확인. 거짓말을 판정하지 않는다.
// 아동의 진술은 두려움·압박·기억의 혼란 등으로 달라질 수 있으므로, 상담사가 확인할 수 있게 두 기록을 나란히 보여주는 데서 끝난다.
// 외부 호출 없이 브라우저 안에서 계산하며, 결과는 저장하지 않는다(필요할 때 일지 원문으로 다시 계산한다).
//
// 방법: 일지를 문장 단위로 나눠 문장마다 감지 엔진을 돌린다. 후보가 부정 표시(NEGATED) 없이 나오면 "인정",
// 부정 표시와 함께 나오면 "부정"으로 본다. 같은 코드에 대해 이전 일지와 이번 일지의 입장이 달라졌는지 비교한다.

const SKIPPED = new Set<Code>(["PRV", "PRF", "MUL"]); // 개인정보·욕설은 진술 비교 대상이 아니고, 중복학대는 다른 코드에서 파생된다

export interface Statement { text: string; actors: string[] }
export interface Stance { affirmed: Statement[]; denied: Statement[] }
export type NoteStances = Map<Code, Stance>;
export interface HistoryNote { id: string; createdAt: number; note: string }

export type ChangeKind = "retraction" | "disclosure" | "actor" | "recant";
export interface Change {
  kind: ChangeKind;
  code: Code;
  previous: { id: string; createdAt: number; text: string };
  current: { id?: string; createdAt?: number; text: string };
  detail?: string;
}

export const CHANGE_LABEL: Record<ChangeKind, string> = {
  retraction: "이전에 이야기한 내용을 이번에는 부정했어요",
  disclosure: "이전에 부정했던 내용을 이번에 이야기했어요",
  actor: "이야기하는 대상이 달라졌어요",
  recant: "이전에 한 말을 취소하는 표현이 있어요",
};

// 이전 발언을 스스로 취소하는 표현("처음에 한 말은 거짓말이었다", "아무 일도 없었다" 등). 공백을 뺀 문장에서 찾는다.
// 감지 엔진이 놓치는 번복을 보완한다. 제3자의 거짓말("친구가 거짓말을 했다")과 섞이지 않도록 이 표현들로만 한정한다.
const RECANT = /(?:한|했던|전에한|처음에한|앞서한)말(?:은|이)?(?:모두|다|전부)?(?:거짓|사실이아니|틀렸|잘못)|(?:거짓말|지어낸|꾸며낸)(?:이었|이라고|였|한것)|(?:사실|내용|얘기|이야기)(?:은|이)?(?:아니|거짓)|아무(?:일|것)도(?:없었|아니)|그런일(?:은|이)?(?:없었|없다|없|아니)/u;

// 지목된 사람. 보호자 계열과 또래만 구분한다(교사 등은 알린 대상으로 자주 나오므로 제외).
const ACTORS: [RegExp, string][] = [
  [/엄마|어머니|어머님/u, "엄마"], [/아빠|아버지|아버님/u, "아빠"], [/할머니/u, "할머니"], [/할아버지/u, "할아버지"],
  [/삼촌/u, "삼촌"], [/이모/u, "이모"], [/고모/u, "고모"], [/계부/u, "계부"], [/계모/u, "계모"],
  [/친구|선배|후배|동급생|또래/u, "또래"],
];
const GENERIC_ACTOR = /부모|보호자|양육자|친척|어른|가족/u; // 누구인지 특정되지 않아 비교하지 않는다

function actorsOf(text: string): string[] {
  return ACTORS.filter(([pattern]) => pattern.test(text)).map(([, name]) => name);
}

const cache = new Map<string, NoteStances>();

/** 일지 한 편에서 코드별 인정/부정 문장을 뽑는다. */
export function extractStances(note: string): NoteStances {
  const cached = cache.get(note);
  if (cached) return cached;

  const stances: NoteStances = new Map();
  for (const { text } of splitSentences(note)) {
    for (const { code, kind, flags } of detect(text)) {
      if (SKIPPED.has(code) || kind !== "candidate") continue; // 약한 단서는 비교하지 않는다(오탐을 줄이기 위해)
      const stance = stances.get(code) ?? { affirmed: [], denied: [] };
      (flags.includes("NEGATED") ? stance.denied : stance.affirmed).push({ text, actors: actorsOf(text) });
      stances.set(code, stance);
    }
  }
  if (cache.size > 200) cache.clear();
  cache.set(note, stances);
  return stances;
}

const usable = (history: HistoryNote[]) =>
  history.filter(({ note }) => note.trim()).toSorted((a, b) => b.createdAt - a.createdAt); // 최신순

function actorChange(previous: Stance, current: Stance): string | undefined {
  const sentences = [...previous.affirmed, ...current.affirmed];
  if (sentences.some(({ text }) => GENERIC_ACTOR.test(text))) return;
  const before = new Set(previous.affirmed.flatMap(({ actors }) => actors));
  const after = new Set(current.affirmed.flatMap(({ actors }) => actors));
  if (!before.size || !after.size) return;
  // 한쪽이라도 겹치면(예: 아빠 → 아빠·엄마) 대상이 바뀐 것으로 보지 않는다
  if ([...before].some((actor) => after.has(actor))) return;
  return `${[...before].join("·")} → ${[...after].join("·")}`;
}

/** 이번 일지를 이전 일지들과 비교한다. history 에는 이번 일지보다 앞선 일지만 넣는다. */
export function compareWithHistory(currentNote: string, history: HistoryNote[]): Change[] {
  const current = extractStances(currentNote);
  const previous = usable(history).map((entry) => ({ entry, stances: extractStances(entry.note) }));
  const changes: Change[] = [];

  for (const [code, now] of current) {
    // 같은 코드에 대해 입장이 있었던 가장 최근 일지와 비교한다
    const found = previous.find(({ stances }) => stances.has(code));
    if (!found) continue;
    const before = found.stances.get(code)!;
    const { id, createdAt } = found.entry;

    if (before.affirmed.length && !now.affirmed.length && now.denied.length) {
      changes.push({ kind: "retraction", code, previous: { id, createdAt, text: before.affirmed[0].text }, current: { text: now.denied[0].text } });
    } else if (!before.affirmed.length && before.denied.length && now.affirmed.length) {
      changes.push({ kind: "disclosure", code, previous: { id, createdAt, text: before.denied[0].text }, current: { text: now.affirmed[0].text } });
    } else if (before.affirmed.length && now.affirmed.length) {
      const detail = actorChange(before, now);
      if (detail) {
        changes.push({ kind: "actor", code, detail, previous: { id, createdAt, text: before.affirmed[0].text }, current: { text: now.affirmed[0].text } });
      }
    }
  }

  // 감지 엔진이 부정으로 잡지 못해도, 이전 발언을 취소하는 표현이 있으면 알린다(이미 번복으로 잡힌 코드는 제외).
  const cancelling = splitSentences(currentNote).find(({ text }) => RECANT.test(normalize(text)));
  if (cancelling) {
    const found = previous.find(({ stances }) => [...stances.values()].some(({ affirmed }) => affirmed.length));
    const candidates = found && [...found.stances].filter(([code, { affirmed }]) => affirmed.length && !changes.some((change) => change.code === code));
    if (found && candidates?.length) {
      const [code, stance] = candidates.toSorted(([a], [b]) => BASE_LEVEL[b] - BASE_LEVEL[a])[0];
      const { id, createdAt } = found.entry;
      changes.push({ kind: "recant", code, detail: "어떤 내용을 가리키는지 확인이 필요해요", previous: { id, createdAt, text: stance.affirmed[0].text }, current: { text: cancelling.text } });
    }
  }
  return changes.toSorted((a, b) => BASE_LEVEL[b.code] - BASE_LEVEL[a.code]);
}

/** 저장된 모든 일지에서, 각 일지가 그 이전 일지들과 달라진 점을 모은다(최신순). */
export function allChanges(history: HistoryNote[]): Change[] {
  const ascending = usable(history).toReversed();
  return ascending.flatMap((entry, index) =>
    compareWithHistory(entry.note, ascending.slice(0, index)).map((change): Change => (
      { ...change, current: { ...change.current, id: entry.id, createdAt: entry.createdAt } }
    )),
  ).toSorted((a, b) => (b.current.createdAt ?? 0) - (a.current.createdAt ?? 0) || BASE_LEVEL[b.code] - BASE_LEVEL[a.code]);
}

export type Cell = "affirmed" | "denied" | "mixed" | null;
export interface Timeline { sessions: HistoryNote[]; rows: { code: Code; cells: Cell[] }[] }

/** 코드별로 일지마다 인정/부정이 어땠는지 시간순(오래된 것부터)으로 정리한다. */
export function stanceTimeline(history: HistoryNote[]): Timeline {
  const sessions = usable(history).toReversed();
  const all = sessions.map(({ note }) => extractStances(note));
  const codes = [...new Set(all.flatMap((stances) => [...stances.keys()]))]
    .toSorted((a, b) => BASE_LEVEL[b] - BASE_LEVEL[a]);
  const rows = codes.map((code) => ({
    code,
    cells: all.map((stances): Cell => {
      const stance = stances.get(code);
      if (!stance) return null;
      return stance.affirmed.length && stance.denied.length ? "mixed" : stance.affirmed.length ? "affirmed" : "denied";
    }),
  }));
  return { sessions, rows };
}
