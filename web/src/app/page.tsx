"use client";

import {
  Activity,
  BellRing,
  ChevronDown,
  ChevronRight,
  CircleAlert,
  ClipboardList,
  FileText,
  History,
  LockKeyhole,
  ScanText,
  Send,
  ShieldCheck,
  TriangleAlert,
  UserRound,
} from "lucide-react";
import Image from "next/image";
import { useEffect, useRef, useState } from "react";
import { APP_CATEGORY, CAT_LABEL, CODE_LABEL } from "@/detect/categories";
import type { AlertDoc, Candidate, Cat, CheckinDoc, Flag, SessionDoc } from "@/detect/types";
import { approveSession, isLive, saveSession, subscribeAlerts, subscribeCheckins, subscribeRequests, subscribeSessions } from "@/lib/data-source";
import { REQUEST_LABEL, type RequestDoc } from "@/lib/api/requests";
import { detect } from "@/lib/local-detect";
import { HaruFace } from "./haru-face";
import { findSupportingContext } from "@/lib/local-detect/context";

const CLIENT_ID = "demo-child-01";
const EXAMPLE_NOTE = [
  "집에 다시 돌아가기 두렵다고 말했다. 보호자가 등을 때리고 큰 소리로 위협했다고 했다.",
  "반 친구들이 쉬는 시간마다 놀리고 따돌렸다고 했다. 보호자의 늦은 귀가로 끼니를 거르는 날이 있다고 했다.",
  "죽고 싶다는 마음은 전혀 없다고 답했다. 다음 상담 날짜를 정했다.",
].join("\n\n");

const NAVIGATION = [
  { id: "journal", label: "상담 일지", icon: FileText },
  { id: "history", label: "최근 일지", icon: History },
  { id: "checkins", label: "기분 체크인", icon: Activity },
] as const;

const PAGE_HEADING: Record<string, { title: string; description: string }> = {
  journal: { title: "상담 일지", description: "상담 내용을 입력하고, 확인이 필요한 신호를 검토해 보세요." },
  history: { title: "최근 일지", description: "일지를 누르면 감지 결과와 앱으로 보낸 카드를 볼 수 있어요. 원문은 서버에 저장되지 않아요." },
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
        <p className="notice caution note-missing"><LockKeyhole /> 일지 원문은 서버에 저장하지 않아서, 이 일지를 작성한 브라우저에서 새로고침하기 전까지만 볼 수 있어요.</p>
      )}
      {hasNote && <details className="full-note"><summary>일지 원문 전체 보기</summary><p>{session.note}</p></details>}
    </div>
  );
}

