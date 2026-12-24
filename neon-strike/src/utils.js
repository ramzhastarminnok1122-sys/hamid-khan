// utils.js — ابزارهای کمکی (ریاضی، تصادفی، برخورد)
// همه‌چیز بدون هیچ وابستگی خارجی، فقط کد خالص

export const TAU = Math.PI * 2;

export function clamp(v, min, max) {
  return v < min ? min : v > max ? max : v;
}

export function lerp(a, b, t) {
  return a + (b - a) * t;
}

export function rand(min, max) {
  return min + Math.random() * (max - min);
}

export function randInt(min, max) {
  return Math.floor(rand(min, max + 1));
}

export function choice(arr) {
  return arr[Math.floor(Math.random() * arr.length)];
}

// فاصله‌ی دو نقطه
export function dist(x1, y1, x2, y2) {
  const dx = x2 - x1;
  const dy = y2 - y1;
  return Math.hypot(dx, dy);
}

// برخورد دو دایره (برای گلوله و دشمن و پاورآپ)
export function circleHit(a, b) {
  const r = a.r + b.r;
  const dx = b.x - a.x;
  const dy = b.y - a.y;
  return dx * dx + dy * dy < r * r;
}

// انتخاب رنگ از پالت نئونی بازی
export const COLORS = {
  cyan: '#22d3ee',
  magenta: '#f0f',
  pink: '#ff2d95',
  purple: '#a855f7',
  orange: '#fb923c',
  yellow: '#facc15',
  green: '#4ade80',
  red: '#ef4444',
  white: '#ffffff',
};

// ساخت گرادیان خطی برای بدنه‌ی سفینه‌ها (مدلینگ با کد)
export function bodyGradient(ctx, x, y, r, c1, c2) {
  const g = ctx.createLinearGradient(x, y - r, x, y + r);
  g.addColorStop(0, c1);
  g.addColorStop(0.55, c2);
  g.addColorStop(1, '#0b1026');
  return g;
}

// رسم چندضلعی از روی آرایه‌ی نقاط [x,y,x,y,...]
export function poly(ctx, pts) {
  ctx.beginPath();
  ctx.moveTo(pts[0], pts[1]);
  for (let i = 2; i < pts.length; i += 2) ctx.lineTo(pts[i], pts[i + 1]);
  ctx.closePath();
}

// درخشش نئونی (glow) — سایه‌ی رنگی دور شکل
export function glow(ctx, color, blur = 16) {
  ctx.shadowColor = color;
  ctx.shadowBlur = blur;
}

export function noGlow(ctx) {
  ctx.shadowBlur = 0;
  ctx.shadowColor = 'transparent';
}
