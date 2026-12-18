import { APP_CATEGORY } from "@/detect/categories";
import type { AlertDoc, Cat, CheckinDoc, Code, SessionDoc, Candidate } from "@/detect/types";

const sessions = new Map<string, SessionDoc>();
const sessionListeners = new Set<() => void>();
const alerts: AlertDoc[] = [];
const alertListeners = new Set<() => void>();
const checkins: CheckinDoc[] = [];

export async function saveSession(
  clientId: string,
  note: string,
  detected: Candidate[],
  counselDate?: string,
): Promise<string> {
  const id = crypto.randomUUID();
  sessions.set(id, {
    id,
    clientId,
    note,
    createdAt: Date.now(),
    detected,
    approved: [],
    status: "pending",
    ...(counselDate ? { counselDate } : {}),
  });
  sessionListeners.forEach((notify) => notify());
  return id;
}

export async function approveSession(
  sessionId: string,
  clientId: string,
  approved: { code: Code; level: number }[],
): Promise<{ cats: { cat: Cat; level: number }[] }> {
  const session = sessions.get(sessionId);
  if (!session || session.clientId !== clientId) {
    throw new Error("일지를 찾을 수 없습니다.");
  }

  const approvedCodes = session.status === "approved" ? session.approved : approved;
  const levels = new Map<Cat, number>();
  for (const { code, level } of approvedCodes) {
    const cat = APP_CATEGORY[code];
    if (cat && level >= 1 && level <= 3) {
      levels.set(cat, Math.max(level, levels.get(cat) ?? 0));
    }
  }

  if (session.status === "pending") {
    sessions.set(sessionId, { ...session, approved: approvedCodes, status: "approved" });
    sessionListeners.forEach((notify) => notify());
  }

  return { cats: Array.from(levels, ([cat, level]) => ({ cat, level })) };
}

export function subscribeSessions(clientId: string, cb: (items: SessionDoc[]) => void): () => void {
  const notify = () => cb(Array.from(sessions.values()).filter((item) => item.clientId === clientId));
  sessionListeners.add(notify);
  notify();
  return () => sessionListeners.delete(notify);
}

export function subscribeAllSessions(cb: (items: SessionDoc[]) => void): () => void {
  const notify = () => cb(Array.from(sessions.values()).toSorted((a, b) => b.createdAt - a.createdAt));
  sessionListeners.add(notify);
  notify();
  return () => { sessionListeners.delete(notify); };
}

export function subscribeAlerts(cb: (items: AlertDoc[]) => void): () => void {
  const notify = () => cb([...alerts]);
  alertListeners.add(notify);
  notify();
  return () => { alertListeners.delete(notify); };
}

export async function markAlertHandled(alertId: string): Promise<void> {
  const index = alerts.findIndex(({ id }) => id === alertId);
  if (index >= 0) alerts[index] = { ...alerts[index], handled: true };
  alertListeners.forEach((notify) => notify());
}

export function subscribeCheckins(clientId: string, cb: (items: CheckinDoc[]) => void): () => void {
  cb(checkins.filter((item) => item.clientId === clientId));
  return () => {};
}
