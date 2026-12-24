// entities.js — مدلینگ و گرافیک همه‌ی موجودیت‌ها فقط با کد (Canvas 2D)
// سفینه‌ی بازیکن، ۴ نوع دشمن، باس، گلوله، ذرات انفجار و پاورآپ

import { TAU, rand, clamp, poly, glow, noGlow, bodyGradient, COLORS } from './utils.js';

// ─────────────────────────────────────────────
// ذرات (انفجار، جرقه، دود موتور)
// ─────────────────────────────────────────────
export class Particles {
  constructor() { this.list = []; }

  burst(x, y, color, n = 22, speed = 260) {
    for (let i = 0; i < n; i++) {
      const a = rand(0, TAU);
      const v = rand(speed * 0.2, speed);
      this.list.push({
        x, y,
        vx: Math.cos(a) * v, vy: Math.sin(a) * v,
        life: rand(0.35, 0.9), maxLife: 0.9,
        size: rand(1.5, 4.5), color,
      });
    }
  }

  trail(x, y, color) {
    this.list.push({
      x: x + rand(-3, 3), y,
      vx: rand(-15, 15), vy: rand(60, 120),
      life: rand(0.2, 0.45), maxLife: 0.45,
      size: rand(2, 4), color,
    });
  }

  update(dt) {
    for (const p of this.list) {
      p.x += p.vx * dt; p.y += p.vy * dt;
      p.vx *= 0.98; p.vy *= 0.98;
      p.life -= dt;
    }
    this.list = this.list.filter(p => p.life > 0);
  }

  draw(ctx) {
    for (const p of this.list) {
      const t = p.life / p.maxLife;
      ctx.globalAlpha = t;
      glow(ctx, p.color, 8);
      ctx.fillStyle = p.color;
      ctx.beginPath(); ctx.arc(p.x, p.y, p.size * t + 0.4, 0, TAU); ctx.fill();
    }
    ctx.globalAlpha = 1;
    noGlow(ctx);
  }
}

// ─────────────────────────────────────────────
// سفینه‌ی بازیکن — مدل با چندضلعی و گرادیان
// ─────────────────────────────────────────────
export class Player {
  constructor(w, h) {
    this.w = w; this.h = h;
    this.r = 16;
    this.reset();
  }
  reset() {
    this.x = this.w / 2;
    this.y = this.h - 110;
    this.speed = 360;
    this.fireCd = 0;
    this.fireRate = 0.16;
    this.invuln = 0;
    this.shield = 0;      // ثانیه‌های سپر فعال
    this.rapid = 0;       // ثانیه‌های شلیک سریع
    this.triple = 0;      // ثانیه‌های شلیک سه‌تایی
    this.tilt = 0;        // خم‌شدن هنگام حرکت افقی
    this.engineT = 0;
    this.alive = true;
  }

  update(dt, input, particles) {
    if (!this.alive) return;
    let dx = 0, dy = 0;
    if (input.left) dx -= 1;
    if (input.right) dx += 1;
    if (input.up) dy -= 1;
    if (input.down) dy += 1;

    // کنترل لمسی/ماوس: حرکت به سمت انگشت
    if (input.pointer.active) {
      const px = input.pointer.x - this.x;
      const py = input.pointer.y - 40 - this.y;
      const d = Math.hypot(px, py);
      if (d > 6) { dx = px / d; dy = py / d; }
    }

    const len = Math.hypot(dx, dy) || 1;
    this.x = clamp(this.x + (dx / len) * this.speed * dt, this.r, this.w - this.r);
    this.y = clamp(this.y + (dy / len) * this.speed * dt, this.h * 0.35, this.h - this.r - 8);
    this.tilt = clamp(dx * 0.35, -0.35, 0.35);

    this.engineT += dt * 18;
    particles.trail(this.x, this.y + 20, Math.random() < 0.5 ? COLORS.cyan : COLORS.orange);

    this.fireCd -= dt;
    this.invuln = Math.max(0, this.invuln - dt);
    this.shield = Math.max(0, this.shield - dt);
    this.rapid = Math.max(0, this.rapid - dt);
    this.triple = Math.max(0, this.triple - dt);
  }

  // شلیک — خروجی: آرایه‌ای از گلوله‌های جدید
  tryShoot() {
    const rate = this.rapid > 0 ? 0.07 : this.fireRate;
    if (this.fireCd > 0) return [];
    this.fireCd = rate;
    const bullets = [{ x: this.x, y: this.y - 18, vx: 0, vy: -760, r: 5, friendly: true }];
    if (this.triple > 0) {
      bullets.push({ x: this.x - 14, y: this.y - 6, vx: -90, vy: -720, r: 5, friendly: true });
      bullets.push({ x: this.x + 14, y: this.y - 6, vx: 90, vy: -720, r: 5, friendly: true });
    }
    return bullets;
  }

