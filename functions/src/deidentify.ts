/**
 * 외부 LLM 으로 보내기 전 비식별화.
 * - 정규식으로 전화번호/주민번호/이메일/학교명/주소 패턴을 마스킹
 * - 이미 알고 있는 이름(아동, 보호자 등)은 knownNames 로 받아서 치환
 * 완벽하지 않으므로 "최대한 줄이는" 용도. 실제 상담 내용 대신 더미 사용 원칙은 유지.
 */
export interface DeidOptions {
  knownNames?: string[];
}

const PATTERNS: Array<[RegExp, string]> = [
  [/\b\d{6}[-\s]?[1-4]\d{6}\b/g, "[주민번호]"],
  [/\b01[016789][-\s]?\d{3,4}[-\s]?\d{4}\b/g, "[전화번호]"],
  [/\b0\d{1,2}[-\s]?\d{3,4}[-\s]?\d{4}\b/g, "[전화번호]"],
  [/[\w.+-]+@[\w-]+\.[\w.-]+/g, "[이메일]"],
  [/[가-힣A-Za-z0-9]{1,12}(초등학교|중학교|고등학교)/g, "[학교]"],
  [/[가-힣]{1,6}(시|도)\s?[가-힣]{1,6}(구|군)(\s?[가-힣0-9]{1,8}(동|읍|면|로|길))?/g, "[주소]"],
];

export function deidentify(text: string, opts: DeidOptions = {}): string {
  let out = text;
  // 긴 이름부터 치환해서 부분 겹침 방지
  const names = [...(opts.knownNames ?? [])]
    .filter((n) => n.trim().length > 0)
    .sort((a, b) => b.length - a.length);
  for (const name of names) {
    out = out.split(name).join("[이름]");
  }
  for (const [re, label] of PATTERNS) out = out.replace(re, label);
  return out;
}
