# ③ Firestore·감지 엔진 지시서 — 프롬프트 형식

> 먼저 `00-공통.md`의 **1장(일하는 방법)** 만 읽는다.
> **수정해도 되는 폴더**: `web/src/detect/`, `web/src/lib/api/`  (이 밖은 건드리지 않는다)
> ⚠ **이 역할이 프로젝트에서 가장 어렵다.** 분량이 크다. **막히면 30분이 아니라 바로 리더에게** 말한다.
> 순서: **👤 Firebase 만들기 → 프롬프트 2~3 (준비·v0 평가) → 프롬프트 4 (Firestore 함수, 짧게) → 프롬프트 5~7 (감지 엔진)**

## 👤 내가 직접 할 일 (AI가 대신 못 한다) — T+0:00 ~ 0:30 ⭐ 가장 먼저

> 이 부분이 늦어지면 웹·앱이 Firestore에 연결하지 못한다. **제일 먼저** 한다. 화면 모양이 조금 달라도 비슷한 이름의 메뉴를 찾으면 된다.

1. **Firebase 프로젝트 만들기**
   - 브라우저에서 `console.firebase.google.com` 접속 → **구글 계정으로 로그인**
   - **프로젝트 추가** → 이름 아무거나(예: `haru-hackathon`) → 계속
   - 애널리틱스는 **끄고(사용 안 함)** 프로젝트 만들기
2. **Firestore 데이터베이스 만들기**
   - 왼쪽 메뉴 **빌드(Build) → Firestore Database → 데이터베이스 만들기**
   - 위치: **서울(`asia-northeast3`)** 이 있으면 선택, 없으면 가까운 곳
   - 보안 규칙: **테스트 모드로 시작** 선택 → 사용 설정
3. **웹 앱 등록하고 설정값 복사**
   - 왼쪽 위 톱니바퀴 **프로젝트 설정 → 일반 → 내 앱 → 웹(`</>`) 아이콘**
   - 앱 닉네임 입력 → 앱 등록 → 화면에 나오는 `firebaseConfig` 값을 복사
   - 아래 형식으로 메모장에 정리해서 **④(웹 담당)에게 DM으로** 보낸다 (**GitHub·단체방 공개 금지**)
   ```
   NEXT_PUBLIC_FIREBASE_API_KEY=(apiKey 값)
   NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN=(authDomain 값)
   NEXT_PUBLIC_FIREBASE_PROJECT_ID=(projectId 값)
   NEXT_PUBLIC_FIREBASE_STORAGE_BUCKET=(storageBucket 값)
   NEXT_PUBLIC_FIREBASE_MESSAGING_SENDER_ID=(messagingSenderId 값)
   NEXT_PUBLIC_FIREBASE_APP_ID=(appId 값)
   ```
4. **리더를 프로젝트 멤버로 초대** (리더가 앱을 연결해야 한다)
   - **프로젝트 설정 → 사용자 및 권한 → 멤버 추가** → 리더 이메일(리더에게 물어본다) → 역할 **소유자(Owner)** 또는 **편집자(Editor)** → 추가
5. 끝나면 **리더와 ④에게 "Firebase 완료"** 라고 알린다.

---

## 프롬프트 1 — 역할·규칙 (한 번만 붙여넣기)

````text
이 저장소는 해커톤 프로젝트다. 나는 개발을 모른다. 너는 내 AI 개발 도우미다.
나는 'Firestore·감지 엔진' 담당이다. 수정해도 되는 폴더는 web/src/detect/ 와 web/src/lib/api/ 뿐이다. 그 밖의 파일은 절대 수정하지 마라. (package.json 도 건드리지 마라. 설치가 필요하면 나에게 알려라)

[프로젝트] 학대 피해아동 사후 회복 연계 플랫폼. 상담사가 웹에 상담 일지를 쓰면 '규칙'으로 위험 신호를 찾고(감지 엔진), 상담사가 승인하면 피상담자(아동) 앱에 안내 카드가 간다. 상담 원문은 앱으로 가지 않고 '카테고리 키'만 간다.

