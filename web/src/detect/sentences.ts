export interface Sentence { start: number; end: number; text: string; norm: string }

/** 매칭용 정규화: 글자·숫자만 남기고(공백·특수문자 제거) 소문자로 */
export const normalize = (s: string): string => s.replace(/[^\p{L}\p{N}]/gu, "").toLowerCase();

/**
 * 문장 나누기: '.', '?', '!', 줄바꿈 기준. 각 문장의 원문 위치(start, end)를 보존한다.
 * 숫자 사이의 '.' (예: 3.5) 는 나누지 않는다.
 */
export function splitSentences(note: string): Sentence[] {
  const out: Sentence[] = [];
  let from = 0;

  const push = (rawStart: number, rawEnd: number) => {
    let s = rawStart;
    let e = rawEnd;
    while (s < e && /\s/.test(note[s])) s++;
    while (e > s && /\s/.test(note[e - 1])) e--;
    if (e > s) {
      const text = note.slice(s, e);
      out.push({ start: s, end: e, text, norm: normalize(text) });
    }
  };

  for (let i = 0; i < note.length; i++) {
    const ch = note[i];
    let boundary = ch === "?" || ch === "!" || ch === "\n" || ch === "\r";
    if (ch === ".") {
      const prevDigit = i > 0 && /\d/.test(note[i - 1]);
      const nextDigit = i + 1 < note.length && /\d/.test(note[i + 1]);
      boundary = !(prevDigit && nextDigit);
    }
    if (boundary) {
      push(from, i);
      from = i + 1;
    }
  }
  push(from, note.length);
  return out;
}
