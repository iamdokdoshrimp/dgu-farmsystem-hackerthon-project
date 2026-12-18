import { normalize, sameParagraph, splitSentences } from "./sentences";
import type { Candidate, Evidence } from "../../detect/types";

const DISCLOSURE = /(?:사실|일|상황|피해|접촉|경험|이를|그것을).{0,12}(?:알렸|말했|전했|털어놨)/u;
const DISMISSAL = /대수롭지않게(?:여기|넘기)|별일아니|별거아니|그냥참으라|참으라고했|묻어두라|예민하다고했/u;
const REACTION = /악몽(?:을)?(?:자주|계속|반복해서)?꾸|(?:작은소리에도|쉽게|자주)놀라|눈물을?(?:보였|흘렸|흘리)|(?:자신|자기|내)(?:의)?잘못|어울리지못|혼자시간을보내/u;
const OTHER_CONTEXT = /공포영화|공포게임|기뻐서눈물|웃다가눈물|기쁨의눈물/u;

export function dismissesDisclosure(text: string): boolean {
  return DISCLOSURE.test(text) && DISMISSAL.test(text);
}

export function findSupportingContext(note: string, detected: Candidate[]): Evidence[] {
  const sentences = splitSentences(note);
  const evidenceStarts = new Set(detected.flatMap(({ evidence }) => evidence.map(({ start }) => start)));
  const anchorStarts = new Set(detected
    .filter(({ code, kind }) => kind === "candidate" && code !== "MUL" && code !== "PRV" && code !== "PRF")
    .flatMap(({ evidence }) => evidence.map(({ start }) => start)));

  return sentences.filter((sentence, index) => {
    if (evidenceStarts.has(sentence.start)) return false;
    const text = normalize(sentence.text);
    if (!REACTION.test(text) || OTHER_CONTEXT.test(text)) return false;

    return sentences.slice(Math.max(0, index - 2), index + 3)
      .some((nearby) => anchorStarts.has(nearby.start) && sameParagraph(note, nearby, sentence));
  });
}
