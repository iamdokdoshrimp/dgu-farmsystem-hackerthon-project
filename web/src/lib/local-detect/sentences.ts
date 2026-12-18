import type { Evidence } from "../../detect/types";

export function splitSentences(note: string): Evidence[] {
  const sentences: Evidence[] = [];
  let cursor = 0;

  // 숫자나 영문 사이의 점은 소수와 이메일 주소 등에 속할 수 있다.
  const separators = /[!?。！？…]+|(?<![A-Za-z0-9])\.+|\.+(?![A-Za-z0-9])|\r\n?|\n/gu;
  function addSentence(end: number) {
    const raw = note.slice(cursor, end);
    const text = raw.trim();
    if (!/[\p{L}\p{N}]/u.test(text)) return;
    const start = cursor + raw.length - raw.trimStart().length;
    sentences.push({ start, end: start + text.length, text });
  }

  for (const boundary of note.matchAll(separators)) {
    const end = boundary.index + boundary[0].length;
    addSentence(end);
    cursor = end;
  }
  addSentence(note.length);
  return sentences;
}

export function normalize(text: string): string {
  return text.normalize("NFKC").toLowerCase()
    .replace(/[^\p{L}\p{N}]/gu, "")
    .replace(/([\p{L}])\1{2,}/gu, "$1");
}

export function sameParagraph(note: string, first: Evidence, second: Evidence): boolean {
  const [earlier, later] = first.start <= second.start ? [first, second] : [second, first];
  return !/\n[^\S\n]*\n/u.test(note.slice(earlier.end, later.start).replace(/\r\n?/gu, "\n"));
}
