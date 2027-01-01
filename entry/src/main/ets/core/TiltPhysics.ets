/**
 * RC807 · 陀螺仪（重力堆叠）—— 固定步长软体圆粒物理引擎（纯 TS，无 UI 依赖，可单测/复算）
 *
 * 模型：n 个软体圆粒（每个游戏图标 = 1 粒），圆心 (x,y) 在托盘 [0,w]×[0,h]（单位 vp）内：
 *   · 重力加速度 a = g · (gx, gy)；线性阻尼 v *= exp(-damp·dt)
 *   · 固定子步 h = 1/120s + 累加器（最多补 14 步，低帧率不慢动作；与渲染帧率无关）
 *   · 每子步 3 次 Gauss-Seidel 迭代：位置分离（PBD）+ 法向冲量（低速不反弹）+ 库仑摩擦；
 *     果冻形态 μ/黏性更高、反弹更低 → 贴合在一起；圆心重合时用索引确定性方向打破退化
 *   · 碰撞直径 = 视觉边长 token（r = token/2）；墙体余量 = r × 1.34（含最大挤压拉伸，绝不裁切）
 *   · 挤压包络 sq（有符号）由二阶弹簧驱动：冲击注入 → 欠阻尼回弹（过冲约 13%）→ 归零；
 *     面积保持形变：沿主冲击轴压缩/垂直轴拉伸，f = 1 − amp·sq，sx·sy = 1 恒成立
 *   · 休眠：速度 < 7.5 vp/s 且 |sq| 足够小持续 0.45s → sleeping，清零速度/形变；
 *     重力方向变化 > 0.04、kick()、触摸或 setup() 唤醒
 *   · 空间哈希：格边长 = 2r，每子步重建一次，3×3 邻格配对
 *
 * 可复算：确定性（无随机；同初值 + 同重力序列 → 同结果）；自检见 tools/tilt_selftest.cjs。
 */
const TP_H: number = 1 / 120;
const TP_ITER: number = 12;
const TP_MAX_SUB: number = 14;
const TP_AMP_JELLY: number = 0.24;
const TP_AMP_SOLID: number = 0.10;
const TP_QMAX: number = 0.85;
const TP_QMIN: number = -0.22;
const TP_SLEEP_SPEED: number = 11.5;
const TP_SLEEP_Q: number = 0.012;
const TP_SLEEP_TIME: number = 0.45;
const TP_WALL_PAD: number = 1.34;
const TP_SCATTER_PAD: number = 1.07;
const TP_IMPACT_MIN: number = 25;
const TP_SPRING_K: number = 320;
const TP_SPRING_C: number = 19;

export class TiltPhysics {
  n: number = 0;
  x: number[] = [];      // 圆心 x (vp)
  y: number[] = [];      // 圆心 y (vp)
  vx: number[] = [];     // 速度 (vp/s)
  vy: number[] = [];
  sq: number[] = [];     // 有符号挤压包络（>0 压缩，<0 回弹过冲）
  sqv: number[] = [];    // 挤压弹簧速度
  sqx: number[] = [];    // 视觉缩放 x 偏移（sx = 1 + sqx）
  sqy: number[] = [];    // 视觉缩放 y 偏移（sy = 1 + sqy）
  sqAxis: number[] = []; // 主冲击轴：0 = 横向（压 x 拉 y），1 = 纵向
  ang: number[] = [];    // 视觉滚转角（度）
  w: number = 340;       // 托盘宽 (vp)
  h: number = 330;       // 托盘高 (vp)
  r: number = 10;        // 物理半径 = token/2
  token: number = 20;    // 图标边长（视觉）
  g: number = 2600;      // 重力强度 (vp/s²)
  damp: number = 2.4;    // 线性阻尼 (1/s)
  rest: number = 0.22;   // 法向恢复系数
  stick: number = 0.0;   // 切向黏性 0..1（果冻 0.55）
  soft: number = 0.98;   // 位置分离刚性 0..1
  mu: number = 0.35;     // 接触摩擦系数
  bounce: number = 40;   // 低于此接近速度不反弹 (vp/s)
  amp: number = TP_AMP_SOLID; // 挤压幅度
  jellyMode: boolean = false;
  sleeping: boolean = false;
  quiet: number = 0;
  acc: number = 0;
  moved: boolean = false;
  stepsTotal: number = 0;
  // 每子步冲击暂存
  private imp: number[] = [];
  private impAxis: number[] = [];
  // 空间哈希
  private head: number[] = [];
  private next: number[] = [];
  private cols: number = 1;
  private rows: number = 1;
  private cs: number = 16;
  private lastUx: number = 0;
  private lastUy: number = 1;
  private prevX: number[] = [];
  private prevY: number[] = [];
  private touched: number[] = [];

