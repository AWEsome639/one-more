/**
 * 飞行棋（Ludo / 飞机棋）—— 2–4 人（空位由 AI 补齐）
 *
 * 规则（经典飞行棋，写全并逐条实现）：
 *  · 每方 4 架飞机，开局全部停在机场；
 *  · 掷出 6 才能起飞（把一架飞机放到起飞格），掷 6 可再掷一次；
 *  · 沿 52 格环形跑道前进，自己的起飞格与 4 个星格是安全格，停在上面的飞机不会被撞；
 *  · 落到对手飞机所在格（非安全格）⇒ 对手该机回机场；
 *  · 走满 51 格后进入自己的 6 格归航道，进入归航道需要精确点数，超出则不能走；
 *  · 4 架全部到达终点 ⇒ 该方完成；最先完成者胜，其余按完成顺序排名。
 *
 * 坐标：15×15 经典十字棋盘；TRACK 为 52 格环形跑道（顺序固定），
 *       四个起点偏移 0/13/26/39，归航道各 6 格，终点为中央 (7,7)。
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

/** 52 格环形跑道（顺时针） */
const TRACK: number[][] = [
  [6, 13], [6, 12], [6, 11], [6, 10], [6, 9],
  [5, 8], [4, 8], [3, 8], [2, 8], [1, 8], [0, 8],
  [0, 7], [0, 6],
  [1, 6], [2, 6], [3, 6], [4, 6], [5, 6],
  [6, 5], [6, 4], [6, 3], [6, 2], [6, 1], [6, 0],
  [7, 0],
  [8, 0], [8, 1], [8, 2], [8, 3], [8, 4], [8, 5],
  [9, 6], [10, 6], [11, 6], [12, 6], [13, 6], [14, 6],
  [14, 7], [14, 8],
  [13, 8], [12, 8], [11, 8], [10, 8], [9, 8],
  [8, 9], [8, 10], [8, 11], [8, 12], [8, 13], [8, 14],
  [7, 14],
  [6, 14]
];

/** 四个起飞格在 TRACK 的下标 */
const START: number[] = [0, 13, 26, 39];
/** 安全格（四个起点 + 四个星格） */
const SAFE: number[] = [0, 8, 13, 21, 26, 34, 39, 47];
/** 归航道（6 格，终点是中央 7,7） */
const LANE: number[][][] = [
  [[7, 13], [7, 12], [7, 11], [7, 10], [7, 9], [7, 8]],
  [[1, 7], [2, 7], [3, 7], [4, 7], [5, 7], [6, 7]],
  [[7, 1], [7, 2], [7, 3], [7, 4], [7, 5], [7, 6]],
  [[13, 7], [12, 7], [11, 7], [10, 7], [9, 7], [8, 7]]
];
/** 机场位置（4 个格位 / 方） */
const BASE: number[][][] = [
  [[1, 10], [4, 10], [1, 13], [4, 13]],
  [[1, 1], [4, 1], [1, 4], [4, 4]],
  [[10, 1], [13, 1], [10, 4], [13, 4]],
  [[10, 10], [13, 10], [10, 13], [13, 13]]
];
const SEAT_COLORS: string[] = ['#E5484D', '#30A46C', '#F5D90A', '#3E63DD'];
const SEAT_LIGHT: string[] = ['#FDE7E8', '#E3F7EC', '#FDF7DA', '#E4EBFD'];
/** 完成线：pos 0..50 跑道，51..56 归航道，57 到家 */
const FINISH: number = 57;
const TRACK_MAX: number = 50;