  draw(ctx) {
    if (!this.alive) return;
    // چشمک‌زدن هنگام آسیب‌ناپذیری
    if (this.invuln > 0 && Math.floor(this.invuln * 14) % 2 === 0) ctx.globalAlpha = 0.35;

    ctx.save();
    ctx.translate(this.x, this.y);
    ctx.rotate(this.tilt);

    // شعله‌ی موتور (متحرک با کد)
    const flame = 14 + Math.sin(this.engineT) * 4 + rand(0, 3);
    glow(ctx, COLORS.orange, 18);
    const fg = ctx.createLinearGradient(0, 16, 0, 16 + flame);
    fg.addColorStop(0, '#fef08a');
    fg.addColorStop(0.5, COLORS.orange);
    fg.addColorStop(1, 'rgba(239,68,68,0)');
    ctx.fillStyle = fg;
    poly(ctx, [-6, 16, 0, 16 + flame, 6, 16]);
    ctx.fill();

    // بدنه‌ی اصلی — سفینه‌ی جنگی با بال‌های خمیده
    glow(ctx, COLORS.cyan, 20);
    ctx.fillStyle = bodyGradient(ctx, 0, 0, 22, '#a5f3fc', '#0891b2');
    ctx.strokeStyle = '#ecfeff';
    ctx.lineWidth = 1.5;
    poly(ctx, [0, -22, 5, -6, 20, 10, 20, 16, 8, 12, 5, 18, -5, 18, -8, 12, -20, 16, -20, 10, -5, -6]);
    ctx.fill(); ctx.stroke();

    // کابین خلبان
    const cg = ctx.createRadialGradient(-2, -8, 1, 0, -6, 8);
    cg.addColorStop(0, '#ffffff');
    cg.addColorStop(1, '#0e7490');
    ctx.fillStyle = cg;
    ctx.beginPath(); ctx.ellipse(0, -6, 4.5, 8, 0, 0, TAU); ctx.fill();

    // نوارهای نورانی بال‌ها
    ctx.strokeStyle = COLORS.magenta;
    ctx.lineWidth = 2;
    ctx.beginPath(); ctx.moveTo(-18, 12); ctx.lineTo(-8, 8); ctx.stroke();
    ctx.beginPath(); ctx.moveTo(18, 12); ctx.lineTo(8, 8); ctx.stroke();

    // نوک لوله‌های شلیک
    ctx.fillStyle = '#e0f2fe';
    ctx.fillRect(-2, -24, 4, 6);
    ctx.restore();

    // سپر محافظ
    if (this.shield > 0) {
      glow(ctx, COLORS.green, 22);
      ctx.strokeStyle = `rgba(74,222,128,${0.6 + 0.4 * Math.sin(this.engineT * 0.6)})`;
      ctx.lineWidth = 2.5;
      ctx.beginPath(); ctx.arc(this.x, this.y, 30, 0, TAU); ctx.stroke();
      ctx.fillStyle = 'rgba(74,222,128,0.08)';
      ctx.beginPath(); ctx.arc(this.x, this.y, 30, 0, TAU); ctx.fill();
      noGlow(ctx);
    }
    ctx.globalAlpha = 1;
  }
}

// ─────────────────────────────────────────────
// دشمن‌ها — ۴ مدل متفاوت، همه با کد
// ─────────────────────────────────────────────
const ENEMY_TYPES = {
  drone:  { r: 15, hp: 2, speed: 120, score: 50,  color: COLORS.pink },
  weaver: { r: 14, hp: 3, speed: 95,  score: 80,  color: COLORS.purple },
  tank:   { r: 26, hp: 12, speed: 55, score: 150, color: COLORS.orange },
  gunner: { r: 16, hp: 4, speed: 80,  score: 120, color: COLORS.red },
};

export class Enemy {
  constructor(w, type, wave) {
    const t = ENEMY_TYPES[type];
    this.type = type;
    this.r = t.r;
    this.maxHp = t.hp + Math.floor(wave / 3);
    this.hp = this.maxHp;
    this.speed = t.speed + wave * 3;
    this.score = t.score;
    this.color = t.color;
    this.x = rand(30, w - 30);
    this.y = -40;
    this.t = rand(0, TAU);
    this.baseX = this.x;
    this.shootCd = rand(1, 2.5);
    this.flash = 0;
    this.dead = false;
  }

