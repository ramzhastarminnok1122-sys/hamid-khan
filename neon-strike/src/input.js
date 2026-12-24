// input.js — ورودی: کیبورد، ماوس و لمسی (موبایل)

export class Input {
  constructor(canvas) {
    this.left = this.right = this.up = this.down = false;
    this.pointer = { active: false, x: 0, y: 0 };
    this.onPause = null;
    this.onMute = null;
    this.canvas = canvas;

    window.addEventListener('keydown', (e) => {
      const k = e.key.toLowerCase();
      if (['arrowleft', 'a'].includes(k)) this.left = true;
      if (['arrowright', 'd'].includes(k)) this.right = true;
      if (['arrowup', 'w'].includes(k)) this.up = true;
      if (['arrowdown', 's'].includes(k)) this.down = true;
      if (k === 'p' || k === 'escape') this.onPause && this.onPause();
      if (k === 'm') this.onMute && this.onMute();
      if (['arrowup', 'arrowdown', 'arrowleft', 'arrowright', ' '].includes(k)) e.preventDefault();
    });
    window.addEventListener('keyup', (e) => {
      const k = e.key.toLowerCase();
      if (['arrowleft', 'a'].includes(k)) this.left = false;
      if (['arrowright', 'd'].includes(k)) this.right = false;
      if (['arrowup', 'w'].includes(k)) this.up = false;
      if (['arrowdown', 's'].includes(k)) this.down = false;
    });

    // لمسی و ماوس روی کانوس: تبدیل مختصات صفحه به مختصات بازی
    const toGame = (clientX, clientY) => {
      const rect = canvas.getBoundingClientRect();
      return {
        x: ((clientX - rect.left) / rect.width) * canvas.width,
        y: ((clientY - rect.top) / rect.height) * canvas.height,
      };
    };
    const down = (e) => {
      const p = toGame(e.clientX ?? e.touches?.[0]?.clientX, e.clientY ?? e.touches?.[0]?.clientY);
      this.pointer.active = true;
      this.pointer.x = p.x; this.pointer.y = p.y;
    };
    const move = (e) => {
      if (!this.pointer.active) return;
      const cx = e.touches ? e.touches[0].clientX : e.clientX;
      const cy = e.touches ? e.touches[0].clientY : e.clientY;
      const p = toGame(cx, cy);
      this.pointer.x = p.x; this.pointer.y = p.y;
    };
    const up = () => { this.pointer.active = false; };

    canvas.addEventListener('pointerdown', down);
    window.addEventListener('pointermove', move);
    window.addEventListener('pointerup', up);
    window.addEventListener('pointercancel', up);
    canvas.addEventListener('touchmove', (e) => e.preventDefault(), { passive: false });
  }
}
