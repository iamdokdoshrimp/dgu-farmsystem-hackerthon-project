import { addDoc, collection, doc, serverTimestamp, updateDoc } from "firebase/firestore";
import type { Cat } from "../../detect/types";
import { db } from "../firebase";

// 앱의 도움 요청(alerts)을 받은 상담사의 다음 행동. 상담사가 버튼을 눌렀을 때만 실행된다(D-5).

/** 도움 요청을 "처리함"으로 표시한다. 규칙상 handled 한 칸만 바꿀 수 있다. */
export async function markAlertHandled(alertId: string): Promise<void> {
  await updateDoc(doc(db, "alerts", alertId), { handled: true });
}

/** 피상담자의 앱에 안내 카드를 바로 보낸다. 승인 카드와 같은 모양({cat, level, createdAt, read})이며 원문은 들어가지 않는다. */
export async function sendGuideCard(clientId: string, cat: Cat, level: number): Promise<void> {
  await addDoc(collection(db, "app_feed", clientId, "cards"), { cat, level, createdAt: serverTimestamp(), read: false });
}
