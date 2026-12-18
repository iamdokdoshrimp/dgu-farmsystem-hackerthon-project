"use client";

import {
  Activity,
  BellRing,
  CalendarDays,
  ChevronDown,
  ChevronLeft,
  ChevronRight,
  CircleAlert,
  ClipboardList,
  GitCompareArrows,
  History,
  LockKeyhole,
  Plus,
  Sprout,
  ScanText,
  Send,
  ShieldCheck,
  TriangleAlert,
  UserRound,
} from "lucide-react";
import Image from "next/image";
import { useEffect, useMemo, useRef, useState, useSyncExternalStore } from "react";
import { APP_CATEGORY, BASE_LEVEL, CAT_LABEL, CODE_LABEL } from "@/detect/categories";
import type { AlertDoc, Candidate, Cat, CheckinDoc, Flag, SessionDoc } from "@/detect/types";
import { addClient, approveSession, giveReward, isLive, markAlertHandled, saveSession, sendGuideCard, subscribeAlerts, subscribeAllSessions, subscribeCheckins, subscribeClients, subscribeRequests, subscribeRewards } from "@/lib/data-source";
import { counselDateOf, DEMO_CLIENT, daysBetween, kstDate, lastCounselDate, LONG_GAP_DAYS, type ClientDoc } from "@/lib/clients";
import { REQUEST_LABEL, type RequestDoc } from "@/lib/api/requests";
import { REWARD_INFO, type RewardDoc, type RewardKind } from "@/lib/api/rewards";
import { detect } from "@/lib/local-detect";
import { allChanges, CHANGE_LABEL, compareWithHistory, stanceTimeline, type Cell, type Change, type HistoryNote } from "@/lib/consistency";
import { HaruFace } from "./haru-face";
import { findSupportingContext } from "@/lib/local-detect/context";

const CLIENT_COLORS = ["#1f4f7b", "#c0542b", "#5b9bd5", "#b58a1b", "#8a4fa3", "#2a8a9c"]; // 달력에서 피상담자를 구분하는 색
const colorOf = (index: number) => CLIENT_COLORS[index % CLIENT_COLORS.length];
const EXAMPLE_NOTE = [
  "집에 다시 돌아가기 두렵다고 말했다. 보호자가 등을 때리고 큰 소리로 위협했다고 했다.",
  "반 친구들이 쉬는 시간마다 놀리고 따돌렸다고 했다. 보호자의 늦은 귀가로 끼니를 거르는 날이 있다고 했다.",
  "죽고 싶다는 마음은 전혀 없다고 답했다. 다음 상담 날짜를 정했다.",
].join("\n\n");

const NAVIGATION = [
  { id: "home", label: "홈" },
  { id: "journal", label: "상담 일지" },
  { id: "clients", label: "피상담자·달력" },
  { id: "history", label: "최근 일지" },
  { id: "compare", label: "진술 변화" },
  { id: "growth", label: "성장 주기" },
  { id: "checkins", label: "기분 체크인" },
] as const;

const PAGE_HEADING: Record<string, { title: string; description: string }> = {
  home: { title: "", description: "" }, // 홈은 인사말과 요약을 따로 그린다
  journal: { title: "상담 일지", description: "상담 내용을 입력하고, 확인이 필요한 신호를 검토해 보세요." },
  clients: { title: "피상담자·달력", description: "피상담자별 마지막 상담일을 확인하고, 달력에서 상담 기록을 날짜별로 볼 수 있어요." },
  history: { title: "최근 일지", description: "일지를 누르면 감지 결과와 앱으로 보낸 카드를 볼 수 있어요. 원문도 함께 저장돼 있어요." },
  compare: { title: "진술 변화 확인", description: "일지끼리 비교해서 이전 기록과 달라진 점을 보여줘요. 판단은 상담사가 해 주세요." },
  growth: { title: "성장 주기", description: "아이의 앱 성장 카드에 물방울과 햇살을 줍니다. 한 번 주면 되돌릴 수 없어요." },
  checkins: { title: "기분 체크인", description: "피상담자가 앱에서 남긴 기분과, 선생님께 고른 말입니다. 최근 20건까지 보여요." },
};

const LEVEL_LABEL = ["경고", "일반", "주의", "긴급"] as const;
const FLAG_LABEL: Record<Flag, string> = {
  NEGATED: "부정문 · 확인 필요",
  PAST: "과거 이야기",
  UNKNOWN_ACTOR: "주체 확인 필요",
};

const MOODS = [
  { label: "매우 힘들어요" },
  { label: "조금 힘들어요" },
  { label: "보통이에요" },
  { label: "조금 좋아요" },
  { label: "매우 좋아요" },
];

const dateTime = new Intl.DateTimeFormat("ko-KR", {
  dateStyle: "medium",
  timeStyle: "short",
  timeZone: "Asia/Seoul",
});

type Analysis = {
  note: string;
  detected: Candidate[];
  selected: boolean[];
  sessionId?: string;
};

const GUIDE_CARDS: { cat: Cat; level: number; label: string }[] = [
  { cat: "emergency", level: 3, label: "‘지금 이야기할 수 있는 곳’ 카드 보내기" },
  { cat: "mind", level: 2, label: "‘마음 돌봄’ 카드 보내기" },
];

// 앱에서 온 도움 요청. 확인만 하고 끝나지 않도록 다음 행동(카드 보내기·피상담자 보기·처리 완료)을 같이 둔다.
function AlertBox({ alert, alias, onOpenClient }: { alert: AlertDoc; alias: string; onOpenClient: (clientId: string) => void }) {
  const [busy, setBusy] = useState<string | null>(null);
  const [sent, setSent] = useState<string[]>([]);
  const [error, setError] = useState("");

  async function run(key: string, action: () => Promise<void>, done?: () => void) {
    if (busy) return;
    setBusy(key);
    setError("");
    try {
      await action();
      done?.();
    } catch {
      setError("저장하지 못했어요. Firebase 규칙(alerts 수정, app_feed cards 쓰기)을 확인해 주세요.");
    } finally {
      setBusy(null);
    }
  }

  return (
    <div className="notice urgent alert-box">
      <BellRing />
      <div className="alert-body">
        <p><strong>{alias}이(가) 앱에서 도움을 요청했습니다</strong> <Timestamp value={alert.createdAt} /></p>
        <div className="alert-actions">
          {GUIDE_CARDS.map(({ cat, level, label }) => (
            <button key={cat} type="button" className="text-button" disabled={busy !== null || sent.includes(cat)}
              onClick={() => run(cat, () => sendGuideCard(alert.clientId, cat, level), () => setSent((list) => [...list, cat]))}>
              <Send /> {sent.includes(cat) ? `${CAT_LABEL[cat]} 카드를 보냈어요` : label}
            </button>
          ))}
          <button type="button" className="text-button" onClick={() => onOpenClient(alert.clientId)}>피상담자 보기</button>
          <button type="button" className="text-button done" disabled={busy !== null}
            onClick={() => run("handled", () => markAlertHandled(alert.id))}>
            <ShieldCheck /> 처리했어요
          </button>
        </div>
        {!isLive && <p className="alert-hint">데모 모드에서는 앱으로 전송되지 않아요.</p>}
        {error && <p className="alert-hint" role="alert">{error}</p>}
      </div>
    </div>
  );
}

