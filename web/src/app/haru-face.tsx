import { useId } from "react";

// 앱의 기분 얼굴(app/lib/widgets/haru_face.dart 의 mood1~5)을 SVG 로 옮긴 것이다. 100×100 좌표에서 중심은 (50, 50).
// 앱의 그림 코드와 같은 비율을 쓰므로, 얼굴을 바꾸면 양쪽을 함께 고친다.
const INK = "#4E342E";
const line = { stroke: INK, strokeWidth: 2.8, strokeLinecap: "round" as const, fill: "none" };

function DotEyes() {
  return <>
    <circle cx={42.5} cy={47} r={2.2} fill={INK} />
    <circle cx={57.5} cy={47} r={2.2} fill={INK} />
  </>;
}

function Blush() {
  return <>
    <ellipse cx={39} cy={52} rx={4} ry={2} fill="#F48FB1" fillOpacity={0.35} />
    <ellipse cx={61} cy={52} rx={4} ry={2} fill="#F48FB1" fillOpacity={0.35} />
  </>;
}

function Expression({ mood }: { mood: number }) {
  switch (mood) {
    case 1: // 눈물
      return <>
        <path d="M37 42.5 L45 38.5 M55 38.5 L63 42.5" {...line} />
        <DotEyes />
        <path d="M43 60 Q50 55 57 60" {...line} />
        <path d="M42.5 50 Q45.5 54.5 42.5 57.5 Q39.5 54.5 42.5 50 Z" fill="#64B5F6" />
        <path d="M57.5 50 Q60.5 54.5 57.5 57.5 Q54.5 54.5 57.5 50 Z" fill="#64B5F6" />
      </>;
    case 2: // 조금 힘듦
      return <>
        <path d="M37 41 L44.5 39.5 M55.5 39.5 L63 41" {...line} />
        <DotEyes />
        <path d="M43 58 Q46.5 56 50 58 Q53.5 60 57 58" {...line} />
      </>;
    case 3: // 보통
      return <>
        <DotEyes />
        <path d="M43.5 57.5 L56.5 57.5" {...line} />
      </>;
    case 4: // 조금 좋음
      return <>
        <DotEyes />
        <path d="M43 56 Q50 60.5 57 56" {...line} />
      </>;
    default: // 5: 매우 좋음
      return <>
        <path d="M37.5 49 Q42.5 43 47.5 49 M52.5 49 Q57.5 43 62.5 49" {...line} />
        <path d="M39 56 Q50 66 61 56" {...line} />
        <Blush />
      </>;
  }
}

export function HaruFace({ mood, size = 32, label }: { mood: number; size?: number; label?: string }) {
  const gradientId = useId();
  const petals = Array.from({ length: 8 }, (_, i) => i * 45);
  // 얼굴 테두리 호: 각도 0.18π ~ 0.82π
  const r = 23;
  const point = (angle: number) => `${(50 + r * Math.cos(angle)).toFixed(2)} ${(50 + r * Math.sin(angle)).toFixed(2)}`;

  return (
    <svg width={size} height={size} viewBox="0 0 100 100" role={label ? "img" : undefined}
      aria-label={label} aria-hidden={label ? undefined : true}>
      <defs>
        <radialGradient id={gradientId} cx="50%" cy="50%" r="50%">
          <stop offset="25%" stopColor="#FFECB3" />
          <stop offset="100%" stopColor="#FFD54F" />
        </radialGradient>
      </defs>
      {petals.map((angle) => (
        <ellipse key={angle} cx={50} cy={50 - 31} rx={11} ry={17.5} fill="#F48FB1" transform={`rotate(${angle} 50 50)`} />
      ))}
      <circle cx={50} cy={50} r={r} fill={`url(#${gradientId})`} />
      <path d={`M${point(Math.PI * 0.18)} A${r} ${r} 0 0 1 ${point(Math.PI * 0.82)}`}
        fill="none" stroke="#E0A93A" strokeOpacity={0.55} strokeWidth={1.8} />
      <Expression mood={mood} />
    </svg>
  );
}
