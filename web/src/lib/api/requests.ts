import { collection, limit, onSnapshot, query, where, type DocumentData, type Timestamp } from "firebase/firestore";
import { db } from "../firebase";

// 앱의 "선생님께 하고 싶은 말" 카드. 아이가 글을 쓰지 않고 미리 정해진 말 중 하나(key)만 고른다.
export type RequestKey = "help" | "meet" | "talk" | "tired";
export interface RequestDoc { id: string; clientId: string; key: RequestKey; createdAt: number }

export const REQUEST_LABEL: Record<RequestKey, string> = {
  help: "도와주세요",
  meet: "선생님 만나고 싶어요",
  talk: "이야기할 게 있어요",
  tired: "오늘 힘들었어요",
};

const KEYS = Object.keys(REQUEST_LABEL);

/** 선생님께 보낸 말을 최근 20개 실시간 구독한다. 알 수 없는 key 는 건너뛴다. */
export function subscribeRequests(
  clientId: string,
  cb: (items: RequestDoc[]) => void,
  onError?: () => void,
): () => void {
  const q = query(collection(db, "requests"), where("clientId", "==", clientId), limit(50));
  return onSnapshot(q, (snap) => {
    const items = snap.docs.flatMap((d): RequestDoc[] => {
      const data = d.data({ serverTimestamps: "estimate" }) as DocumentData;
      const ts = data.createdAt as Timestamp | null | undefined;
      if (!KEYS.includes(data.key)) return [];
      return [{
        id: d.id,
        clientId: data.clientId as string,
        key: data.key as RequestKey,
        createdAt: ts && typeof ts.toMillis === "function" ? ts.toMillis() : Date.now(),
      }];
    });
    items.sort((a, b) => b.createdAt - a.createdAt);
    cb(items.slice(0, 20));
  }, () => onError?.()); // 권한이 없으면(Firestore 규칙) 오류를 던지지 않고 화면에 안내한다
}