  /** 按托盘与数量选图标边长（六方密排可容纳；上限 46、下限 12；用静态网格拟合校验） */
  static tokenFor(count: number, w: number, h: number): number {
    const c: number = Math.max(1, Math.floor(count));
    const area: number = Math.max(1, w * h);
    let s: number = Math.floor(Math.sqrt(area * 0.70 / (c * 0.866)));
    if (s > 46) { s = 46; }
    if (s < 12) { s = 12; }
    while (s > 10 && !TiltPhysics.fits(c, w, h, s)) {
      s--;
    }
    return s;
  }

  private static fits(c: number, w: number, h: number, token: number): boolean {
    const m: number = token * 0.5 * TP_WALL_PAD;
    const uw: number = w - 2 * m;
    const uh: number = h - 2 * m;
    if (uw < token || uh < token) {
      return false;
    }
    const dx: number = token * TP_SCATTER_PAD;
    const dy: number = token * TP_SCATTER_PAD * 0.866;
    let cols: number = Math.floor((uw - dx * 0.5) / dx);
    if (cols < 1) { cols = 1; }
    if (cols > c) { cols = c; }
    const rows: number = Math.ceil(c / cols);
    const odd: number = c > cols ? dx * 0.5 : 0;
    const needW: number = cols * dx + odd;
    const needH: number = (rows - 1) * dy + token;
    return needW <= uw + 0.01 && needH <= uh + 0.01;
  }

  /** 重建 n 粒：六方密排（可容纳尺寸的确定性网格），零初速；jelly 切换物理模式 */
  setup(count: number, trayW: number, trayH: number, tokenSize: number, jelly: boolean): void {
    const c: number = Math.max(0, Math.floor(count));
    this.n = c;
    this.w = Math.max(60, trayW);
    this.h = Math.max(60, trayH);
    this.token = Math.max(10, tokenSize);
    this.r = this.token * 0.47;
    const rr: number = this.r * 2;
    this.cs = Math.max(8, rr);
    this.cols = Math.max(1, Math.floor(this.w / this.cs) + 1);
    this.rows = Math.max(1, Math.floor(this.h / this.cs) + 1);
    this.head = new Array<number>(this.cols * this.rows).fill(-1);
    this.next = new Array<number>(c).fill(-1);
    this.imp = new Array<number>(c).fill(0);
    this.impAxis = new Array<number>(c).fill(0);
    this.x = new Array<number>(c).fill(0);
    this.y = new Array<number>(c).fill(0);
    this.vx = new Array<number>(c).fill(0);
    this.vy = new Array<number>(c).fill(0);
    this.sq = new Array<number>(c).fill(0);
    this.sqv = new Array<number>(c).fill(0);
    this.sqx = new Array<number>(c).fill(0);
    this.sqy = new Array<number>(c).fill(0);
    this.sqAxis = new Array<number>(c).fill(0);
    this.ang = new Array<number>(c).fill(0);
    this.prevX = new Array<number>(c).fill(0);
    this.prevY = new Array<number>(c).fill(0);
    this.touched = new Array<number>(c).fill(0);
    this.setMode(jelly);
    this.acc = 0;
    this.quiet = 0;
    this.sleeping = false;
    this.moved = false;
    this.stepsTotal = 0;
    this.scatter();
  }

