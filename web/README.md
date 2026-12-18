# 마음이음 상담사 웹

## 실행

저장소 루트에서 다음 명령을 순서대로 실행하고 [http://localhost:3000](http://localhost:3000)을 여세요.

```powershell
cd web
npm ci
npm run dev
```

`더미 예시 넣기` → `분석하기`를 누르면 신체학대, 정서학대, 학교폭력, 방임, 위기, 중복학대 후보가 표시됩니다. 위기의 부정문 배지와 각 후보의 `근거 N문장 보기`를 확인한 뒤 `승인하고 앱에 보내기`를 누르면 선택한 항목의 앱 카테고리와 최근 일지가 표시됩니다.

`근거와 관련 문장`에서는 감지 근거를 노란색으로 표시합니다. 가까운 문장에 악몽이나 자책처럼 함께 살펴볼 내용이 있으면 보라색 `관련 문맥`으로 따로 표시합니다.

`npm run lint`로 코드 검사, `npm run build`로 배포 빌드를 확인합니다.

`npx tsx src/detect/eval.ts`로 `main`의 감지 엔진을, `npx tsx src/lib/local-detect/eval.ts`로 웹 화면의 감지 엔진을 더미 데이터로 평가할 수 있습니다. [평가 결과](../docs/eval-result.md)

## 팀 연동

- `src/detect/`와 `src/lib/api/`는 `docs/tasks/04-웹.md`의 계약을 따릅니다. 웹 화면의 감지는 `src/lib/local-detect/`(복합 일지 규칙)를 씁니다.
- **데이터 계층은 `src/lib/data-source.ts`가 고릅니다.** `NEXT_PUBLIC_FIREBASE_PROJECT_ID`가 있으면 Firestore(`src/lib/api/`)를 쓰고, 없으면 메모리용 `src/lib/demo-api.ts`를 씁니다. 데모 모드에서는 승인해도 앱으로 아무것도 전송되지 않으며, 화면 위쪽에 `데모 모드`라고 표시됩니다.
- Firestore 연동 시 `web/.env.example`을 `web/.env.local`로 복사한 뒤 팀에서 받은 설정값 6개를 입력하고 개발 서버를 다시 실행합니다. `.env.local`은 Git에서 제외됩니다. [Next.js 환경 변수 문서](https://nextjs.org/docs/app/guides/environment-variables)
- **저장 위치는 데모용 임시 구성입니다**(`AGENTS.md` D-13, D-22). 장비가 없어 데모 버전은 일지 원문(`note`)을 클라우드 Firestore `sessions`에 저장합니다. 실서비스에서는 기관 내 로컬 서버를 쓸 예정이며, 교체 지점은 `src/lib/api/`의 함수 계약입니다. 감지(분석)는 브라우저 안에서만 하고 외부 AI 서비스로는 보내지 않습니다. 앱으로 가는 카드(`app_feed/{id}/cards`)에는 `cat`, `level`, `createdAt`, `read`만 들어가며 원문과 내부 코드는 들어가지 않습니다. `npx tsx src/lib/api/cards.test.ts`로 확인합니다. 실제 상담 내용은 입력하지 말고 더미 일지만 사용하세요.
- Firebase 초기화 모듈은 `src/lib/firebase.ts`에 있습니다. [Firebase 웹 SDK 초기화 문서](https://firebase.google.com/docs/web/setup)
