/**
 * RC770 · 陀螺仪（重力堆叠）—— 软体圆粒物理引擎（纯 TS，无 UI 依赖，可单测/复算）
 *
 * 模型：n 个软体圆粒（每个游戏图标 = 1 粒），圆心 (x,y) 在托盘 [0,w]×[0,h]（单位 vp）内：
 *   · 重力加速度 a = g · (gx, gy)（gx/gy 为单位重力方向：屏幕坐标，+x 向右、+y 向下）
 *   · 线性阻尼（空气/桌面摩擦）：v *= exp(-damp · dt)
 *   · 软排斥：圆心距 d < 2r 时按重叠量做位置分离（位置基动力学 PBD 风格）+ 法向恢复系数 restitution
 *   · 黏性（果冻形态）：切向相对速度额外衰减 → 贴合在一起、不易散开
 *   · 墙：圆心限制在 [r, w-r] × [r, h-r]，碰墙法向反弹 * restitution，切向摩擦
 * 多体压缩：当 n 很大（全部 437 款）时，平衡间距 2r 由托盘面积自动求出（≈ sqrt(面积*0.80/n)），
 *   软排斥保证它们被重力压向「底部」时形成密密贴合的一团，而不是飘散/消失。
 * 空间哈希：均匀网格（格边长 = 2r）→ 每步只查 3×3 邻格，437 粒也只需约千次配对。
 *
 * 可复算：每粒的挤压能量 impArr（本步碰撞冲击，vp/s）累积成 squash 包络 sq（0..1，指数衰减）→ 供 UI 挤压形变；
 *   step() 只改自身数组，相同初值 + 相同重力序列即可复现（自检用例见 out/rc770_tilt_selftest.cjs）。
 */
export class TiltPhysics {
  n: number = 0;
  x: number[] = [];      // 圆心 x (vp)
  y: number[] = [];      // 圆心 y (vp)
  vx: number[] = [];     // 速度 (vp/s)
  vy: number[] = [];
  sq: number[] = [];     // 挤压能量包络 0..1（碰撞冲击累积 + 指数衰减）
  ang: number[] = [];    // 视觉滚转角（度）
  w: number = 340;       // 托盘宽 (vp)
  h: number = 330;       // 托盘高 (vp)
  r: number = 8;         // 软排斥半径：平衡圆心距约 2r
  token: number = 32;    // 图标边长（视觉）
  g: number = 2600;      // 重力强度 (vp/s²)
  damp: number = 1.7;    // 线性阻尼 (1/s)
  rest: number = 0.16;   // 法向恢复系数（非果冻）
  stick: number = 0.0;   // 切向黏性 0..1（果冻 0.55）
  soft: number = 0.55;   // 位置分离比例（越小越软）
  // 空间哈希 / 冲击暂存
  private head: number[] = [];
  private next: number[] = [];
  private imp: number[] = [];
  private cols: number = 1;
  private rows: number = 1;
  private cs: number = 16;

  /**
   * 重建 n 粒：按托盘面积求平衡间距 → 以抖动网格铺满托盘（零初速）。
   * jelly=true 时：rest 低、stick 高、soft 低（软糯贴合）。
   */
  setup(count: number, trayW: number, trayH: number, tokenSize: number, jelly: boolean): void {
    const c: number = Math.max(0, Math.floor(count));
    this.n = c;
    this.w = Math.max(60, trayW);
    this.h = Math.max(60, trayH);
    this.token = Math.max(10, tokenSize);
    const area: number = this.w * this.h;
    let sp: number = Math.sqrt(area * 0.80 / Math.max(1, c));
    sp = Math.min(sp, tokenSize * 0.96);
    sp = Math.max(sp, tokenSize * 0.38);
    this.r = sp * 0.5;
    this.cs = Math.max(6, sp);
    this.cols = Math.max(1, Math.floor(this.w / this.cs) + 1);
    this.rows = Math.max(1, Math.floor(this.h / this.cs) + 1);
    this.head = new Array<number>(this.cols * this.rows).fill(-1);
    this.next = new Array<number>(c).fill(-1);
    this.imp = new Array<number>(c).fill(0);
    this.x = new Array<number>(c).fill(0);
    this.y = new Array<number>(c).fill(0);
    this.vx = new Array<number>(c).fill(0);
    this.vy = new Array<number>(c).fill(0);
    this.sq = new Array<number>(c).fill(0);
    this.ang = new Array<number>(c).fill(0);
    this.rest = jelly ? 0.04 : 0.16;
    this.stick = jelly ? 0.55 : 0.0;
    this.soft = jelly ? 0.32 : 0.55;
    this.damp = jelly ? 2.3 : 1.7;
    this.scatter();
  }