  /** 切换果冻 / 非果冻物理参数（不重建位置） */
  setMode(jelly: boolean): void {
    this.jellyMode = jelly;
    this.rest = jelly ? 0.10 : 0.22;
    this.stick = jelly ? 0.55 : 0.0;
    this.soft = 1.0;
    this.damp = jelly ? 3.0 : 2.8;
    this.mu = jelly ? 0.85 : 0.35;
    this.bounce = jelly ? 55 : 40;
    this.amp = jelly ? TP_AMP_JELLY : TP_AMP_SOLID;
    this.wake();
  }

  wallMargin(): number {
    return this.r * TP_WALL_PAD;
  }

  /** 六方密排铺满可用托盘（确定性，不裁切；首帧无重叠） */
  scatter(): void {
    const c: number = this.n;
    if (c <= 0) {
      return;
    }
    const m: number = this.wallMargin();
    const dx: number = this.token * TP_SCATTER_PAD;
    const dy: number = this.token * TP_SCATTER_PAD * 0.866;
    const uw: number = Math.max(dx, this.w - 2 * m);
    const uh: number = Math.max(this.token, this.h - 2 * m);
    let cols: number = Math.floor((uw - dx * 0.5) / dx);
    if (cols < 1) { cols = 1; }
    if (cols > c) { cols = c; }
    const rows: number = Math.ceil(c / cols);
    let sx: number = dx;
    let sy: number = dy;
    if (cols * dx + (c > cols ? dx * 0.5 : 0) > uw + 0.01) {
      sx = Math.max(1, uw / (cols + (c > cols ? 0.5 : 0)));
    }
    if ((rows - 1) * sy + this.token > uh + 0.01 && rows > 1) {
      sy = Math.max(1, (uh - this.token) / (rows - 1));
    }
    const totalW: number = cols * sx + (c > cols ? sx * 0.5 : 0);
    const startX: number = m + Math.max(0, (uw - totalW) * 0.5);
    const totalH: number = (rows - 1) * sy + this.token;
    const startY: number = m + Math.max(0, (uh - totalH) * 0.5);
    for (let i = 0; i < c; i++) {
      const row: number = Math.floor(i / cols);
      const col: number = i % cols;
      const odd: number = (row & 1) === 0 ? 0 : sx * 0.5;
      const jx: number = (((i * 37) % 11) / 11 - 0.5) * 0.9;
      const jy: number = (((i * 53) % 13) / 13 - 0.5) * 0.9;
      let px: number = startX + sx * 0.5 + col * sx + odd + jx;
      let py: number = startY + this.token * 0.5 + row * sy + jy;
      if (px < m) { px = m; }
      if (px > this.w - m) { px = this.w - m; }
      if (py < m) { py = m; }
      if (py > this.h - m) { py = this.h - m; }
      this.x[i] = px;
      this.y[i] = py;
      this.vx[i] = 0;
      this.vy[i] = 0;
      this.sq[i] = 0;
      this.sqv[i] = 0;
      this.sqx[i] = 0;
      this.sqy[i] = 0;
      this.sqAxis[i] = 0;
      this.ang[i] = 0;
    }
  }

  wake(): void {
    this.sleeping = false;
    this.quiet = 0;
  }

  /** 给某一粒一个冲量 */
  kick(i: number, ix: number, iy: number): void {
    if (i < 0 || i >= this.n) {
      return;
    }
    this.vx[i] += ix;
    this.vy[i] += iy;
    this.wake();
  }

