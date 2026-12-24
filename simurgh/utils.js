// ─── ابزارهای ریاضی و گرافیک مشترک ───

export const TAU = Math.PI * 2;

export const rand = (a, b) => a + Math.random() * (b - a);
export const randInt = (a, b) => Math.floor(rand(a, b + 1));
export const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
export const lerp = (a, b, t) => a + (b - a) * t;
export const chance = (p) => Math.random() < p;

// تولید عدد تصادفی تکرارپذیر (برای چیدمان یکسان ستاره‌ها و تپه‌ها)
export function seededRandom(seed) {
  let s = seed >>> 0;
  return () => {
    s = (s * 1664525 + 1013904223) >>> 0;
    return s / 4294967296;
  };
}

// برخورد دو دایره
export function circleHit(a, b) {
  const dx = a.x - b.x, dy = a.y - b.y;
  const r = (a.r || 0) + (b.r || 0);
  return dx * dx + dy * dy < r * r;
}

// رنگ تصادفی HSL
export function hsl(h, s, l, a = 1) {
  return `hsla(${h},${s}%,${l}%,${a})`;
}

// گرادیان عمودی
export function vGrad(ctx, y1, y2, stops) {
  const g = ctx.createLinearGradient(0, y1, 0, y2);
  for (const [t, c] of stops) g.addColorStop(t, c);
  return g;
}

// دایره‌ی درخشان (هاله‌ی نور)
export function glowCircle(ctx, x, y, r, color, alpha = 1) {
  ctx.save();
  ctx.globalAlpha = alpha;
  const g = ctx.createRadialGradient(x, y, 0, x, y, r);
  g.addColorStop(0, color);
  g.addColorStop(1, 'transparent');
  ctx.fillStyle = g;
  ctx.beginPath();
  ctx.arc(x, y, r, 0, TAU);
  ctx.fill();
  ctx.restore();
}

// رسم چندضلعی از لیست نقاط
export function poly(ctx, pts, fill, stroke, lw = 1) {
  ctx.beginPath();
  ctx.moveTo(pts[0][0], pts[0][1]);
  for (let i = 1; i < pts.length; i++) ctx.lineTo(pts[i][0], pts[i][1]);
  ctx.closePath();
  if (fill) { ctx.fillStyle = fill; ctx.fill(); }
  if (stroke) { ctx.strokeStyle = stroke; ctx.lineWidth = lw; ctx.stroke(); }
}

// نمایش اعداد به صورت فارسی
const FA_DIGITS = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
export function faNum(n) {
  return String(Math.floor(n)).replace(/\d/g, (d) => FA_DIGITS[d]);
}
