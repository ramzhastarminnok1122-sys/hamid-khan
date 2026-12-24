// main.js — قلب بازی: حلقه‌ی بازی، موج‌ها، برخوردها، امتیاز و رابط کاربری
// NEON STRIKE — نئون استرایک | بازی ۲بعدی سریع، همه‌چیز با کد

import { Background } from './background.js';
import { Player, Enemy, Boss, Particles, PowerUp, POWER_TYPES, POWER_INFO, drawBullet } from './entities.js';
import { Input } from './input.js';
import { SoundFX } from './audio.js';
import { clamp, rand, choice, circleHit, COLORS } from './utils.js';

const W = 480, H = 720;
const canvas = document.getElementById('game');
const ctx = canvas.getContext('2d');
canvas.width = W;
canvas.height = H;

const bg = new Background(W, H);
const player = new Player(W, H);
const particles = new Particles();
const input = new Input(canvas);
const sfx = new SoundFX();

// ── وضعیت بازی ──
let state = 'menu'; // menu | playing | paused | over
let score = 0, combo = 0, comboTimer = 0, lives = 3;
let wave = 1, waveTimer = 0, spawnTimer = 0, enemiesToSpawn = 0;
let bullets = [], enemyBullets = [], enemies = [], powerups = [];
let boss = null, shake = 0, flash = 0, slowmo = 1;
let highScore = Number(localStorage.getItem('neon-strike-high') || 0);
let muted = false;

const $ = (id) => document.getElementById(id);
const menuEl = $('menu'), overEl = $('gameover'), pauseEl = $('pause');
const hudScore = $('hud-score'), hudWave = $('hud-wave'), hudLives = $('hud-lives');
const hudCombo = $('hud-combo'), hudPower = $('hud-power'), hudBoss = $('hud-boss');
const bossBar = $('boss-bar');

input.onPause = () => {
  if (state === 'playing') { state = 'paused'; pauseEl.classList.remove('hidden'); sfx.stopMusic(); }
  else if (state === 'paused') resume();
};
input.onMute = () => toggleMute();

function toggleMute() {
  muted = !muted;
  sfx.setMuted(muted);
  $('mute-btn').textContent = muted ? '🔇' : '🔊';
  if (!muted && state === 'playing') sfx.startMusic();
}

function resume() {
  state = 'playing';
  pauseEl.classList.add('hidden');
  sfx.startMusic();
}

function startGame() {
  sfx.init();
  score = 0; combo = 0; comboTimer = 0; lives = 3;
  wave = 1; waveTimer = 0; spawnTimer = 0; enemiesToSpawn = 0;
  bullets = []; enemyBullets = []; enemies = []; powerups = [];
  boss = null; shake = 0; flash = 0;
  player.reset();
  state = 'playing';
  menuEl.classList.add('hidden');
  overEl.classList.add('hidden');
  pauseEl.classList.add('hidden');
  sfx.startMusic();
  sfx.wave();
  startWave(1);
}

function startWave(n) {
  wave = n;
  waveTimer = 0;
  if (n % 5 === 0) {
    boss = new Boss(W, n);
    sfx.bossAlarm();
    showToast(`⚠️ باس در موج ${n}!`);
  } else {
    enemiesToSpawn = 6 + n * 3;
    spawnTimer = 0.4;
    showToast(`موج ${n}`);
    sfx.wave();
  }
}

function showToast(text) {
  const t = $('toast');
  t.textContent = text;
  t.classList.add('show');
  clearTimeout(t._timer);
  t._timer = setTimeout(() => t.classList.remove('show'), 1600);
}

function spawnEnemy() {
  const pool = ['drone', 'drone', 'weaver'];
  if (wave >= 2) pool.push('gunner');
  if (wave >= 3) pool.push('tank', 'weaver');
  if (wave >= 5) pool.push('gunner', 'tank');
  enemies.push(new Enemy(W, choice(pool), wave));
}

function dropPowerup(x, y) {
  if (Math.random() < 0.16) {
    powerups.push(new PowerUp(x, y, choice(POWER_TYPES)));
  }
}

function explode(x, y, color, big = false) {
  particles.burst(x, y, color, big ? 46 : 22, big ? 380 : 260);
  sfx.explosion(big);
  shake = Math.min(shake + (big ? 14 : 5), 18);
}

