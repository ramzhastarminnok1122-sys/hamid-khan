// ─── موجودیت‌های بازی — مدلینگ کامل با Canvas، بدون هیچ تصویر ───

import { TAU, rand, clamp, glowCircle, poly } from './utils.js';

// ─── سیستم ذرات (انفجار، پَر، جرقه) ───
export class Particles {
  constructor() { this.list = []; }

  add(p) {
    if (this.list.length < 500) this.list.push(p);
  }

  burst(x, y, color, n = 12, speed = 220) {
    for (let i = 0; i < n; i++) {
      const a = rand(0, TAU), s = rand(speed * 0.3, speed);
      this.add({ x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, life: rand(0.3, 0.7), maxLife: 0.7, r: rand(2, 4), color, drag: 0.92, grav: 0 });
    }
  }

  feathers(x, y, n = 10) {
    for (let i = 0; i < n; i++) {
      this.add({ x, y, vx: rand(-120, 120), vy: rand(-140, 20), life: rand(0.6, 1.1), maxLife: 1.1, r: rand(3, 6), color: ['#ff5c8a', '#ff8a4c', '#ffd166', '#7ce8dd'][i % 4], drag: 0.96, grav: 140, feather: true, rot: rand(0, TAU) });
    }
  }

  sparks(x, y, color, n = 5) {
    for (let i = 0; i < n; i++) {
      const a = rand(0, TAU), s = rand(60, 180);
      this.add({ x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, life: rand(0.15, 0.35), maxLife: 0.35, r: rand(1.5, 3), color, drag: 0.9, grav: 0 });
    }
  }

  update(dt) {
    for (const p of this.list) {
      p.x += p.vx * dt; p.y += p.vy * dt;
      p.vx *= Math.pow(p.drag, dt * 60);
      p.vy = p.vy * Math.pow(p.drag, dt * 60) + p.grav * dt;
      p.life -= dt;
      if (p.rot !== undefined) p.rot += dt * 5;
    }
    this.list = this.list.filter((p) => p.life > 0);
  }

  draw(ctx) {
    for (const p of this.list) {
      const a = clamp(p.life / p.maxLife, 0, 1);
      ctx.globalAlpha = a;
      ctx.fillStyle = p.color;
      if (p.feather) {
        // پَر کوچک
        ctx.save();
        ctx.translate(p.x, p.y);
        ctx.rotate(p.rot);
        ctx.beginPath();
        ctx.ellipse(0, 0, p.r, p.r * 0.4, 0, 0, TAU);
        ctx.fill();
        ctx.restore();
      } else {
        ctx.beginPath();
        ctx.arc(p.x, p.y, p.r * a + 0.5, 0, TAU);
        ctx.fill();
      }
    }
    ctx.globalAlpha = 1;
  }
}

// ─── سیمرغ — قهرمان بازی ───
export class Simurgh {
  constructor(w, h) {
    this.w = w; this.h = h;
    this.x = w * 0.28;
    this.y = h * 0.5;
    this.r = 18;
    this.lives = 3;
    this.maxLives = 5;
    this.shootTimer = 0;
    this.shootDelay = 0.24;
    this.rapidTimer = 0;   // شلیک سریع
    this.tripleTimer = 0;  // شلیک سه‌تایی
    this.shield = false;
    this.invuln = 0;       // مصونیت پس از برخورد
    this.bombs = 1;
    this.wing = 0;         // فاز بال‌زدن
    this.tilt = 0;
  }

