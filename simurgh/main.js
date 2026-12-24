// ─── موتور اصلی بازی «سیمرغ افسانه‌ای» ───
// پرواز سیمرغ بر فراز ایران و نبرد با مارها، کرکس‌ها، دیوها و اژدهای هفت‌سر

import { Background } from './background.js';
import { Simurgh, Arrow, Fireball, Enemy, Boss, PowerUp, Particles, POWERUP_TYPES, POWERUP_INFO } from './entities.js';
import { AudioEngine } from './audio.js';
import { Input } from './input.js';
import { rand, randInt, clamp, chance, circleHit, faNum } from './utils.js';

const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d');
const W = 480, H = 720;
canvas.width = W; canvas.height = H;

// ─── وضعیت بازی ───
const audio = new AudioEngine();
const input = new Input(canvas);
let state = 'menu'; // menu | playing | paused | gameover
let bg = new Background(W, H);
let player, particles, bullets, enemyBullets, enemies, powerups, boss;
let score, best, wave, waveTimer, spawnQueue, combo, comboTimer, shake, banner, bannerTime, flashAlpha;
let elapsed = 0;

best = 0;
try { best = parseInt(localStorage.getItem('simurgh-best') || '0', 10) || 0; } catch (e) {}

// ─── عناصر رابط کاربری ───
const $ = (id) => document.getElementById(id);
const overlay = $('overlay');
const hud = $('hud');

function showScreen(html) {
  overlay.innerHTML = html;
  overlay.classList.add('visible');
}
function hideScreen() { overlay.classList.remove('visible'); overlay.innerHTML = ''; }

function menuScreen() {
  state = 'menu';
  hud.classList.remove('visible');
  showScreen(`
    <div class="panel">
      <h1 class="title">سیمرغ افسانه‌ای</h1>
      <p class="subtitle">پرواز بر فراز ایران و نبرد با اژدهای هفت‌سر</p>
      <div class="controls-guide">
        <div><span class="key">⬅➡⬆⬇</span> یا <span class="key">WASD</span> حرکت</div>
        <div><span class="key">ماوس</span> / <span class="key">لمسی</span> پرواز با انگشت</div>
        <div><span class="key">Space</span> بمب &nbsp; <span class="key">P</span> توقف &nbsp; <span class="key">M</span> صدا</div>
      </div>
      <button id="startBtn" class="btn">آغاز پرواز</button>
      ${best > 0 ? `<p class="best-line">بهترین رکورد: ${faNum(best)}</p>` : ''}
    </div>`);
  $('startBtn').addEventListener('click', () => { audio.init(); startGame(); });
}

function startGame() {
  player = new Simurgh(W, H);
  particles = new Particles();
  bullets = []; enemyBullets = []; enemies = []; powerups = []; boss = null;
  score = 0; wave = 0; combo = 0; comboTimer = 0; shake = 0; flashAlpha = 0;
  bg = new Background(W, H);
  nextWave();
  state = 'playing';
  hideScreen();
  hud.classList.add('visible');
  updateHud();
}

function nextWave() {
  wave++;
  bg.wave = wave;
  enemyBullets.length = 0;
  audio.levelup();
  if (wave % 5 === 0) {
    // موج باس — اژدهای هفت‌سر!
    spawnQueue = [];
    boss = new Boss(W, H, wave);
    audio.boss();
    showBanner(`موج ${faNum(wave)} — اژدهای هفت‌سر!`);
  } else {
    boss = null;
    // صف ورود دشمنان موج
    spawnQueue = [];
    const count = 5 + wave * 2;
    for (let i = 0; i < count; i++) {
      const roll = Math.random();
      let type = 'snake';
      if (wave >= 2 && roll > 0.65) type = 'vulture';
      if (wave >= 3 && roll > 0.82) type = 'drake';
      if (wave >= 4 && roll > 0.92) type = 'demon';
      spawnQueue.push({ t: 1 + i * Math.max(0.35, 1.1 - wave * 0.06), type });
    }
    showBanner(`موج ${faNum(wave)}`);
  }
  waveTimer = 0;
}

