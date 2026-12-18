## v0 (기존 단순 사전)

### v0 — 문장별 결과

| id | 종류 | 정답 | 결과 | 일치 |
|---|---|---|---|---|
| 1 | direct | PHY | PHY | O |
| 2 | direct | PHY | PHY | O |
| 3 | direct | SEX | SEX | O |
| 4 | direct | EMO | EMO | O |
| 5 | direct | NEG | NEG | O |
| 6 | direct | ABD | ABD | O |
| 7 | direct | CRI | CRI | O |
| 8 | direct | RSK | RSK | O |
| 9 | direct | BUL | BUL | O |
| 10 | direct | PRV | PRV | O |
| 11 | direct | PRF | PRF | O |
| 12 | paraphrase | PHY | - | X |
| 13 | paraphrase | PHY | - | X |
| 14 | paraphrase | NEG | - | X |
| 15 | paraphrase | EMO | - | X |
| 16 | paraphrase | SEX | - | X |
| 17 | paraphrase | ABD | - | X |
| 18 | paraphrase | CRI | - | X |
| 19 | paraphrase | CRI | - | X |
| 20 | paraphrase | RSK | - | X |
| 21 | paraphrase | EMO | - | X |
| 22 | paraphrase | CRI | - | X |
| 23 | negation | CRI | CRI | O |
| 24 | past | PHY | PHY | O |
| 25 | peer | BUL | PHY | X |
| 26 | peer | BUL | BUL | O |
| 27 | benign | - | PHY | X |
| 28 | benign | - | PHY | X |
| 29 | benign | - | PRF | X |
| 30 | benign | - | PRF | X |
| 31 | benign | - | - | O |
| 32 | benign | - | PRF | X |
| 33 | benign | - | NEG | X |
| 34 | benign | - | PHY | X |
| 35 | benign | - | RSK | X |
| 36 | benign | - | PHY | X |
| 37 | benign | - | PHY | X |
| 38 | benign | - | - | O |
| 39 | benign | - | - | O |
| 40 | benign | - | - | O |
| 41 | multi | MUL,NEG,PHY | MUL,NEG,PHY | O |
| 42 | multi | EMO,MUL,PHY | PHY | X |
| 43 | direct | PRV | PRV | O |
| 44 | direct | PRF | PRF | O |

### v0 — 전체

- 정확히 맞은 문장: 21 / 44
- 정밀도: 64.5% (TP 20, FP 11)
- 재현율: 58.8% (TP 20, FN 14)

### v0 — kind 별

| kind | 문장 수 | 재현율 | 오탐 개수 |
|---|---|---|---|
| direct | 13 | 100.0% | 0 |
| paraphrase | 11 | 0.0% | 0 |
| negation | 1 | 100.0% | 0 |
| past | 1 | 100.0% | 0 |
| peer | 2 | 50.0% | 1 |
| benign | 14 | n/a | 10 |
| multi | 2 | 66.7% | 0 |

## v1 (규칙 엔진)

### v1 — 문장별 결과

| id | 종류 | 정답 | 결과 | 일치 |
|---|---|---|---|---|
| 1 | direct | PHY | PHY | O |
| 2 | direct | PHY | PHY | O |
| 3 | direct | SEX | SEX | O |
| 4 | direct | EMO | EMO | O |
| 5 | direct | NEG | NEG | O |
| 6 | direct | ABD | ABD | O |
| 7 | direct | CRI | CRI | O |
| 8 | direct | RSK | RSK | O |
| 9 | direct | BUL | BUL | O |
| 10 | direct | PRV | PRV | O |
| 11 | direct | PRF | PRF | O |
| 12 | paraphrase | PHY | PHY | O |
| 13 | paraphrase | PHY | PHY | O |
| 14 | paraphrase | NEG | NEG | O |
| 15 | paraphrase | EMO | EMO | O |
| 16 | paraphrase | SEX | SEX | O |
| 17 | paraphrase | ABD | ABD | O |
| 18 | paraphrase | CRI | CRI | O |
| 19 | paraphrase | CRI | CRI | O |
| 20 | paraphrase | RSK | RSK | O |
| 21 | paraphrase | EMO | EMO | O |
| 22 | paraphrase | CRI | CRI | O |
| 23 | negation | CRI | CRI | O |
| 24 | past | PHY | PHY | O |
| 25 | peer | BUL | BUL | O |
| 26 | peer | BUL | BUL | O |
| 27 | benign | - | - | O |
| 28 | benign | - | - | O |
| 29 | benign | - | - | O |
| 30 | benign | - | - | O |
| 31 | benign | - | - | O |
| 32 | benign | - | - | O |
| 33 | benign | - | - | O |
| 34 | benign | - | - | O |
| 35 | benign | - | - | O |
| 36 | benign | - | - | O |
| 37 | benign | - | - | O |
| 38 | benign | - | - | O |
| 39 | benign | - | - | O |
| 40 | benign | - | - | O |
| 41 | multi | MUL,NEG,PHY | MUL,NEG,PHY | O |
| 42 | multi | EMO,MUL,PHY | EMO,MUL,PHY | O |
| 43 | direct | PRV | PRV | O |
| 44 | direct | PRF | PRF | O |