  update(dt, input, particles) {
    const speed = 340;
    let dx = 0, dy = 0;
    if (input.left) dx -= 1;
    if (input.right) dx += 1;
    if (input.up) dy -= 1;
    if (input.down) dy += 1;
    if (input.pointer.active) {
      const px = input.pointer.x - this.x, py = input.pointer.y - this.y;
      const d = Math.hypot(px, py);
      if (d > 2) { dx = px / d; dy = py / d; }
    } else if (dx && dy) { dx *= 0.707; dy *= 0.707; }

    this.x = clamp(this.x + dx * speed * dt, this.r, this.w - this.r);
    this.y = clamp(this.y + dy * speed * dt, this.r + 6, this.h - this.r - 6);
    this.tilt += ((dy * 0.4) - this.tilt) * Math.min(1, dt * 8);
    this.wing += dt * 12;

    this.rapidTimer = Math.max(0, this.rapidTimer - dt);
    this.tripleTimer = Math.max(0, this.tripleTimer - dt);
    this.invuln = Math.max(0, this.invuln - dt);
    this.shootTimer -= dt;

    // ردّ پَرها پشت سیمرغ
    if (Math.random() < dt * 20) {
      particles.add({ x: this.x - 16, y: this.y + rand(-6, 6), vx: rand(-70, -30), vy: rand(-20, 30), life: 0.5, maxLife: 0.5, r: rand(1.5, 3), color: ['#ff8a4c', '#ffd166', '#ff5c8a'][Math.floor(rand(0, 3))], drag: 0.95, grav: 0, feather: true, rot: rand(0, TAU) });
    }
  }

  // شلیک خودکار
  tryShoot() {
    if (this.shootTimer > 0) return [];
    this.shootTimer = this.rapidTimer > 0 ? this.shootDelay * 0.45 : this.shootDelay;
    const bullets = [new Arrow(this.x + 18, this.y, 0)];
    if (this.tripleTimer > 0) {
      bullets.push(new Arrow(this.x + 14, this.y - 6, -0.22));
      bullets.push(new Arrow(this.x + 14, this.y + 6, 0.22));
    }
    return bullets;
  }

  hit(particles) {
    if (this.invuln > 0) return false;
    if (this.shield) {
      this.shield = false;
      this.invuln = 1;
      particles.burst(this.x, this.y, '#7ce8dd', 16);
      return false;
    }
    this.lives--;
    this.invuln = 2;
    particles.feathers(this.x, this.y, 12);
    return true;
  }