  /** 抖动网格铺满托盘（确定性错位，不用 Math.random → 可复算） */
  scatter(): void {
    const c: number = this.n;
    if (c <= 0) {
      return;
    }
    const r: number = this.r;
    const cols: number = Math.max(1, Math.ceil(Math.sqrt(c * this.w / Math.max(1, this.h))));
    const rows: number = Math.max(1, Math.ceil(c / cols));
    const cw: number = this.w / cols;
    const ch: number = this.h / rows;
    for (let i = 0; i < c; i++) {
      const cx: number = i % cols;
      const cy: number = Math.floor(i / cols);
      const j1: number = ((i * 37) % 13) / 13 - 0.5;
      const j2: number = ((i * 53) % 17) / 17 - 0.5;
      let px: number = (cx + 0.5 + j1 * 0.5) * cw;
      let py: number = (cy + 0.5 + j2 * 0.5) * ch;
      px = Math.min(this.w - r, Math.max(r, px));
      py = Math.min(this.h - r, Math.max(r, py));
      this.x[i] = px;
      this.y[i] = py;
      this.vx[i] = 0;
      this.vy[i] = 0;
      this.sq[i] = 0;
      this.ang[i] = 0;
    }
  }

  /** 给某一粒一个冲量 */
  kick(i: number, ix: number, iy: number): void {
    if (i < 0 || i >= this.n) {
      return;
    }
    this.vx[i] += ix;
    this.vy[i] += iy;
  }