function Timestamp({ value }: { value: number }) {
  return <time dateTime={new Date(value).toISOString()}>{dateTime.format(value)}</time>;
}

function EvidenceText({ note, detected }: Pick<Analysis, "note" | "detected">) {
  const ranges = [
    ...detected.flatMap(({ evidence }) => evidence.map(({ start, end }) => ({ start, end, supporting: false }))),
    ...findSupportingContext(note, detected).map(({ start, end }) => ({ start, end, supporting: true })),
  ]
    .filter(({ start, end }) => Number.isInteger(start) && Number.isInteger(end) &&
      start >= 0 && start < end && end <= note.length)
    .sort((first, second) => first.start - second.start || first.end - second.end);

  const merged: typeof ranges = [];
  for (const { start, end, supporting } of ranges) {
    const last = merged.at(-1);
    if (last && start < last.end) {
      last.end = Math.max(last.end, end);
      last.supporting &&= supporting;
    } else {
      merged.push({ start, end, supporting });
    }
  }
  const supportingCount = merged.filter(({ supporting }) => supporting).length;

  return (
    <div className="evidence">
      <h3>근거와 관련 문장</h3>
      {merged.length ? (
        <>
          {supportingCount > 0 && (
            <div className="evidence-legend">
              <span><i aria-hidden="true" /> 감지 근거 {merged.length - supportingCount}문장</span>
              <span><i aria-hidden="true" className="supporting-mark" /> 관련 문맥 {supportingCount}문장</span>
            </div>
          )}
          <p className="evidence-text">
            {merged.map(({ start, end, supporting }, index) => (
              <span key={start}>
                {note.slice(merged[index - 1]?.end ?? 0, start)}
                <mark className={supporting ? "supporting-mark" : undefined} title={supporting ? "관련 문맥" : undefined}>
                  {note.slice(start, end)}
                </mark>
              </span>
            ))}
            {note.slice(merged.at(-1)?.end)}
          </p>
        </>
      ) : <p className="muted">표시할 근거 문장이 없어요.</p>}
    </div>
  );
}

function CandidateRow({ candidate, checked, disabled, onToggle }: {
  candidate: Candidate;
  checked: boolean;
  disabled: boolean;
  onToggle: () => void;
}) {
  const { code, kind, level, score, flags, evidence } = candidate;

  return (
    <li className={`candidate-row row-level-${level} ${kind === "reference" ? "reference-row" : ""}`}>
      <label className="candidate-select">
        <input type="checkbox" checked={checked} disabled={disabled} onChange={onToggle} />
        <span>{CODE_LABEL[code]}</span>
      </label>
      <div className="candidate-info">
        <span className={`badge level-${level}`}>{LEVEL_LABEL[level]}</span>
        <span className="score">{score}점</span>
        {flags.map((flag) => <span className="badge flag" key={flag}>{FLAG_LABEL[flag]}</span>)}
      </div>
      {APP_CATEGORY[code] === null && (
        <p className="candidate-note muted">상담사 경고용이며 앱으로 전송되지 않습니다.</p>
      )}
      {evidence.length > 0 && (
        <details className="candidate-evidence">
          <summary>근거 {evidence.length}문장 보기</summary>
          <ul>
            {evidence.map(({ start, end, text }) => <li key={`${start}-${end}`}>{text}</li>)}
          </ul>
        </details>
      )}
    </li>
  );
}

/** 승인한 코드를 앱 카테고리로 합쳐 "앱으로 간 카드"를 다시 계산한다(승인할 때와 같은 규칙). */
function sentCards(approved: SessionDoc["approved"]) {
  const merged = new Map<Cat, number>();
  for (const { code, level } of approved) {
    const cat = APP_CATEGORY[code];
    if (cat) merged.set(cat, Math.max(merged.get(cat) ?? 0, level));
  }
  return [...merged.entries()].map(([cat, level]) => ({ cat, level }));
}

function SessionDetail({ session }: { session: SessionDoc }) {
  const approvedCodes = new Set(session.approved.map(({ code }) => code));
  const cards = sentCards(session.approved);
  const hasNote = session.note.trim().length > 0;

  return (
    <div className="session-detail">
      <section>
        <h3>감지 결과</h3>
        {session.detected.length ? (
          <ul className="detail-list">
            {session.detected.map(({ code, kind, level, score, flags }, index) => (
              <li key={`${code}-${index}`}>
                <strong>{CODE_LABEL[code]}</strong>
                <span className={`badge level-${level}`}>{LEVEL_LABEL[level]}</span>
                <span className="score">{score}점</span>
                <span className="badge flag">{kind === "candidate" ? "후보" : "참고"}</span>
                {flags.map((flag) => <span className="badge flag" key={flag}>{FLAG_LABEL[flag]}</span>)}
                {approvedCodes.has(code) && <span className="badge approved-badge">승인</span>}
              </li>
            ))}
          </ul>
        ) : <p className="muted">감지된 항목이 없어요.</p>}
      </section>

      <section>
        <h3>앱으로 보낸 카드</h3>
        {session.status !== "approved" ? <p className="muted">아직 승인하지 않았어요.</p>
          : cards.length ? (
            <ul className="detail-list">
              {cards.map(({ cat, level }) => (
                <li key={cat}><strong>{CAT_LABEL[cat]}</strong><span className={`badge level-${level}`}>{LEVEL_LABEL[level]}</span></li>
              ))}
            </ul>
          ) : <p className="muted">앱에 보낼 안내 카드가 없는 일지예요.</p>}
      </section>

      {hasNote ? (
        <EvidenceText note={session.note} detected={session.detected} />
      ) : (
        <p className="notice caution note-missing"><LockKeyhole /> 이 일지는 원문을 저장하기 전에 만들어져서 원문이 없어요.</p>
      )}
      {hasNote && <details className="full-note"><summary>일지 원문 전체 보기</summary><p>{session.note}</p></details>}
    </div>
  );
}

function RecentSessions({ sessions, focusId }: { sessions: SessionDoc[]; focusId: string | null }) {
  return (
    <section className="panel" id="history" aria-labelledby="history-heading">
      <div className="panel-heading">
        <span className="section-icon"><History /></span>
        <h2 id="history-heading">최근 일지</h2>
      </div>
      {sessions.length ? (
        <ol className="history-list">
          {sessions.map((session) => {
            const preview = Array.from(session.note.trim());
            return (
              <li key={session.id} id={`session-${session.id}`}>
                {/* 홈·피상담자 목록에서 넘어온 일지는 펼쳐 둔다. 바뀔 때만 다시 만들어 직접 접고 펼친 상태를 건드리지 않는다. */}
                <details className="history-item" key={`${session.id}-${focusId === session.id}`} open={focusId === session.id || undefined}>
                  <summary>
                    <div className="history-meta">
                      <Timestamp value={session.createdAt} />
                      <span className={`badge ${session.status === "approved" ? "approved-badge" : "flag"}`}>
                        {session.status === "approved" ? "승인됨" : "대기"}
                      </span>
                    </div>
                    <p>{preview.length ? <>{preview.slice(0, 30).join("")}{preview.length > 30 && "…"}</> : "(원문 없음)"}</p>
                    <div className="badge-list">
                      {session.approved.map(({ code }, index) => <span className="badge code-badge" key={`${code}-${index}`}>{CODE_LABEL[code]}</span>)}
                    </div>
                    <ChevronDown className="history-chevron" aria-hidden="true" />
                  </summary>
                  <SessionDetail session={session} />
                </details>
              </li>
            );
          })}
        </ol>
      ) : (
        <div className="empty-text with-character">
          <Image src="/characters/seed_smile.png" alt="" width={64} height={64} />
          <span>아직 기록이 없어요</span>
        </div>
      )}
    </section>
  );
}

