import type { Cat, Code } from "./types";

// 계약 B. 내부 코드 → 앱 카테고리 (null 이면 앱으로 보내지 않는다)
export const APP_CATEGORY: Record<Code, Cat | null> = {
  CRI: "emergency",
  PHY: "safety",
  SEX: "safety",
  ABD: "safety",
  MUL: "safety",
  RSK: "safety",
  EMO: "mind",
  NEG: "life",
  BUL: "school",
  PRV: null,
  PRF: null,
};

// 계약 B. 기본 등급
export const BASE_LEVEL: Record<Code, 0 | 1 | 2 | 3> = {
  CRI: 3,
  PHY: 3,
  SEX: 3,
  ABD: 3,
  MUL: 3,
  RSK: 2,
  EMO: 2,
  NEG: 2,
  BUL: 1,
  PRV: 0,
  PRF: 0,
};

// 계약 A. 앱에 보이는 문구
export const CAT_LABEL: Record<Cat, string> = {
  emergency: "지금 이야기할 수 있는 곳",
  safety: "안전을 지켜주는 곳",
  mind: "마음 돌봄",
  school: "학교 생활 도움",
  life: "생활 지원",
};

// 상담사 화면용 한글 이름
export const CODE_LABEL: Record<Code, string> = {
  PHY: "신체학대",
  EMO: "정서학대",
  SEX: "성학대",
  NEG: "방임",
  ABD: "유기",
  MUL: "중복학대",
  CRI: "위기(자살·자해)",
  RSK: "위험 행동",
  BUL: "학교폭력·외부 위협",
  PRV: "개인정보",
  PRF: "욕설·비속어",
};