  update(dt, enemyBullets) {
    this.t += dt * 2;
    this.flash = Math.max(0, this.flash - dt * 6);
    if (this.type === 'drone') {
      this.y += this.speed * dt;
    } else if (this.type === 'weaver') {
      this.y += this.speed * dt;
      this.x = this.baseX + Math.sin(this.t * 1.6) * 70;
    } else if (this.type === 'tank') {
      this.y += this.speed * dt;
    } else if (this.type === 'gunner') {
      this.y += this.speed * dt * 0.7;
      this.shootCd -= dt;
      if (this.shootCd <= 0 && this.y > 0 && this.y < 420) {
        this.shootCd = rand(1.4, 2.4);
        enemyBullets.push({ x: this.x, y: this.y + this.r, vx: rand(-30, 30), vy: 230, r: 6, friendly: false });
      }
    }
  }

  draw(ctx) {
    ctx.save();
    ctx.translate(this.x, this.y);
    const hit = this.flash > 0.4;
    glow(ctx, this.color, 16);
    ctx.lineWidth = 2;
    ctx.strokeStyle = hit ? '#ffffff' : this.color;

    if (this.type === 'drone') {
      // لوزی چرخان با چشم وسط
      ctx.rotate(this.t * 0.7);
      ctx.fillStyle = bodyGradient(ctx, 0, 0, 16, '#fbcfe8', '#be185d');
      poly(ctx, [0, -16, 13, 0, 0, 16, -13, 0]);
      ctx.fill(); ctx.stroke();
      ctx.fillStyle = '#fff';
      ctx.beginPath(); ctx.arc(0, 0, 4, 0, TAU); ctx.fill();
    } else if (this.type === 'weaver') {
      // مثلث دوتایی (پروانه‌ای)
      ctx.fillStyle = bodyGradient(ctx, 0, 0, 15, '#e9d5ff', '#7e22ce');
      poly(ctx, [0, 14, -15, -10, 0, -4, 15, -10]);
      ctx.fill(); ctx.stroke();
      ctx.fillStyle = COLORS.yellow;
      ctx.beginPath(); ctx.arc(0, 2, 3.5, 0, TAU); ctx.fill();
    } else if (this.type === 'tank') {
      // شش‌ضلعی زره‌پوش سنگین
      ctx.fillStyle = bodyGradient(ctx, 0, 0, 28, '#fed7aa', '#c2410c');
      ctx.beginPath();
      for (let i = 0; i < 6; i++) {
        const a = (i / 6) * TAU + this.t * 0.15;
        const px = Math.cos(a) * 27, py = Math.sin(a) * 27;
        i === 0 ? ctx.moveTo(px, py) : ctx.lineTo(px, py);
      }
      ctx.closePath(); ctx.fill(); ctx.stroke();
      ctx.fillStyle = '#431407';
      ctx.beginPath(); ctx.arc(0, 0, 10, 0, TAU); ctx.fill();
      ctx.fillStyle = COLORS.red;
      ctx.beginPath(); ctx.arc(0, 0, 5, 0, TAU); ctx.fill();
    } else {
      // گانر: بدنه‌ی گرد با لوله‌ی شلیک
      ctx.fillStyle = bodyGradient(ctx, 0, 0, 17, '#fecaca', '#991b1b');
      ctx.beginPath(); ctx.arc(0, 0, 16, 0, TAU); ctx.fill(); ctx.stroke();
      ctx.fillStyle = '#450a0a';
      ctx.fillRect(-3, 8, 6, 12);
      ctx.fillStyle = COLORS.yellow;
      ctx.beginPath(); ctx.arc(0, 0, 5, 0, TAU); ctx.fill();
    }
    ctx.restore();

    // نوار جان دشمن‌های قوی
    if (this.maxHp > 4) {
      const w = this.r * 2;
      ctx.fillStyle = 'rgba(255,255,255,0.15)';
      ctx.fillRect(this.x - this.r, this.y - this.r - 10, w, 4);
      ctx.fillStyle = this.color;
      ctx.fillRect(this.x - this.r, this.y - this.r - 10, w * (this.hp / this.maxHp), 4);
    }
    noGlow(ctx);
  }
}

// ─────────────────────────────────────────────
// باس — هر ۵ موج یک‌بار
// ─────────────────────────────────────────────
export class Boss {
  constructor(w, wave) {
    this.r = 52;
    this.maxHp = 90 + wave * 14;
    this.hp = this.maxHp;
    this.x = w / 2;
    this.y = -70;
    this.w = w;
    this.t = 0;
    this.shootCd = 1;
    this.flash = 0;
    this.entered = false;
    this.dead = false;
    this.score = 1000;
    this.color = COLORS.magenta;
  }

  update(dt, enemyBullets) {
    this.t += dt;
    this.flash = Math.max(0, this.flash - dt * 6);
    if (!this.entered) {
      this.y += 60 * dt;
      if (this.y >= 110) this.entered = true;
      return;
    }
    this.x = this.w / 2 + Math.sin(this.t * 0.7) * (this.w / 2 - 70);
    this.shootCd -= dt;
    if (this.shootCd <= 0) {
      this.shootCd = 0.55;
      // شلیک شعاعی
      const n = 10;
      for (let i = 0; i < n; i++) {
        const a = (i / n) * TAU + this.t;
        enemyBullets.push({
          x: this.x, y: this.y,
          vx: Math.cos(a) * 150, vy: Math.sin(a) * 150 + 60,
          r: 6, friendly: false,
        });
      }
    }
  }