const CHANGE_NOTICE = "진술이 달라지는 데는 두려움, 주변의 압박, 기억의 혼란 등 여러 이유가 있어요. 사실 여부를 판단하는 것이 아니라 확인이 필요한 부분을 보여드리는 거예요. 이 내용은 앱으로 전송되지 않아요.";
const shortDate = new Intl.DateTimeFormat("ko-KR", { month: "numeric", day: "numeric", hour: "numeric", minute: "2-digit", timeZone: "Asia/Seoul" });
const CELL_LABEL: Record<Exclude<Cell, null>, string> = { affirmed: "인정", denied: "부정", mixed: "섞임" };

function ChangeCard({ change }: { change: Change }) {
  const { kind, code, previous, current, detail } = change;
  return (
    <li className={`change-card change-${kind}`}>
      <div className="change-head">
        <span className={`badge level-${BASE_LEVEL[code]}`}>{CODE_LABEL[code]}</span>
        <strong>{CHANGE_LABEL[kind]}</strong>
        {detail && <span className="badge flag">{detail}</span>}
      </div>
      <div className="change-quotes">
        <blockquote><small>이전 · <Timestamp value={previous.createdAt} /></small>{previous.text}</blockquote>
        <blockquote><small>이번{current.createdAt ? <> · <Timestamp value={current.createdAt} /></> : ""}</small>{current.text}</blockquote>
      </div>
    </li>
  );
}

/** 분석 결과 화면: 이번 일지가 이전 일지와 달라진 점. 이전 일지가 없으면 아무것도 그리지 않는다. */
function ChangePanel({ changes, hasHistory }: { changes: Change[]; hasHistory: boolean }) {
  if (!hasHistory) return null;
  return (
    <div className="change-panel" aria-labelledby="change-heading">
      <h3 id="change-heading"><GitCompareArrows /> 이전 기록과 달라진 점 {changes.length > 0 && <span className="badge level-2">{changes.length}건</span>}</h3>
      {changes.length ? (
        <ul className="change-list">{changes.map((change) => <ChangeCard key={`${change.kind}-${change.code}`} change={change} />)}</ul>
      ) : <p className="muted">이전 기록과 달라진 점이 감지되지 않았어요. (말을 바꿔 표현한 경우는 놓칠 수 있어요)</p>}
      <p className="change-notice muted">{CHANGE_NOTICE}</p>
    </div>
  );
}