  draw(ctx) {
    ctx.save();
    ctx.translate(this.x, this.y);
    ctx.rotate(this.tilt);
    if (this.invuln > 0 && Math.floor(this.invuln * 12) % 2 === 0) ctx.globalAlpha = 0.35;

    const flap = Math.sin(this.wing);

    // هاله‌ی گرم سیمرغ
    glowCircle(ctx, 0, 0, 34, 'rgba(255,160,90,0.28)');

    // بال‌ها (بال زدن)
    for (const side of [-1, 1]) {
      const wy = side * (8 + flap * 8);
      ctx.fillStyle = '#e0563e';
      ctx.beginPath();
      ctx.moveTo(2, 0);
      ctx.quadraticCurveTo(-4, wy * 0.9, -16, wy * 1.4);
      ctx.quadraticCurveTo(-8, wy * 0.4, -10, 0);
      ctx.closePath();
      ctx.fill();
      // نوک طلایی بال
      ctx.fillStyle = '#ffd166';
      ctx.beginPath();
      ctx.moveTo(-12, wy * 1.25);
      ctx.quadraticCurveTo(-16, wy * 1.4, -16, wy * 1.1);
      ctx.closePath();
      ctx.fill();
    }

    // دم بلند و رنگارنگ
    const tailColors = ['#ff5c8a', '#ff8a4c', '#ffd166', '#7ce8dd'];
    for (let i = 0; i < 4; i++) {
      ctx.strokeStyle = tailColors[i];
      ctx.lineWidth = 3;
      ctx.beginPath();
      ctx.moveTo(-12, 0);
      ctx.quadraticCurveTo(-22, (i - 1.5) * 4 + Math.sin(this.wing * 0.5 + i) * 2, -30, (i - 1.5) * 6);
      ctx.stroke();
    }

    // بدن
    const body = ctx.createLinearGradient(-14, 0, 14, 0);
    body.addColorStop(0, '#c23a4e');
    body.addColorStop(0.6, '#ff8a4c');
    body.addColorStop(1, '#ffd166');
    ctx.fillStyle = body;
    ctx.beginPath();
    ctx.ellipse(0, 0, 14, 8, 0, 0, TAU);
    ctx.fill();

    // سر و تاج
    ctx.fillStyle = '#ffd166';
    ctx.beginPath(); ctx.arc(11, -3, 6, 0, TAU); ctx.fill();
    ctx.fillStyle = '#e0563e';
    ctx.beginPath(); ctx.arc(13, -5, 3, 0, TAU); ctx.fill();
    // منقار
    ctx.fillStyle = '#fff3d6';
    ctx.beginPath();
    ctx.moveTo(16, -4); ctx.lineTo(22, -2); ctx.lineTo(16, 0);
    ctx.closePath(); ctx.fill();
    // چشم
    ctx.fillStyle = '#1a1a2e';
    ctx.beginPath(); ctx.arc(12, -4, 1.4, 0, TAU); ctx.fill();
    // پرهای تاج
    ctx.strokeStyle = '#ff5c8a';
    ctx.lineWidth = 2;
    for (let i = 0; i < 3; i++) {
      ctx.beginPath();
      ctx.moveTo(10 + i * 2, -8);
      ctx.quadraticCurveTo(8 + i * 3, -14 - i, 6 + i * 4, -12 - i * 2);
      ctx.stroke();
    }
    ctx.restore();

    // سپر
    if (this.shield) {
      ctx.save();
      ctx.strokeStyle = 'rgba(124,232,221,0.8)';
      ctx.lineWidth = 2.5;
      ctx.setLineDash([6, 4]);
      ctx.lineDashOffset = -this.wing * 4;
      ctx.beginPath(); ctx.arc(this.x, this.y, this.r + 10, 0, TAU); ctx.stroke();
      ctx.restore();
    }
  }
}

// ─── تیرِ نورانی سیمرغ ───
export class Arrow {
  constructor(x, y, angle) {
    this.x = x; this.y = y;
    this.vx = Math.cos(angle) * 560;
    this.vy = Math.sin(angle) * 560;
    this.r = 4;
    this.dead = false;
  }
  update(dt) { this.x += this.vx * dt; this.y += this.vy * dt; }
  draw(ctx) {
    ctx.save();
    ctx.translate(this.x, this.y);
    ctx.rotate(Math.atan2(this.vy, this.vx));
    glowCircle(ctx, 0, 0, 12, 'rgba(255,209,102,0.5)');
    ctx.fillStyle = '#ffd166';
    ctx.beginPath();
    ctx.moveTo(8, 0); ctx.lineTo(-4, -3); ctx.lineTo(-1, 0); ctx.lineTo(-4, 3);
    ctx.closePath(); ctx.fill();
    ctx.restore();
  }
}

// ─── تیر دشمن (آتش) ───
export class Fireball {
  constructor(x, y, vx, vy) {
    this.x = x; this.y = y; this.vx = vx; this.vy = vy;
    this.r = 6; this.dead = false; this.t = rand(0, TAU);
  }
  update(dt) { this.x += this.vx * dt; this.y += this.vy * dt; this.t += dt * 10; }
  draw(ctx) {
    glowCircle(ctx, this.x, this.y, 12, 'rgba(255,90,60,0.6)');
    ctx.fillStyle = '#ff7b3d';
    ctx.beginPath(); ctx.arc(this.x, this.y, this.r + Math.sin(this.t) * 1, 0, TAU); ctx.fill();
    ctx.fillStyle = '#ffe2b0';
    ctx.beginPath(); ctx.arc(this.x, this.y, this.r * 0.45, 0, TAU); ctx.fill();
  }
}