  /** 推进一帧：内部固定子步；屏幕坐标下的重力方向（单位向量，gx 右、gy 下） */
  step(dtIn: number, gx: number, gy: number): void {
    this.moved = false;
    const c: number = this.n;
    if (c <= 0) {
      return;
    }
    let gl: number = Math.sqrt(gx * gx + gy * gy);
    let ux: number = 0;
    let uy: number = 1;
    if (gl > 0.0001) {
      ux = gx / gl;
      uy = gy / gl;
    }
    const ddx: number = ux - this.lastUx;
    const ddy: number = uy - this.lastUy;
    if (ddx * ddx + ddy * ddy > 0.0016) {
      this.lastUx = ux;
      this.lastUy = uy;
      this.wake();
    }
    if (this.sleeping) {
      return;
    }
    let dt: number = dtIn;
    if (!(dt > 0)) {
      dt = 0.016;
    }
    if (dt > 0.15) {
      dt = 0.15;
    }
    this.acc += dt;
    let steps: number = 0;
    while (this.acc + 1e-9 >= TP_H && steps < TP_MAX_SUB) {
      this.substep(TP_H, ux, uy);
      this.acc -= TP_H;
      steps++;
      this.stepsTotal++;
      this.moved = true;
      if (this.sleeping) {
        this.acc = 0;
        break;
      }
    }
    if (steps >= TP_MAX_SUB) {
      this.acc = 0;
    }
    if (this.acc < 0) {
      this.acc = 0;
    }
  }

