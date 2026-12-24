// ─── پس‌زمینه‌ی پارالاکس ایران — آسمان، البرز، گنبد و مناره، نخلستان ───
// همه‌چیز با کد رسم می‌شود و با گذر موج‌ها، زمان شبانه‌روز عوض می‌شود.

import { rand, seededRandom, lerp, TAU, glowCircle } from './utils.js';

// چرخه‌ی شبانه‌روز بر اساس شماره‌ی موج
// پالت‌ها: [بالای آسمان، میانه، افق، دورترین کوه، کوه میانی، تپه‌ی نزدیک]
const PALETTES = [
  { // غروب
    sky: ['#1a1a4e', '#7a3b6e', '#ff9a56'], mount: ['#2a2350', '#1e1a3c', '#14122a'],
    ground: '#0d0b1a', glow: '#ffb347', stars: 0.3, label: 'غروب',
  },
  { // شب
    sky: ['#030312', '#0a1030', '#1a2456'], mount: ['#101636', '#0a102a', '#060a1e'],
    ground: '#04060f', glow: '#cfd8ff', stars: 1, label: 'شب',
  },
  { // سحر
    sky: ['#16213e', '#5a4a7a', '#ffb98a'], mount: ['#2c2a52', '#221f40', '#181630'],
    ground: '#100e1f', glow: '#ffd9a0', stars: 0.5, label: 'سحر',
  },
  { // روز (کویری)
    sky: ['#2e6bb0', '#7fb3d9', '#f2d9a0'], mount: ['#8a7a5c', '#6e6046', '#544832'],
    ground: '#3a3122', glow: '#fff2c4', stars: 0, label: 'روز',
  },
];

function hexToRgb(hex) {
  return [parseInt(hex.slice(1, 3), 16), parseInt(hex.slice(3, 5), 16), parseInt(hex.slice(5, 7), 16)];
}
function mixHex(a, b, t) {
  const ca = hexToRgb(a), cb = hexToRgb(b);
  const c = ca.map((v, i) => Math.round(lerp(v, cb[i], t)));
  return `rgb(${c[0]},${c[1]},${c[2]})`;
}

export class Background {
  constructor(w, h) {
    this.w = w; this.h = h;
    this.scroll = 0;
    this.wave = 1;
    this.stars = [];
    this.clouds = [];
    this.meteors = [];
    this.time = 0;

    const rnd = seededRandom(1404); // سال ۱۴۰۴ شمسی!
    for (let i = 0; i < 110; i++) {
      this.stars.push({ x: rnd() * w, y: rnd() * h * 0.6, r: rnd() * 1.4 + 0.3, tw: rnd() * TAU, sp: rnd() * 2 + 1 });
    }
    for (let i = 0; i < 5; i++) {
      this.clouds.push({ x: rnd() * w, y: rnd() * h * 0.25 + 20, s: rnd() * 0.5 + 0.5, sp: rnd() * 12 + 6 });
    }
    // نقشه‌ی کوه‌ها: ارتفاع نرمال‌شده برای هر لایه
    this.mountainMaps = [this._mountainMap(rnd, 9), this._mountainMap(rnd, 13), this._mountainMap(rnd, 17)];
  }

  _mountainMap(rnd, peaks) {
    const pts = [];
    for (let i = 0; i <= peaks * 2; i++) pts.push(i % 2 === 0 ? rnd() * 0.15 : rnd() * 0.55 + 0.25);
    return pts;
  }

  // ترکیب نرم پالت فعلی با پالت موج بعدی
  _palette() {
    const phase = ((this.wave - 1) % 8) / 2; // هر ۲ موج یک پالت
    const i = Math.floor(phase) % PALETTES.length;
    const j = (i + 1) % PALETTES.length;
    const t = phase - Math.floor(phase);
    const A = PALETTES[i], B = PALETTES[j];
    return {
      sky: A.sky.map((c, k) => mixHex(c, B.sky[k], t)),
      mount: A.mount.map((c, k) => mixHex(c, B.mount[k], t)),
      ground: mixHex(A.ground, B.ground, t),
      glow: mixHex(A.glow, B.glow, t),
      stars: lerp(A.stars, B.stars, t),
      label: A.label,
    };
  }

  update(dt) {
    this.time += dt;
    this.scroll += dt * 60; // سرعت پایه‌ی اسکرول به سمت چپ (پرواز به راست)
    if (Math.random() < dt * 0.12 && this._palette().stars > 0.4) {
      this.meteors.push({ x: rand(0, this.w), y: rand(0, this.h * 0.3), vx: rand(-320, -200), vy: rand(120, 200), life: 1 });
    }
    for (const m of this.meteors) { m.x += m.vx * dt; m.y += m.vy * dt; m.life -= dt * 0.8; }
    this.meteors = this.meteors.filter((m) => m.life > 0);
  }