function ComparePanel({ history }: { history: HistoryNote[] }) {
  const notes = history.filter(({ note }) => note.trim());
  const changes = useMemo(() => allChanges(history), [history]);
  const timeline = useMemo(() => stanceTimeline(history), [history]);
  const recent = timeline.sessions.slice(-8); // 열이 너무 많아지지 않게 최근 8편까지
  const offset = timeline.sessions.length - recent.length;

  if (notes.length < 2) {
    return (
      <section className="panel" id="compare" aria-labelledby="compare-heading">
        <div className="panel-heading">
          <span className="section-icon"><GitCompareArrows /></span>
          <h2 id="compare-heading">진술 변화 확인</h2>
        </div>
        <div className="empty-text with-character">
          <Image src="/characters/seed_smile.png" alt="" width={64} height={64} />
          <span>원문이 저장된 일지가 2편 이상 있어야 비교할 수 있어요.</span>
        </div>
      </section>
    );
  }

  return (
    <section className="panel" id="compare" aria-labelledby="compare-heading">
      <div className="panel-heading">
        <span className="section-icon"><GitCompareArrows /></span>
        <h2 id="compare-heading">진술 변화 확인</h2>
        <span className="summary badge">일지 {notes.length}편 비교</span>
      </div>
      <p className="change-notice muted compare-notice">{CHANGE_NOTICE}</p>

      <h3 className="compare-subheading">달라진 점</h3>
      {changes.length
        ? <ul className="change-list compare-list">{changes.map((change) => <ChangeCard key={`${change.current.id}-${change.kind}-${change.code}`} change={change} />)}</ul>
        : <p className="empty-text">일지끼리 달라진 점이 감지되지 않았어요.</p>}

      <h3 className="compare-subheading">코드별 흐름</h3>
      {timeline.rows.length ? (
        <div className="timeline-wrap">
          <table className="timeline">
            <thead>
              <tr>
                <th scope="col">항목</th>
                {recent.map(({ id, createdAt }) => <th scope="col" key={id}>{shortDate.format(createdAt)}</th>)}
              </tr>
            </thead>
            <tbody>
              {timeline.rows.map(({ code, cells }) => (
                <tr key={code}>
                  <th scope="row">{CODE_LABEL[code]}</th>
                  {cells.slice(offset).map((cell, index) => (
                    <td key={recent[index].id}>{cell ? <span className={`cell cell-${cell}`}>{CELL_LABEL[cell]}</span> : <span className="cell-empty" aria-label="언급 없음">—</span>}</td>
                  ))}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      ) : <p className="empty-text">비교할 항목이 없어요.</p>}
    </section>
  );
}

const REWARD_IMAGE: Record<RewardKind, string> = {
  counseling: "/characters/water.png",
  progress: "/characters/water.png",
  goal: "/characters/butterfly.png",
  program: "/characters/sun.png",
};

function GrowthPanel({ clientId, alias, rewards, failed }: { clientId: string; alias: string; rewards: RewardDoc[]; failed: boolean }) {
  const [sending, setSending] = useState<RewardKind | null>(null);
  const [message, setMessage] = useState("");
  const [error, setError] = useState("");

  async function give(kind: RewardKind) {
    if (sending) return;
    setSending(kind);
    setMessage("");
    setError("");
    try {
      await giveReward(clientId, kind);
      setMessage(`${REWARD_INFO[kind].label}: ${REWARD_INFO[kind].effect} 보냈어요${isLive ? "" : " (데모 모드라 앱에는 가지 않아요)"}`);
    } catch {
      setError("보내지 못했어요. 잠시 후 다시 시도해 주세요. 반복되면 Firebase 규칙에서 rewards 쓰기 권한을 확인해 주세요.");
    } finally {
      setTimeout(() => setSending(null), 1200); // 실수로 두 번 눌러 보상이 겹치는 것을 막는다
    }
  }

  return (
    <section className="panel" id="growth" aria-labelledby="growth-heading">
      <div className="panel-heading">
        <span className="section-icon"><Sprout /></span>
        <h2 id="growth-heading">{alias}의 성장 카드에 주기</h2>
      </div>
      <div className="reward-grid">
        {(Object.keys(REWARD_INFO) as RewardKind[]).map((kind) => (
          <button key={kind} type="button" className="reward-button" disabled={sending !== null} onClick={() => give(kind)}>
            <Image src={REWARD_IMAGE[kind]} alt="" width={40} height={40} />
            <strong>{REWARD_INFO[kind].label}</strong>
            <span>{REWARD_INFO[kind].effect}</span>
          </button>
        ))}
      </div>
      <p className="reward-note muted">햇살은 아이가 하루에 받을 수 있는 양이 정해져 있어서, 한도를 넘으면 다음 날 반영돼요. 앱이 꺼져 있어도 다음에 켜면 받아요.</p>
      {message && <div className="success" role="status"><Image src="/characters/sprout_happy.png" alt="" width={44} height={44} /><strong>{message}</strong></div>}
      {error && <div className="notice urgent form-error" role="alert"><CircleAlert /> {error}</div>}

      <h3 className="compare-subheading">최근에 준 것</h3>
      {rewards.length ? (
        <ol className="checkin-list reward-history">
          {rewards.map(({ id, kind, createdAt }) => (
            <li key={id}>
              <Image src={REWARD_IMAGE[kind]} alt="" width={28} height={28} />
              <div><strong>{REWARD_INFO[kind].label} · {REWARD_INFO[kind].effect}</strong><Timestamp value={createdAt} /></div>
            </li>
          ))}
        </ol>
      ) : failed ? (
        <p className="empty-text" role="alert">기록을 불러오지 못했어요. Firebase 규칙에서 rewards 읽기 권한을 확인해 주세요.</p>
      ) : (
        <div className="empty-text with-character">
          <Image src="/characters/seed_smile.png" alt="" width={64} height={64} />
          <span>아직 준 것이 없어요.</span>
        </div>
      )}
    </section>
  );
}

// 성장 단계별 색(앱의 움이·싹이·봄이 색과 같다). 피상담자마다 다른 색 얼굴을 쓰면 목록에서 구분하기 쉽다.
const FACES = [
  { src: "/characters/seed_smile.png", bg: "#fbe6d8" },
  { src: "/characters/sprout_smile.png", bg: "#eaf2e1" },
  { src: "/characters/flower_smile.png", bg: "#fbe8ee" },
];

/** 홈: 오늘 상담한 피상담자와 승인 기다리는 일지. 실제 일지 데이터로만 만든다. */
function HomePanels({ today, clients, sessions, onOpenClient, onOpenSession }: {
  today: string;
  clients: ClientDoc[];
  sessions: SessionDoc[];
  onOpenClient: (clientId: string) => void;
  onOpenSession: (clientId: string, sessionId: string) => void;
}) {
  const aliasOf = (clientId: string) => clients.find(({ id }) => id === clientId)?.alias ?? "알 수 없음";
  const todays = sessions.filter((session) => counselDateOf(session) === today).toSorted((a, b) => a.createdAt - b.createdAt);
  const waiting = sessions.filter(({ status }) => status === "pending").toSorted((a, b) => b.createdAt - a.createdAt);
  const hasCrisis = (session: SessionDoc) => session.detected.some(({ kind, level }) => kind === "candidate" && level === 3);
  const time = new Intl.DateTimeFormat("ko-KR", { hour: "2-digit", minute: "2-digit", hour12: false, timeZone: "Asia/Seoul" });
  const faceOf = (clientId: string) => FACES[Math.max(0, clients.findIndex(({ id }) => id === clientId)) % FACES.length];

  return (
    <div className="home-grid">
      <section className="panel" aria-labelledby="today-heading">
        <div className="panel-heading">
          <h2 id="today-heading">오늘 상담</h2>
          <button type="button" className="panel-link" onClick={() => { window.location.hash = "clients"; }}>전체 일정 보기</button>
        </div>
        {todays.length ? (
          <ol className="today-list">
            {todays.map((session) => {
              const face = faceOf(session.clientId);
              const codes = session.approved.length ? session.approved : session.detected.filter(({ kind }) => kind === "candidate");
              return (
                <li key={session.id}>
                  <button type="button" className="today-item" aria-label={`${aliasOf(session.clientId)} 상담 일지 열기`}
                    onClick={() => onOpenSession(session.clientId, session.id)}>
                    <span className="avatar-face" style={{ background: face.bg }}><Image src={face.src} alt="" width={40} height={40} /></span>
                    <span className="today-main">
                      <strong>{aliasOf(session.clientId)}</strong>
                      <small>일지 {sessions.filter(({ clientId }) => clientId === session.clientId).length}편 · {session.status === "approved" ? "승인됨" : "승인 대기"}</small>
                      <span className="chip-row">
                        {codes.length ? codes.map(({ code }, index) => <span className="chip" key={`${code}-${index}`}>{CODE_LABEL[code]}</span>)
                          : <span className="chip">감지된 항목 없음</span>}
                      </span>
                    </span>
                    <span className="today-time">{time.format(session.createdAt)}</span>
                    <ChevronRight className="today-arrow" aria-hidden="true" />
                  </button>
                </li>
              );
            })}
          </ol>
        ) : (
          <div className="empty-text with-character">
            <Image src="/characters/seed_smile.png" alt="" width={64} height={64} />
            <span>오늘 기록한 상담이 없어요.</span>
          </div>
        )}
      </section>

      <section className="panel" aria-labelledby="waiting-heading">
        <div className="panel-heading">
          <h2 id="waiting-heading">승인 기다리는 일지</h2>
        </div>
        {waiting.length ? (
          <ol className="waiting-list">
            {waiting.slice(0, 5).map((session) => (
              <li className="waiting-item" key={session.id}>
                <div>
                  <strong>{aliasOf(session.clientId)} {hasCrisis(session) && <span className="badge level-3">긴급</span>}</strong>
                  <small><Timestamp value={session.createdAt} /></small>
                </div>
                <button type="button" className="primary-button" onClick={() => onOpenSession(session.clientId, session.id)}>확인</button>
              </li>
            ))}
          </ol>
        ) : <p className="all-done">승인 기다리는 일지가 없어요.</p>}
        {waiting.length > 5 && <p className="all-done">이 밖에 {waiting.length - 5}건이 더 있어요.</p>}
        <p className="all-done">
          <button type="button" className="panel-link" onClick={() => { const first = clients[0]; if (first) onOpenClient(first.id); }}>새 일지 쓰러 가기</button>
        </p>
      </section>
    </div>
  );
}

const WEEKDAYS = ["일", "월", "화", "수", "목", "금", "토"];
const longDate = new Intl.DateTimeFormat("ko-KR", { year: "numeric", month: "long", day: "numeric", weekday: "short", timeZone: "UTC" });
const parseDate = (date: string) => { const [y, m, d] = date.split("-").map(Number); return new Date(Date.UTC(y, m - 1, d)); };
const formatDate = (date: string) => longDate.format(parseDate(date));

/** 며칠 전인지 사람이 읽는 문구 */
function agoLabel(days: number) {
  if (days === 0) return "오늘";
  if (days === 1) return "어제";
  if (days < 0) return `${-days}일 뒤`;
  return `${days}일 전`;
}

function Calendar({ today, sessions, clients, selectedDate, onSelect }: {
  today: string;
  sessions: SessionDoc[];
  clients: ClientDoc[];
  selectedDate: string;
  onSelect: (date: string) => void;
}) {
  const [view, setView] = useState(() => ({ year: Number(today.slice(0, 4)), month: Number(today.slice(5, 7)) }));
  const byDate = useMemo(() => {
    const map = new Map<string, SessionDoc[]>();
    for (const session of sessions) {
      const key = counselDateOf(session);
      map.set(key, [...(map.get(key) ?? []), session]);
    }
    return map;
  }, [sessions]);

  const first = new Date(Date.UTC(view.year, view.month - 1, 1));
  const daysInMonth = new Date(Date.UTC(view.year, view.month, 0)).getUTCDate();
  const cells: (string | null)[] = [
    ...Array.from({ length: first.getUTCDay() }, () => null),
    ...Array.from({ length: daysInMonth }, (_, index) => `${view.year}-${String(view.month).padStart(2, "0")}-${String(index + 1).padStart(2, "0")}`),
  ];
  const shift = (delta: number) => setView(({ year, month }) => {
    const moved = new Date(Date.UTC(year, month - 1 + delta, 1));
    return { year: moved.getUTCFullYear(), month: moved.getUTCMonth() + 1 };
  });
  const colorFor = (clientId: string) => colorOf(Math.max(0, clients.findIndex(({ id }) => id === clientId)));

  return (
    <div className="calendar">
      <div className="calendar-nav">
        <button type="button" className="icon-button" aria-label="이전 달" onClick={() => shift(-1)}><ChevronLeft /></button>
        <strong>{view.year}년 {view.month}월</strong>
        <button type="button" className="icon-button" aria-label="다음 달" onClick={() => shift(1)}><ChevronRight /></button>
        <button type="button" className="text-button" onClick={() => setView({ year: Number(today.slice(0, 4)), month: Number(today.slice(5, 7)) })}>오늘</button>
      </div>
      <div className="calendar-grid" role="group" aria-label={`${view.year}년 ${view.month}월 상담 달력`}>
        {WEEKDAYS.map((day) => <span key={day} className="calendar-weekday" aria-hidden="true">{day}</span>)}
        {cells.map((date, index) => {
          if (!date) return <span key={`blank-${index}`} className="calendar-blank" />;
          const entries = byDate.get(date) ?? [];
          const clientIds = [...new Set(entries.map(({ clientId }) => clientId))];
          return (
            <button key={date} type="button"
              className={`calendar-day${date === today ? " today" : ""}${date === selectedDate ? " selected" : ""}`}
              aria-label={`${formatDate(date)}${entries.length ? `, 상담 ${entries.length}건` : ""}`}
              aria-pressed={date === selectedDate} onClick={() => onSelect(date)}>
              <span>{Number(date.slice(8))}</span>
              {clientIds.length > 0 && (
                <span className="calendar-dots" aria-hidden="true">
                  {clientIds.slice(0, 4).map((clientId) => <i key={clientId} style={{ background: colorFor(clientId) }} />)}
                </span>
              )}
            </button>
          );
        })}
      </div>
    </div>
  );
}

function ClientsPanel({ today, clients, sessions, selectedId, onSelect, onOpenSessions, listFailed }: {
  today: string;
  clients: ClientDoc[];
  sessions: SessionDoc[];
  selectedId: string;
  onSelect: (id: string) => void;
  onOpenSessions: (clientId: string) => void;
  listFailed: boolean;
}) {
  const [alias, setAlias] = useState("");
  const [adding, setAdding] = useState(false);
  const [addError, setAddError] = useState("");
  const [selectedDate, setSelectedDate] = useState(today);

  const aliasOf = (clientId: string) => clients.find(({ id }) => id === clientId)?.alias ?? "알 수 없음";
  const colorFor = (clientId: string) => colorOf(Math.max(0, clients.findIndex(({ id }) => id === clientId)));
  const dayEntries = sessions.filter((session) => counselDateOf(session) === selectedDate)
    .toSorted((a, b) => a.createdAt - b.createdAt);

  async function submit(event: React.FormEvent) {
    event.preventDefault();
    const name = alias.trim();
    if (!name || adding) return;
    setAdding(true);
    setAddError("");
    try {
      onSelect(await addClient(name));
      setAlias("");
    } catch {
      setAddError("피상담자를 추가하지 못했어요. 반복되면 Firebase 규칙에서 clients 쓰기 권한을 확인해 주세요.");
    } finally {
      setAdding(false);
    }
  }

  return (
    <div className="clients-layout">
      <section className="panel" id="clients" aria-labelledby="clients-heading">
        <div className="panel-heading">
          <span className="section-icon"><UserRound /></span>
          <h2 id="clients-heading">피상담자</h2>
          <span className="summary badge">{clients.length}명</span>
        </div>
        <ul className="client-list">
          {clients.map((client, index) => {
            const own = sessions.filter(({ clientId }) => clientId === client.id);
            const last = lastCounselDate(own);
            const gap = last ? daysBetween(last, today) : undefined;
            const long = gap !== undefined && gap >= LONG_GAP_DAYS;
            return (
              <li key={client.id}>
                <button type="button" className={`client-row${client.id === selectedId ? " selected" : ""}`}
                  aria-label={`${client.alias}의 일지 보기`} onClick={() => onOpenSessions(client.id)}>
                  <span className="client-dot" style={{ background: colorOf(index) }} aria-hidden="true" />
                  <span className="client-main">
                    <strong>{client.alias}</strong>
                    <small>{client.appLinked ? "앱 연결됨" : "앱 미연결"} · 일지 {own.length}편</small>
                  </span>
                  <span className="client-last">
                    {last ? <>
                      <small>마지막 상담</small>
                      <strong>{formatDate(last)}</strong>
                      <span className={`badge ${long ? "level-2" : "flag"}`}>{agoLabel(gap!)}{long ? " · 간격 확인" : ""}</span>
                    </> : <small>아직 상담 기록이 없어요</small>}
                  </span>
                </button>
              </li>
            );
          })}
        </ul>
        {listFailed && <p className="empty-text" role="alert">피상담자 목록을 불러오지 못했어요. Firebase 규칙에서 clients 읽기 권한을 확인해 주세요. (데모 아동은 그대로 쓸 수 있어요)</p>}
        <form className="client-add" onSubmit={submit}>
          <label htmlFor="client-alias">피상담자 추가 (가명)</label>
          <div>
            <input id="client-alias" value={alias} maxLength={20} autoComplete="off" disabled={adding}
              placeholder="실명 대신 가명을 입력하세요" onChange={(event) => setAlias(event.target.value)} />
            <button type="submit" className="primary-button" disabled={!alias.trim() || adding}><Plus /> 추가</button>
          </div>
          {addError && <p className="notice urgent form-error" role="alert"><CircleAlert /> {addError}</p>}
          <p className="muted">실명과 연락처는 넣지 마세요. 앱은 아직 데모 아동 한 명에게만 연결돼 있고, 나머지 피상담자의 안내 카드는 앱에 표시되지 않아요.</p>
        </form>
      </section>

      <section className="panel" aria-labelledby="calendar-heading">
        <div className="panel-heading">
          <span className="section-icon"><CalendarDays /></span>
          <h2 id="calendar-heading">상담 달력</h2>
        </div>
        <Calendar today={today} sessions={sessions} clients={clients} selectedDate={selectedDate} onSelect={setSelectedDate} />
        <div className="calendar-legend" aria-label="피상담자 색">
          {clients.map((client, index) => <span key={client.id}><i style={{ background: colorOf(index) }} aria-hidden="true" />{client.alias}</span>)}
        </div>
        <div className="day-detail">
          <h3>{formatDate(selectedDate)}</h3>
          {dayEntries.length ? (
            <ul className="day-list">
              {dayEntries.map((session) => (
                <li key={session.id}>
                  <i style={{ background: colorFor(session.clientId) }} aria-hidden="true" />
                  <strong>{aliasOf(session.clientId)}</strong>
                  <Timestamp value={session.createdAt} />
                  <span className={`badge ${session.status === "approved" ? "approved-badge" : "flag"}`}>{session.status === "approved" ? "승인됨" : "대기"}</span>
                  <button type="button" className="text-button" onClick={() => onOpenSessions(session.clientId)}>일지 보기</button>
                </li>
              ))}
            </ul>
          ) : <p className="muted">이 날은 상담 기록이 없어요.</p>}
        </div>
      </section>
    </div>
  );
}

function RequestPanel({ requests, failed }: { requests: RequestDoc[]; failed: boolean }) {
  return (
    <section className="panel" id="requests" aria-labelledby="requests-heading">
      <div className="panel-heading">
        <span className="section-icon"><BellRing /></span>
        <h2 id="requests-heading">선생님께 하고 싶은 말</h2>
      </div>
      {requests.length ? (
        <ol className="checkin-list">
          {requests.map(({ id, key, createdAt }) => (
            <li key={id}>
              <span className={`badge ${key === "help" ? "level-3" : "code-badge"}`}>{REQUEST_LABEL[key]}</span>
              <Timestamp value={createdAt} />
            </li>
          ))}
        </ol>
      ) : failed ? (
        <p className="empty-text" role="alert">받은 말을 불러오지 못했어요. Firebase 규칙에서 requests 읽기 권한을 확인해 주세요.</p>
      ) : <p className="empty-text">아직 받은 말이 없어요.</p>}
    </section>
  );
}

function CheckinPanel({ checkins }: { checkins: CheckinDoc[] }) {
  return (
    <section className="panel" id="checkins" aria-labelledby="checkins-heading">
      <div className="panel-heading">
        <span className="section-icon lavender"><Activity /></span>
        <h2 id="checkins-heading">기분 체크인</h2>
      </div>
      {checkins.length ? (
        <ol className="checkin-list">
          {checkins.map(({ id, mood, createdAt }) => {
            const entry = MOODS[mood - 1];
            return (
              <li key={id}>
                <span className="mood">{entry ? <HaruFace mood={mood} size={34} /> : "—"}</span>
                <div><strong>{entry?.label ?? "기분 미확인"}</strong><Timestamp value={createdAt} /></div>
              </li>
            );
          })}
        </ol>
      ) : (
        <div className="empty-text with-character">
          <Image src="/characters/sprout_smile.png" alt="" width={64} height={64} />
          <span>아직 기분 기록이 없어요.</span>
        </div>
      )}
    </section>
  );
}

// 한국 시간 기준 오늘. 렌더 중에 현재 시각을 읽으면 미리 그려진 화면에 고정되므로 외부 값으로 구독한다(서버에서는 빈 값, 자정이 지나면 갱신).
const subscribeToday = (notify: () => void) => { const timer = setInterval(notify, 60_000); return () => clearInterval(timer); };
const readToday = () => kstDate(Date.now());
const noToday = () => "";

type ForClient<T> = { clientId: string; items: T[] };

export default function Home() {
  const [note, setNote] = useState("");
  const todayDate = useSyncExternalStore(subscribeToday, readToday, noToday);
  const [pickedDate, setPickedDate] = useState<string | null>(null); // 직접 고른 상담한 날. 없으면 오늘
  const counselDate = pickedDate ?? todayDate;
  const [analysis, setAnalysis] = useState<Analysis | null>(null);
  const [cats, setCats] = useState<{ cat: Cat; level: number }[] | null>(null);
  const [error, setError] = useState("");
  const [sending, setSending] = useState(false);
  const [clients, setClients] = useState<ClientDoc[]>([DEMO_CLIENT]);
  const [clientsFailed, setClientsFailed] = useState(false);
  const [clientId, setClientId] = useState(DEMO_CLIENT.id);
  const [allSessions, setAllSessions] = useState<SessionDoc[]>([]);
  const [alerts, setAlerts] = useState<AlertDoc[]>([]);
  // 피상담자를 바꾸면 이전 사람의 데이터가 잠깐 보이지 않도록, 데이터에 어느 피상담자 것인지 같이 둔다
  const [checkinData, setCheckinData] = useState<ForClient<CheckinDoc>>({ clientId: "", items: [] });
  const [requestData, setRequestData] = useState<ForClient<RequestDoc>>({ clientId: "", items: [] });
  const [rewardData, setRewardData] = useState<ForClient<RewardDoc>>({ clientId: "", items: [] });
  const [requestsFailed, setRequestsFailed] = useState(false);
  const [rewardsFailed, setRewardsFailed] = useState(false);
  const [activeSection, setActiveSection] = useState("home");
  const [focusSessionId, setFocusSessionId] = useState<string | null>(null); // 홈에서 눌러 넘어온 일지(최근 일지에서 펼쳐 둔다)
  const noteInput = useRef<HTMLTextAreaElement>(null);
  const resultsHeading = useRef<HTMLHeadingElement>(null);

  // 모든 피상담자에게 공통인 구독
  useEffect(() => {
    const unsubscribers = [
      subscribeClients((items) => { setClientsFailed(false); setClients(items); }, () => setClientsFailed(true)),
      subscribeAllSessions(setAllSessions),
      subscribeAlerts((items) => setAlerts(items.filter(({ handled }) => !handled).sort((a, b) => b.createdAt - a.createdAt))),
    ];
    const updateNavigation = () => {
      const id = window.location.hash.slice(1);
      setActiveSection(NAVIGATION.some((item) => item.id === id) ? id : "home");
      window.scrollTo({ top: 0 });
    };
    updateNavigation();
    window.addEventListener("hashchange", updateNavigation);

    return () => {
      unsubscribers.forEach((unsubscribe) => unsubscribe());
      window.removeEventListener("hashchange", updateNavigation);
    };
  }, []);

  // 선택한 피상담자의 구독
  useEffect(() => {
    const unsubscribers = [
      subscribeRewards(clientId, (items) => { setRewardsFailed(false); setRewardData({ clientId, items }); }, () => setRewardsFailed(true)),
      subscribeRequests(clientId, (items) => { setRequestsFailed(false); setRequestData({ clientId, items }); }, () => setRequestsFailed(true)),
      subscribeCheckins(clientId, (items) => setCheckinData({ clientId, items: items.toSorted((a, b) => b.createdAt - a.createdAt).slice(0, 20) })),
    ];
    return () => unsubscribers.forEach((unsubscribe) => unsubscribe());
  }, [clientId]);

  const own = <T,>({ clientId: owner, items }: ForClient<T>) => (owner === clientId ? items : []);
  const checkins = own(checkinData);
  const requests = own(requestData);
  const rewards = own(rewardData);
  const sessions = useMemo(() => allSessions.filter((session) => session.clientId === clientId), [allSessions, clientId]);
  const client = clients.find(({ id }) => id === clientId) ?? DEMO_CLIENT;
  const aliasOf = (id: string) => clients.find((item) => item.id === id)?.alias ?? id;

  const history = useMemo(
    () => sessions.map(({ id, createdAt, note }): HistoryNote => ({ id, createdAt, note })),
    [sessions],
  );
  const analysisNote = analysis?.note;
  const analysisSessionId = analysis?.sessionId;
  // 방금 저장한 이번 일지는 비교 대상에서 뺀다(자기 자신과 비교하면 더 이전 일지가 가려진다)
  const previousNotes = useMemo(
    () => history.filter(({ id, note }) => id !== analysisSessionId && note.trim()),
    [history, analysisSessionId],
  );
  const changes = useMemo(
    () => (analysisNote ? compareWithHistory(analysisNote, previousNotes) : []),
    [analysisNote, previousNotes],
  );

  const detected = analysis?.detected ?? [];
  const candidateCount = detected.filter(({ kind }) => kind === "candidate").length;
  const hasUrgent = detected.some(({ kind, level }) => kind === "candidate" && level === 3);
  const hasPrivacy = detected.some(({ code }) => code === "PRV");
  const selectedCount = analysis?.selected.filter(Boolean).length ?? 0;
  const showUrgent = hasUrgent && cats === null; // 승인해서 앱에 보낸 뒤에는 "확인 필요" 안내를 닫는다
  const lastDate = lastCounselDate(sessions);

  // 도움 요청을 한 피상담자로 바꾸고 일지 화면으로 가서 바로 기록을 시작할 수 있게 한다
  function openClient(id: string) {
    selectClient(id);
    window.location.hash = "journal";
  }

  /** 피상담자·일지를 골라 최근 일지로 간다. sessionId 가 있으면 그 일지를 펼쳐서 보여 준다. */
  function openHistory(id: string, sessionId: string | null = null) {
    selectClient(id);
    setFocusSessionId(sessionId);
    window.location.hash = "history";
    if (sessionId) {
      // 탭이 바뀌어 일지가 그려진 다음 그 위치로 스크롤한다
      setTimeout(() => document.getElementById(`session-${sessionId}`)?.scrollIntoView({ block: "center" }), 150);
    }
  }

  function selectClient(id: string) {
    if (id === clientId) return;
    setClientId(id);
    // 다른 사람의 일지로 분석 결과나 이전 상담 날짜가 넘어가는 일이 없도록 작성 중인 내용을 비운다
    setNote("");
    setPickedDate(null);
    setAnalysis(null);
    setCats(null);
    setError("");
  }

  function updateNote(value: string) {
    setNote(value);
    setAnalysis(null);
    setCats(null);
    setError("");
  }

  function analyze() {
    if (!note.trim()) return;
    try {
      const results = detect(note);
      setAnalysis({ note, detected: results, selected: results.map(({ kind }) => kind === "candidate") });
      setError("");
      requestAnimationFrame(() => resultsHeading.current?.focus());
    } catch {
      setError("일지를 분석하지 못했습니다. 입력 내용을 확인하고 다시 시도해 주세요.");
    }
  }

  async function approve() {
    if (!analysis || !selectedCount || sending || cats !== null) return;

    const approved = analysis.detected
      .filter((_, index) => analysis.selected[index])
      .map(({ code, level }) => ({ code, level }));
    let sessionId = analysis.sessionId;
    setSending(true);
    setError("");

    try {
      if (!sessionId) {
        sessionId = await saveSession(clientId, analysis.note, analysis.detected, counselDate);
        setAnalysis({ ...analysis, sessionId });
      }
      const result = await approveSession(sessionId, clientId, approved);
      setCats(result.cats);
    } catch {
      setError(sessionId
        ? "승인을 완료하지 못했습니다. 일지는 저장되어 있으니 다시 승인해 주세요."
        : "일지를 저장하지 못했습니다. 잠시 후 다시 시도해 주세요.");
    } finally {
      setSending(false);
    }
  }

  function toggleCandidate(index: number) {
    setAnalysis((current) => current && {
      ...current,
      selected: current.selected.map((checked, position) => position === index ? !checked : checked),
    });
  }

  const isHome = activeSection === "home";
  const todayCount = todayDate ? allSessions.filter((session) => counselDateOf(session) === todayDate).length : 0;
  const waitingCount = allSessions.filter(({ status }) => status === "pending").length;
  const crisisCount = alerts.length + allSessions.filter((session) => session.status === "pending"
    && session.detected.some(({ kind, level }) => kind === "candidate" && level === 3)).length;
  const heading = isHome
    ? { title: "상담사님, 안녕하세요", description: `오늘 상담 ${todayCount}건, 승인 기다리는 일지 ${waitingCount}건이 있어요.` }
    : PAGE_HEADING[activeSection];

  return (
    <div className="workspace">
      <header className="hero">
        <div className="hero-inner">
          <div className="topnav">
            <a className="brand" href="#home">
              <Image src="/brand/logo.png" alt="" width={34} height={37} priority />
              <strong>그로미</strong>
            </a>
            <nav className="navigation" aria-label="작업 공간">
              {NAVIGATION.map(({ id, label }) => (
                <a key={id} href={`#${id}`} aria-current={activeSection === id ? "location" : undefined}>{label}</a>
              ))}
            </nav>
            <div className="nav-user">
              <label className="client-select">
                <UserRound aria-hidden="true" />
                <span className="sr-only">피상담자 선택</span>
                <select value={clientId} onChange={(event) => selectClient(event.target.value)}>
                  {clients.map(({ id, alias }) => <option key={id} value={id}>{alias}</option>)}
                  {/* 목록에 없는 피상담자의 일지를 열었을 때, 선택칸이 다른 사람 이름을 보여 주지 않게 한다 */}
                  {!clients.some(({ id }) => id === clientId) && <option value={clientId}>알 수 없음</option>}
                </select>
              </label>
              <span className="demo-badge"><span /> {isLive ? "Firebase 연결됨" : "데모 모드"}</span>
            </div>
          </div>
          <div className={`hero-body${isHome ? "" : " compact"}`}>
            <h1>{heading.title}</h1>
            <p>{heading.description}</p>
          </div>
        </div>
      </header>

      <div className="workspace-content">
        <main className={`content${isHome ? "" : " plain"}`}>
          {isHome && (
            <div className="stat-row" role="group" aria-label="오늘 요약">
              <div className="stat-card"><span>오늘 상담</span><strong>{todayCount}<small>건</small></strong></div>
              <div className="stat-card accent"><span>승인 기다림</span><strong>{waitingCount}<small>건</small></strong></div>
              <div className="stat-card danger"><span>위기 표시</span><strong>{crisisCount}<small>건</small></strong></div>
            </div>
          )}

          {(showUrgent || alerts.length > 0) && (
            <div className="top-alerts" role="alert">
              {showUrgent && (
                <div className="notice urgent"><TriangleAlert />
                  <strong>긴급 확인이 필요한 항목이 있습니다</strong>
                  <button type="button" className="text-button" onClick={() => resultsHeading.current?.focus()}>항목 확인하기</button>
                </div>
              )}
              {alerts.slice(0, 3).map((alert) => (
                <AlertBox key={alert.id} alert={alert} alias={aliasOf(alert.clientId)} onOpenClient={openClient} />
              ))}
              {alerts.length > 3 && <p className="alert-hint">이 밖에 처리하지 않은 도움 요청이 {alerts.length - 3}건 더 있어요.</p>}
            </div>
          )}

          {isHome && todayDate && (
            <HomePanels today={todayDate} clients={clients} sessions={allSessions}
              onOpenClient={openClient} onOpenSession={openHistory} />
          )}

          <div className="dashboard">
            {activeSection === "journal" && <>
            <div className="primary-column">
              <section className="panel editor" aria-labelledby="editor-heading">
                <div className="panel-heading">
                  <span className="section-icon"><ClipboardList /></span>
                  <h2 id="editor-heading">일지 작성</h2>
                  <button type="button" className="text-button" disabled={sending} onClick={() => {
                    updateNote(EXAMPLE_NOTE);
                    noteInput.current?.focus();
                  }}>더미 예시 넣기</button>
                </div>
                <div className="editor-body">
                  <div className="editor-meta">
                    <span><UserRound aria-hidden="true" /> {client.alias}</span>
                    <label htmlFor="counsel-date">상담한 날</label>
                    <input id="counsel-date" type="date" value={counselDate} max={todayDate || undefined} disabled={sending || analysis !== null}
                      onChange={(event) => event.target.value && setPickedDate(event.target.value)} />
                  </div>
                  <label htmlFor="note">상담 내용</label>
                  <textarea id="note" ref={noteInput} value={note} disabled={sending} spellCheck={false}
                    placeholder="상담 내용을 입력하세요. 데모에서는 더미 일지만 사용해 주세요."
                    aria-describedby="local-analysis" onChange={(event) => updateNote(event.target.value)} />
                  <p id="local-analysis" className="privacy-note"><LockKeyhole /> 분석은 이 브라우저 안에서 이루어지며 외부 AI 서비스로 보내지 않아요. {isLive ? "데모 버전은 저장한 일지가 임시 클라우드 서버(Firestore)에 보관되니 더미 일지만 입력해 주세요." : "데모 모드에서는 일지가 이 브라우저 메모리에만 있어요."}</p>
                </div>
                <div className="editor-footer">
                  <button type="button" className="primary-button" disabled={!note.trim() || sending || analysis !== null} onClick={analyze}>
                    <ScanText /> 분석하기
                  </button>
                </div>
              </section>

              <section className="panel results" aria-labelledby="results-heading">
                <div className="panel-heading">
                  <span className="section-icon"><ScanText /></span>
                  <h2 id="results-heading" ref={resultsHeading} tabIndex={-1}>분석 결과</h2>
                  {analysis && <span className="summary badge">후보 {candidateCount} · 참고 {detected.length - candidateCount}</span>}
                </div>

                {analysis && detected.length > 0 ? (
                  <div className="results-body">
                    <p className="review-guidance">감지 결과는 상담사의 검토가 필요한 후보입니다. 원문 근거를 확인한 뒤 승인할 항목을 선택해 주세요.</p>
                    {hasPrivacy && <div className="notice caution" role="alert"><CircleAlert /> 일지에 개인정보가 포함되어 있습니다. 저장 전에 확인하세요</div>}
                    {(["candidate", "reference"] as const).map((group) => (
                      detected.some(({ kind }) => kind === group) && (
                        <div className="candidate-group" key={group}>
                          <h3>{group === "candidate" ? "상담사 검토 후보" : "참고 신호"}</h3>
                          <ul className="candidate-list">
                            {detected.map((candidate, index) => candidate.kind === group && (
                              <CandidateRow key={`${candidate.code}-${index}`} candidate={candidate} checked={analysis.selected[index]}
                                disabled={sending || cats !== null} onToggle={() => toggleCandidate(index)} />
                            ))}
                          </ul>
                        </div>
                      )
                    ))}
                    <EvidenceText note={analysis.note} detected={detected} />

                    <ChangePanel changes={changes} hasHistory={previousNotes.length > 0} />

                    {cats === null && (
                      <div className="approval-footer">
                        <span className="muted">{selectedCount}개 선택됨</span>
                        <button type="button" className="primary-button" disabled={!selectedCount || sending} onClick={approve}>
                          <Send /> {sending ? "승인 처리 중…" : "승인하고 앱에 보내기"}
                        </button>
                      </div>
                    )}

                    {cats !== null && (
                      <div className="success" role="status">
                        <Image src="/characters/flower_happy.png" alt="" width={44} height={44} />
                        <div>
                          <strong>{cats.length ? (isLive ? "앱으로 보냈습니다" : "앱 전송을 시뮬레이션했습니다") : "일지를 승인했습니다"}</strong>
                          <p>{cats.length ? cats.map(({ cat }) => CAT_LABEL[cat]).join(", ") : "앱에 보낼 안내 카드가 없어요."}</p>
                        </div>
                        <div className="next-actions">
                          <button type="button" className="text-button" onClick={() => { window.location.hash = "growth"; }}>성장 보상 주기</button>
                          <button type="button" className="text-button" onClick={() => { window.location.hash = "clients"; }}>상담 달력 보기</button>
                          <button type="button" className="text-button" onClick={() => {
                            updateNote("");
                            setPickedDate(null);
                            noteInput.current?.focus();
                          }}>새 일지 작성</button>
                        </div>
                      </div>
                    )}
                  </div>
                ) : (
                  <>
                    <p className="empty-text">{analysis ? "확인이 필요한 항목이 없어요." : "일지를 분석하면 확인이 필요한 항목이 여기에 표시됩니다."}</p>
                    {analysis && <ChangePanel changes={changes} hasHistory={previousNotes.length > 0} />}
                  </>
                )}
                {error && <div className="notice urgent form-error" role="alert"><CircleAlert /> {error}</div>}
              </section>
            </div>

            <aside className="context-column" aria-label="피상담자 정보">
              <section className="panel client-panel" aria-labelledby="client-heading">
                <div className="panel-heading">
                  <span className="section-icon"><UserRound /></span>
                  <h2 id="client-heading">피상담자</h2>
                </div>
                <div className="client-body">
                  <span>가명</span>
                  <strong>{client.alias}</strong>
                  <span>마지막 상담</span>
                  <strong>{lastDate ? `${formatDate(lastDate)}${todayDate ? ` (${agoLabel(daysBetween(lastDate, todayDate))})` : ""}` : "아직 없어요"}</strong>
                  <span>앱 연결</span>
                  <strong>{client.appLinked ? "연결됨" : "연결 안 됨"}</strong>
                </div>
              </section>
            </aside>
            </>}
            {activeSection === "clients" && todayDate && (
              <ClientsPanel today={todayDate} clients={clients} sessions={allSessions} selectedId={clientId} listFailed={clientsFailed}
                onSelect={selectClient} onOpenSessions={(id) => openHistory(id)} />
            )}
            {activeSection === "history" && <RecentSessions sessions={sessions} focusId={focusSessionId} />}
            {activeSection === "compare" && <ComparePanel history={history} />}
            {activeSection === "growth" && <GrowthPanel clientId={clientId} alias={client.alias} rewards={rewards} failed={rewardsFailed} />}
            {activeSection === "checkins" && <><CheckinPanel checkins={checkins} /><RequestPanel requests={requests} failed={requestsFailed} /></>}
          </div>
        </main>
      </div>
    </div>
  );
}
