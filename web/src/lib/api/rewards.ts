import { addDoc, collection, limit, onSnapshot, orderBy, query, serverTimestamp, type DocumentData, type Timestamp } from "firebase/firestore";
import { db } from "../firebase";

// 상담사가 앱의 성장 카드(물방울·햇살)에 주는 보상. 앱이 이 컬렉션을 읽어서 성장 데이터에 반영한다.
// 경로: app_feed/{clientId}/rewards/{자동ID}, 필드는 { kind, createdAt } 두 개뿐이다. 앱의 reward_repository.dart 와 kind 값이 같아야 한다.
export type RewardKind = "counseling" | "progress" | "goal" | "program";
export interface RewardDoc { id: string; kind: RewardKind; createdAt: number }

export const REWARD_INFO: Record<RewardKind, { label: string; effect: string }> = {
  counseling: { label: "상담 참여", effect: "물방울 +1" },
  progress: { label: "목표 진전", effect: "물방울 +1" },
  goal: { label: "목표 달성", effect: "물방울 +2 · 나비 +1" },
  program: { label: "프로그램 완료", effect: "햇살 +1" },
};

const KINDS = Object.keys(REWARD_INFO);
const RECENT_LIMIT = 20;

export async function giveReward(clientId: string, kind: RewardKind): Promise<void> {
  await addDoc(collection(db, "app_feed", clientId, "rewards"), { kind, createdAt: serverTimestamp() });
}

export function subscribeRewards(
  clientId: string,
  cb: (items: RewardDoc[]) => void,
  onError?: () => void,
): () => void {
  const q = query(collection(db, "app_feed", clientId, "rewards"), orderBy("createdAt", "desc"), limit(RECENT_LIMIT));
  return onSnapshot(q, (snap) => {
    cb(snap.docs.flatMap((d): RewardDoc[] => {
      const data = d.data({ serverTimestamps: "estimate" }) as DocumentData;
      const ts = data.createdAt as Timestamp | null | undefined;
      if (!KINDS.includes(data.kind)) return [];
      return [{ id: d.id, kind: data.kind as RewardKind, createdAt: ts && typeof ts.toMillis === "function" ? ts.toMillis() : Date.now() }];
    }));
  }, () => onError?.());
}
