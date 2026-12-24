// background.js — پس‌زمینه‌ی فضا فقط با کد:
// سحابی (گرادیان‌های رنگی)، ستاره‌های سه‌لایه با پارالاکس، سیاره و شهاب‌سنگ

import { rand, TAU, glow, noGlow } from './utils.js';

class Star {
  constructor(w, h, layer) {
    this.layer = layer; // 0 دور، 1 وسط، 2 نزدیک
    this.reset(w, h, true);
  }
  reset(w, h, anywhere = false) {
    this.x = rand(0, w);
    this.y = anywhere ? rand(0, h) : rand(-10, -2);
    this.speed = [28, 70, 150][this.layer] + rand(0, 30);
    this.size = [1, 1.6, 2.6][this.layer];
    this.tw = rand(0, TAU); // چشمک‌زدن
  }
  update(dt, w, h) {
    this.y += this.speed * dt;
    this.tw += dt * 3;
    if (this.y > h + 4) this.reset(w, h);
  }
  draw(ctx) {
    const a = 0.45 + 0.55 * (0.5 + 0.5 * Math.sin(this.tw));
    ctx.globalAlpha = a;
    ctx.fillStyle = this.layer === 2 ? '#ffffff' : '#a5b4fc';
    ctx.fillRect(this.x, this.y, this.size, this.size * (this.layer === 2 ? 3 : 1.6));
    ctx.globalAlpha = 1;
  }
}

export class Background {
  constructor(w, h) {
    this.w = w;
    this.h = h;
    this.stars = [];
    for (let i = 0; i < 130; i++) {
      this.stars.push(new Star(w, h, i % 3));
    }
    // سحابی‌ها: دایره‌های گرادیانی بزرگ و محو
    this.nebulas = [
      { x: w * 0.25, y: h * 0.2, r: 190, c: 'rgba(88,28,135,0.35)' },
      { x: w * 0.8, y: h * 0.55, r: 230, c: 'rgba(14,116,144,0.30)' },
      { x: w * 0.4, y: h * 0.85, r: 200, c: 'rgba(190,24,93,0.22)' },
    ];
    this.meteors = [];
    this.meteorTimer = rand(2, 5);
    this.planet = { x: w * 0.82, y: h * 0.14, r: 34 };
  }

  update(dt) {
    for (const s of this.stars) s.update(dt, this.w, this.h);
    this.meteorTimer -= dt;
    if (this.meteorTimer <= 0) {
      this.meteorTimer = rand(3, 8);
      this.meteors.push({ x: rand(0, this.w * 0.7), y: rand(-20, this.h * 0.3), vx: rand(180, 260), vy: rand(120, 200), life: 1 });
    }
    for (const m of this.meteors) { m.x += m.vx * dt; m.y += m.vy * dt; m.life -= dt * 0.8; }
    this.meteors = this.meteors.filter(m => m.life > 0 && m.y < this.h + 40);
  }

  draw(ctx) {
    // آسمان شب: گرادیان عمودی
    const sky = ctx.createLinearGradient(0, 0, 0, this.h);
    sky.addColorStop(0, '#050816');
    sky.addColorStop(0.5, '#0a0f2e');
    sky.addColorStop(1, '#12082e');
    ctx.fillStyle = sky;
    ctx.fillRect(0, 0, this.w, this.h);

    // سحابی‌ها
    for (const n of this.nebulas) {
      const g = ctx.createRadialGradient(n.x, n.y, 0, n.x, n.y, n.r);
      g.addColorStop(0, n.c);
      g.addColorStop(1, 'rgba(0,0,0,0)');
      ctx.fillStyle = g;
      ctx.beginPath(); ctx.arc(n.x, n.y, n.r, 0, TAU); ctx.fill();
    }

    // سیاره‌ی حلقه‌دار (با کد)
    const p = this.planet;
    const pg = ctx.createRadialGradient(p.x - 10, p.y - 10, 4, p.x, p.y, p.r);
    pg.addColorStop(0, '#c4b5fd');
    pg.addColorStop(0.6, '#6d28d9');
    pg.addColorStop(1, '#2e1065');
    ctx.fillStyle = pg;
    ctx.beginPath(); ctx.arc(p.x, p.y, p.r, 0, TAU); ctx.fill();
    ctx.strokeStyle = 'rgba(196,181,253,0.5)';
    ctx.lineWidth = 3;
    ctx.beginPath(); ctx.ellipse(p.x, p.y, p.r * 1.7, p.r * 0.42, -0.35, 0, TAU); ctx.stroke();

    // ستاره‌ها
    for (const s of this.stars) s.draw(ctx);

    // شهاب‌سنگ‌ها
    for (const m of this.meteors) {
      glow(ctx, '#ffffff', 12);
      const g = ctx.createLinearGradient(m.x, m.y, m.x - m.vx * 0.25, m.y - m.vy * 0.25);
      g.addColorStop(0, `rgba(255,255,255,${m.life})`);
      g.addColorStop(1, 'rgba(255,255,255,0)');
      ctx.strokeStyle = g;
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.moveTo(m.x, m.y);
      ctx.lineTo(m.x - m.vx * 0.25, m.y - m.vy * 0.25);
      ctx.stroke();
      noGlow(ctx);
    }
  }
}