// ─── دشمن‌ها: مار، کرکس، دیوِ سنگی، اژدهای کوچک ───
const ENEMY_TYPES = {
  snake:  { hp: 1, r: 14, score: 50,  color: '#4caf50' },
  vulture:{ hp: 2, r: 16, score: 80,  color: '#8d6e63' },
  demon:  { hp: 5, r: 22, score: 150, color: '#7b5ea7' },
  drake:  { hp: 3, r: 18, score: 120, color: '#d84343' },
};

export class Enemy {
  constructor(w, h, type, wave) {
    const cfg = ENEMY_TYPES[type];
    this.type = type;
    this.w = w; this.h = h;
    this.x = w + cfg.r + 10;
    this.y = rand(40, h * 0.88);
    this.baseY = this.y;
    this.r = cfg.r;
    this.hp = cfg.hp + Math.floor(wave / 6);
    this.maxHp = this.hp;
    this.score = cfg.score;
    this.t = rand(0, TAU);
    this.shootTimer = rand(1.5, 3.5);
    this.dead = false;
    this.speed = (type === 'snake' ? 150 : type === 'vulture' ? 120 : type === 'drake' ? 100 : 65) + wave * 4;
    this.flash = 0;
  }

  update(dt, player, enemyBullets) {
    this.t += dt;
    this.x -= this.speed * dt;
    this.flash = Math.max(0, this.flash - dt);

    if (this.type === 'snake') this.y = this.baseY + Math.sin(this.t * 6) * 26;
    else if (this.type === 'vulture') this.y = this.baseY + Math.sin(this.t * 2.2) * 40;
    else if (this.type === 'drake') this.y += clamp(player.y - this.y, -90 * dt, 90 * dt);

    // شلیک به سمت بازیکن
    this.shootTimer -= dt;
    const canShoot = this.type === 'demon' || this.type === 'drake' || (this.type === 'vulture' && Math.random() < 0.5);
    if (this.shootTimer <= 0 && canShoot && this.x < this.w - 10) {
      this.shootTimer = this.type === 'demon' ? rand(1.8, 2.6) : rand(2, 3);
      const a = Math.atan2(player.y - this.y, player.x - this.x);
      const spd = 190;
      enemyBullets.push(new Fireball(this.x - this.r, this.y, Math.cos(a) * spd, Math.sin(a) * spd));
    }
  }

  damage() { this.hp--; this.flash = 0.1; return this.hp <= 0; }

  draw(ctx) {
    ctx.save();
    ctx.translate(this.x, this.y);
    const flash = this.flash > 0;
    if (this.type === 'snake') this._drawSnake(ctx, flash);
    else if (this.type === 'vulture') this._drawVulture(ctx, flash);
    else if (this.type === 'demon') this._drawDemon(ctx, flash);
    else this._drawDrake(ctx, flash);

    // نوار جان برای دشمنان جان‌دار
    if (this.maxHp > 2 && this.hp < this.maxHp) {
      ctx.fillStyle = 'rgba(0,0,0,0.5)';
      ctx.fillRect(-this.r, -this.r - 10, this.r * 2, 4);
      ctx.fillStyle = '#7ce8dd';
      ctx.fillRect(-this.r, -this.r - 10, this.r * 2 * (this.hp / this.maxHp), 4);
    }
    ctx.restore();
  }

  _drawSnake(ctx, flash) {
    // بدن موج‌دار مار
    ctx.strokeStyle = flash ? '#fff' : '#4caf50';
    ctx.lineWidth = 7;
    ctx.lineCap = 'round';
    ctx.beginPath();
    for (let i = 0; i < 5; i++) {
      const px = i * 8 - 8, py = Math.sin(this.t * 6 + i * 1.2) * 5;
      if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
    }
    ctx.stroke();
    // سر
    ctx.fillStyle = flash ? '#fff' : '#66bb6a';
    ctx.beginPath(); ctx.arc(-10, 0, 7, 0, TAU); ctx.fill();
    // چشم‌ها و زبان
    ctx.fillStyle = '#ff5252';
    ctx.beginPath(); ctx.arc(-12, -2, 1.5, 0, TAU); ctx.arc(-12, 2, 1.5, 0, TAU); ctx.fill();
    ctx.strokeStyle = '#ff1744'; ctx.lineWidth = 1.5;
    ctx.beginPath(); ctx.moveTo(-17, 0); ctx.lineTo(-22, -2 + Math.sin(this.t * 10)); ctx.stroke();
  }

