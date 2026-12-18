import { addDoc, collection, onSnapshot, serverTimestamp, type DocumentData, type Timestamp } from "firebase/firestore";
import { db } from "../firebase";
import { DEMO_CLIENT, type ClientDoc } from "../clients";

// 상담사가 관리하는 피상담자 목록. 실명은 받지 않고 가명(alias)만 저장한다.
// 앱은 아직 데모 아동 1명(demo-child-01)에만 연결돼 있다. 연결 코드(D-11)를 만들면 나머지도 연결할 수 있다.
export async function addClient(alias: string): Promise<string> {
  const ref = await addDoc(collection(db, "clients"), { alias: alias.trim(), createdAt: serverTimestamp() });
  return ref.id;
}

export function subscribeClients(cb: (items: ClientDoc[]) => void, onError?: () => void): () => void {
  return onSnapshot(collection(db, "clients"), (snap) => {
    const items = snap.docs.flatMap((d): ClientDoc[] => {
      const data = d.data({ serverTimestamps: "estimate" }) as DocumentData;
      if (typeof data.alias !== "string" || d.id === DEMO_CLIENT.id) return [];
      const ts = data.createdAt as Timestamp | null | undefined;
      return [{ id: d.id, alias: data.alias, createdAt: ts && typeof ts.toMillis === "function" ? ts.toMillis() : Date.now(), appLinked: false }];
    });
    cb(items.toSorted((a, b) => a.createdAt - b.createdAt));
  }, () => onError?.());
}