function RecentSessions({ sessions }: { sessions: SessionDoc[] }) {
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
              <li key={session.id}>
                <details className="history-item">
                  <summary>
                    <div className="history-meta">
                      <Timestamp value={session.createdAt} />
                      <span className={`badge ${session.status === "approved" ? "approved-badge" : "flag"}`}>
                        {session.status === "approved" ? "승인됨" : "대기"}
                      </span>
                    </div>
                    <p>{preview.length ? <>{preview.slice(0, 30).join("")}{preview.length > 30 && "…"}</> : "원문은 서버에 저장하지 않아요"}</p>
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

export default function Home() {
  const [note, setNote] = useState("");
  const [analysis, setAnalysis] = useState<Analysis | null>(null);
  const [cats, setCats] = useState<{ cat: Cat; level: number }[] | null>(null);
  const [error, setError] = useState("");
  const [sending, setSending] = useState(false);
  const [sessions, setSessions] = useState<SessionDoc[]>([]);
  const [alerts, setAlerts] = useState<AlertDoc[]>([]);
  const [checkins, setCheckins] = useState<CheckinDoc[]>([]);
  const [requests, setRequests] = useState<RequestDoc[]>([]);
  const [requestsFailed, setRequestsFailed] = useState(false);
  const [activeSection, setActiveSection] = useState("journal");
  const noteInput = useRef<HTMLTextAreaElement>(null);
  const resultsHeading = useRef<HTMLHeadingElement>(null);

  useEffect(() => {
    const unsubscribers = [
      subscribeSessions(CLIENT_ID, (items) => setSessions(items.toSorted((a, b) => b.createdAt - a.createdAt))),
      subscribeAlerts((items) => setAlerts(items.filter(({ clientId, handled }) => clientId === CLIENT_ID && !handled)
        .sort((a, b) => b.createdAt - a.createdAt))),
      subscribeRequests(CLIENT_ID, (items) => { setRequestsFailed(false); setRequests(items); }, () => setRequestsFailed(true)),
      subscribeCheckins(CLIENT_ID, (items) => setCheckins(items.toSorted((a, b) => b.createdAt - a.createdAt).slice(0, 20))),
    ];
    const updateNavigation = () => {
      const id = window.location.hash.slice(1);
      setActiveSection(NAVIGATION.some((item) => item.id === id) ? id : "journal");
      window.scrollTo({ top: 0 });
    };
    updateNavigation();
    window.addEventListener("hashchange", updateNavigation);

    return () => {
      unsubscribers.forEach((unsubscribe) => unsubscribe());
      window.removeEventListener("hashchange", updateNavigation);
    };
  }, []);

  const detected = analysis?.detected ?? [];
  const candidateCount = detected.filter(({ kind }) => kind === "candidate").length;
  const hasUrgent = detected.some(({ kind, level }) => kind === "candidate" && level === 3);
  const hasPrivacy = detected.some(({ code }) => code === "PRV");
  const selectedCount = analysis?.selected.filter(Boolean).length ?? 0;
  const latestAlert = alerts[0];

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
        sessionId = await saveSession(CLIENT_ID, analysis.note, analysis.detected);
        setAnalysis({ ...analysis, sessionId });
      }
      const result = await approveSession(sessionId, CLIENT_ID, approved);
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

  return (
    <div className="workspace">
      <aside className="sidebar">
        <a className="brand" href="#journal">
          <span className="brand-icon"><Image src="/characters/sprout_smile.png" alt="" width={36} height={36} priority /></span>
          <span><strong>마음이음</strong><small>상담사 워크스페이스</small></span>
        </a>
        <nav className="navigation" aria-label="작업 공간">
          {NAVIGATION.map(({ id, label, icon: Icon }) => (
            <a key={id} href={`#${id}`} aria-current={activeSection === id ? "location" : undefined}>
              <Icon /><span>{label}</span>
              {activeSection === id && <ChevronRight className="nav-arrow" />}
            </a>
          ))}
        </nav>
        <div className="sidebar-footer"><ShieldCheck /> <span>브라우저 내 분석</span></div>
      </aside>

      <div className="workspace-content">
        <header className="topbar">
          <div className="breadcrumb"><span>상담 관리</span><ChevronRight /><strong>{PAGE_HEADING[activeSection].title}</strong></div>
          <span className="demo-badge"><span /> {isLive ? "Firebase 연결됨" : "데모 모드 (앱으로 전송되지 않음)"}</span>
        </header>

        <main className="content">
          {(hasUrgent || latestAlert) && (
            <div className="top-alerts" role="alert">
              {hasUrgent && <div className="notice urgent"><TriangleAlert /><strong>긴급 확인이 필요한 항목이 있습니다</strong></div>}
              {latestAlert && (
                <div className="notice urgent"><BellRing />
                  <span><strong>피상담자가 앱에서 도움을 요청했습니다</strong> <Timestamp value={latestAlert.createdAt} /></span>
                </div>
              )}
            </div>
          )}

          <div className="page-heading">
            <h1>{PAGE_HEADING[activeSection].title}</h1>
            <p>{PAGE_HEADING[activeSection].description}</p>
          </div>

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
                  <label htmlFor="note">상담 내용</label>
                  <textarea id="note" ref={noteInput} value={note} disabled={sending} spellCheck={false}
                    placeholder="상담 내용을 입력하세요. 데모에서는 더미 일지만 사용해 주세요."
                    aria-describedby="local-analysis" onChange={(event) => updateNote(event.target.value)} />
                  <p id="local-analysis" className="privacy-note"><LockKeyhole /> 분석은 이 브라우저 안에서만 이루어지며 외부로 전송되지 않습니다.</p>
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
                        <button type="button" className="text-button" onClick={() => {
                          updateNote("");
                          noteInput.current?.focus();
                        }}>새 일지 작성</button>
                      </div>
                    )}
                  </div>
                ) : (
                  <p className="empty-text">{analysis ? "확인이 필요한 항목이 없어요." : "일지를 분석하면 확인이 필요한 항목이 여기에 표시됩니다."}</p>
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
                  <span>피상담자 ID</span>
                  <strong>{CLIENT_ID}</strong>
                </div>
              </section>
            </aside>
            </>}
            {activeSection === "history" && <RecentSessions sessions={sessions} />}
            {activeSection === "checkins" && <><CheckinPanel checkins={checkins} /><RequestPanel requests={requests} failed={requestsFailed} /></>}
          </div>
        </main>
      </div>
    </div>
  );
}
