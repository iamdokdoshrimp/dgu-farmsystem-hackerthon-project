# 터미널에서 OpenRouter 사용하기

Python 3.9 이상이 설치된 환경에서 저장소 루트의 `.env`에 팀에서 발급받은 `OPENROUTER_API_KEY`와 사용할 `OPENROUTER_MODEL`을 설정합니다. 키를 새로 발급받았을 때도 `.env`에서 값을 교체합니다.

저장소 루트에서 다음 명령을 실행합니다.

```sh
python3 scripts/openrouter.py --check
python3 scripts/openrouter.py '연결 완료라고 답해 줘.'
```

첫 명령은 키 인증을 확인합니다. 두 번째 명령은 `.env`의 모델에 질문을 보내고 답변을 출력합니다. 한 번의 요청에 다른 모델을 쓰려면 `--model`을 붙입니다.

```sh
python3 scripts/openrouter.py --model openai/gpt-5.3-codex '안녕하세요를 영어로 번역해 줘.'
```

질문은 OpenRouter로 전송됩니다. 개발 확인에는 일반 질문이나 더미 문장만 사용하세요.

2026-12-19에 팀 키 인증과 `openai/gpt-5.3-codex` 응답을 확인했습니다. 더미 질문에 `연결 완료`가 반환됐습니다.

- HTTP 401이면 `.env`의 팀 키를 확인합니다.
- HTTP 402이면 팀 크레딧이나 키 한도를 확인합니다.
- HTTP 403이면 팀 키의 모델 접근 권한을 확인합니다.
- HTTP 404이면 모델 ID와 제공 여부를 확인합니다.

참고 문서는 [OpenRouter 인증 안내](https://openrouter.ai/docs/api_reference/authentication)와 [채팅 응답 API](https://openrouter.ai/docs/api/api-reference/chat/create-a-chat-completion)입니다.
