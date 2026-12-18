// 웹 화면이 쓰는 데이터 계층을 고른다.
// - Firebase 설정(NEXT_PUBLIC_FIREBASE_PROJECT_ID)이 있으면 Firestore(./api)를 써서 승인한 카드가 앱으로 간다.
// - 없으면 메모리용 데모(./demo-api)를 쓴다. 이때는 아무것도 앱으로 전송되지 않는다.
// Firebase 모듈은 필요할 때만 불러온다(설정 없이 import 하면 초기화 오류가 나기 때문).
import * as demo from "./demo-api";
import type { RequestDoc } from "./api/requests";
import type { AlertDoc, Candidate, CheckinDoc, Code, SessionDoc, Cat } from "@/detect/types";

export const isLive = Boolean(process.env.NEXT_PUBLIC_FIREBASE_PROJECT_ID);

const live = () => import("./api");

function lazySubscribe<M>(load: () => Promise<M>, start: (module: M) => () => void): () => void {
  let closed = false;
  let stop: () => void = () => {};
  load().then((module) => {
    if (!closed) stop = start(module);
  }).catch((error) => {
    console.error("Firebase 연결을 시작하지 못했습니다.", error instanceof Error ? error.message : "");
  });
  return () => {
    closed = true;
    stop();
  };
}

export function saveSession(clientId: string, note: string, detected: Candidate[]): Promise<string> {
  return isLive ? live().then((api) => api.saveSession(clientId, note, detected)) : demo.saveSession(clientId, note, detected);
}

export function approveSession(
  sessionId: string,
  clientId: string,
  approved: { code: Code; level: number }[],
): Promise<{ cats: { cat: Cat; level: number }[] }> {
  return isLive
    ? live().then((api) => api.approveSession(sessionId, clientId, approved))
    : demo.approveSession(sessionId, clientId, approved);
}

export function subscribeSessions(clientId: string, cb: (items: SessionDoc[]) => void): () => void {
  return isLive ? lazySubscribe(live, (api) => api.subscribeSessions(clientId, cb)) : demo.subscribeSessions(clientId, cb);
}

export function subscribeAlerts(cb: (items: AlertDoc[]) => void): () => void {
  return isLive ? lazySubscribe(live, (api) => api.subscribeAlerts(cb)) : demo.subscribeAlerts(cb);
}

export function subscribeCheckins(clientId: string, cb: (items: CheckinDoc[]) => void): () => void {
  return isLive ? lazySubscribe(live, (api) => api.subscribeCheckins(clientId, cb)) : demo.subscribeCheckins(clientId, cb);
}

const liveRequests = () => import("./api/requests");

/** 앱의 "선생님께 하고 싶은 말". 데모 모드에서는 앱이 없으므로 항상 비어 있다. */
export function subscribeRequests(
  clientId: string,
  cb: (items: RequestDoc[]) => void,
  onError?: () => void,
): () => void {
  if (!isLive) {
    cb([]);
    return () => {};
  }
  return lazySubscribe(liveRequests, (api) => api.subscribeRequests(clientId, cb, onError));
}