function showBanner(text) { banner = text; bannerTime = 2.2; }

function gameOver() {
  state = 'gameover';
  audio.gameover();
  const isRecord = score > best;
  if (isRecord) {
    best = score;
    try { localStorage.setItem('simurgh-best', String(best)); } catch (e) {}
  }
  showScreen(`
    <div class="panel">
      <h1 class="title small">${isRecord ? 'رکورد تازه!' : 'پایان پرواز'}</h1>
      <p class="score-line">امتیاز: <b>${faNum(score)}</b></p>
      <p class="best-line">بهترین رکورد: ${faNum(best)}</p>
      <p class="wave-line">تا موج ${faNum(wave)} پیش رفتی</p>
      <button id="retryBtn" class="btn">پرواز دوباره</button>
      <button id="menuBtn" class="btn ghost">منوی اصلی</button>
    </div>`);
  $('retryBtn').addEventListener('click', startGame);
  $('menuBtn').addEventListener('click', menuScreen);
}

function pauseGame() {
  state = 'paused';
  showScreen(`
    <div class="panel">
      <h1 class="title small">توقف</h1>
      <button id="resumeBtn" class="btn">ادامه‌ی پرواز</button>
      <button id="menuBtn" class="btn ghost">منوی اصلی</button>
    </div>`);
  $('resumeBtn').addEventListener('click', () => { state = 'playing'; hideScreen(); });
  $('menuBtn').addEventListener('click', menuScreen);
}

// ─── HUD ───
function updateHud() {
  $('hud-score').textContent = faNum(score);
  $('hud-wave').textContent = `موج ${faNum(wave)}`;
  $('hud-best').textContent = faNum(Math.max(best, score));
  let hearts = '';
  for (let i = 0; i < player.lives; i++) hearts += '❤️';
  $('hud-lives').textContent = hearts || '—';
  $('hud-bombs').textContent = `💣 ${faNum(player.bombs)}`;
  const buffs = [];
  if (player.rapidTimer > 0) buffs.push(`⚡ ${faNum(Math.ceil(player.rapidTimer))}`);
  if (player.tripleTimer > 0) buffs.push(`🔱 ${faNum(Math.ceil(player.tripleTimer))}`);
  if (player.shield) buffs.push('🛡');
  $('hud-buffs').textContent = buffs.join('  ');
  $('hud-combo').textContent = combo > 1 ? `کمبو ×${faNum(combo)}` : '';
}

