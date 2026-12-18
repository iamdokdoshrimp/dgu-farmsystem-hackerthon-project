import type { Candidate } from "../../detect/types";

/**
 * 서버(Firestore)에 올리는 감지 후보에서 일지 원문 조각(근거 문장)을 모두 뺀다.
 * 근거 문장(evidence.text)은 상담 원문의 일부이므로 서버에 저장하지 않는다.
 * (코드, 단계, 점수, 부정·과거 같은 표시만 남긴다)
 */
export function stripEvidence(detected: Candidate[]): Candidate[] {
  return detected.map(({ code, kind, level, score, flags }) => ({
    code,
    kind,
    level,
    score,
    flags: [...flags],
    evidence: [],
  }));
}