  _drawVulture(ctx, flash) {
    const flap = Math.sin(this.t * 8);
    // بال‌های پهن
    ctx.fillStyle = flash ? '#fff' : '#5d4037';
    for (const s of [-1, 1]) {
      ctx.beginPath();
      ctx.moveTo(0, 0);
      ctx.quadraticCurveTo(8, s * (10 + flap * 10), 16, s * (16 + flap * 14));
      ctx.quadraticCurveTo(4, s * 8, 0, 0);
      ctx.fill();
    }
    // بدن و سر کچل
    ctx.fillStyle = flash ? '#fff' : '#795548';
    ctx.beginPath(); ctx.ellipse(0, 0, 12, 7, 0, 0, TAU); ctx.fill();
    ctx.fillStyle = flash ? '#fff' : '#d7ccc8';
    ctx.beginPath(); ctx.arc(-11, -2, 5, 0, TAU); ctx.fill();
    // منقار خمیده
    ctx.fillStyle = '#ffab00';
    ctx.beginPath();
    ctx.moveTo(-15, -3); ctx.quadraticCurveTo(-22, 0, -16, 3);
    ctx.closePath(); ctx.fill();
    ctx.fillStyle = '#1a1a2e';
    ctx.beginPath(); ctx.arc(-12, -3, 1.2, 0, TAU); ctx.fill();
  }

  _drawDemon(ctx, flash) {
    // دیوِ سنگی (با الهام از نقش‌های تخت جمشید)
    const rock = ctx.createRadialGradient(-4, -4, 2, 0, 0, 24);
    rock.addColorStop(0, flash ? '#fff' : '#9c7bd0');
    rock.addColorStop(1, flash ? '#fff' : '#4a3866');
    ctx.fillStyle = rock;
    ctx.beginPath();
    // بدن سنگی ناهموار
    for (let i = 0; i < 8; i++) {
      const a = (i / 8) * TAU;
      const rr = 20 + Math.sin(this.t * 3 + i * 2) * 2.5;
      const px = Math.cos(a) * rr, py = Math.sin(a) * rr;
      if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
    }
    ctx.closePath(); ctx.fill();
    // شاخ‌ها
    ctx.fillStyle = flash ? '#fff' : '#d4af6a';
    for (const s of [-1, 1]) {
      ctx.beginPath();
      ctx.moveTo(s * 8, -16);
      ctx.quadraticCurveTo(s * 14, -26, s * 6, -24);
      ctx.closePath(); ctx.fill();
    }
    // چشم‌های قرمز
    ctx.fillStyle = '#ff3d3d';
    ctx.beginPath(); ctx.arc(-7, -4, 3, 0, TAU); ctx.arc(-7, 4, 3, 0, TAU); ctx.fill();
    ctx.fillStyle = '#ff8a80';
    ctx.beginPath(); ctx.arc(-7.5, -4.5, 1.2, 0, TAU); ctx.arc(-7.5, 3.5, 1.2, 0, TAU); ctx.fill();
  }

