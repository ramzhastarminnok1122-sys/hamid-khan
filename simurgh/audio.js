// ─── موتور صدا — کاملاً با کد و Web Audio، بدون هیچ فایل صوتی ───
// موسیقی بر اساس مقیاس ایرانی (ماهور) ساخته می‌شود.

// نسبت تقریبی پرده‌های مقیاس ماهور روی درجه‌های ۱ تا ۸
const MAHUR = [0, 2, 4.5, 5.5, 7, 9, 11, 12];

export class AudioEngine {
  constructor() {
    this.ctx = null;
    this.muted = false;
    this.musicOn = false;
    this.musicStep = 0;
    this.musicTimer = null;
  }

  // باید بعد از اولین کلیک کاربر صدا زده شود
  init() {
    if (this.ctx) return;
    try {
      this.ctx = new (window.AudioContext || window.webkitAudioContext)();
      this.master = this.ctx.createGain();
      this.master.gain.value = 0.45;
      this.master.connect(this.ctx.destination);
      this._startMusic();
    } catch (e) {
      this.ctx = null; // مرورگر از صدا پشتیبانی نمی‌کند — بازی بدون صدا ادامه دارد
    }
  }

  _tone({ freq = 440, freqEnd = null, type = 'sine', dur = 0.15, vol = 0.3, delay = 0 }) {
    if (!this.ctx || this.muted) return;
    const t = this.ctx.currentTime + delay;
    const osc = this.ctx.createOscillator();
    const g = this.ctx.createGain();
    osc.type = type;
    osc.frequency.setValueAtTime(freq, t);
    if (freqEnd) osc.frequency.exponentialRampToValueAtTime(Math.max(freqEnd, 1), t + dur);
    g.gain.setValueAtTime(vol, t);
    g.gain.exponentialRampToValueAtTime(0.001, t + dur);
    osc.connect(g).connect(this.master);
    osc.start(t);
    osc.stop(t + dur + 0.02);
  }

  _noise({ dur = 0.3, vol = 0.3, freq = 800, delay = 0 }) {
    if (!this.ctx || this.muted) return;
    const t = this.ctx.currentTime + delay;
    const len = this.ctx.sampleRate * dur;
    const buf = this.ctx.createBuffer(1, len, this.ctx.sampleRate);
    const data = buf.getChannelData(0);
    for (let i = 0; i < len; i++) data[i] = (Math.random() * 2 - 1) * (1 - i / len);
    const src = this.ctx.createBufferSource();
    src.buffer = buf;
    const filter = this.ctx.createBiquadFilter();
    filter.type = 'lowpass';
    filter.frequency.value = freq;
    const g = this.ctx.createGain();
    g.gain.value = vol;
    src.connect(filter).connect(g).connect(this.master);
    src.start(t);
  }

  // ── افکت‌های بازی ──
  shoot()   { this._tone({ freq: 900, freqEnd: 200, type: 'triangle', dur: 0.1, vol: 0.18 }); }
  hit()     { this._tone({ freq: 220, freqEnd: 80, type: 'square', dur: 0.08, vol: 0.2 }); }
  explode() {
    this._noise({ dur: 0.35, vol: 0.4, freq: 500 });
    this._tone({ freq: 120, freqEnd: 30, type: 'sine', dur: 0.3, vol: 0.4 });
  }
  hurt()    { this._tone({ freq: 400, freqEnd: 100, type: 'sawtooth', dur: 0.25, vol: 0.35 }); this._noise({ dur: 0.15, vol: 0.2, freq: 1200 }); }
  powerup() {
    [523, 659, 784, 1046].forEach((f, i) => this._tone({ freq: f, type: 'triangle', dur: 0.12, vol: 0.25, delay: i * 0.07 }));
  }
  bomb() {
    this._noise({ dur: 0.8, vol: 0.6, freq: 300 });
    this._tone({ freq: 80, freqEnd: 20, type: 'sine', dur: 0.7, vol: 0.5 });
  }
  boss() {
    [130, 123, 116, 98].forEach((f, i) => this._tone({ freq: f, type: 'sawtooth', dur: 0.3, vol: 0.3, delay: i * 0.25 }));
  }
  levelup() {
    [392, 494, 587, 784].forEach((f, i) => this._tone({ freq: f, type: 'triangle', dur: 0.18, vol: 0.28, delay: i * 0.1 }));
  }
  gameover() {
    [440, 392, 349, 261, 220].forEach((f, i) => this._tone({ freq: f, type: 'sine', dur: 0.3, vol: 0.3, delay: i * 0.22 }));
  }

  // ── موسیقی پس‌زمینه: ملودی آرام با مقیاس ماهور + ریتم تنبک ──
  _mahurFreq(deg, octave = 0) {
    const semis = MAHUR[((deg % 8) + 8) % 8] + 12 * (octave + Math.floor(deg / 8));
    return 220 * Math.pow(2, semis / 12); // پایه: نت لا
  }

  _startMusic() {
    if (this.musicTimer) return;
    this.musicOn = true;
    // الگوی ملودی (درجه‌های مقیاس) — حال‌وهوای ایرانی
    const melody = [0, 1, 2, 3, 4, 3, 2, 1, 0, 2, 4, 5, 4, 3, 2, 1];
    this.musicTimer = setInterval(() => {
      if (!this.ctx || this.muted || !this.musicOn) return;
      const s = this.musicStep++;
      // ملودی شبیه صدای سنتور
      const deg = melody[s % melody.length];
      this._tone({ freq: this._mahurFreq(deg, s % 32 >= 16 ? 1 : 0), type: 'triangle', dur: 0.35, vol: 0.1 });
      // باس
      if (s % 4 === 0) this._tone({ freq: this._mahurFreq(0, -1), type: 'sine', dur: 0.5, vol: 0.12 });
      // تنبک: بم و زیر
      if (s % 4 === 0) this._tone({ freq: 70, freqEnd: 40, type: 'sine', dur: 0.15, vol: 0.22 });
      if (s % 4 === 2) this._noise({ dur: 0.05, vol: 0.12, freq: 2500 });
    }, 300);
  }

  setMusic(on) { this.musicOn = on; }
  toggleMute() { this.muted = !this.muted; return this.muted; }
}