  private substep(h: number, ux: number, uy: number): void {
    const c: number = this.n;
    const r: number = this.r;
    const m: number = this.wallMargin();
    const dec: number = Math.exp(-this.damp * h);
    // 1) 外力 + 预测（PBD）：保存预测前位置
    for (let i = 0; i < c; i++) {
      let vxi: number = (this.vx[i] + ux * this.g * h) * dec;
      let vyi: number = (this.vy[i] + uy * this.g * h) * dec;
      if (vxi > 2600) { vxi = 2600; }
      if (vxi < -2600) { vxi = -2600; }
      if (vyi > 2600) { vyi = 2600; }
      if (vyi < -2600) { vyi = -2600; }
      this.vx[i] = vxi;
      this.vy[i] = vyi;
      this.prevX[i] = this.x[i];
      this.prevY[i] = this.y[i];
      this.x[i] += vxi * h;
      this.y[i] += vyi * h;
      this.imp[i] = 0;
      this.impAxis[i] = 0;
      this.touched[i] = 0;
    }
    // 2) 空间哈希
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
      const cell: number = cy * cols + cx;
      next[i] = head[cell];
      head[cell] = i;
    }
    const rr: number = r * 2;
    const rr2: number = rr * rr;
    const soft: number = this.soft;
    // 3) Gauss-Seidel 位置约束迭代（PBD）
    for (let it = 0; it < TP_ITER; it++) {
      for (let i = 0; i < c; i++) {
        let cx: number = Math.floor(this.x[i] / cs);
        let cy: number = Math.floor(this.y[i] / cs);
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
                const dx: number = this.x[j] - this.x[i];
                const dy: number = this.y[j] - this.y[i];
                const d2: number = dx * dx + dy * dy;
                if (d2 < rr2) {
                  let d: number = 0;
                  let nx: number = 0;
                  let ny: number = 1;
                  if (d2 > 1e-8) {
                    d = Math.sqrt(d2);
                    nx = dx / d;
                    ny = dy / d;
                  } else {
                    // 圆心重合：用索引哈希给出确定性方向，绝不跳过
                    const a0: number = ((i * 73 + j * 41) % 360) * 0.017453292519943295;
                    nx = Math.cos(a0);
                    ny = Math.sin(a0);
                    d = 0.0001;
                  }
                  const ov: number = rr - d;
                  const corr: number = ov * 0.5 * soft;
                  this.x[i] -= nx * corr;
                  this.y[i] -= ny * corr;
                  this.x[j] += nx * corr;
                  this.y[j] += ny * corr;
                  // 贴墙对称破缺：同侧墙内近水平/垂直重叠时向内抬升一粒，避免一维死挤（20 粒挤 18 位）
                  if (it < TP_ITER - 1) {
                    if (Math.abs(ny) < 0.12) {
                      const dbI: number = this.h - m - this.y[i];
                      const dbJ: number = this.h - m - this.y[j];
                      if (dbI < 0.08 && dbJ < 0.08) {
                        const lift: number = ov * 0.35;
                        if ((i & 1) === 0) { this.y[i] -= lift; } else { this.y[j] -= lift; }
                      } else if (this.y[i] - m < 0.08 && this.y[j] - m < 0.08) {
                        const lift2: number = ov * 0.35;
                        if ((i & 1) === 0) { this.y[i] += lift2; } else { this.y[j] += lift2; }
                      }
                    } else if (Math.abs(nx) < 0.12) {
                      const drI: number = this.w - m - this.x[i];
                      const drJ: number = this.w - m - this.x[j];
                      if (drI < 0.08 && drJ < 0.08) {
                        const kickIn: number = ov * 0.35;
                        if ((i & 1) === 0) { this.x[i] -= kickIn; } else { this.x[j] -= kickIn; }
                      } else if (this.x[i] - m < 0.08 && this.x[j] - m < 0.08) {
                        const kickIn2: number = ov * 0.35;
                        if ((i & 1) === 0) { this.x[i] += kickIn2; } else { this.x[j] += kickIn2; }
                      }
                    }
                  }
                  this.touched[i] = 1;
                  this.touched[j] = 1;
                  if (it === 0) {
                    // 冲击记录：用碰撞前速度（预测速度）算接近速度 → 果冻挤压激励
                    const rvx: number = this.vx[j] - this.vx[i];
                    const rvy: number = this.vy[j] - this.vy[i];
                    const vn: number = rvx * nx + rvy * ny;
                    if (vn < 0) {
                      const av: number = -vn;
                      if (av > TP_IMPACT_MIN) {
                        const axis: number = Math.abs(nx) >= Math.abs(ny) ? 0 : 1;
                        if (av > this.imp[i]) { this.imp[i] = av; this.impAxis[i] = axis; }
                        if (av > this.imp[j]) { this.imp[j] = av; this.impAxis[j] = axis; }
                      }
                    }
                  }
                }
              }
              j = next[j];
            }
          }
        }
      }
      // 墙体位置约束（迭代内）；首轮记录撞墙冲击（用预测速度）
      for (let i = 0; i < c; i++) {
        if (this.x[i] < m) {
          this.x[i] = m;
          this.touched[i] = 1;
          if (it === 0 && this.vx[i] < 0 && -this.vx[i] > TP_IMPACT_MIN) {
            const av: number = -this.vx[i];
            if (av > this.imp[i]) { this.imp[i] = av; this.impAxis[i] = 0; }
          }
        } else if (this.x[i] > this.w - m) {
          this.x[i] = this.w - m;
          this.touched[i] = 1;
          if (it === 0 && this.vx[i] > 0 && this.vx[i] > TP_IMPACT_MIN) {
            const av: number = this.vx[i];
            if (av > this.imp[i]) { this.imp[i] = av; this.impAxis[i] = 0; }
          }
        }
        if (this.y[i] < m) {
          this.y[i] = m;
          this.touched[i] = 1;
          if (it === 0 && this.vy[i] < 0 && -this.vy[i] > TP_IMPACT_MIN) {
            const av: number = -this.vy[i];
            if (av > this.imp[i]) { this.imp[i] = av; this.impAxis[i] = 1; }
          }
        } else if (this.y[i] > this.h - m) {
          this.y[i] = this.h - m;
          this.touched[i] = 1;
          if (it === 0 && this.vy[i] > 0 && this.vy[i] > TP_IMPACT_MIN) {
            const av: number = this.vy[i];
            if (av > this.imp[i]) { this.imp[i] = av; this.impAxis[i] = 1; }
          }
        }
      }
    }
    // 4) 速度由位置位移反推（PBD）：v = (x - prevX) / h；接触粒再乘接触阻尼（近似摩擦/黏性）
    const keepV: number = this.jellyMode ? 0.72 : 0.86;
    for (let i = 0; i < c; i++) {
      let nvx: number = (this.x[i] - this.prevX[i]) / h;
      let nvy: number = (this.y[i] - this.prevY[i]) / h;
      if (this.touched[i] === 1) {
        nvx *= keepV;
        nvy *= keepV;
      }
      if (nvx > 2600) { nvx = 2600; }
      if (nvx < -2600) { nvx = -2600; }
      if (nvy > 2600) { nvy = 2600; }
      if (nvy < -2600) { nvy = -2600; }
      this.vx[i] = nvx;
      this.vy[i] = nvy;
    }
    // 5) 挤压弹簧（时间基，面积保持形变）+ 滚转角
    let maxQ: number = 0;
    let maxQv: number = 0;
    for (let i = 0; i < c; i++) {
      let q: number = this.sq[i];
      let qv: number = this.sqv[i];
      const qa: number = -TP_SPRING_K * q - TP_SPRING_C * qv;
      qv += qa * h;
      q += qv * h;
      if (q > TP_QMAX) { q = TP_QMAX; if (qv > 0) { qv = 0; } }
      if (q < TP_QMIN) { q = TP_QMIN; if (qv < 0) { qv = 0; } }
      const iv: number = this.imp[i];
      if (iv > TP_IMPACT_MIN) {
        let target: number = iv / 1100;
        if (target > TP_QMAX) { target = TP_QMAX; }
        if (target > q) {
          q = target;
          qv = 0;
          this.sqAxis[i] = this.impAxis[i];
        }
      }
      this.sq[i] = q;
      this.sqv[i] = qv;
      let f: number = 1 - this.amp * q;
      if (f < 0.5) { f = 0.5; }
      if (f > 1.6) { f = 1.6; }
      if (this.sqAxis[i] === 0) {
        this.sqx[i] = f - 1;
        this.sqy[i] = 1 / f - 1;
      } else {
        this.sqy[i] = f - 1;
        this.sqx[i] = 1 / f - 1;
      }
      let a: number = this.vx[i] * 0.008;
      if (a > 10) { a = 10; }
      if (a < -10) { a = -10; }
      if (this.amp > 0.15) {
        a += q * (((i & 1) === 0) ? 3.5 : -3.5);
      }
      this.ang[i] = a;
      const aq: number = Math.abs(q);
      if (aq > maxQ) { maxQ = aq; }
      const aqv: number = Math.abs(qv);
      if (aqv > maxQv) { maxQv = aqv; }
    }
    // 6) 休眠判定
    let maxV2: number = 0;
    for (let i = 0; i < c; i++) {
      const sp2: number = this.vx[i] * this.vx[i] + this.vy[i] * this.vy[i];
      if (sp2 > maxV2) { maxV2 = sp2; }
    }
    const maxSp: number = Math.sqrt(maxV2);
    if (maxSp < TP_SLEEP_SPEED && maxQ < TP_SLEEP_Q && maxQv < 0.35) {
      this.quiet += h;
    } else {
      this.quiet = 0;
    }
    if (this.quiet >= TP_SLEEP_TIME) {
      this.sleeping = true;
      for (let i = 0; i < c; i++) {
        this.vx[i] = 0;
        this.vy[i] = 0;
        this.sq[i] = 0;
        this.sqv[i] = 0;
        this.sqx[i] = 0;
        this.sqy[i] = 0;
        this.ang[i] = 0;
      }
      this.acc = 0;
    }
  }
}