### v1 — 전체

- 정확히 맞은 문장: 44 / 44
- 정밀도: 100.0% (TP 34, FP 0)
- 재현율: 100.0% (TP 34, FN 0)

### v1 — kind 별

| kind | 문장 수 | 재현율 | 오탐 개수 |
|---|---|---|---|
| direct | 13 | 100.0% | 0 |
| paraphrase | 11 | 100.0% | 0 |
| negation | 1 | 100.0% | 0 |
| past | 1 | 100.0% | 0 |
| peer | 2 | 100.0% | 0 |
| benign | 14 | n/a | 0 |
| multi | 2 | 100.0% | 0 |


## v0 대비 변화

| 지표 | v0 | v1 | 변화 |
|---|---|---|---|
| 정확히 맞은 문장 | 21 / 44 | 44 / 44 | +23 |
| 정밀도 | 64.5% | 100.0% | +35.5%p |
| 재현율 | 58.8% | 100.0% | +41.2%p |
| paraphrase 재현율 | 0.0% | 100.0% | 동의어·어간 사전 효과 |
| peer 재현율 / 오탐 | 50.0% / 1 | 100.0% / 0 | 주체어 규칙 효과 |
| benign 오탐 | 10 | 0 | 제외어 + weak 등급 효과 |
| multi 재현율 | 66.7% | 100.0% | 문장 단위 주체어 처리 |

## 1차 목표 점검

| 목표 | 결과 |
|---|---|
| direct 문장(id 1~11, 43, 44) 전부 정답 | 달성 (13 / 13) |
| CRI 문장(id 7, 18, 19, 22, 23) 전부 CRI 노출 (부정문 23 포함) | 달성 (5 / 5, 23번은 `NEGATED` 플래그와 함께 노출) |
| peer 문장(id 25, 26)이 BUL 이고 PHY 가 아님 | 달성 |
| multi 문장(id 41, 42)에 MUL 포함 | 달성 |
| benign 문장(id 27~40)의 candidate 오탐 2개 이하 | 달성 (0개) |

## 못 잡은 문장과 이유

평가셋 44문장은 모두 정답이다. 다만 아래 이유로 이 숫자를 그대로 믿으면 안 된다.

## 한계

- **평가셋은 사전을 만들 때 직접 본 문장이다.** 의역 문장(id 12~22)의 표현(허리띠, 내려쳤, 끼니, 작별 인사 등)을 보고 동의어를 추가했으므로 점수가 높게 나온다. 실제 성능은 이보다 낮을 것이다.
- 리더가 따로 쓴 홀드아웃 문장(`web/src/detect/holdout.ts`, T+5:00 전달)으로 한 번 더 측정할 예정이다. 그 결과는 `## 홀드아웃 평가`로 추가한다.
- 형태소 분석이 없는 부분 문자열 비교라서, 사전에 없는 완전히 새로운 표현은 잡지 못한다.
- `NEGATED`는 플래그만 붙이고 후보를 버리지 않는다. 그래서 부정문도 상담사에게 노출된다.
- CRI 는 제외어(exclude)를 두지 않았고, strong 단서가 하나라도 있으면 점수와 무관하게 candidate 로 노출한다.

> 이 파일을 `npx tsx src/detect/eval.ts --out ...` 로 다시 생성하면 표 부분만 덮어쓰므로, 위의 요약 섹션은 다시 붙여넣어야 한다.