  draw(ctx) {
    const { w, h } = this;
    const P = this._palette();

    // ── آسمان ──
    const sky = ctx.createLinearGradient(0, 0, 0, h);
    sky.addColorStop(0, P.sky[0]);
    sky.addColorStop(0.55, P.sky[1]);
    sky.addColorStop(1, P.sky[2]);
    ctx.fillStyle = sky;
    ctx.fillRect(0, 0, w, h);

    // ── ستاره‌ها ──
    if (P.stars > 0.02) {
      for (const s of this.stars) {
        const tw = 0.5 + 0.5 * Math.sin(this.time * s.sp + s.tw);
        ctx.globalAlpha = P.stars * tw;
        ctx.fillStyle = '#fff';
        ctx.beginPath(); ctx.arc(s.x, s.y, s.r, 0, TAU); ctx.fill();
      }
      ctx.globalAlpha = 1;
      // ماه
      glowCircle(ctx, w * 0.78, h * 0.16, 46, 'rgba(255,244,214,0.25)');
      ctx.fillStyle = '#fdf3d3';
      ctx.beginPath(); ctx.arc(w * 0.78, h * 0.16, 22, 0, TAU); ctx.fill();
      ctx.fillStyle = P.sky[0];
      ctx.beginPath(); ctx.arc(w * 0.78 - 9, h * 0.16 - 5, 19, 0, TAU); ctx.fill(); // هلال
    }

    // ── شهاب‌سنگ ──
    for (const m of this.meteors) {
      ctx.strokeStyle = `rgba(255,255,255,${m.life})`;
      ctx.lineWidth = 2;
      ctx.beginPath(); ctx.moveTo(m.x, m.y); ctx.lineTo(m.x - m.vx * 0.15, m.y - m.vy * 0.15); ctx.stroke();
    }

    // ── ابرها ──
    ctx.globalAlpha = 0.25;
    ctx.fillStyle = '#ffffff';
    for (const c of this.clouds) {
      const cw = w * 1.4;
      const x = ((c.x - this.scroll * 0.1 * c.sp) % cw + cw) % cw - w * 0.2;
      const y = c.y + Math.sin(this.time * 0.5 + c.x) * 3;
      ctx.beginPath();
      ctx.ellipse(x, y, 45 * c.s, 12 * c.s, 0, 0, TAU);
      ctx.ellipse(x + 30 * c.s, y - 8 * c.s, 30 * c.s, 12 * c.s, 0, 0, TAU);
      ctx.ellipse(x - 28 * c.s, y - 5 * c.s, 26 * c.s, 10 * c.s, 0, 0, TAU);
      ctx.fill();
    }
    ctx.globalAlpha = 1;

    // ── رشته‌کوه‌های البرز (سه لایه‌ی پارالاکس) ──
    const layers = [
      { base: h * 0.66, amp: h * 0.22, sp: 0.15, col: P.mount[0] },
      { base: h * 0.78, amp: h * 0.16, sp: 0.35, col: P.mount[1] },
      { base: h * 0.9, amp: h * 0.1, sp: 0.7, col: P.mount[2] },
    ];
    layers.forEach((L, li) => {
      const map = this.mountainMaps[li];
      const seg = w / (map.length - 2);
      const off = (this.scroll * L.sp) % (seg * (map.length - 1));
      ctx.fillStyle = L.col;
      ctx.beginPath();
      ctx.moveTo(-seg - off, h);
      for (let rep = 0; rep < 3; rep++) {
        for (let i = 0; i < map.length; i++) {
          const x = rep * seg * (map.length - 1) + i * seg - off;
          ctx.lineTo(x, L.base - map[i] * L.amp);
        }
      }
      ctx.lineTo(w + seg, h);
      ctx.closePath();
      ctx.fill();
      // برف قله‌ها روی لایه‌ی اول
      if (li === 0) {
        ctx.fillStyle = `rgba(255,255,255,${0.5 + 0.4 * (1 - P.stars)})`;
        for (let rep = 0; rep < 3; rep++) {
          for (let i = 1; i < map.length - 1; i += 2) {
            if (map[i] < 0.6) continue;
            const x = rep * seg * (map.length - 1) + i * seg - off;
            const yTop = L.base - map[i] * L.amp;
            ctx.beginPath();
            ctx.moveTo(x, yTop);
            ctx.lineTo(x - seg * 0.22, yTop + L.amp * 0.12);
            ctx.lineTo(x + seg * 0.22, yTop + L.amp * 0.12);
            ctx.fill();
          }
        }
      }
    });

    // ── گنبد و مناره در دوردست (معماری ایرانی) ──
    this._drawDomes(ctx, P);

    // ── تپه‌ی نزدیک با نخلستان و بوته ──
    ctx.fillStyle = P.ground;
    ctx.beginPath();
    ctx.moveTo(0, h);
    for (let x = 0; x <= w; x += 20) {
      const y = h * 0.94 + Math.sin((x + this.scroll * 1.1) * 0.02) * 6 + Math.sin((x + this.scroll * 1.1) * 0.007) * 10;
      ctx.lineTo(x, y);
    }
    ctx.lineTo(w, h);
    ctx.closePath();
    ctx.fill();

    // نخل‌ها و بوته‌ها (تکرارشونده با اسکرول)
    const spacing = 260;
    const offG = (this.scroll * 1.4) % spacing;
    const rndG = seededRandom(7);
    for (let i = -1; i < w / spacing + 2; i++) {
      const x = i * spacing - offG + rndG() * 40;
      const y = h * 0.94 + Math.sin((x + this.scroll * 1.1) * 0.02) * 6 + Math.sin((x + this.scroll * 1.1) * 0.007) * 10;
      if ((i + Math.floor(this.scroll * 1.4 / spacing)) % 2 === 0) this._palm(ctx, x, y, 26 + rndG() * 14, P);
      else this._bush(ctx, x, y, P);
    }
  }