  _drawDrake(ctx, flash) {
    const flap = Math.sin(this.t * 7);
    // بال‌های چرمی
    ctx.fillStyle = flash ? '#fff' : '#8e2f2f';
    for (const s of [-1, 1]) {
      ctx.beginPath();
      ctx.moveTo(-2, 0);
      ctx.lineTo(6, s * (14 + flap * 8));
      ctx.lineTo(14, s * (6 + flap * 4));
      ctx.closePath(); ctx.fill();
    }
    // بدن
    ctx.fillStyle = flash ? '#fff' : '#c62828';
    ctx.beginPath(); ctx.ellipse(0, 0, 13, 8, 0, 0, TAU); ctx.fill();
    // سر اژدهایی
    ctx.fillStyle = flash ? '#fff' : '#e53935';
    ctx.beginPath();
    ctx.moveTo(-8, -6); ctx.lineTo(-20, -2); ctx.lineTo(-20, 2); ctx.lineTo(-8, 6);
    ctx.closePath(); ctx.fill();
    // شاخ و چشم
    ctx.strokeStyle = '#ffd166'; ctx.lineWidth = 2;
    ctx.beginPath(); ctx.moveTo(-10, -6); ctx.lineTo(-14, -12); ctx.stroke();
    ctx.fillStyle = '#ffee58';
    ctx.beginPath(); ctx.arc(-13, -1, 2, 0, TAU); ctx.fill();
  }
}

// ─── باس: اژدهای هفت‌سر! ───
export class Boss {
  constructor(w, h, wave) {
    this.w = w; this.h = h;
    this.x = w + 120;
    this.targetX = w * 0.72;
    this.y = h * 0.5;
    this.r = 46;
    this.maxHp = 40 + wave * 8;
    this.hp = this.maxHp;
    this.t = 0;
    this.dir = 1;
    this.shootTimer = 2;
    this.burstTimer = 4;
    this.dead = false;
    this.dying = 0;
    this.flash = 0;
  }

  update(dt, player, enemyBullets) {
    this.t += dt;
    this.flash = Math.max(0, this.flash - dt);
    if (this.dying > 0) { this.dying -= dt; return; }
    // ورود و حرکت
    this.x += (this.targetX - this.x) * Math.min(1, dt * 1.5);
    this.y += this.dir * 90 * dt;
    if (this.y > this.h * 0.7) this.dir = -1;
    if (this.y < this.h * 0.3) this.dir = 1;

    this.shootTimer -= dt;
    if (this.shootTimer <= 0) {
      this.shootTimer = 1.6;
      // سه گلوله‌ی هم‌زمان
      for (const off of [-0.25, 0, 0.25]) {
        const a = Math.atan2(player.y - this.y, player.x - this.x) + off;
        enemyBullets.push(new Fireball(this.x - 30, this.y, Math.cos(a) * 210, Math.sin(a) * 210));
      }
    }
    this.burstTimer -= dt;
    if (this.burstTimer <= 0) {
      this.burstTimer = 4.5;
      // حلقه‌ی آتش
      for (let i = 0; i < 10; i++) {
        const a = (i / 10) * TAU + this.t;
        enemyBullets.push(new Fireball(this.x, this.y, Math.cos(a) * 150, Math.sin(a) * 150));
      }
    }
  }

  damage() {
    this.hp--;
    this.flash = 0.08;
    if (this.hp <= 0) { this.dying = 1.2; return true; }
    return false;
  }