  draw(ctx) {
    ctx.save();
    ctx.translate(this.x, this.y);
    glow(ctx, this.color, 26);
    const hit = this.flash > 0.4;
    ctx.strokeStyle = hit ? '#fff' : this.color;
    ctx.lineWidth = 3;

    // بدنه‌ی باس: سفینه‌ی مادر با حلقه‌ی چرخان
    ctx.rotate(Math.sin(this.t * 0.5) * 0.08);
    ctx.fillStyle = bodyGradient(ctx, 0, 0, 54, '#f5d0fe', '#86198f');
    poly(ctx, [0, -54, 34, -30, 54, 6, 40, 34, 14, 26, 0, 44, -14, 26, -40, 34, -54, 6, -34, -30]);
    ctx.fill(); ctx.stroke();

    // حلقه‌ی انرژی چرخان
    ctx.strokeStyle = COLORS.cyan;
    ctx.lineWidth = 2;
    ctx.beginPath(); ctx.ellipse(0, 0, 66, 20, this.t * 0.8, 0, TAU); ctx.stroke();
    ctx.beginPath(); ctx.ellipse(0, 0, 66, 20, -this.t * 0.8, 0, TAU); ctx.stroke();

    // هسته‌ی مرکزی تپنده
    const pulse = 12 + Math.sin(this.t * 4) * 3;
    glow(ctx, COLORS.red, 24);
    ctx.fillStyle = COLORS.red;
    ctx.beginPath(); ctx.arc(0, 0, pulse, 0, TAU); ctx.fill();
    ctx.fillStyle = '#fff';
    ctx.beginPath(); ctx.arc(0, 0, pulse * 0.4, 0, TAU); ctx.fill();
    ctx.restore();
    noGlow(ctx);
  }
}

// ─────────────────────────────────────────────
// گلوله‌ها
// ─────────────────────────────────────────────
export function drawBullet(ctx, b) {
  glow(ctx, b.friendly ? COLORS.cyan : COLORS.red, 12);
  if (b.friendly) {
    ctx.fillStyle = '#ecfeff';
    ctx.beginPath(); ctx.ellipse(b.x, b.y, 3, 9, 0, 0, TAU); ctx.fill();
    ctx.fillStyle = COLORS.cyan;
    ctx.beginPath(); ctx.ellipse(b.x, b.y + 4, 2, 5, 0, 0, TAU); ctx.fill();
  } else {
    ctx.fillStyle = COLORS.red;
    ctx.beginPath(); ctx.arc(b.x, b.y, b.r, 0, TAU); ctx.fill();
    ctx.fillStyle = '#fecaca';
    ctx.beginPath(); ctx.arc(b.x, b.y, b.r * 0.45, 0, TAU); ctx.fill();
  }
  noGlow(ctx);
}

// ─────────────────────────────────────────────
// پاورآپ‌ها — آیکون‌ها هم با کد
// ─────────────────────────────────────────────
export const POWER_TYPES = ['rapid', 'triple', 'shield', 'bomb', 'life'];
export const POWER_INFO = {
  rapid:  { color: COLORS.yellow, label: 'R', name: 'شلیک سریع' },
  triple: { color: COLORS.cyan,   label: '3', name: 'شلیک سه‌تایی' },
  shield: { color: COLORS.green,  label: 'S', name: 'سپر' },
  bomb:   { color: COLORS.orange, label: 'B', name: 'بمب' },
  life:   { color: COLORS.pink,   label: '+', name: 'جان اضافه' },
};

export class PowerUp {
  constructor(x, y, type) {
    this.x = x; this.y = y; this.r = 14;
    this.type = type;
    this.t = rand(0, TAU);
    this.vy = 90;
  }
  update(dt) { this.t += dt * 3; this.y += this.vy * dt; }
  draw(ctx) {
    const info = POWER_INFO[this.type];
    const bob = Math.sin(this.t) * 3;
    glow(ctx, info.color, 18);
    ctx.fillStyle = 'rgba(5,10,30,0.85)';
    ctx.strokeStyle = info.color;
    ctx.lineWidth = 2;
    ctx.beginPath(); ctx.arc(this.x, this.y + bob, this.r, 0, TAU); ctx.fill(); ctx.stroke();
    ctx.fillStyle = info.color;
    ctx.font = 'bold 15px system-ui, sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(info.label, this.x, this.y + bob + 1);
    noGlow(ctx);
  }
}
