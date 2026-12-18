import {
  addDoc, collection, doc, limit, onSnapshot, orderBy, query, serverTimestamp, setDoc, updateDoc, where,
  type DocumentData, type Timestamp,
} from "firebase/firestore";
import { db } from "../firebase";
import { stripEvidence } from "./sanitize";
import { APP_CATEGORY } from "../../detect/categories";
import type { AlertDoc, Candidate, Cat, CheckinDoc, Code, SessionDoc } from "../../detect/types";

// 계약 D. 함수 이름·인자·반환 타입은 바꾸지 않는다.
// 계약 C. 아동은 고정 ID "demo-child-01", 로그인 없음.

const RECENT_LIMIT = 20;

/** Firestore Timestamp → 밀리초 숫자. (serverTimestamp 가 아직 확정되기 전에는 null → 현재 시각) */
function toMillis(value: unknown): number {
  const ts = value as Timestamp | null | undefined;
  return ts && typeof ts.toMillis === "function" ? ts.toMillis() : Date.now();
}

/** Firestore 는 undefined 값을 저장하지 못하므로 JSON 변환으로 제거한다. */
const clean = <T>(v: T): T => JSON.parse(JSON.stringify(v)) as T;

/**
 * 일지 원문은 서버로 보내지 않는다(AGENTS.md D-2, D-3).
 * 원문은 이 브라우저의 메모리에만 두고(새로고침하면 사라진다), Firestore 에는 감지 결과(코드·단계·표시)만 올린다.
 */
const localNotes = new Map<string, string>();
/** 근거 문장을 포함한 감지 결과도 같은 이유로 브라우저 메모리에만 둔다(상세 보기에서 근거를 표시하는 데 쓴다). */
const localDetected = new Map<string, Candidate[]>();

/** 일지를 pending 상태로 저장하고 문서 ID 를 돌려준다. 원문(note)과 근거 문장은 저장하지 않는다. */
export async function saveSession(clientId: string, note: string, detected: Candidate[]): Promise<string> {
  const ref = doc(collection(db, "sessions")); // ID 를 먼저 만들어, 구독이 먼저 불려도 원문을 찾을 수 있게 한다
  localNotes.set(ref.id, note);
  localDetected.set(ref.id, detected);
  await setDoc(ref, {
    clientId,
    createdAt: serverTimestamp(),
    detected: clean(stripEvidence(detected)),
    approved: [],
    status: "pending",
  });
  return ref.id;
}

/**
 * 상담사 승인.
 *  1) sessions/{sessionId} 를 approved + status "approved" 로 갱신
 *  2) 내부 코드를 앱 카테고리로 변환 (PRV·PRF 는 null → 제외)
 *  3) 같은 cat 은 하나로 합치고 level 은 최댓값
 *  4) app_feed/{clientId}/cards 에 { cat, level, createdAt, read:false } 만 저장
 *     (상담 원문과 내부 코드는 카드에 절대 넣지 않는다)
 */
export async function approveSession(
  sessionId: string,
  clientId: string,
  approved: { code: Code; level: number }[],
): Promise<{ cats: { cat: Cat; level: number }[] }> {
  await updateDoc(doc(db, "sessions", sessionId), {
    approved: clean(approved.map(({ code, level }) => ({ code, level }))),
    status: "approved",
  });

  const merged = new Map<Cat, number>();
  for (const { code, level } of approved) {
    const cat = APP_CATEGORY[code];
    if (!cat) continue; // PRV, PRF 는 앱으로 보내지 않는다
    merged.set(cat, Math.max(merged.get(cat) ?? 0, level));
  }

  const cats = [...merged.entries()].map(([cat, level]) => ({ cat, level }));
  const cards = collection(db, "app_feed", clientId, "cards");
  await Promise.all(
    cats.map(({ cat, level }) => addDoc(cards, { cat, level, createdAt: serverTimestamp(), read: false })),
  );
  return { cats };
}

/** 해당 아동의 일지를 최신순으로 실시간 구독한다. 반환값은 구독 해제 함수. */
export function subscribeSessions(clientId: string, cb: (items: SessionDoc[]) => void): () => void {
  // orderBy 를 서버에 걸면 복합 인덱스가 필요하므로, where 만 서버에서 하고 정렬은 여기서 한다.
  const q = query(collection(db, "sessions"), where("clientId", "==", clientId));
  return onSnapshot(q, (snap) => {
    const items = snap.docs.map((d): SessionDoc => {
      const data = d.data({ serverTimestamps: "estimate" }) as DocumentData;
      return {
        id: d.id,
        clientId: data.clientId as string,
        note: localNotes.get(d.id) ?? "", // 원문은 서버에 없다. 이 브라우저에서 쓴 일지만 보인다
        createdAt: toMillis(data.createdAt),
        detected: localDetected.get(d.id) ?? (data.detected ?? []) as Candidate[],
        approved: (data.approved ?? []) as { code: Code; level: number }[],
        status: data.status as SessionDoc["status"],
      };
    });
    items.sort((a, b) => b.createdAt - a.createdAt);
    cb(items);
  });
}

/** 위기 알림(alerts)을 최근 20개 실시간 구독한다. */
export function subscribeAlerts(cb: (items: AlertDoc[]) => void): () => void {
  const q = query(collection(db, "alerts"), orderBy("createdAt", "desc"), limit(RECENT_LIMIT));
  return onSnapshot(q, (snap) => {
    cb(
      snap.docs.map((d): AlertDoc => {
        const data = d.data({ serverTimestamps: "estimate" }) as DocumentData;
        return {
          id: d.id,
          clientId: data.clientId as string,
          createdAt: toMillis(data.createdAt),
          handled: Boolean(data.handled),
        };
      }),
    );
  });
}

/** 감정 체크인(checkins)을 clientId 기준으로 최근 20개 실시간 구독한다. */
export function subscribeCheckins(clientId: string, cb: (items: CheckinDoc[]) => void): () => void {
  const q = query(collection(db, "checkins"), where("clientId", "==", clientId));
  return onSnapshot(q, (snap) => {
    const items = snap.docs.map((d): CheckinDoc => {
      const data = d.data({ serverTimestamps: "estimate" }) as DocumentData;
      return {
        id: d.id,
        clientId: data.clientId as string,
        mood: Number(data.mood),
        createdAt: toMillis(data.createdAt),
      };
    });
    items.sort((a, b) => b.createdAt - a.createdAt);
    cb(items.slice(0, RECENT_LIMIT));
  });
}
