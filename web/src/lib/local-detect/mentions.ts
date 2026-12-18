import { normalize } from "./sentences";

export const GUARDIAN = /엄마|아빠|어머니|아버지|부모|보호자|할머니|할아버지|삼촌|이모|고모|친척|양육자|계부|계모/u;
const PEER = /친구|선배|후배|동급생|또래|학우|같은반(?:아이)?|반아이|다른아이/u;
const OTHER = /교사|선생님|코치|낯선사람|모르는어른|옆집사람|형제|자매|동생|누나|언니|오빠/u;
const CHILD = /피상담자|아동|본인|자신|아이|나(?=를|에게|한테)/u;
const PERSON = new RegExp(`(${PEER.source}|${GUARDIAN.source}|${OTHER.source}|${CHILD.source})(?:들)?(에게서|한테서|께서|에게|한테|께|이랑|은|는|이|가|을|를|의|와|과)?`, "gu");
const SUBJECT = /^(?:이|가|은|는|께서)$/u;
const SOURCE = /^(?:에게(?:서)?|한테(?:서)?|께)$/u;
const OBJECT = /^(?:을|를)$/u;
const REPORT_OR_WITNESS = /^(?:알렸|알렸던|알리|말했|전했|얘기했|상담했|털어놨|들었|서있을때|옆에있|보는앞|보는가운데)/u;
const TIME_MARKERS = /(과거|이전에는|예전|작년|재작년|어릴|그때|지난(?:해|달|주)|(?:\d+|몇|한두|두세)(?:년|개월|달|주)전|초등학교입학전)|현재|지금|오늘|요즘|최근/gu;
const DENIAL = /^(?:(?:을|를|에대한)?(?:다고한|다는|단|는|은|한|할|하고싶은)?(?:생각|마음|의도|충동|말|사실|경험|계획|의향|적)(?:은|는|이|가|을|를|도)?|(?:지(?:는|도)?|진|건|은|는|이|가))?(?:전혀|별로|한번도)?(?:없|않|아니|안했|안한다|못했)/u;
const DENIAL_BEFORE = /(?:^|[은는이가을를도]|절대로?|한번도)(?:안|못)$/u;
const DOUBLE_NEGATIVE = /없(?:지(?:는|도)?않|다고는할수없)/u;

type Role = "guardian" | "peer" | "other" | "child";
type Person = { role: Role; marker: string; start: number; end: number };
type Scope = { start: number; end: number; people: Person[] };

export function sentenceContext(raw: string) {
  const scopes: Scope[] = [];
  let text = "";
  // 절마다 주체 범위를 남기되, 단서 매칭에는 이어 붙인 문장을 사용한다.
  for (const part of raw.split(/[,，;；]+|(?<=지만|으나|는데도|했으며|했고)\s+/u)) {
    const section = normalize(part);
    if (!section) continue;
    const start = text.length;
    text += section;
    const people = Array.from(section.matchAll(PERSON), (match): Person => {
      const [, person, marker = ""] = match;
      const role = GUARDIAN.test(person) ? "guardian" : PEER.test(person) ? "peer" : OTHER.test(person) ? "other" : "child";
      return { role, marker, start: start + match.index, end: start + match.index + match[0].length };
    });
    scopes.push({ start, end: text.length, people });
  }
  return { text, scopes, times: Array.from(text.matchAll(TIME_MARKERS)) };
}

export function mentionContext(context: ReturnType<typeof sentenceContext>, start: number, end: number,
  voice: "active" | "passive" | undefined) {
  const { text, scopes, times } = context;
  const scope = scopes.find((part) => start < part.end)!;
  const endScope = scopes.find((part) => end <= part.end) ?? scope;
  const actionStart = scope === endScope ? start : end;
  const before = endScope.people.filter((person) => person.end <= actionStart && actionStart - person.end <= 42);
  const subject = before.findLast((person) => SUBJECT.test(person.marker));
  const source = before.findLast((person) => SOURCE.test(person.marker) &&
    !REPORT_OR_WITNESS.test(text.slice(person.end, actionStart)));
  const object = before.findLast((person) => OBJECT.test(person.marker));
  const bystander = (person: Person) => REPORT_OR_WITNESS.test(text.slice(person.end, actionStart));
  const actorSubject = before.findLast((person) => SUBJECT.test(person.marker) && !bystander(person));
  let actor = source;
  if (voice === "active") actor = actorSubject;
  if (voice === undefined && actorSubject?.role !== "child") actor = actorSubject ?? source;
  const victim = voice === "passive" ? subject : object && object.start > (subject?.start ?? -1) ? object : undefined;
  const thirdParty = Boolean(victim && victim.role !== "child");
  const unmarked = voice === undefined ? before.findLast((person) => !person.marker && person.role !== "child") : undefined;
  const associate = before.findLast((person) => /^(?:와|과|이랑)$/u.test(person.marker));
  const suffix = text.slice(end, end + 32);
  const prefix = text.slice(Math.max(scope.start, start - 10), start);
  const denied = DENIAL_BEFORE.test(prefix) || (DENIAL.test(suffix) && !DOUBLE_NEGATIVE.test(suffix));
  const past = Boolean(times.findLast((marker) => marker.index <= start)?.[1]);

  return { role: actor?.role ?? unmarked?.role, associate: associate?.role, subject: subject?.role, denied, past, thirdParty };
}
