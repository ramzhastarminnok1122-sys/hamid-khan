// audio.js — صدای بازی فقط با کد (Web Audio API)
// هیچ فایل صوتی لازم نیست؛ همه‌ی صداها با نوسان‌ساز ساخته می‌شوند.

export class SoundFX {
  constructor() {
    this.ctx = null;
    this.muted = false;
    this.musicTimer = null;
    this.step = 0;
  }

  // باید بعد از کلیک کاربر صدا زده شود (قانون مرورگر)
  init() {
    if (!this.ctx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (AC) this.ctx = new AC();
    }
    if (this.ctx && this.ctx.state === 'suspended') this.ctx.resume();
  }

  setMuted(m) {
    this.muted = m;
    if (m) this.stopMusic();
  }

  // یک تُن ساده با فرکانس شروع/پایان و مدت مشخص
  tone(freq, dur, type = 'square', vol = 0.12, slideTo = null, delay = 0) {
    if (!this.ctx || this.muted) return;
    const t0 = this.ctx.currentTime + delay;
    const osc = this.ctx.createOscillator();
    const gain = this.ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(freq, t0);
    if (slideTo) osc.frequency.exponentialRampToValueAtTime(Math.max(20, slideTo), t0 + dur);
    gain.gain.setValueAtTime(vol, t0);
    gain.gain.exponentialRampToValueAtTime(0.001, t0 + dur);
    osc.connect(gain).connect(this.ctx.destination);
    osc.start(t0);
    osc.stop(t0 + dur + 0.02);
  }

  shoot()   { this.tone(880, 0.08, 'square', 0.05, 220); }
  enemyHit() { this.tone(300, 0.06, 'sawtooth', 0.06, 120); }
  explosion(big = false) {
    this.tone(big ? 160 : 220, big ? 0.5 : 0.25, 'sawtooth', big ? 0.25 : 0.14, 40);
    this.tone(90, big ? 0.6 : 0.3, 'triangle', big ? 0.3 : 0.16, 30);
  }
  playerHit() { this.tone(200, 0.35, 'sawtooth', 0.22, 50); }
  powerup() {
    this.tone(523, 0.1, 'sine', 0.14);
    this.tone(659, 0.1, 'sine', 0.14, null, 0.08);
    this.tone(784, 0.16, 'sine', 0.16, null, 0.16);
  }
  bossAlarm() {
    for (let i = 0; i < 3; i++) {
      this.tone(440, 0.18, 'square', 0.14, null, i * 0.22);
      this.tone(349, 0.18, 'square', 0.14, null, i * 0.22 + 0.11);
    }
  }
  gameOver() {
    this.tone(392, 0.3, 'triangle', 0.18);
    this.tone(330, 0.3, 'triangle', 0.18, null, 0.25);
    this.tone(262, 0.6, 'triangle', 0.2, null, 0.5);
  }
  wave() { this.tone(660, 0.12, 'sine', 0.12, 990); }

  // موسیقی پس‌زمینه: آرپژ ساده و تکراری با کد
  startMusic() {
    if (!this.ctx || this.muted || this.musicTimer) return;
    const bass = [110, 110, 131, 98];           // A2 A2 C3 G2
    const arp = [440, 523, 659, 523, 587, 698, 880, 698];
    this.musicTimer = setInterval(() => {
      if (this.muted) return;
      const s = this.step++;
      if (s % 2 === 0) this.tone(bass[(s / 2) % 4 | 0], 0.22, 'triangle', 0.07);
      this.tone(arp[s % arp.length], 0.14, 'sine', 0.045);
    }, 180);
  }

  stopMusic() {
    if (this.musicTimer) { clearInterval(this.musicTimer); this.musicTimer = null; }
  }
}