[절대 규칙]
1. 외부 AI·LLM·외부 API를 호출하는 코드를 절대 쓰지 않는다. 감지 엔진은 브라우저 안에서 규칙만으로 동작하는 순수 TypeScript다. 라이브러리 설치 없이 만든다.
2. 더미 데이터만 쓴다. 키·비밀은 커밋하지 않는다.
3. 아래 계약(타입, 함수 이름과 인자, 컬렉션, 카테고리 키)은 바꾸지 않는다. 바꿔야 할 것 같으면 멈추고 나에게 물어본다.
4. 한 번에 한 단계만 한다. 모르는 건 추측하지 말고 물어본다.
5. 내가 직접 해야 하는 일(가입·설치·콘솔 클릭)은 네가 할 수 없다. 쉬운 말로 순서를 안내하고 내가 '완료'라고 할 때까지 기다린다.
6. 각 단계가 끝나면 (a) 만든 것 3줄 요약 (b) 내가 직접 확인하는 방법(명령어 포함) (c) 정상 결과를 알려준다.

[계약 A. 앱 카테고리 5개] emergency, safety, mind, school, life
[계약 B. 내부 코드 → 카테고리 / 기본 등급]
CRI→emergency(3) / PHY→safety(3) / SEX→safety(3) / ABD→safety(3) / MUL→safety(3) / RSK→safety(2) / EMO→mind(2) / NEG→life(2) / BUL→school(1) / PRV, PRF→앱 전송 안 함(0, 상담사 경고용)

[계약 C. Firestore — 아동은 고정 ID "demo-child-01", 로그인 없음]
- sessions/{자동ID}: clientId, note, createdAt, detected(Candidate 배열), approved([{code,level}]), status("pending"|"approved")
- app_feed/demo-child-01/cards/{자동ID}: cat, level(1~3), createdAt, read(false). 상담 원문·내부 코드(PHY 등)를 절대 넣지 마라. 같은 cat 은 카드 1장으로 합치고 level 은 최댓값. PRV, PRF 는 카드를 만들지 않는다.
- alerts/{자동ID}: clientId, createdAt, handled(false)
- checkins/{자동ID}: clientId, mood(1~5), createdAt

[계약 D. 타입과 함수 — web/src/detect/types.ts 가 원본]
export type Code = "PHY"|"EMO"|"SEX"|"NEG"|"ABD"|"MUL"|"CRI"|"RSK"|"BUL"|"PRV"|"PRF";
export type Cat = "emergency"|"safety"|"mind"|"school"|"life";
export type Flag = "NEGATED"|"PAST"|"UNKNOWN_ACTOR";
export interface Evidence { start: number; end: number; text: string }   // 원문에서 문장의 위치
export interface Candidate { code: Code; kind: "candidate"|"reference"; level: 0|1|2|3; score: number; flags: Flag[]; evidence: Evidence[] }
export interface SessionDoc { id: string; clientId: string; note: string; createdAt: number; detected: Candidate[]; approved: {code: Code; level: number}[]; status: "pending"|"approved" }
export interface AlertDoc { id: string; clientId: string; createdAt: number; handled: boolean }
export interface CheckinDoc { id: string; clientId: string; mood: number; createdAt: number }
// web/src/detect/index.ts :  export function detect(note: string): Candidate[]   (정렬: level 높은 순 → score 높은 순)
// web/src/lib/api/index.ts:
//  saveSession(clientId: string, note: string, detected: Candidate[]): Promise<string>
//  approveSession(sessionId: string, clientId: string, approved: {code: Code; level: number}[]): Promise<{cats: {cat: Cat; level: number}[]}>
//  subscribeSessions(clientId: string, cb: (items: SessionDoc[]) => void): () => void
//  subscribeAlerts(cb: (items: AlertDoc[]) => void): () => void
//  subscribeCheckins(clientId: string, cb: (items: CheckinDoc[]) => void): () => void
// (createdAt 은 Firestore 에는 Timestamp 로 저장하되 함수가 돌려줄 때는 밀리초 숫자로 바꾼다)

이해했으면 "준비됨"이라고만 답해라.
````

---

## 프롬프트 2 — 시작 파일 정리 (T+0:30 ~ 1:00)

> 전제: ④가 `web/` 뼈대를 push 했어야 한다. 없으면 AI가 멈추고 알려준다. 그동안은 👤 Firebase 작업을 한다.