@Component
export struct GLudo {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private seatCount: number = 2;
  @State private started: boolean = false;
  @State private planes: number[] = [];
  @State private turn: number = 0;
  @State private dice: number = 0;
  @State private phase: number = 0;
  private remoteApplying: boolean = false;          // 0 待掷 / 1 选择飞机 / 2 等待中 / 3 结束
  @State private movable: number[] = [];
  @State private msg: string = '';
  @State private ranks: number[] = [];
  @State private round: number = 0;
  @State private boardSize: number = 320;
  @State private autoAll: boolean = false;

  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private timer: number = -1;
  private lastMove: number = -1;             // 最后移动的飞机（高亮）
  private startedAt: number = 0;
  private captures: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.boardSize = this.calcBoard();
    this.startGame(2);
    this.runWhyTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
  }

  aboutToDisappear(): void {
    this.clearTimer();
  }

  onRestart(): void {
    this.startGame(this.seatCount);
  }

  private calcBoard(): number {
    const w: number = Bp.width - Space.xl * 2;
    const h: number = Bp.height - 380;
    const s: number = Math.min(w, h);
    return s > 200 ? s : 200;
  }

  private clearTimer(): void {
    if (this.timer >= 0) {
      clearTimeout(this.timer);
      this.timer = -1;
    }
  }

  // ─────────────────────────── 局面 ───────────────────────────

  private startGame(n: number): void {
    this.clearTimer();
    this.seatCount = n;
    const total: number = n * 4;
    const arr: number[] = [];
    for (let i = 0; i < total; i++) { arr.push(-1); }
    this.planes = arr;
    this.turn = 0;
    this.dice = 0;
    this.phase = 0;
    this.movable = [];
    this.ranks = [];
    this.round = 0;
    this.lastMove = -1;
    this.captures = 0;
    this.started = true;
    this.startedAt = Date.now();
    this.msg = TG('掷骰子开始') + ' · P1';
    this.scheduleDraw();
    if (this.turn !== this.mySeat() && !LanMatch.isActive()) { this.scheduleAi(); }
  }

  /** 这一方是否已全部到家 */
  private done(seat: number): boolean {
    for (let i = 0; i < 4; i++) {
      if (this.planes[seat * 4 + i] !== FINISH) { return false; }
    }
    return true;
  }

  /** 该方还有几架在机场 */
  private inBase(seat: number): number {
    let c: number = 0;
    for (let i = 0; i < 4; i++) {
      if (this.planes[seat * 4 + i] < 0) { c++; }
    }
    return c;
  }

  /** 合法走法：返回飞机序号（0..3），无合法返回空 */
  private legal(seat: number, roll: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < 4; i++) {
      const p: number = this.planes[seat * 4 + i];
      if (p === FINISH) { continue; }
      if (p < 0) {
        if (roll === 6) { out.push(i); }
      } else if (p + roll <= FINISH) {
        out.push(i);
      }
    }
    return out;
  }

  /** 相对位置 → 棋盘格 */
  private cellOf(seat: number, pos: number): number[] {
    if (pos < 0) {
      const b: number[][] = BASE[seat];
      return b[0];
    }
    if (pos <= TRACK_MAX) {
      return TRACK[(START[seat] + pos) % 52];
    }
    if (pos < FINISH) {
      return LANE[seat][pos - 51];
    }
    return [7, 7];
  }

  /** 绝对跑道格（仅 pos<=50 有意义） */
  private absOf(seat: number, pos: number): number {
    return (START[seat] + pos) % 52;
  }

  private isSafeAbs(abs: number): boolean {
    for (let i = 0; i < SAFE.length; i++) {
      if (SAFE[i] === abs) { return true; }
    }
    return false;
  }

  // ─────────────────────────── 交互 ───────────────────────────

  private roll(): void {
    if (!this.started || this.phase !== 0 || this.done(this.turn)) { return; }
    if (this.turn !== this.mySeat()) { return; }
    Haptics.tap();
    const d: number = 1 + Math.floor(Math.random() * 6);
    this.dice = d;
    this.msg = TG('掷出 {n}').replace('{n}', String(d));
    const seat: number = this.turn;
    const moves: number[] = this.legal(seat, d);
    if (moves.length === 0) {
      this.msg = TG('掷出 {n} · 无子可动').replace('{n}', String(d));
      this.phase = 2;
      this.scheduleDraw();
      this.later(() => { this.endTurn(d); }, 1200);
      return;
    }
    if (moves.length === 1) {
      this.phase = 2;
      this.scheduleDraw();
      this.later(() => { this.applyMove(seat, moves[0], d); }, 950);
      return;
    }
    if (seat === this.mySeat() && !this.autoAll) {
      this.movable = moves;
      this.phase = 1;
      this.msg = TG('选一架飞机');
      this.scheduleDraw();
    } else {
      this.phase = 2;
      this.scheduleDraw();
      this.later(() => {
      const pick: number = this.aiPick(seat, d, moves);
      const p0: number = this.planes[seat * 4 + pick];
      const target: number = p0 < 0 ? 0 : p0 + d;
      let code: number = 4;
      if (target === FINISH) { code = 1; }
      else if (p0 < 0) { code = 2; }
      else if (target <= TRACK_MAX) {
        const abs: number = this.absOf(seat, target);
        for (let s = 0; s < this.seatCount; s++) {
          if (s === seat) { continue; }
          for (let j = 0; j < 4; j++) {
            const op: number = this.planes[s * 4 + j];
            if (op >= 0 && op <= TRACK_MAX && this.absOf(s, op) === abs) { code = 3; }
          }
        }
      }
      this.applyMove(seat, pick, d);
      if (this.phase !== 3) { this.msg = TG('AI：') + this.whyLudo(code); }
    }, 1100);
    }
  }

  private later(fn: () => void, ms: number): void {
    this.clearTimer();
    this.timer = setTimeout(() => {
      this.timer = -1;
      fn();
    }, ms);
  }

  private scheduleAi(): void {
    if (this.phase === 3 || this.done(this.turn)) { return; }
    if (this.turn === this.mySeat() && !this.autoAll) { return; }
    if (LanMatch.isActive()) { return; }
    this.later(() => { this.roll(); }, 1200);
  }

  private applyMove(seat: number, idx: number, d: number): void {
    if (LanMatch.isPaused()) { return; }
    if (seat !== this.turn) { return; }
    if (LanMatch.isActive() && !this.remoteApplying) { LanMatch.record(String(idx) + ',' + String(d)); }
    const key: number = seat * 4 + idx;
    const p: number = this.planes[key];
    const target: number = p < 0 ? 0 : p + d;
    this.planes[key] = target;
    this.lastMove = key;
    let extra: boolean = d === 6;
    // 落地吃子（仅跑道、非安全格）
    if (target <= TRACK_MAX) {
      const abs: number = this.absOf(seat, target);
      if (!this.isSafeAbs(abs)) {
        for (let s = 0; s < this.seatCount; s++) {
          if (s === seat) { continue; }
          for (let j = 0; j < 4; j++) {
            const op: number = this.planes[s * 4 + j];
            if (op >= 0 && op <= TRACK_MAX && this.absOf(s, op) === abs) {
              this.planes[s * 4 + j] = -1;
              this.captures++;
              extra = true;
            }
          }
        }
      }
    }
    Haptics.tap();
    this.movable = [];
    this.msg = TG('前进 {n} 格').replace('{n}', String(d));
    this.phase = 2;
    this.scheduleDraw();
    if (this.done(seat)) {
      this.ranks.push(seat);
      this.msg = TG('P{n} 全部到家').replace('{n}', String(seat + 1));
      if (this.ranks.length >= this.seatCount - 1) {
        this.finishGame();
        return;
      }
      this.later(() => { this.afterTurn(false); }, 500);
      return;
    }
    this.later(() => { this.afterTurn(extra); }, 900);
  }

  private afterTurn(extra: boolean): void {
    if (this.phase === 3) { return; }
    this.round++;
    if (!extra) {
      this.nextSeat();
    }
    this.dice = 0;
    this.phase = 0;
    this.msg = this.turn === this.mySeat() ? TG('轮到你了 · 掷骰子') : TG('等对方掷骰子');
    this.scheduleDraw();
    if (this.turn !== 0 || this.autoAll) { this.scheduleAi(); }
  }

  private endTurn(d: number): void {
    this.afterTurn(d === 6);
  }

  private nextSeat(): void {
    let s: number = this.turn;
    for (let k = 0; k < this.seatCount; k++) {
      s = (s + 1) % this.seatCount;
      if (!this.done(s)) {
        this.turn = s;
        return;
      }
    }
  }

  private finishGame(): void {
    this.phase = 3;
    this.msg = TG('游戏结束');
    this.scheduleDraw();
    const wins: boolean = this.ranks.length > 0 && this.ranks[0] === this.mySeat();
    const r: GameResult = {
      gameId: 'ludo',
      solved: wins,
      score: wins ? 450 : 80,
      durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  /** 纯规则落子（不排定时器、不重绘）：返回 true 表示整局结束 */
  private simApply(seat: number, idx: number, d: number): boolean {
    const key: number = seat * 4 + idx;
    const p: number = this.planes[key];
    const target: number = p < 0 ? 0 : p + d;
    this.planes[key] = target;
    if (target <= TRACK_MAX) {
      const abs: number = this.absOf(seat, target);
      if (!this.isSafeAbs(abs)) {
        for (let s = 0; s < this.seatCount; s++) {
          if (s === seat) { continue; }
          for (let j = 0; j < 4; j++) {
            const op: number = this.planes[s * 4 + j];
            if (op >= 0 && op <= TRACK_MAX && this.absOf(s, op) === abs) {
              this.planes[s * 4 + j] = -1;
            }
          }
        }
      }
    }
    if (this.done(seat)) {
      this.ranks.push(seat);
      if (this.ranks.length >= this.seatCount - 1) {
        this.finishGame();
        return true;
      }
      this.nextSeat();
      return false;
    }
    if (d !== 6) { this.nextSeat(); }
    return false;
  }

  /** 快速自动演示：一秒钟内把一整局 AI 对 AI 跑完（也用于规则自测） */
  private fastDemo(): void {
    this.startGame(2);
    this.autoAll = true;
    let steps: number = 0;
    while (this.phase !== 3 && steps < 4000) {
      steps++;
      const seat: number = this.turn;
      const d: number = 1 + Math.floor(Math.random() * 6);
      const moves: number[] = this.legal(seat, d);
      if (moves.length === 0) {
        this.nextSeat();
        continue;
      }
      const idx: number = moves.length === 1 ? moves[0] : this.aiPick(seat, d, moves);
      if (this.simApply(seat, idx, d)) { break; }
    }
    if (this.phase !== 3) {
      this.msg = TG('演示中止');
      this.phase = 3;
    }
    this.scheduleDraw();
  }

  /** 一步的「为什么」：进终点 / 起飞 / 吃子 / 前进（纯函数） */
  private whyLudo(code: number): string {
    if (code === 1) { return TG('进终点'); }
    if (code === 2) { return TG('起飞'); }
    if (code === 3) { return TG('吃子'); }
    return TG('前进');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyLudo(1) === TG('进终点');
    const b: boolean = this.whyLudo(2) === TG('起飞');
    const c: boolean = this.whyLudo(3) === TG('吃子');
    const d: boolean = this.whyLudo(4) === TG('前进');
    console.info('LUDOWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL'));
  }

  /** AI 评分：吃子 > 到家 > 进归航道 > 起飞 > 推进；再扣「落在对手身后 1–6 格」的风险 */
  private aiPick(seat: number, d: number, moves: number[]): number {
    let best: number = moves[0];
    let bestSc: number = -1e9;
    for (let k = 0; k < moves.length; k++) {
      const i: number = moves[k];
      const p: number = this.planes[seat * 4 + i];
      const target: number = p < 0 ? 0 : p + d;
      let sc: number = target;
      if (target === FINISH) { sc += 5000; }
      if (p < 0) { sc += 300; }
      if (target > TRACK_MAX && target < FINISH) { sc += 200; }
      if (target <= TRACK_MAX) {
        const abs: number = this.absOf(seat, target);
        for (let s = 0; s < this.seatCount; s++) {
          if (s === seat) { continue; }
          for (let j = 0; j < 4; j++) {
            const op: number = this.planes[s * 4 + j];
            if (op >= 0 && op <= TRACK_MAX && this.absOf(s, op) === abs) {
              sc += 4000;
            }
          }
        }
        if (!this.isSafeAbs(abs)) {
          for (let s = 0; s < this.seatCount; s++) {
            if (s === seat) { continue; }
            for (let j = 0; j < 4; j++) {
              const op: number = this.planes[s * 4 + j];
              if (op < 0 || op > TRACK_MAX) { continue; }
              const gap: number = (abs - this.absOf(s, op) + 52) % 52;
              if (gap >= 1 && gap <= 6) { sc -= 120; }
            }
          }
        } else {
          sc += 60;
        }
      }
      if (sc > bestSc) { bestSc = sc; best = i; }
    }
    return best;
  }

  /** 玩家点棋盘：点到自己的可动飞机就移动 */
  /** 我的座位：单机 0；联机房主 0、加入方 1 */
  private mySeat(): number {
    if (!LanMatch.isActive()) { return 0; }
    return LanMatch.mySide() === Side.HOST ? 0 : 1;
  }

  /** 收到对方：idx,dice */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.phase === 3 || d.length < 3) { return; }
    const seg: string[] = d.split(',');
    if (seg.length < 2) { return; }
    const idx: number = Number.parseInt(seg[0], 10);
    const dv: number = Number.parseInt(seg[1], 10);
    if (isNaN(idx) || isNaN(dv)) { return; }
    const opp: number = 1 - this.mySeat();
    if (this.turn !== opp) { return; }
    this.dice = dv;
    this.remoteApplying = true;
    this.applyMove(opp, idx, dv);
    this.remoteApplying = false;
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'ludo');
    this.startGame(2);
    this.turn = 1;
    this.remoteApplying = true;
    this.applyRemote('0,6');
    this.remoteApplying = false;
    const ok: boolean = this.planes[4] === 0;
    LanMatch.end();
    console.log('LDLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.startGame(2);
  }

  private tapBoard(x: number, y: number): void {
    if (this.phase !== 1 || this.turn !== this.mySeat()) { return; }
    const cell: number = this.boardSize * Bp.scale() / 15;
    const col: number = Math.floor(x / cell);
    const row: number = Math.floor(y / cell);
    for (let k = 0; k < this.movable.length; k++) {
      const i: number = this.movable[k];
      const p: number = this.planes[i];
      const pxy: number[] = p < 0 ? BASE[this.mySeat()][i] : this.cellOf(this.mySeat(), p);
      if (pxy[0] === col && pxy[1] === row) {
        this.applyMove(this.mySeat(), i, this.dice);
        return;
      }
    }
  }

  // ─────────────────────────── 绘制 ───────────────────────────

  private scheduleDraw(): void {
    if (this.ready) { this.draw(); }
  }

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const s: number = this.boardSize;
    const c: number = s / 15;
    ctx.clearRect(0, 0, s, s);
    // 底板
    const sk = Skin.def();
    ctx.fillStyle = sk.surface;
    ctx.fillRect(0, 0, s, s);
    ctx.strokeStyle = sk.line;
    ctx.lineWidth = 1;
    ctx.strokeRect(0.5, 0.5, s - 1, s - 1);
    // 15×15 全网格（十字盘面 + 四角机场都先铺白格）
    for (let gy = 0; gy < 15; gy++) {
      for (let gx = 0; gx < 15; gx++) {
        ctx.fillStyle = '#FFFFFF';
        ctx.fillRect(gx * c + 0.5, gy * c + 0.5, c - 1, c - 1);
        ctx.strokeStyle = '#E7E9EF';
        ctx.lineWidth = 0.5;
        ctx.strokeRect(gx * c + 0.5, gy * c + 0.5, c - 1, c - 1);
      }
    }
    // 四角机场（6×6）
    const quads: number[][][] = [
      [[0, 9], [5, 14]], [[0, 0], [5, 5]], [[9, 0], [14, 5]], [[9, 9], [14, 14]]
    ];
    for (let seat = 0; seat < this.seatCount; seat++) {
      const q: number[][] = quads[seat];
      const x0: number = Math.min(q[0][0], q[1][0]);
      const y0: number = Math.min(q[0][1], q[1][1]);
      ctx.fillStyle = SEAT_LIGHT[seat];
      ctx.fillRect(x0 * c + 1, y0 * c + 1, 6 * c - 2, 6 * c - 2);
      ctx.strokeStyle = SEAT_COLORS[seat];
      ctx.lineWidth = 2;
      ctx.strokeRect(x0 * c + 1, y0 * c + 1, 6 * c - 2, 6 * c - 2);
      const b: number[][] = BASE[seat];
      for (let i = 0; i < 4; i++) {
        ctx.beginPath();
        ctx.arc(b[i][0] * c + c / 2, b[i][1] * c + c / 2, c * 0.42, 0, Math.PI * 2);
        ctx.fillStyle = '#FFFFFF';
        ctx.fill();
        ctx.strokeStyle = SEAT_COLORS[seat];
        ctx.lineWidth = 2;
        ctx.stroke();
      }
    }
    // 跑道
    for (let i = 0; i < TRACK.length; i++) {
      const p: number[] = TRACK[i];
      const safe: boolean = this.isSafeAbs(i);
      ctx.fillStyle = safe ? sk.boardLight : sk.surface;
      ctx.fillRect(p[0] * c + 1, p[1] * c + 1, c - 2, c - 2);
      ctx.strokeStyle = '#C9CED9';
      ctx.lineWidth = 1;
      ctx.strokeRect(p[0] * c + 1, p[1] * c + 1, c - 2, c - 2);
      if (safe) {
        ctx.fillStyle = '#8B93A3';
        ctx.font = (c * 0.45) + 'px sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText('★', p[0] * c + c / 2, p[1] * c + c / 2);
      }
    }
    // 归航道
    for (let seat = 0; seat < 4; seat++) {
      for (let i = 0; i < 6; i++) {
        const p: number[] = LANE[seat][i];
        ctx.fillStyle = SEAT_LIGHT[seat];
        ctx.fillRect(p[0] * c + 1, p[1] * c + 1, c - 2, c - 2);
        ctx.strokeStyle = SEAT_COLORS[seat];
        ctx.lineWidth = 1;
        ctx.strokeRect(p[0] * c + 1, p[1] * c + 1, c - 2, c - 2);
      }
    }
    // 中心终点
    ctx.fillStyle = '#F2F4F8';
    ctx.fillRect(7 * c + 1, 7 * c + 1, c - 2, c - 2);
    ctx.fillStyle = '#3A3F4A';
    ctx.font = 'bold ' + (c * 0.5) + 'px sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText('🏠', 7 * c + c / 2, 7 * c + c / 2);
    // 起点色
    for (let seat = 0; seat < this.seatCount; seat++) {
      const p: number[] = TRACK[START[seat]];
      ctx.fillStyle = SEAT_COLORS[seat];
      ctx.globalAlpha = 0.25;
      ctx.fillRect(p[0] * c + 1, p[1] * c + 1, c - 2, c - 2);
      ctx.globalAlpha = 1;
      ctx.strokeStyle = SEAT_COLORS[seat];
      ctx.lineWidth = 2;
      ctx.strokeRect(p[0] * c + 1, p[1] * c + 1, c - 2, c - 2);
    }
    // 飞机
    for (let seat = 0; seat < this.seatCount; seat++) {
      for (let i = 0; i < 4; i++) {
        const key: number = seat * 4 + i;
        const p: number = this.planes[key];
        if (p === FINISH) { continue; }
        let xy: number[] = p < 0 ? BASE[seat][i] : this.cellOf(seat, p);
        // 同格多机错开
        let stack: number = 0;
        for (let k = 0; k < key; k++) {
          const q: number = this.planes[k];
          const qxy: number[] = q < 0 ? BASE[Math.floor(k / 4)][k % 4] : this.cellOf(Math.floor(k / 4), q);
          if (qxy[0] === xy[0] && qxy[1] === xy[1]) { stack++; }
        }
        const ox: number = stack * (c * 0.12);
        const cx: number = xy[0] * c + c / 2 + ox;
        const cy: number = xy[1] * c + c / 2 + ox;
        const rad: number = c * 0.32;
        ctx.beginPath();
        ctx.arc(cx, cy, rad, 0, Math.PI * 2);
        ctx.fillStyle = SEAT_COLORS[seat];
        ctx.fill();
        const isMovable: boolean = this.turn === 0 && seat === 0 && this.movable.indexOf(i) >= 0;
        ctx.lineWidth = isMovable ? 3 : 1.5;
        ctx.strokeStyle = isMovable ? '#111111' : '#FFFFFF';
        ctx.stroke();
        ctx.fillStyle = '#FFFFFF';
        ctx.font = 'bold ' + (c * 0.36) + 'px sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText(String(i + 1), cx, cy);
      }
    }
  }

  // ─────────────────────────── UI ───────────────────────────

  build() {
    Column({ space: Space.sm }) {
      // 顶部：回合 / 骰子 / 人数
      Row({ space: Space.sm }) {
        Text(this.started ? this.msg : TG('飞行棋'))
          .fontSize(FontSize.sm)
          .fontColor(this.theme.ink)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
          .maxLines(2)
        Text(this.dice > 0 ? String(this.dice) : '🎲')
          .fontSize(this.dice > 0 ? FontSize.lg : FontSize.xxl)
          .width(44).height(44).textAlign(TextAlign.Center)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
        Text(TG('演示'))
          .fontSize(FontSize.xxs)
          .fontColor(this.autoAll ? Accent.inkOn(Palette.primary) : this.theme.inkSoft)
          .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
          .backgroundColor(this.autoAll ? Palette.primary : this.theme.surfaceAlt)
          .borderRadius(Radius.full)
          .onClick(() => {
            Haptics.tap();
            this.fastDemo();
          })
      }
      .width('100%')

      // 人数选择
      Row({ space: Space.sm }) {
        ForEach([2, 3, 4], (n: number) => {
          Text(TG('{n} 人').replace('{n}', String(n)))
            .fontSize(FontSize.xs)
            .fontWeight(this.seatCount === n ? FontWeight.Bold : FontWeight.Normal)
            .fontColor(this.seatCount === n ? Accent.inkOn(Palette.primary) : this.theme.inkSoft)
            .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
            .backgroundColor(this.seatCount === n ? Palette.primary : this.theme.surfaceAlt)
            .borderRadius(Radius.full)
            .onClick(() => {
              if (this.phase !== 3 && !(this.round === 0 && this.phase === 0 && this.turn === 0)) { return; }
              Haptics.tap();
              this.startGame(n);
            })
        }, (n: number) => String(n))
        Blank()
        if (this.phase === 3) {
          Text(TG('再来一局'))
            .fontSize(FontSize.xs).fontColor(Accent.inkOn(Palette.primary))
            .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
            .backgroundColor(Palette.primary).borderRadius(Radius.full)
            .onClick(() => { Haptics.tap(); this.startGame(this.seatCount); })
        }
      }
      .width('100%')

      // 掷骰子
      Button(TG('掷骰子') + (this.dice > 0 ? ' · ' + String(this.dice) : ''))
        .fontSize(FontSize.md)
        .fontColor(Accent.inkOn(Palette.primary))
        .backgroundColor(Palette.primary)
        .borderRadius(Radius.full)
        .height(46)
        .width('100%')
        .enabled(this.started && this.phase === 0 && this.turn === this.mySeat())
        .opacity(this.started && this.phase === 0 && this.turn === this.mySeat() ? 1 : 0.5)
        .onClick(() => { this.roll(); })

      Text(this.turn === this.mySeat() ? TG('掷 6 起飞') : TG('等对方行动…'))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
        .width('100%')
        .textAlign(TextAlign.Center)

      // 棋盘
      Canvas(this.ctx)
        .width(this.boardSize)
        .height(this.boardSize)
        .backgroundColor(Skin.def().surface)
        .borderRadius(Radius.md)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => {
          this.ready = true;
          this.draw();
        })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up && e.changedTouches.length > 0) {
            this.tapBoard(e.changedTouches[0].x, e.changedTouches[0].y);
          }
        })


    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