  // گنبد فیروزه‌ای و دو مناره — نماد معماری ایرانی
  _drawDomes(ctx, P) {
    const { w, h } = this;
    const spacing = w * 1.6;
    const x0 = ((-this.scroll * 0.25) % spacing + spacing) % spacing;
    const cx = w - x0 - spacing * 0.2;
    const baseY = h * 0.82;
    const alpha = 0.85;

    for (const cxx of [cx, cx + spacing]) {
      ctx.save();
      ctx.globalAlpha = alpha;
      // بدنه‌ی مسجد
      ctx.fillStyle = P.mount[2];
      ctx.fillRect(cxx - 46, baseY - 34, 92, 34);
      // گنبد فیروزه‌ای
      const dome = ctx.createRadialGradient(cxx, baseY - 40, 4, cxx, baseY - 40, 40);
      dome.addColorStop(0, '#7ce8dd');
      dome.addColorStop(0.7, '#2aa5a0');
      dome.addColorStop(1, '#175e62');
      ctx.fillStyle = dome;
      ctx.beginPath();
      ctx.moveTo(cxx - 34, baseY - 34);
      ctx.quadraticCurveTo(cxx - 36, baseY - 78, cxx, baseY - 88);
      ctx.quadraticCurveTo(cxx + 36, baseY - 78, cxx + 34, baseY - 34);
      ctx.closePath();
      ctx.fill();
      // سردر (طاق)
      ctx.fillStyle = '#0e2a2e';
      ctx.beginPath();
      ctx.moveTo(cxx - 12, baseY);
      ctx.quadraticCurveTo(cxx - 12, baseY - 22, cxx, baseY - 26);
      ctx.quadraticCurveTo(cxx + 12, baseY - 22, cxx + 12, baseY);
      ctx.closePath();
      ctx.fill();
      // دو مناره
      for (const mx of [cxx - 58, cxx + 58]) {
        ctx.fillStyle = P.mount[2];
        ctx.fillRect(mx - 5, baseY - 66, 10, 66);
        ctx.fillStyle = '#d4af6a';
        ctx.fillRect(mx - 6, baseY - 50, 12, 3);
        ctx.fillRect(mx - 6, baseY - 34, 12, 3);
        // کلاهک مناره
        ctx.fillStyle = '#2aa5a0';
        ctx.beginPath();
        ctx.moveTo(mx - 6, baseY - 66);
        ctx.quadraticCurveTo(mx, baseY - 82, mx + 6, baseY - 66);
        ctx.closePath();
        ctx.fill();
        // نور کوچک بالای مناره
        glowCircle(ctx, mx, baseY - 74, 8, 'rgba(255,220,140,0.5)');
      }
      ctx.restore();
    }
  }

  _palm(ctx, x, y, s, P) {
    ctx.strokeStyle = P.ground === '#3a3122' ? '#2c2418' : '#0a0814';
    ctx.lineWidth = 4;
    ctx.beginPath();
    ctx.moveTo(x, y);
    ctx.quadraticCurveTo(x - 4, y - s * 0.6, x - 2, y - s);
    ctx.stroke();
    // برگ‌های نخل
    const sway = Math.sin(this.time * 1.5 + x) * 2;
    ctx.strokeStyle = '#123a2a';
    ctx.lineWidth = 3;
    for (let a = -2.4; a <= -0.7; a += 0.55) {
      ctx.beginPath();
      ctx.moveTo(x - 2, y - s);
      ctx.quadraticCurveTo(x - 2 + Math.cos(a + sway * 0.05) * s * 0.5, y - s + Math.sin(a) * s * 0.5,
        x - 2 + Math.cos(a) * s * 0.75, y - s + Math.sin(a) * s * 0.75 + 8);
      ctx.stroke();
    }
  }

  _bush(ctx, x, y, P) {
    ctx.fillStyle = '#123a2a';
    ctx.beginPath();
    ctx.ellipse(x, y - 6, 12, 9, 0, 0, TAU);
    ctx.ellipse(x + 10, y - 4, 8, 6, 0, 0, TAU);
    ctx.ellipse(x - 9, y - 4, 8, 6, 0, 0, TAU);
    ctx.fill();
  }
}