  draw(ctx) {
    ctx.save();
    ctx.translate(this.x, this.y);
    const flash = this.flash > 0;
    const wobble = this.dying > 0 ? Math.sin(this.t * 40) * 4 : 0;
    ctx.translate(wobble, 0);

    // بدن بزرگ
    const body = ctx.createRadialGradient(-8, -8, 5, 0, 0, 50);
    body.addColorStop(0, flash ? '#fff' : '#2e7d32');
    body.addColorStop(1, flash ? '#fff' : '#143a1a');
    ctx.fillStyle = body;
    ctx.beginPath(); ctx.ellipse(6, 0, 42, 50, 0, 0, TAU); ctx.fill();
    // فلس‌های طلایی روی شکم
    ctx.fillStyle = '#c9a94e';
    for (let i = -2; i <= 2; i++) {
      ctx.beginPath(); ctx.ellipse(-2, i * 14, 16, 6, 0, 0, TAU); ctx.fill();
    }

    // هفت سر اژدها!
    for (let i = 0; i < 7; i++) {
      const a = -1.4 + (i / 6) * 2.8; // از بالا تا پایین، رو به چپ
      const sway = Math.sin(this.t * 3 + i * 1.7) * 4;
      const hx = -Math.cos(a) * 52 - 12;
      const hy = Math.sin(a) * 44 + sway;
      // گردن
      ctx.strokeStyle = flash ? '#fff' : '#1b5e20';
      ctx.lineWidth = 9;
      ctx.beginPath();
      ctx.moveTo(0, Math.sin(a) * 26);
      ctx.quadraticCurveTo(hx * 0.4, hy * 0.5, hx, hy);
      ctx.stroke();
      // سر
      ctx.fillStyle = flash ? '#fff' : '#43a047';
      ctx.beginPath();
      ctx.moveTo(hx - 12, hy);
      ctx.lineTo(hx, hy - 7);
      ctx.lineTo(hx + 6, hy);
      ctx.lineTo(hx, hy + 7);
      ctx.closePath(); ctx.fill();
      // شاخ
      ctx.strokeStyle = '#ffd166'; ctx.lineWidth = 2;
      ctx.beginPath(); ctx.moveTo(hx - 2, hy - 7); ctx.lineTo(hx + 2, hy - 13); ctx.stroke();
      // چشم و دهان آتشین
      ctx.fillStyle = '#ffeb3b';
      ctx.beginPath(); ctx.arc(hx - 4, hy - 2, 2, 0, TAU); ctx.fill();
      if (Math.sin(this.t * 4 + i) > 0.85) {
        glowCircle(ctx, hx - 14, hy, 8, 'rgba(255,120,40,0.7)');
      }
    }
    ctx.restore();

    // نوار جان باس بالای صفحه — در main.js رسم می‌شود
  }
}

// ─── پاورآپ‌ها ───
export const POWERUP_TYPES = ['rapid', 'triple', 'shield', 'bomb', 'life'];
export const POWERUP_INFO = {
  rapid:  { label: 'تیر سریع',  color: '#ffd166', icon: '⚡' },
  triple: { label: 'سه‌تایی',   color: '#ff8a4c', icon: '🔱' },
  shield: { label: 'سپر',       color: '#7ce8dd', icon: '🛡' },
  bomb:   { label: 'بمب',       color: '#ff5c8a', icon: '💥' },
  life:   { label: 'جان اضافه', color: '#8bc34a', icon: '❤' },
};

export class PowerUp {
  constructor(x, y, type) {
    this.x = x; this.y = y; this.type = type;
    this.r = 14; this.t = rand(0, TAU); this.dead = false;
  }
  update(dt) { this.x -= 70 * dt; this.y += Math.sin(this.t += dt * 3) * 0.5; }
  draw(ctx) {
    const info = POWERUP_INFO[this.type];
    const pulse = 1 + Math.sin(this.t * 4) * 0.12;
    glowCircle(ctx, this.x, this.y, 22 * pulse, info.color + '88');
    ctx.save();
    ctx.translate(this.x, this.y);
    ctx.rotate(Math.sin(this.t * 2) * 0.2);
    ctx.fillStyle = 'rgba(10,10,25,0.85)';
    ctx.strokeStyle = info.color;
    ctx.lineWidth = 2.5;
    // قاب شش‌ضلعی
    ctx.beginPath();
    for (let i = 0; i < 6; i++) {
      const a = (i / 6) * TAU - Math.PI / 2;
      const px = Math.cos(a) * 13, py = Math.sin(a) * 13;
      if (i === 0) ctx.moveTo(px, py); else ctx.lineTo(px, py);
    }
    ctx.closePath(); ctx.fill(); ctx.stroke();
    ctx.fillStyle = info.color;
    ctx.font = '14px sans-serif';
    ctx.textAlign = 'center'; ctx.textBaseline = 'middle';
    ctx.fillText(info.icon, 0, 1);
    ctx.restore();
  }
}