````text
web/ 폴더가 있는지 먼저 확인해라. 없으면 "web 뼈대가 아직 없다"고 알리고 멈춰라.
있다면 저장소의 기존 스크래치 파일을 web/src/detect/ 로 옮겨 정리한다.
- functions/src/rules/taxonomy.ts  →  web/src/detect/taxonomy.ts
- functions/src/rules/matcher.ts   →  web/src/detect/baseline.ts   (이 파일은 비교용 '기존 방식(v0)'이다. 로직은 고치지 마라)
- functions/src/eval/testset.ts    →  web/src/detect/testset.ts
정리 규칙:
- import 경로에서 '.js' 확장자를 제거하고 상대경로가 맞도록 고친다.
- taxonomy.ts 가 자체 정의한 Code 타입은, web/src/detect/types.ts 의 Code 를 import 해서 쓰도록 바꿔 중복을 없앤다. (types.ts 는 수정하지 마라)
- 원래 functions/ 폴더의 파일은 지우지 않는다. 복사만 한다.
- 오류가 없는지 확인하는 방법(예: cd web && npx tsc --noEmit)을 알려줘.
````
**확인**: 오류 없이 통과하거나, 오류가 있으면 그 메시지를 리더에게 보낸다.

---

## 프롬프트 3 — v0 기준 성적 재기 (T+1:00 ~ 1:30)

````text
web/src/detect/eval.ts 를 만든다. 목적: 기존 방식(v0)이 평가 문장에서 얼마나 맞는지 표로 보여주는 것.
- testset.ts 의 CASES(id, text, expect, kind)를 하나씩 baseline.ts 의 keywordDetect(text) 로 돌린다. 결과 코드 목록은 codesOf() 를 쓴다.
- 정답(expect)에 MUL 은 적혀 있지 않다. 정답에도 '학대 5종(PHY,EMO,SEX,NEG,ABD) 중 2개 이상이면 MUL 추가' 규칙을 적용해서 비교해라.
- 출력: 각 문장의 id / 종류 / 정답 / v0 결과 / 일치 여부(O,X) 표. 그리고 전체 정밀도·재현율, 그리고 kind(direct, paraphrase, negation, past, peer, benign, multi)별 재현율과 오탐 개수.
- 실행: cd web && npx tsx src/detect/eval.ts
- 나중에 v1(detect)을 같은 표에 나란히 출력할 수 있도록, v1 결과를 비교하는 자리를 주석으로 남겨라 (detect 의 candidate 만 비교 대상).
실행 결과를 보여주고, 출력 전체를 docs/eval-result.md 에 '## v0 (기존 단순 사전)' 제목으로 저장해라.
````
**확인**: 표가 출력된다. 결과를 리더에게 보여준다. (v0에서 `패턴`·`새끼`·`2018년` 같은 문장이 오탐으로 나오는 게 정상이다)

---

## 프롬프트 4 — Firestore 함수 (T+1:30 ~ 2:30) ⭐ 짧게 끝내기

> ④·①의 통합에 필요하므로 **엔진보다 먼저** 끝낸다. 전제: ④가 `web/src/lib/firebase.ts`(`db` export)와 `.env.local`을 만들어둔 상태.

````text
web/src/lib/api/index.ts 의 함수 껍데기(지금은 메모리 임시 구현)를 진짜 Firestore 구현으로 교체해라. 함수 이름과 인자·반환 타입은 계약 D 그대로 유지한다. 절대 바꾸지 마라.
Firestore 인스턴스는 web/src/lib/firebase.ts 가 export 하는 db 를 import 해서 쓴다. (firebase 패키지는 이미 설치되어 있다. 새 패키지가 필요하면 설치하지 말고 알려라)
1. saveSession: sessions 에 { clientId, note, createdAt: serverTimestamp(), detected, approved: [], status: "pending" } 저장 후 문서 ID 반환.
2. approveSession: (1) sessions/{sessionId} 를 approved, status:"approved" 로 갱신 (2) approved 의 각 code 를 web/src/detect/categories.ts 의 매핑으로 앱 카테고리로 변환. 매핑이 null(PRV, PRF)인 것은 제외 (3) 같은 cat 은 하나로 합치고 level 은 최댓값 (4) app_feed/{clientId}/cards 에 { cat, level, createdAt: serverTimestamp(), read:false } 로 카드 생성. 상담 원문과 내부 코드는 카드에 절대 넣지 마라. 반환값은 { cats: [{cat, level}] }.
3. subscribeSessions: sessions 에서 clientId 가 같은 문서를 createdAt 내림차순으로 onSnapshot 구독. 콜백에 SessionDoc[] (createdAt 은 밀리초 숫자) 전달. 구독 해제 함수를 반환한다.
4. subscribeAlerts, subscribeCheckins: 각각 alerts, checkins 컬렉션을 onSnapshot 구독 (createdAt 내림차순, 최근 20개). 
Firestore 복합 인덱스 오류가 나면 그 메시지를 알려라(오류 링크가 있다).
확인 방법: 웹 화면(또는 임시 스크립트)에서 saveSession → approveSession 을 호출한 뒤 Firebase 콘솔에서 sessions 와 app_feed/demo-child-01/cards 에 문서가 생기고, 카드에 note 와 내부 코드가 없는지 눈으로 확인하는 방법을 알려줘.
````
**확인(Firebase 콘솔)**: `app_feed` 카드에 `cat`·`level`만 있고 **일지 내용이 없다.**

