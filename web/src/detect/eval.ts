// 실행: cd web && npx tsx src/detect/eval.ts
// 파일로 저장(UTF-8): npx tsx src/detect/eval.ts --out ../docs/eval-result.md
import { writeFileSync } from "node:fs";
import { keywordDetect, codesOf } from "./baseline";
import { detect } from "./index";
import { ABUSE_CODES } from "./taxonomy";
import { CASES, type Case } from "./testset";
import type { Code } from "./types";

const KINDS: Case["kind"][] = ["direct", "paraphrase", "negation", "past", "peer", "benign", "multi"];

/** 정답에도 '학대 5종 중 2개 이상이면 MUL 추가' 규칙을 적용한다. */
function expectedOf(c: Case): Code[] {
  const exp = [...c.expect];
  if (ABUSE_CODES.filter((a) => exp.includes(a)).length >= 2 && !exp.includes("MUL")) exp.push("MUL");
  return exp;
}

const fmt = (codes: Code[]) => (codes.length ? [...codes].sort().join(",") : "-");
const pct = (n: number, d: number) => (d === 0 ? "n/a" : `${((n / d) * 100).toFixed(1)}%`);

interface Row { id: number; kind: Case["kind"]; exp: Code[]; got: Code[]; ok: boolean; tp: number; fp: number; fn: number }

function score(exp: Code[], got: Code[]): Pick<Row, "ok" | "tp" | "fp" | "fn"> {
  const tp = got.filter((c) => exp.includes(c)).length;
  const fp = got.filter((c) => !exp.includes(c)).length;
  const fn = exp.filter((c) => !got.includes(c)).length;
  return { ok: fp === 0 && fn === 0, tp, fp, fn };
}

function evaluate(name: string, run: (text: string) => Code[]): string {
  const out: string[] = [];
  const rows: Row[] = CASES.map((c) => {
    const exp = expectedOf(c);
    const got = run(c.text);
    return { id: c.id, kind: c.kind, exp, got, ...score(exp, got) };
  });

  out.push(`### ${name} — 문장별 결과`);
  out.push("");
  out.push("| id | 종류 | 정답 | 결과 | 일치 |");
  out.push("|---|---|---|---|---|");
  for (const r of rows) out.push(`| ${r.id} | ${r.kind} | ${fmt(r.exp)} | ${fmt(r.got)} | ${r.ok ? "O" : "X"} |`);

  const tp = rows.reduce((s, r) => s + r.tp, 0);
  const fp = rows.reduce((s, r) => s + r.fp, 0);
  const fn = rows.reduce((s, r) => s + r.fn, 0);
  out.push("");
  out.push(`### ${name} — 전체`);
  out.push("");
  out.push(`- 정확히 맞은 문장: ${rows.filter((r) => r.ok).length} / ${rows.length}`);
  out.push(`- 정밀도: ${pct(tp, tp + fp)} (TP ${tp}, FP ${fp})`);
  out.push(`- 재현율: ${pct(tp, tp + fn)} (TP ${tp}, FN ${fn})`);
  out.push("");
  out.push(`### ${name} — kind 별`);
  out.push("");
  out.push("| kind | 문장 수 | 재현율 | 오탐 개수 |");
  out.push("|---|---|---|---|");
  for (const k of KINDS) {
    const rs = rows.filter((r) => r.kind === k);
    const ktp = rs.reduce((s, r) => s + r.tp, 0);
    const kfn = rs.reduce((s, r) => s + r.fn, 0);
    const kfp = rs.reduce((s, r) => s + r.fp, 0);
    out.push(`| ${k} | ${rs.length} | ${pct(ktp, ktp + kfn)} | ${kfp} |`);
  }
  return out.join("\n");
}

const sections: string[] = [];

// v0 (기존 단순 사전)
const v0 = (text: string): Code[] => codesOf(keywordDetect(text));
sections.push("## v0 (기존 단순 사전)\n\n" + evaluate("v0", v0));

// ── v1 비교 자리 ─────────────────────────────────────────────
// 감지 엔진(detect)이 완성되면 아래 주석을 풀어 v0 와 나란히 출력한다.
// detect() 결과 중 kind 가 "candidate" 인 코드만 비교 대상이다.
//
const v1 = (text: string): Code[] =>
  detect(text).filter((c) => c.kind === "candidate").map((c) => c.code);
sections.push("## v1 (규칙 엔진)\n\n" + evaluate("v1", v1));

const report = sections.join("\n\n") + "\n";
const outIdx = process.argv.indexOf("--out");
if (outIdx >= 0 && process.argv[outIdx + 1]) {
  writeFileSync(process.argv[outIdx + 1], report, "utf8");
  console.log(`saved: ${process.argv[outIdx + 1]}`);
} else {
  console.log(report);
}
