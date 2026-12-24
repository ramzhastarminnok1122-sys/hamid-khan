// ─── کنترل‌ها — کیبورد، ماوس و لمسی ───

export class Input {
  constructor(canvas) {
    this.keys = {};
    this.pointer = { active: false, x: 0, y: 0 };
    this.pausePressed = false;
    this.mutePressed = false;
    this.bombPressed = false;

    window.addEventListener('keydown', (e) => {
      if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', ' '].includes(e.key)) e.preventDefault();
      this.keys[e.key.toLowerCase()] = true;
      if (e.key.toLowerCase() === 'p' || e.key === 'Escape') this.pausePressed = true;
      if (e.key.toLowerCase() === 'm') this.mutePressed = true;
      if (e.key === ' ') this.bombPressed = true;
    });
    window.addEventListener('keyup', (e) => { this.keys[e.key.toLowerCase()] = false; });

    const setPointer = (e) => {
      const t = e.touches ? e.touches[0] : e;
      const rect = canvas.getBoundingClientRect();
      this.pointer.x = ((t.clientX - rect.left) / rect.width) * canvas.width;
      this.pointer.y = ((t.clientY - rect.top) / rect.height) * canvas.height;
    };
    canvas.addEventListener('pointerdown', (e) => { this.pointer.active = true; setPointer(e); });
    canvas.addEventListener('pointermove', (e) => { if (this.pointer.active || e.pointerType === 'mouse') { this.pointer.active = e.pointerType === 'mouse' ? true : this.pointer.active; setPointer(e); } });
    window.addEventListener('pointerup', () => { this.pointer.active = false; });
    canvas.addEventListener('touchmove', (e) => { e.preventDefault(); setPointer(e); }, { passive: false });
  }

  get left()  { return !!(this.keys['arrowleft'] || this.keys['a']); }
  get right() { return !!(this.keys['arrowright'] || this.keys['d']); }
  get up()    { return !!(this.keys['arrowup'] || this.keys['w']); }
  get down()  { return !!(this.keys['arrowdown'] || this.keys['s']); }
}
