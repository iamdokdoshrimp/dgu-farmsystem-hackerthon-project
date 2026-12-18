// 웹 화면이 쓰는 데이터 계층을 고른다.
// - Firebase 설정(NEXT_PUBLIC_FIREBASE_PROJECT_ID)이 있으면 Firestore(./api)를 써서 승인한 카드가 앱으로 간다.
// - 없으면 메모리용 데모(./demo-api)를 쓴다. 이때는 아무것도 앱으로 전송되지 않는다.
// Firebase 모듈은 필요할 때만 불러온다(설정 없이 import 하면 초기화 오류가 나기 때문).
import * as demo from "./demo-api";
import type { RequestDoc } from "./api/requests";
import type { RewardDoc, RewardKind } from "./api/rewards";
import { DEMO_CLIENT, type ClientDoc } from "./clients";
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

export function saveSession(clientId: string, note: string, detected: Candidate[], counselDate?: string): Promise<string> {
  return isLive
    ? live().then((api) => api.saveSession(clientId, note, detected, counselDate))
    : demo.saveSession(clientId, note, detected, counselDate);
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

/** 모든 피상담자의 일지(달력·마지막 상담일용). */
export function subscribeAllSessions(cb: (items: SessionDoc[]) => void, onError?: () => void): () => void {
  return isLive ? lazySubscribe(live, (api) => api.subscribeAllSessions(cb, onError)) : demo.subscribeAllSessions(cb);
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

const liveRewards = () => import("./api/rewards");

// 데모 모드에서는 앱이 없으므로 목록만 메모리에 쌓아 화면 동작을 보여준다(아무것도 전송되지 않는다).
const demoRewards: RewardDoc[] = [];
const demoRewardListeners = new Set<() => void>();

/** 상담사가 앱의 성장 카드(물방울·햇살)에 보상을 준다. */
export function giveReward(clientId: string, kind: RewardKind): Promise<void> {
  if (isLive) return liveRewards().then((api) => api.giveReward(clientId, kind));
  demoRewards.unshift({ id: crypto.randomUUID(), kind, createdAt: Date.now() });
  demoRewardListeners.forEach((notify) => notify());
  return Promise.resolve();
}

export function subscribeRewards(clientId: string, cb: (items: RewardDoc[]) => void, onError?: () => void): () => void {
  if (isLive) return lazySubscribe(liveRewards, (api) => api.subscribeRewards(clientId, cb, onError));
  const notify = () => cb([...demoRewards]);
  demoRewardListeners.add(notify);
  notify();
  return () => { demoRewardListeners.delete(notify); };
}

const liveClients = () => import("./api/clients");

const demoClients: ClientDoc[] = [];
const demoClientListeners = new Set<() => void>();

/** 피상담자를 추가한다(가명만). 데모 아동은 항상 목록에 있으므로 여기서 다루지 않는다. */
export async function addClient(alias: string): Promise<string> {
  if (isLive) return liveClients().then((api) => api.addClient(alias));
  const id = `demo-client-${crypto.randomUUID().slice(0, 8)}`;
  demoClients.push({ id, alias: alias.trim(), createdAt: Date.now(), appLinked: false });
  demoClientListeners.forEach((notify) => notify());
  return id;
}

/** 피상담자 목록. 앱과 연결된 데모 아동이 항상 맨 앞에 있다. */
export function subscribeClients(cb: (items: ClientDoc[]) => void, onError?: () => void): () => void {
  if (isLive) return lazySubscribe(liveClients, (api) => api.subscribeClients((items) => cb([DEMO_CLIENT, ...items]), onError));
  const notify = () => cb([DEMO_CLIENT, ...demoClients]);
  demoClientListeners.add(notify);
  notify();
  return () => { demoClientListeners.delete(notify); };
}

const liveActions = () => import("./api/actions");

/** 앱의 도움 요청을 처리함으로 표시한다(화면에서 사라진다). */
export function markAlertHandled(alertId: string): Promise<void> {
  return isLive ? liveActions().then((api) => api.markAlertHandled(alertId)) : demo.markAlertHandled(alertId);
}

/** 피상담자의 앱에 안내 카드를 보낸다. 데모 모드에서는 아무것도 전송되지 않는다. */
export function sendGuideCard(clientId: string, cat: Cat, level: number): Promise<void> {
  return isLive ? liveActions().then((api) => api.sendGuideCard(clientId, cat, level)) : Promise.resolve();
}