---

## 프롬프트 5 — 감지 엔진 ① 뼈대 (T+2:30 ~ 3:30)

````text
web/src/detect/index.ts 의 임시 detect() 를 진짜 규칙 엔진으로 교체한다. 시그니처 detect(note: string): Candidate[] 는 유지한다. 순수 TypeScript, 외부 호출·라이브러리 없음. 다음 1~6번을 구현해라.
1. 문장 나누기: '.', '?', '!', 줄바꿈 기준. 각 문장의 원문 위치(start, end)를 기억한다.
2. 정규화: 문장에서 공백·특수문자를 제거하고 소문자로. (매칭용. 원문 위치 정보는 따로 보존)
3. 사전 두 등급: taxonomy.ts 의 키워드를 코드별로 strong(확실한 단서, +3점)과 weak(애매한 단서, +1점)로 나눈다.
   - weak 로 내릴 것: 무서워, 담배, 혼자 있어, 미친, 새끼, 물었, 다쳤, 부었, 멍, 놀려, 무시해, 단톡방
   - 삭제할 것: '패', '18', 'ㅗ' 같은 한 글자·숫자 키워드
   사전은 web/src/detect/rules.ts 에 코드별 { strong: string[], weak: string[], exclude: string[] } 로 정리한다.
4. 제외어(exclude): 문장에 이 말이 있으면 해당 단서를 무효로 한다. 예: 패턴, 새끼손가락, 2018, 답이맞, 정답, 넘어져, 영화, 게임
5. 어간 위주: 어미를 떼고 앞부분만 등록한다. 예: '쓸모없대'→'쓸모없', '말하지말래'→'말하지말'. (일지는 '~다고 함', '~했음' 같은 말투)
6. 동의어 추가: 허리띠, 혁대, 내려쳤, 끼니, 건드렸, 작별인사, 삶을정리, 없어지면, 잘있으라 등 의역 표현을 코드에 맞게 추가해라. 추가한 동의어 목록을 알려줘.
이 단계에서는 점수 계산까지만 하고, 코드별로 '문장 점수의 최댓값'을 구한다. 결과를 점수 ≥3 이면 kind:"candidate", 1~2 이면 "reference", 0 이면 제외한다. level 은 계약 B 의 기본 등급(PRV, PRF 는 0). evidence 는 점수가 나온 문장들의 {start,end,text}.
끝나면 eval.ts 가 v1 도 나란히 출력하도록 갱신하고 실행 결과를 보여줘. (v1 은 detect() 결과 중 kind가 candidate 인 코드만 비교)
````
**확인**: `cd web && npx tsx src/detect/eval.ts` → v0 대비 v1 표. 리더에게 보낸다.

---

## 프롬프트 6 — 감지 엔진 ② 주체어·점수·MUL (T+3:30 ~ 4:30)

````text
감지 엔진에 다음 7~13번을 추가해라. 한 번에 하나씩 구현하고 매번 eval 을 돌려 결과가 나빠지지 않는지 확인해라.
7. 주체어로 학대 vs 학교폭력 구분 (문장 단위):
   - 보호자 말(엄마, 아빠, 어머니, 아버지, 새아빠, 새엄마, 부모, 보호자, 할머니, 할아버지, 삼촌, 이모, 고모, 친척)이 문장에 있으면, 학대 계열(PHY, EMO, SEX, NEG, ABD) 점수에 +2.
   - 또래 말(친구, 선배, 후배, 같은반, 애들, 동급생)만 있고 보호자 말이 없으면, 학대 계열 행위 단서(예: 맞았)의 점수는 학대 계열이 아니라 BUL 에 준다. ('친구에게 맞았다'는 PHY 가 아니라 BUL)
   - 둘 다 없으면 학대 계열로 두되 flags 에 "UNKNOWN_ACTOR" 를 넣는다.