function damagePlayer() {
  if (player.invuln > 0 || !player.alive) return;
  if (player.shield > 0) {
    player.shield = 0;
    player.invuln = 1;
    particles.burst(player.x, player.y, COLORS.green, 16, 200);
    sfx.enemyHit();
    return;
  }
  lives--;
  combo = 0;
  player.invuln = 2;
  flash = 0.35;
  shake = 16;
  explode(player.x, player.y, COLORS.cyan, true);
  sfx.playerHit();
  if (lives <= 0) gameOver();
}

function gameOver() {
  state = 'over';
  player.alive = false;
  explode(player.x, player.y, COLORS.cyan, true);
  sfx.stopMusic();
  sfx.gameOver();
  if (score > highScore) {
    highScore = score;
    localStorage.setItem('neon-strike-high', String(highScore));
  }
  $('final-score').textContent = score.toLocaleString('fa-IR');
  $('final-wave').textContent = wave.toLocaleString('fa-IR');
  $('final-high').textContent = highScore.toLocaleString('fa-IR');
  setTimeout(() => overEl.classList.remove('hidden'), 700);
}

function applyPowerup(type) {
  sfx.powerup();
  if (type === 'rapid') player.rapid = 8;
  if (type === 'triple') player.triple = 10;
  if (type === 'shield') player.shield = 8;
  if (type === 'life') lives = Math.min(lives + 1, 5);
  if (type === 'bomb') {
    flash = 0.5;
    shake = 20;
    for (const e of enemies) { explode(e.x, e.y, e.color); addScore(e.score, e.x, e.y); }
    enemies = [];
    if (boss) { boss.hp -= 40; boss.flash = 1; if (boss.hp <= 0) killBoss(); }
    enemyBullets = [];
    showToast('💥 بمب!');
  }
  showToast(`✨ ${POWER_INFO[type].name}`);
}

function addScore(base, x, y) {
  const mult = 1 + Math.min(combo, 20) * 0.1;
  const pts = Math.round(base * mult);
  score += pts;
  combo++;
  comboTimer = 2.5;
  // متن امتیاز شناور
  particles.list.push({ x, y, vx: 0, vy: -50, life: 0.7, maxLife: 0.7, size: 0, color: '#fff', text: `+${pts}` });
}

function killBoss() {
  explode(boss.x, boss.y, boss.color, true);
  addScore(boss.score, boss.x, boss.y);
  dropPowerup(boss.x, boss.y);
  boss = null;
  showToast('🏆 باس نابود شد!');
}

// ── به‌روزرسانی ──
function update(dt) {
  bg.update(dt);
  particles.update(dt);
  shake = Math.max(0, shake - dt * 30);
  flash = Math.max(0, flash - dt);

  if (state !== 'playing') return;

  player.update(dt, input, particles);

  // شلیک بازیکن (خودکار هنگام بازی — سریع و روان)
  for (const b of player.tryShoot()) { bullets.push(b); sfx.shoot(); }

  // موج‌ها
  if (!boss) {
    if (enemiesToSpawn > 0) {
      spawnTimer -= dt;
      if (spawnTimer <= 0) {
        spawnEnemy();
        enemiesToSpawn--;
        spawnTimer = Math.max(0.35, 1.1 - wave * 0.07);
      }
    } else if (enemies.length === 0) {
      waveTimer += dt;
      if (waveTimer > 1.6) startWave(wave + 1);
    }
  }

  // کمبو
  comboTimer -= dt;
  if (comboTimer <= 0) combo = 0;

  // دشمن‌ها
  for (const e of enemies) e.update(dt, enemyBullets);
  enemies = enemies.filter(e => e.y < H + 50 && !e.dead);

  if (boss) {
    boss.update(dt, enemyBullets);
    if (boss.hp <= 0) killBoss();
  }

  // گلوله‌های بازیکن
  for (const b of bullets) { b.x += b.vx * dt; b.y += b.vy * dt; }
  bullets = bullets.filter(b => b.y > -20 && b.x > -20 && b.x < W + 20);

  // گلوله‌های دشمن
  for (const b of enemyBullets) { b.x += b.vx * dt; b.y += b.vy * dt; }
  enemyBullets = enemyBullets.filter(b => b.y < H + 20 && b.y > -20 && b.x > -20 && b.x < W + 20);

  // پاورآپ‌ها
  for (const p of powerups) p.update(dt);
  powerups = powerups.filter(p => p.y < H + 30);

  // ── برخوردها ──
  // گلوله‌ی بازیکن ↔ دشمن
  for (const b of bullets) {
    if (b.dead) continue;
    for (const e of enemies) {
      if (!e.dead && circleHit(b, e)) {
        b.dead = true; e.hp--; e.flash = 1;
        sfx.enemyHit();
        if (e.hp <= 0) {
          e.dead = true;
          explode(e.x, e.y, e.color, e.type === 'tank');
          addScore(e.score, e.x, e.y);
          dropPowerup(e.x, e.y);
        }
        break;
      }
    }
    if (!b.dead && boss && boss.entered && circleHit(b, boss)) {
      b.dead = true; boss.hp--; boss.flash = 1;
      sfx.enemyHit();
    }
  }
  bullets = bullets.filter(b => !b.dead);

  // دشمن ↔ بازیکن
  for (const e of enemies) {
    if (circleHit(e, player)) { e.dead = true; explode(e.x, e.y, e.color); damagePlayer(); }
  }
  if (boss && boss.entered && circleHit(boss, player)) damagePlayer();

  // گلوله‌ی دشمن ↔ بازیکن
  for (const b of enemyBullets) {
    if (circleHit(b, player)) { b.dead = true; damagePlayer(); }
  }
  enemyBullets = enemyBullets.filter(b => !b.dead);

  // پاورآپ ↔ بازیکن
  for (const p of powerups) {
    if (circleHit(p, player)) { p.dead = true; applyPowerup(p.type); }
  }
  powerups = powerups.filter(p => !p.dead);
}