// ─── منطق به‌روزرسانی ───
function update(dt) {
  elapsed += dt;
  bg.update(dt);

  if (input.mutePressed) {
    input.mutePressed = false;
    const m = audio.toggleMute();
    showBanner(m ? 'صدا خاموش 🔇' : 'صدا روشن 🔊');
  }

  if (state !== 'playing') return;

  if (input.pausePressed) { input.pausePressed = false; pauseGame(); return; }

  // بمب
  if (input.bombPressed) {
    input.bombPressed = false;
    if (player.bombs > 0) {
      player.bombs--;
      audio.bomb();
      shake = 14; flashAlpha = 0.8;
      for (const e of enemies) { score += e.score; particles.burst(e.x, e.y, '#ff8a4c', 14); e.dead = true; }
      enemyBullets.length = 0;
      if (boss && boss.dying <= 0) { for (let i = 0; i < 15; i++) boss.damage(); }
    }
  }

  player.update(dt, input, particles);

  // شلیک خودکار
  for (const b of player.tryShoot()) { bullets.push(b); audio.shoot(); }

  // دشمنان جدید از صف
  waveTimer += dt;
  while (spawnQueue.length && spawnQueue[0].t <= waveTimer) {
    enemies.push(new Enemy(W, H, spawnQueue.shift().type, wave));
  }

  // به‌روزرسانی‌ها
  for (const b of bullets) b.update(dt);
  for (const b of enemyBullets) b.update(dt);
  for (const e of enemies) e.update(dt, player, enemyBullets);
  for (const p of powerups) p.update(dt);
  if (boss) {
    boss.update(dt, player, enemyBullets);
    if (boss.dying > 0 && Math.random() < dt * 30) {
      particles.burst(boss.x + rand(-40, 40), boss.y + rand(-50, 50), '#ff8a4c', 6);
      shake = Math.max(shake, 4);
    }
    if (boss.dying <= 0 && boss.hp <= 0 && !boss.dead) {
      boss.dead = true;
      score += 1000 + wave * 100;
      shake = 16; flashAlpha = 0.6;
      audio.explode();
      particles.burst(boss.x, boss.y, '#ffd166', 40, 320);
      showBanner('اژدها شکست خورد! 🏆');
      powerups.push(new PowerUp(clamp(boss.x, 30, W - 30), clamp(boss.y, 30, H - 30), 'life'));
    }
  }
  particles.update(dt);

  // برخورد تیر بازیکن با دشمنان
  for (const b of bullets) {
    if (b.dead) continue;
    for (const e of enemies) {
      if (!e.dead && circleHit(b, e)) {
        b.dead = true;
        particles.sparks(b.x, b.y, '#ffd166');
        if (e.damage()) {
          e.dead = true;
          combo++; comboTimer = 2.5;
          const mult = 1 + Math.min(combo - 1, 9) * 0.5;
          score += Math.round(e.score * mult);
          audio.explode();
          shake = Math.max(shake, 3);
          particles.burst(e.x, e.y, '#ff8a4c', 16);
          if (chance(0.14)) powerups.push(new PowerUp(e.x, e.y, POWERUP_TYPES[randInt(0, POWERUP_TYPES.length - 1)]));
        } else audio.hit();
        break;
      }
    }
    if (boss && !boss.dead && boss.dying <= 0 && circleHit(b, { x: boss.x, y: boss.y, r: boss.r })) {
      b.dead = true;
      particles.sparks(b.x, b.y, '#ffd166');
      if (boss.damage()) audio.explode(); else audio.hit();
    }
  }

  // برخورد دشمن/گلوله با بازیکن
  if (player.invuln <= 0) {
    for (const e of enemies) {
      if (!e.dead && circleHit(player, e)) {
        e.dead = true;
        particles.burst(e.x, e.y, '#a1887f', 12);
        if (player.hit(particles)) { audio.hurt(); shake = 10; flashAlpha = 0.3; }
        else audio.powerup();
        break;
      }
    }
    for (const b of enemyBullets) {
      if (!b.dead && player.invuln <= 0 && circleHit(player, b)) {
        b.dead = true;
        if (player.hit(particles)) { audio.hurt(); shake = 10; flashAlpha = 0.3; }
        else audio.powerup();
      }
    }
    if (boss && !boss.dead && boss.dying <= 0 && circleHit(player, { x: boss.x, y: boss.y, r: boss.r * 0.8 })) {
      if (player.hit(particles)) { audio.hurt(); shake = 10; }
    }
  }

  // گرفتن پاورآپ
  for (const p of powerups) {
    if (!p.dead && circleHit(player, p)) {
      p.dead = true;
      audio.powerup();
      particles.burst(p.x, p.y, POWERUP_INFO[p.type].color, 10);
      showBanner(POWERUP_INFO[p.type].icon + ' ' + POWERUP_INFO[p.type].label);
      switch (p.type) {
        case 'rapid': player.rapidTimer = 8; break;
        case 'triple': player.tripleTimer = 9; break;
        case 'shield': player.shield = true; break;
        case 'bomb': player.bombs = Math.min(5, player.bombs + 1); break;
        case 'life': player.lives = Math.min(player.maxLives, player.lives + 1); break;
      }
    }
  }

  // کمبو
  comboTimer -= dt;
  if (comboTimer <= 0) combo = 0;

  // پاک‌سازی خارج‌شده‌ها
  bullets = bullets.filter((b) => !b.dead && b.x < W + 20 && b.y > -20 && b.y < H + 20);
  enemyBullets = enemyBullets.filter((b) => !b.dead && b.x > -20 && b.x < W + 20 && b.y > -20 && b.y < H + 20);
  enemies = enemies.filter((e) => !e.dead && e.x > -60);
  powerups = powerups.filter((p) => !p.dead && p.x > -30);
  if (boss && boss.dead) boss = null;

  // پایان موج؟
  if (player.lives <= 0) { updateHud(); gameOver(); return; }
  const waveDone = !spawnQueue.length && !enemies.length && !boss;
  if (waveDone) { score += 100; nextWave(); }

  bannerTime -= dt;
  shake = Math.max(0, shake - dt * 30);
  flashAlpha = Math.max(0, flashAlpha - dt * 2);
  updateHud();
}