  /** 屏幕坐标下的重力方向（单位向量）：gx 右、gy 下 */
  step(dtIn: number, gx: number, gy: number): void {
    const c: number = this.n;
    if (c <= 0) {
      return;
    }
    let dt: number = dtIn;
    if (!(dt > 0)) {
      dt = 0.016;
    }
    if (dt > 0.045) {
      dt = 0.045;
    }
    const r: number = this.r;
    let gl: number = Math.sqrt(gx * gx + gy * gy);
    if (gl < 0.0001) {
      gl = 1;
      gx = 0;
      gy = 1;
    }
    const ux: number = gx / gl;
    const uy: number = gy / gl;
    const dec: number = Math.exp(-this.damp * dt);
    const maxV: number = 2600;
    // 1) 外力：重力 + 阻尼，并积分位置
    for (let i = 0; i < c; i++) {
      let vxi: number = (this.vx[i] + ux * this.g * dt) * dec;
      let vyi: number = (this.vy[i] + uy * this.g * dt) * dec;
      if (vxi > maxV) { vxi = maxV; }
      if (vxi < -maxV) { vxi = -maxV; }
      if (vyi > maxV) { vyi = maxV; }
      if (vyi < -maxV) { vyi = -maxV; }
      this.vx[i] = vxi;
      this.vy[i] = vyi;
      this.x[i] += vxi * dt;
      this.y[i] += vyi * dt;
      this.imp[i] = 0;
    }
    // 2) 建空间哈希
    const cols: number = this.cols;
    const rows: number = this.rows;
    const cs: number = this.cs;
    const head: number[] = this.head;
    const next: number[] = this.next;
    for (let k = 0; k < head.length; k++) {
      head[k] = -1;
    }
    for (let i = 0; i < c; i++) {
      let cx: number = Math.floor(this.x[i] / cs);
      let cy: number = Math.floor(this.y[i] / cs);
      if (cx < 0) { cx = 0; }
      if (cx >= cols) { cx = cols - 1; }
      if (cy < 0) { cy = 0; }
      if (cy >= rows) { cy = rows - 1; }
      const id: number = cy * cols + cx;
      next[i] = head[id];
      head[id] = i;
    }
    // 3) 配对：软排斥 + 恢复系数 + 黏性
    const rr: number = r * 2;
    const rr2: number = rr * rr;
    const soft: number = this.soft;
    const rest: number = this.rest;
    const stick: number = this.stick;
    for (let i = 0; i < c; i++) {
      const xi: number = this.x[i];
      const yi: number = this.y[i];
      let cx: number = Math.floor(xi / cs);
      let cy: number = Math.floor(yi / cs);
      if (cx < 0) { cx = 0; }
      if (cx >= cols) { cx = cols - 1; }
      if (cy < 0) { cy = 0; }
      if (cy >= rows) { cy = rows - 1; }
      const x0: number = cx > 0 ? cx - 1 : 0;
      const x1: number = cx < cols - 1 ? cx + 1 : cols - 1;
      const y0: number = cy > 0 ? cy - 1 : 0;
      const y1: number = cy < rows - 1 ? cy + 1 : rows - 1;
      for (let gy2 = y0; gy2 <= y1; gy2++) {
        for (let gx2 = x0; gx2 <= x1; gx2++) {
          let j: number = head[gy2 * cols + gx2];
          while (j >= 0) {
            if (j > i) {
              const dx: number = this.x[j] - xi;
              const dy: number = this.y[j] - yi;
              const d2: number = dx * dx + dy * dy;
              if (d2 < rr2 && d2 > 0.000001) {
                const d: number = Math.sqrt(d2);
                const ov: number = rr - d;
                const nx: number = dx / d;
                const ny: number = dy / d;
                // 位置分离（软）
                const push: number = ov * soft * 0.5;
                this.x[i] -= nx * push;
                this.y[i] -= ny * push;
                this.x[j] += nx * push;
                this.y[j] += ny * push;
                // 法向相对速度
                const rvx: number = this.vx[j] - this.vx[i];
                const rvy: number = this.vy[j] - this.vy[i];
                const vn: number = rvx * nx + rvy * ny;
                if (vn < 0) {
                  const jn: number = -vn * (1 + rest) * 0.5;
                  this.vx[i] -= nx * jn;
                  this.vy[i] -= ny * jn;
                  this.vx[j] += nx * jn;
                  this.vy[j] += ny * jn;
                  const av: number = -vn;
                  if (av > this.imp[i]) { this.imp[i] = av; }
                  if (av > this.imp[j]) { this.imp[j] = av; }
                }
                if (stick > 0) {
                  // 切向黏性：把相对切向速度拉低（果冻贴合）
                  const tx: number = -ny;
                  const ty: number = nx;
                  const vt: number = rvx * tx + rvy * ty;
                  const jt: number = -vt * stick * 0.5;
                  this.vx[i] -= tx * jt;
                  this.vy[i] -= ty * jt;
                  this.vx[j] += tx * jt;
                  this.vy[j] += ty * jt;
                }
              }
            }
            j = next[j];
          }
        }
      }
    }
    // 4) 墙：位置夹紧 + 反弹 + 冲击记录
    for (let i = 0; i < c; i++) {
      if (this.x[i] < r) {
        this.x[i] = r;
        if (this.vx[i] < 0) {
          const av: number = -this.vx[i];
          if (av > this.imp[i]) { this.imp[i] = av; }
          this.vx[i] = av * rest;
          this.vy[i] *= 0.94;
        }
      } else if (this.x[i] > this.w - r) {
        this.x[i] = this.w - r;
        if (this.vx[i] > 0) {
          const av: number = this.vx[i];
          if (av > this.imp[i]) { this.imp[i] = av; }
          this.vx[i] = -av * rest;
          this.vy[i] *= 0.94;
        }
      }
      if (this.y[i] < r) {
        this.y[i] = r;
        if (this.vy[i] < 0) {
          const av: number = -this.vy[i];
          if (av > this.imp[i]) { this.imp[i] = av; }
          this.vy[i] = av * rest;
          this.vx[i] *= 0.94;
        }
      } else if (this.y[i] > this.h - r) {
        this.y[i] = this.h - r;
        if (this.vy[i] > 0) {
          const av: number = this.vy[i];
          if (av > this.imp[i]) { this.imp[i] = av; }
          this.vy[i] = -av * rest;
          this.vx[i] *= 0.94;
        }
      }
    }
    // 5) 挤压包络 + 滚转角（视觉）
    for (let i = 0; i < c; i++) {
      const add: number = Math.min(1, this.imp[i] / 650);
      let s: number = this.sq[i] * 0.80;
      if (add > s) { s = add; }
      this.sq[i] = s;
      let a: number = this.vx[i] * 0.011;
      if (a > 13) { a = 13; }
      if (a < -13) { a = -13; }
      this.ang[i] = a;
    }
  }
}