// ── رسم ──
function draw() {
  ctx.save();
  if (shake > 0) ctx.translate(rand(-shake, shake), rand(-shake, shake));

  bg.draw(ctx);

  for (const p of powerups) p.draw(ctx);
  for (const e of enemies) e.draw(ctx);
  if (boss) boss.draw(ctx);
  for (const b of bullets) drawBullet(ctx, b);
  for (const b of enemyBullets) drawBullet(ctx, b);
  player.draw(ctx);
  particles.draw(ctx);

  // متن‌های شناور امتیاز
  ctx.font = 'bold 14px system-ui, sans-serif';
  ctx.textAlign = 'center';
  for (const p of particles.list) {
    if (p.text) {
      ctx.globalAlpha = p.life / p.maxLife;
      ctx.fillStyle = '#fde68a';
      ctx.fillText(p.text, p.x, p.y);
    }
  }
  ctx.globalAlpha = 1;
  ctx.restore();

  // فلش سفید هنگام بمب/آسیب
  if (flash > 0) {
    ctx.fillStyle = `rgba(255,255,255,${flash * 0.7})`;
    ctx.fillRect(0, 0, W, H);
  }

  updateHUD();
}

function updateHUD() {
  hudScore.textContent = score.toLocaleString('fa-IR');
  hudWave.textContent = wave.toLocaleString('fa-IR');
  hudLives.textContent = '❤️'.repeat(Math.max(0, lives)) || '—';
  hudCombo.textContent = combo > 1 ? `کمبو ×${combo}` : '';
  const active = [];
  if (player.rapid > 0) active.push(`⚡ ${Math.ceil(player.rapid)}`);
  if (player.triple > 0) active.push(`🔱 ${Math.ceil(player.triple)}`);
  if (player.shield > 0) active.push(`🛡️ ${Math.ceil(player.shield)}`);
  hudPower.textContent = active.join('  ');
  if (boss) {
    hudBoss.classList.remove('hidden');
    bossBar.style.width = `${clamp((boss.hp / boss.maxHp) * 100, 0, 100)}%`;
  } else {
    hudBoss.classList.add('hidden');
  }
}

// ── حلقه‌ی اصلی بازی ──
let last = performance.now();
function loop(now) {
  const rawDt = Math.min((now - last) / 1000, 0.033);
  last = now;
  update(rawDt * slowmo);
  draw();
  requestAnimationFrame(loop);
}
requestAnimationFrame(loop);

// ── دکمه‌ها ──
$('play-btn').addEventListener('click', startGame);
$('retry-btn').addEventListener('click', startGame);
$('resume-btn').addEventListener('click', resume);
$('mute-btn').addEventListener('click', toggleMute);
$('menu-high').textContent = highScore.toLocaleString('fa-IR');