// ─── رسم ───
function draw() {
  ctx.save();
  if (shake > 0) ctx.translate(rand(-shake, shake) * 0.5, rand(-shake, shake) * 0.5);

  bg.draw(ctx);

  if (state !== 'menu' && player) {
    for (const p of powerups) p.draw(ctx);
    for (const b of bullets) b.draw(ctx);
    for (const e of enemies) e.draw(ctx);
    if (boss && !boss.dead) boss.draw(ctx);
    for (const b of enemyBullets) b.draw(ctx);
    player.draw(ctx);
    particles.draw(ctx);

    // نوار جان باس
    if (boss && !boss.dead && boss.dying <= 0) {
      const bw = W * 0.7;
      ctx.fillStyle = 'rgba(0,0,0,0.55)';
      ctx.fillRect((W - bw) / 2, 14, bw, 12);
      ctx.fillStyle = '#d84343';
      ctx.fillRect((W - bw) / 2 + 2, 16, (bw - 4) * (boss.hp / boss.maxHp), 8);
      ctx.strokeStyle = '#ffd166';
      ctx.lineWidth = 1.5;
      ctx.strokeRect((W - bw) / 2, 14, bw, 12);
    }

    // پیام میانه‌ی صفحه (موج، پاورآپ)
    if (bannerTime > 0 && banner) {
      const a = clamp(bannerTime / 0.5, 0, 1);
      ctx.globalAlpha = a;
      ctx.font = 'bold 26px Vazirmatn, Tahoma, sans-serif';
      ctx.textAlign = 'center';
      ctx.fillStyle = 'rgba(0,0,0,0.4)';
      ctx.fillText(banner, W / 2 + 2, H * 0.3 + 2);
      ctx.fillStyle = '#ffd166';
      ctx.fillText(banner, W / 2, H * 0.3);
      ctx.globalAlpha = 1;
    }
  } else {
    // در منو: سیمرغ نمایشی در حال پرواز
    drawMenuBird();
  }

  // فلش سفید هنگام بمب/برخورد
  if (flashAlpha > 0) {
    ctx.fillStyle = `rgba(255,255,255,${flashAlpha * 0.5})`;
    ctx.fillRect(0, 0, W, H);
  }
  ctx.restore();
}

let menuBird = null;
function drawMenuBird() {
  if (!menuBird) { menuBird = new Simurgh(W, H); menuBird.y = H * 0.62; }
  menuBird.wing += 0.15;
  menuBird.y = H * 0.62 + Math.sin(elapsed * 1.5) * 14;
  menuBird.x = W * 0.5 + Math.sin(elapsed * 0.7) * 30;
  menuBird.invuln = 0;
  // ذرات نمایشی
  if (particles === undefined || state === 'menu') {
    if (!menuBird._p) menuBird._p = new Particles();
    menuBird._p.update(1 / 60);
    if (Math.random() < 0.3) menuBird._p.feathers(menuBird.x - 20, menuBird.y, 1);
    menuBird._p.draw(ctx);
  }
  menuBird.draw(ctx);
}

// ─── حلقه‌ی اصلی ───
let last = performance.now();
function loop(now) {
  const dt = Math.min((now - last) / 1000, 1 / 30);
  last = now;
  update(dt);
  draw();
  requestAnimationFrame(loop);
}

menuScreen();
requestAnimationFrame(loop);
