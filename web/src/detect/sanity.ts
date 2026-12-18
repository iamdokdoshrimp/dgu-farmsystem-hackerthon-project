// 엔진 동작 점검용 스크립트. 실행: npx tsx web/src/detect/sanity.ts
import { detect } from "./index";

const samples = [
  "죽고 싶다는 생각은 전혀 없다고 분명히 말함.",
  "작년까지는 아버지에게 맞았지만 지금은 이사해서 괜찮다고 함.",
  "맞았다고 함.",
  "같은 반 친구에게 맞았다고 함. 보호자와는 문제 없음.",
  "아동은 아버지에게 맞았다고 함.\n며칠 못 먹었다고 함! 담배 얘기도 나옴?",
  "",
];
for (const s of samples) {
  console.log("NOTE:", JSON.stringify(s));
  for (const c of detect(s)) {
    console.log(`  ${c.code} ${c.kind} L${c.level} s=${c.score} [${c.flags.join(",")}] ev=${c.evidence.map((e) => `${e.start}-${e.end}`).join("|")}`);
  }
}