8. 점수 합산: 코드별로 문장 점수를 구하고 코드 점수는 문장들 중 최댓값.
9. CRI 예외: CRI 는 strong 단서가 하나라도 있으면 점수와 무관하게 kind:"candidate". 부정문이어도 노출한다.
10. 플래그: NEGATED — 단서 뒤 8글자 안에 '않','없','아니','안' 이 있으면 플래그만 붙이고 절대 버리지 마라. PAST — 문장에 '예전','작년','어릴','그때','했었' 이 있으면 flags 에 "PAST", level 을 1 낮춘다(최소 1).
11. level: 계약 B 의 기본 등급. weak 단서만 걸린 코드는 level 을 1 낮춘다(최소 1).
12. MUL: 학대 5종 중 2개 이상이 kind:"candidate" 이면 MUL candidate(level 3)를 추가한다.
13. PRV(개인정보)·PRF(욕설): taxonomy.ts 의 PRV_PATTERNS 정규식과 PRF 사전으로 감지. level 0, kind "candidate".
14. evidence: 점수가 나온 문장들의 {start, end, text} (문장 전체).
15. 정렬: level 높은 순 → score 높은 순.
각 번호가 끝날 때마다 eval 결과(정확히 맞은 문장 수)를 알려줘.
````

---

## 프롬프트 7 — 목표 점검과 결과 문서 (T+4:30 ~ 5:00, 이후 보강)

````text
현재 detect() 를 testset.ts 평가셋으로 점검해서 아래 1차 목표 달성 여부를 표로 알려줘.
- direct 문장(id 1~11, 43, 44) 전부 정답
- CRI 문장(id 7, 18, 19, 22, 23)이 전부 CRI 로 노출 (부정문 23 포함)
- peer 문장(id 25, 26)이 BUL 이고 PHY 가 아님
- multi 문장(id 41, 42)에 MUL 포함
- benign 문장(id 27~40)에서 kind:"candidate" 오탐 2개 이하
달성하지 못한 항목마다 원인(사전 부족인지, 규칙 문제인지)과 고칠 방법을 제안해라. 내가 '고쳐줘'라고 하면 고쳐라. 단 CRI 단서나 NEGATED 플래그를 버리는 방식으로 해결하지 마라.
그리고 docs/eval-result.md 에 아래를 정리해라.
1) v0 결과 2) v1 결과 3) v0 대비 변화(재현율, 오탐) 4) 못 잡은 문장과 이유 5) 한계: 평가셋은 개발에 사용한 문장이므로 점수가 높게 나올 수 있다는 점, 리더가 따로 쓴 홀드아웃 문장(web/src/detect/holdout.ts, T+5:00 전달)으로 한 번 더 측정할 예정이라는 점.
````

---

## 프롬프트 8 — 홀드아웃 평가 (T+5:00 이후, 리더가 문장을 주면)

````text
리더가 web/src/detect/holdout.ts 를 올렸다. 이 문장들은 사전을 만들 때 보지 않은 새 문장이다.
eval.ts 가 holdout 문장도 같은 방식으로 v0 와 v1 을 비교해서 출력하게 하고, 결과를 docs/eval-result.md 에 '## 홀드아웃 평가' 로 추가해라.
못 잡은 문장은 '사전에 추가해서 고칠지, 한계로 남길지' 구분해서 알려줘. 홀드아웃에서 틀린 문장을 사전에 추가했다면 그 사실을 문서에 반드시 적어라(점수가 부풀려질 수 있으므로).
````

---

## 완료 기준
- [ ] `detect()`가 임시 샘플이 아니라 **실제 규칙**으로 동작한다
- [ ] 1차 목표 달성 (못 한 항목은 이유와 함께 `docs/eval-result.md`에 기록)
- [ ] 승인 → `app_feed` 카드 생성이 동작하고, **카드에 원문·내부 코드가 없다**
- [ ] 외부 호출이 없다 (`00-공통.md` 7장 grep으로 확인)
- [ ] 계약 D의 함수 이름·인자가 바뀌지 않았다

## 시간이 밀리면
**7번(주체어)과 10번(플래그)을 단순화**하고, 1~6, 8, 9, 11~15로 먼저 완성한다. 가장 지키려는 것은 **"CRI는 부정문이어도 반드시 노출"** 이다.
