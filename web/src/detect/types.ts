// 계약 D. 감지·API 타입 (원본). 이 파일은 바꾸지 않는다.
export type Code = "PHY"|"EMO"|"SEX"|"NEG"|"ABD"|"MUL"|"CRI"|"RSK"|"BUL"|"PRV"|"PRF";
export type Cat = "emergency"|"safety"|"mind"|"school"|"life";
export type Flag = "NEGATED"|"PAST"|"UNKNOWN_ACTOR";
export interface Evidence { start: number; end: number; text: string }   // 원문에서 문장의 위치
export interface Candidate { code: Code; kind: "candidate"|"reference"; level: 0|1|2|3; score: number; flags: Flag[]; evidence: Evidence[] }
export interface SessionDoc { id: string; clientId: string; note: string; createdAt: number; detected: Candidate[]; approved: {code: Code; level: number}[]; status: "pending"|"approved" }
export interface AlertDoc { id: string; clientId: string; createdAt: number; handled: boolean }
export interface CheckinDoc { id: string; clientId: string; mood: number; createdAt: number }
