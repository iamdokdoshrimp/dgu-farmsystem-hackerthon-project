import assert from "node:assert/strict";
import { deidentify } from "./deidentify.js";

const out = deidentify(
  "김하늘이 햇살초등학교에서 친구와 다퉜다. 엄마 박영희 연락처 010-1234-5678, mail a.b@test.com, 서울시 강남구 역삼동에 거주.",
  { knownNames: ["김하늘", "박영희"] }
);
console.log(out);

assert.ok(!out.includes("김하늘") && !out.includes("박영희"), "이름 마스킹");
assert.ok(!out.includes("010-1234-5678"), "전화번호 마스킹");
assert.ok(!out.includes("a.b@test.com"), "이메일 마스킹");
assert.ok(!out.includes("햇살초등학교"), "학교 마스킹");
assert.ok(!out.includes("역삼동"), "주소 마스킹");
console.log("deidentify OK");
