// 피상담자(클라이언트) 관련 공용 값과 날짜 계산. Firebase 에 의존하지 않는다.
export interface ClientDoc { id: string; alias: string; createdAt: number; appLinked: boolean }

/** 앱과 연결된 데모 아동. clients 컬렉션에 없어도 항상 목록에 있다(앱이 이 ID 로 고정돼 있다). */
export const DEMO_CLIENT: ClientDoc = { id: "demo-child-01", alias: "데모 아동", createdAt: 0, appLinked: true };

/** 상담 간격이 이 일수 이상 벌어지면 목록에서 눈에 띄게 표시한다. */
export const LONG_GAP_DAYS = 14;

const kst = new Intl.DateTimeFormat("en-CA", { timeZone: "Asia/Seoul", year: "numeric", month: "2-digit", day: "2-digit" });

/** 밀리초 → 한국 시간 기준 YYYY-MM-DD */
export const kstDate = (ms: number): string => kst.format(ms);

/** 일지가 속한 "상담한 날". 직접 적은 날짜가 없으면 저장한 날을 쓴다. */
export const counselDateOf = ({ counselDate, createdAt }: { counselDate?: string; createdAt: number }): string =>
  counselDate && /^\d{4}-\d{2}-\d{2}$/.test(counselDate) ? counselDate : kstDate(createdAt);

const dayNumber = (date: string): number => {
  const [y, m, d] = date.split("-").map(Number);
  return Math.floor(Date.UTC(y, m - 1, d) / 86_400_000);
};

/** from 날짜가 to 날짜보다 며칠 전인지(오늘이면 0, 미래면 음수). */
export const daysBetween = (from: string, to: string): number => dayNumber(to) - dayNumber(from);

/** 가장 최근 상담한 날(YYYY-MM-DD). 일지가 없으면 undefined. */
export function lastCounselDate(sessions: { counselDate?: string; createdAt: number }[]): string | undefined {
  return sessions.map(counselDateOf).toSorted().at(-1);
}
