import argparse
import http.client
import json
from pathlib import Path
import shlex


ENV_PATH = Path(__file__).resolve().parents[1] / ".env"
ERROR_HINTS = {
    401: "팀에서 받은 API 키를 확인하세요.",
    402: "팀 크레딧이나 키 한도를 확인하세요.",
    403: "팀 키의 접근 권한을 확인하세요.",
    404: "모델 ID와 제공 여부를 확인하세요.",
    429: "잠시 기다린 뒤 다시 실행하세요.",
}


def read_settings():
    settings = {}
    try:
        for line in ENV_PATH.read_text(encoding="utf-8-sig").splitlines():
            name, _, value = line.partition("=")
            name = name.strip().removeprefix("export ").strip()
            if name in ("OPENROUTER_API_KEY", "OPENROUTER_MODEL"):
                parts = shlex.split(value, comments=True)
                if len(parts) > 1:
                    raise ValueError
                settings[name] = parts[0] if parts else ""
    except (OSError, ValueError):
        raise SystemExit("저장소 루트의 .env 파일과 설정 형식을 확인하세요.")
    return settings


def request(key, path, payload=None):
    connection = http.client.HTTPSConnection("openrouter.ai", timeout=60)
    headers = {"Authorization": f"Bearer {key}"}
    method = "GET"
    body = None
    if payload is not None:
        method = "POST"
        headers["Content-Type"] = "application/json"
        body = json.dumps(payload).encode("utf-8")
    try:
        connection.request(method, f"/api/v1/{path}", body, headers)
        response = connection.getresponse()
        if not 200 <= response.status < 300:
            hint = ERROR_HINTS.get(response.status, "")
            raise SystemExit(f"OpenRouter 요청 실패 (HTTP {response.status}). {hint}".rstrip())
        return json.load(response)
    except (OSError, http.client.HTTPException) as error:
        raise SystemExit(f"OpenRouter 연결 실패 ({type(error).__name__}).")
    except ValueError:
        raise SystemExit("OpenRouter에서 JSON 응답을 받지 못했습니다.")
    finally:
        connection.close()


def main():
    parser = argparse.ArgumentParser(description="터미널에서 OpenRouter API를 호출합니다.")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("prompt", nargs="?", help="모델에 보낼 질문")
    mode.add_argument("--check", action="store_true", help="팀 API 키 인증 확인")
    parser.add_argument("--model", help="이번 요청에 사용할 OpenRouter 모델 ID")
    args = parser.parse_args()

    settings = read_settings()
    key = settings.get("OPENROUTER_API_KEY")
    if not key:
        raise SystemExit(".env의 OPENROUTER_API_KEY에 팀 키를 입력하세요.")
    if args.check:
        request(key, "key")
        print("OpenRouter API 키 인증 성공")
        return

    model = args.model or settings.get("OPENROUTER_MODEL")
    if not model:
        raise SystemExit(".env의 OPENROUTER_MODEL 또는 --model로 모델 ID를 지정하세요.")
    if not args.prompt.strip():
        raise SystemExit("모델에 보낼 질문을 입력하세요.")

    result = request(key, "chat/completions", {
        "model": model,
        "messages": [{"role": "user", "content": args.prompt}],
    })
    try:
        answer = result["choices"][0]["message"]["content"]
    except (IndexError, KeyError, TypeError):
        answer = None
    if not isinstance(answer, str) or not answer.strip():
        raise SystemExit("OpenRouter 응답에 답변 텍스트가 없습니다.")
    print(answer)


if __name__ == "__main__":
    main()
