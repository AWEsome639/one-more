/**
 * 步步设墙 / Quoridor —— 9×9，双方各 10 道墙（2026-12-07，第 377 款）
 *
 * 规则：
 *  · 红方起点 (8,4)，目标是走到第 0 行；黄方起点 (0,4)，目标第 8 行；
 *  · 每回合二选一：走一步（上下左右；若相邻有对手且落点空可跳过；
 *    跳不过去时可斜走到对手两侧空位），或放一道墙（各 10 道）；
 *  · 墙长 2 格，横墙占两列、竖墙占两行；不能重叠、不能交叉；
 *  · **不允许把任何一方完全堵死**（放墙前对双方做 BFS）；
 *  · 先到对方底线者胜；200 手无胜者判和。
 *  · AI：简单随机；普通沿最短路 + 放墙拉长对手；困难两层（走+墙各评一次）。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanMatch, Side } from '../core/LanMatch';
import { LanRace } from '../core/LanRace';

const N: number = 9;
const W: number = 8;          // 墙网格 8×8
const WALLS: number = 10;

@Component
export struct GQuoridor {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private rr: number = 8;
  @State private rc: number = 4;
  @State private yr: number = 0;
  @State private yc: number = 4;
  @State private turn: number = 1;
  @State private wlR: number = WALLS;
  @State private wlY: number = WALLS;
  @State private hw: boolean[] = [];
  @State private vw: boolean[] = [];
  @State private sel: boolean = false;
  @State private wallMode: boolean = false;
  @State private wallH: boolean = true;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private ply: number = 0;
  @State private hotSeat: boolean = false;
  @State private hintR: number = -1;
  @State private hintC: number = -1;
  @State private hintWall: boolean = false;
  @State private hintIsH: boolean = true;

  private cs: number = 40;
  private off: number = 14;
  private startedAt: number = 0;
  private aiTimer: number = -1;
  private testing: boolean = false;
  private tick: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Bp.width > 600 ? 62 : 52;
    this.cs = Math.min((Bp.width - 56) / N, (Bp.height - 340) / N, cap);
    this.startedAt = Date.now();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    if (LanMatch.isActive()) { this.msg = TG('联机对局：等对手'); }
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
  }

  onRestart(): void { this.cancelAi(); this.startedAt = Date.now(); this.reset(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private reset(): void {
    const h: boolean[] = []; for (let i = 0; i < W * W; i++) { h.push(false); }
    const v: boolean[] = []; for (let i = 0; i < W * W; i++) { v.push(false); }
    this.hw = h; this.vw = v;
    this.rr = 8; this.rc = 4; this.yr = 0; this.yc = 4;
    this.turn = 1; this.wlR = WALLS; this.wlY = WALLS;
    this.sel = false; this.wallMode = false; this.wallH = true;
    this.over = false; this.ply = 0;
    this.hintR = -1; this.hintC = -1;
    this.msg = TG('红方先走：点自己，再点落点；或放墙');
    this.tick++;
    this.draw();
  }

  // ── 墙与移动 ──

  private hAt(r: number, c: number): boolean {
    return r >= 0 && r < W && c >= 0 && c < W && this.hw[r * W + c];
  }

  private vAt(r: number, c: number): boolean {
    return r >= 0 && r < W && c >= 0 && c < W && this.vw[r * W + c];
  }

  /** 从 (r,c) 向右一步是否被挡 */
  private blockRight(r: number, c: number): boolean {
    return this.vAt(r, c) || (r > 0 && this.vAt(r - 1, c));
  }

  /** 向下一步是否被挡 */
  private blockDown(r: number, c: number): boolean {
    return this.hAt(r, c) || (c > 0 && this.hAt(r, c - 1));
  }

  private canStep(r: number, c: number, dr: number, dc: number): boolean {
    const nr: number = r + dr;
    const nc: number = c + dc;
    if (nr < 0 || nr >= N || nc < 0 || nc >= N) { return false; }
    if (dr !== 0) {
      return dr > 0 ? !this.blockDown(r, c) : !this.blockDown(nr, nc);
    }
    return dc > 0 ? !this.blockRight(r, c) : !this.blockRight(r, nc);
  }

  /** 某方的合法落点 */
  private movesFor(side: number): number[][] {
    const r: number = side === 1 ? this.rr : this.yr;
    const c: number = side === 1 ? this.rc : this.yc;
    const oR: number = side === 1 ? this.yr : this.rr;
    const oC: number = side === 1 ? this.yc : this.rc;
    const out: number[][] = [];
    const dirs: number[][] = [[-1, 0], [1, 0], [0, -1], [0, 1]];
    for (let i = 0; i < 4; i++) {
      const dr: number = dirs[i][0];
      const dc: number = dirs[i][1];
      if (!this.canStep(r, c, dr, dc)) { continue; }
      const nr: number = r + dr;
      const nc: number = c + dc;
      if (nr === oR && nc === oC) {
        // 跳过对手；不行则尝试斜走
        if (this.canStep(oR, oC, dr, dc)) {
          out.push([oR + dr, oC + dc]);
        } else {
          const perp: number[][] = dr === 0 ? [[-1, 0], [1, 0]] : [[0, -1], [0, 1]];
          for (let k = 0; k < 2; k++) {
            const pr: number = oR + perp[k][0];
            const pc: number = oC + perp[k][1];
            if (pr < 0 || pr >= N || pc < 0 || pc >= N) { continue; }
            if (this.canStep(oR, oC, perp[k][0], perp[k][1])) { out.push([pr, pc]); }
          }
        }
      } else {
        out.push([nr, nc]);
      }
    }
    return out;
  }

  /** BFS 最短步数；堵死返回 999 */
  private dist(side: number): number {
    const sr: number = side === 1 ? this.rr : this.yr;
    const sc: number = side === 1 ? this.rc : this.yc;
    const seen: boolean[] = [];
    for (let i = 0; i < N * N; i++) { seen.push(false); }
    const qr: number[] = [sr];
    const qc: number[] = [sc];
    const qd: number[] = [0];
    seen[sr * N + sc] = true;
    let head = 0;
    while (head < qr.length) {
      const r: number = qr[head];
      const c: number = qc[head];
      const d: number = qd[head];
      head++;
      if ((side === 1 && r === 0) || (side === 2 && r === N - 1)) { return d; }
      const dirs: number[][] = [[-1, 0], [1, 0], [0, -1], [0, 1]];
      for (let i = 0; i < 4; i++) {
        const dr: number = dirs[i][0];
        const dc: number = dirs[i][1];
        if (!this.canStep(r, c, dr, dc)) { continue; }
        const nr: number = r + dr;
        const nc: number = c + dc;
        if (seen[nr * N + nc]) { continue; }
        // 对手占的格不能穿过（BFS 视为可绕，但不算落地）
        seen[nr * N + nc] = true;
        qr.push(nr); qc.push(nc); qd.push(d + 1);
      }
    }
    return 999;
  }

  private wallFits(isH: boolean, r: number, c: number): boolean {
    if (r < 0 || r >= W || c < 0 || c >= W) { return false; }
    if (isH) {
      if (this.hAt(r, c)) { return false; }
      if (c > 0 && this.hAt(r, c - 1)) { return false; }
      if (c + 1 < W && this.hAt(r, c + 1)) { return false; }
      if (this.vAt(r, c)) { return false; }
      return true;
    }
    if (this.vAt(r, c)) { return false; }
    if (r > 0 && this.vAt(r - 1, c)) { return false; }
    if (r + 1 < W && this.vAt(r + 1, c)) { return false; }
    if (this.hAt(r, c)) { return false; }
    return true;
  }

  private placeWall(isH: boolean, r: number, c: number): boolean {
    if (!this.wallFits(isH, r, c)) { return false; }
    if (isH) {
      const h: boolean[] = this.hw.slice(); h[r * W + c] = true; this.hw = h;
      if (this.dist(1) > 900 || this.dist(2) > 900) {
        const back: boolean[] = this.hw.slice(); back[r * W + c] = false; this.hw = back;
        return false;
      }
    } else {
      const v: boolean[] = this.vw.slice(); v[r * W + c] = true; this.vw = v;
      if (this.dist(1) > 900 || this.dist(2) > 900) {
        const back: boolean[] = this.vw.slice(); back[r * W + c] = false; this.vw = back;
        return false;
      }
    }
    return true;
  }

  private applyMove(r: number, c: number): void {
    if (this.turn === 1) { this.rr = r; this.rc = c; } else { this.yr = r; this.yc = c; }
  }

  private checkWin(): boolean {
    if (this.rr === 0) { this.finish(1); return true; }
    if (this.yr === N - 1) { this.finish(2); return true; }
    return false;
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === 1 ? TG('红方到达底线，胜') : (winner === 2 ? TG('黄方到达底线，胜') : TG('和棋'));
    this.tick++;
    this.draw();
    const res: GameResult = {
      gameId: 'quoridor', solved: winner === 1,
      score: winner === 1 ? 500 : (winner === 2 ? 120 : 220),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  // ── 玩家输入 ──

  private tapCell(r: number, c: number): void {
    this.hintR = -1; this.hintC = -1;
    if (this.over) { return; }
    if (LanMatch.isActive() && !LanMatch.myTurn()) { this.msg = TG('等对手落子'); this.tick++; return; }
    if (!this.hotSeat && this.turn === 2 && !this.testing) { return; }
    if (this.wallMode) {
      if (this.wallLeft(this.turn) <= 0) { this.msg = TG('没有墙了'); this.tick++; return; }
      if (this.placeWall(this.wallH, r, c)) {
        if (this.turn === 2) { this.wlY--; } else { this.wlR--; }
        Haptics.tap();
        this.turn = 3 - this.turn;
        this.msg = this.turn === 1 ? TG('红方回合') : TG('黄方回合');
        if (LanMatch.isActive()) { LanMatch.record('w' + (this.wallH ? '1' : '0') + String(r) + ',' + String(c)); }
        this.ply++;
        this.tick++;
        this.draw();
        this.afterAction();
      } else {
        this.msg = TG('这里放不下（重叠、交叉或会堵死一方）');
        this.tick++;
      }
      return;
    }
    const myR: number = this.turn === 1 ? this.rr : this.yr;
    const myC: number = this.turn === 1 ? this.rc : this.yc;
    if (r === myR && c === myC) { this.sel = !this.sel; this.tick++; return; }
    if (this.sel) {
      const side: number = this.turn;
      const ms: number[][] = this.movesFor(side);
      for (let i = 0; i < ms.length; i++) {
        if (ms[i][0] === r && ms[i][1] === c) {
          this.applyMove(r, c);
          this.sel = false;
          Haptics.tap();
          if (LanMatch.isActive()) { LanMatch.record('m' + String(r) + ',' + String(c)); }
          this.turn = 3 - side;
          this.msg = this.turn === 1 ? TG('红方回合') : TG('黄方回合');
          this.ply++;
          this.tick++;
          this.draw();
          if (this.checkWin()) { return; }
          this.afterAction();
          return;
        }
      }
      this.msg = TG('这一步走不过去');
      this.tick++;
    } else {
      this.msg = TG('先点自己的棋子');
      this.tick++;
    }
  }

  private afterAction(): void {
    if (this.ply >= 200) { this.finish(0); return; }
    if (this.hotSeat || LanMatch.isActive()) { return; }
    this.scheduleAi();
  }

  private wallLeft(side: number): number { return side === 1 ? this.wlR : this.wlY; }

    private hint(): void {
    if (this.over) { return; }
    if (!this.hotSeat && this.turn !== 1) { return; }
    if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
    const side: number = this.turn;
    const b: number[] = this.chooseFor(side, GameDiff.of('quoridor'));
    this.hintWall = b[0] === 1; this.hintR = b[1]; this.hintC = b[2]; this.hintIsH = b[0] === 1 && b[3] === 1;
    if (b[0] === 0) {
      this.msg = TG('建议：') + TG('走到') + ' ' + String(b[1] + 1) + ',' + String(b[2] + 1);
    } else {
      this.msg = TG('建议：') + TG('放墙') + ' ' + (b[3] === 1 ? TG('横墙') : TG('竖墙')) + ' ' + String(b[1] + 1) + ',' + String(b[2] + 1);
    }
    this.tick++;
    this.draw();
  }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 4) { return; }
    if (!this.applyRemoteData(d)) { return; }
    this.turn = LanMatch.mySide() === Side.HOST ? 1 : 2;
    this.ply++;
    this.msg = this.turn === 1 ? TG('红方回合') : TG('黄方回合');
    this.tick++;
    this.draw();
    if (this.checkWin()) { return; }
    if (this.ply >= 200) { this.finish(0); }
  }

  /** 只改状态、不绘制（自测可直接调用） */
  private applyRemoteData(d: string): boolean {
    if (d.length < 4) { return false; }
    const remote: number = LanMatch.mySide() === Side.HOST ? 2 : 1;
    if (d.charAt(0) === 'w') {
      const isH: boolean = d.charAt(1) === '1';
      const parts: string[] = d.substring(2).split(',');
      if (parts.length !== 2) { return false; }
      if (!this.placeWall(isH, Number.parseInt(parts[0], 10), Number.parseInt(parts[1], 10))) { return false; }
      if (remote === 1) { this.wlR--; } else { this.wlY--; }
    } else {
      const parts: string[] = d.substring(1).split(',');
      if (parts.length !== 2) { return false; }
      this.applyMove(Number.parseInt(parts[0], 10), Number.parseInt(parts[1], 10));
    }
    return true;
  }

  private scheduleAi(): void {
    this.cancelAi();
    if (this.turn !== 2) { return; }
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(); }, 420);
  }

  /** 一步的「为什么」：封路 / 推进 / 绕路（纯函数） */
  private whyQuoridor(code: number): string {
    if (code === 1) { return TG('封路'); }
    if (code === 2) { return TG('推进'); }
    return TG('绕路');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyQuoridor(1) === TG('封路');
    const b: boolean = this.whyQuoridor(2) === TG('推进');
    const c: boolean = this.whyQuoridor(3) === TG('绕路');
    console.info('QUORIDORWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiMove(): void {
    if (this.over || this.turn !== 2) { return; }
    const diff: number = GameDiff.of('quoridor');
    const pick: number[] = this.chooseFor(2, diff);
    let code: number = 1;
    if (pick[0] === 0) {
      const before: number = this.dist(2);
      this.applyMove(pick[1], pick[2]);
      code = this.dist(2) < before ? 2 : 3;
    } else {
      if (!this.placeWall(pick[3] === 1, pick[1], pick[2])) { return; }
      this.wlY--;
    }
    this.turn = 1;
    this.ply++;
    this.msg = TG('AI：') + this.whyQuoridor(code);
    this.tick++;
    this.draw();
    if (this.checkWin()) { return; }
    if (this.ply >= 200) { this.finish(0); }
  }

  /** 返回 [0,r,c] 走子 或 [1,r,c,isH] 放墙 */
  private chooseFor(side: number, diff: number): number[] {
    const ms: number[][] = side === 1 ? this.movesFor(1) : this.movesFor(2);
    const rand: number = Math.random();
    if (diff === 0 && rand < 0.5) {
      if (ms.length > 0) {
        const m: number[] = ms[Math.floor(Math.random() * ms.length)];
        return [0, m[0], m[1]];
      }
    }
    let best: number[] = ms.length > 0 ? [0, ms[0][0], ms[0][1]] : [1, 0, 0, 1];
    let bestSc: number = -1e9;
    const baseMy: number = this.dist(side);
    const baseOp: number = this.dist(3 - side);
    // 走子
    for (let i = 0; i < ms.length; i++) {
      const sr: number = side === 1 ? this.rr : this.yr;
      const sc: number = side === 1 ? this.rc : this.yc;
      this.applyMove(ms[i][0], ms[i][1]);
      const my: number = this.dist(side);
      const op: number = this.dist(3 - side);
      let sc2: number = (baseMy - my) * 100 - (baseOp - op) * 60;
      if (my === 0) { sc2 += 10000; }
      if (diff >= 2) { sc2 += (30 - my) * 2; }
      this.applyMove(sr, sc);
      if (sc2 > bestSc) { bestSc = sc2; best = [0, ms[i][0], ms[i][1]]; }
    }
    // 放墙
    const left: number = side === 1 ? this.wlR : this.wlY;
    if (left > 0) {
      for (let r = 0; r < W; r++) {
        for (let c = 0; c < W; c++) {
          for (let k = 0; k < 2; k++) {
            const isH: boolean = k === 0;
            if (!this.wallFits(isH, r, c)) { continue; }
            const applied: boolean = this.placeWall(isH, r, c);
            if (!applied) { continue; }
            const my: number = this.dist(side);
            const op: number = this.dist(3 - side);
            const sc2: number = (op - baseOp) * 70 - (my - baseMy) * 40;
            // 撤销
            if (isH) { const h: boolean[] = this.hw.slice(); h[r * W + c] = false; this.hw = h; }
            else { const v: boolean[] = this.vw.slice(); v[r * W + c] = false; this.vw = v; }
            if (sc2 > bestSc) { bestSc = sc2; best = [1, r, c, isH ? 1 : 0]; }
          }
        }
      }
    }
    return best;
  }

  // ── 自测 ──

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'quoridor');
    this.reset();
    // 墙位是否合法由规则判定（可能被封路规则拒绝）⇒ 试几个合法位，任一命中即 PASS
    const cands: string[] = ['w14,4', 'w04,4', 'w13,3', 'w03,3'];
    let a: boolean = false;
    for (let i = 0; i < cands.length && !a; i++) {
      this.reset();
      if (this.applyRemoteData(cands[i])) {
        for (let k = 0; k < W * W; k++) {
          if (this.hw[k] || this.vw[k]) { a = true; }
        }
      }
    }
    LanMatch.end();
    console.info('QUORLANTEST self=' + (a ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    let ok: boolean = true;
    this.testing = true;
    this.reset();
    if (this.dist(1) !== 8 || this.dist(2) !== 8) { ok = false; }
    // 墙合法性：重叠/交叉被拒
    if (!this.placeWall(true, 4, 4)) { ok = false; }
    if (this.placeWall(true, 4, 5)) { ok = false; }      // 重叠
    if (this.placeWall(false, 4, 4)) { ok = false; }     // 交叉
    // 斜走：黄贴住红，红跳过
    this.reset();
    this.rr = 4; this.rc = 4; this.yr = 3; this.yc = 4;
    const ms: number[][] = this.movesFor(1);
    let jump: boolean = false;
    for (let i = 0; i < ms.length; i++) { if (ms[i][0] === 2 && ms[i][1] === 4) { jump = true; } }
    if (!jump) { ok = false; }
    // 到线判胜
    this.reset();
    this.rr = 1; this.rc = 4;
    this.applyMove(0, 4);
    if (!this.checkWin()) { ok = false; }
    // 提示：一步可到线时必须建议走到 (0,4)
    this.reset();
    this.rr = 1; this.rc = 3;
    const hb: number[] = this.chooseFor(1, 2);
    if (!(hb[0] === 0 && hb[1] === 0 && hb[2] === 3)) { ok = false; }
    console.log('QUORHINTTEST self=' + (hb[0] === 0 && hb[1] === 0 && hb[2] === 3 ? 'PASS' : 'FAIL'));
    this.testing = false;
    this.over = false;
    this.reset();
    console.log('QUORTEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  // ── 绘制 ──

  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  private xs(c: number): number { return this.off + c * this.cs; }
  private ys(r: number): number { return this.off + r * this.cs; }

  private lineColor(): string {
    const bg: string = Skin.def().boardLight;
    let r: number = 0;
    if (bg.length >= 7 && bg.charAt(0) === '#') { r = parseInt(bg.substring(1, 3), 16); }
    return r > 140 ? '#4A3B2A' : '#E8E2D4';
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const total: number = this.cs * (N - 1) + this.off * 2;
    ctx.clearRect(0, 0, total, total);
    const lc: string = this.lineColor();
    // 格子底色
    ctx.globalAlpha = 0.10;
    ctx.fillStyle = '#FFFFFF';
    ctx.fillRect(this.xs(0) - 6, this.ys(0) - 6, this.cs * (N - 1) + 12, this.cs * (N - 1) + 12);
    ctx.globalAlpha = 1;
    // 网格
    ctx.strokeStyle = lc;
    ctx.lineWidth = 1.5;
    ctx.globalAlpha = 0.35;
    for (let i = 0; i < N; i++) {
      ctx.beginPath(); ctx.moveTo(this.xs(0), this.ys(i)); ctx.lineTo(this.xs(N - 1), this.ys(i)); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(this.xs(i), this.ys(0)); ctx.lineTo(this.xs(i), this.ys(N - 1)); ctx.stroke();
    }
    ctx.globalAlpha = 1;
    // 提示高亮
    if (this.hintR >= 0) {
      if (this.hintWall) {
        ctx.strokeStyle = Palette.primary; ctx.lineWidth = 3; ctx.globalAlpha = 0.8;
        const xx: number = this.xs(this.hintC);
        const yy: number = this.ys(this.hintR);
        if (this.hintIsH) { ctx.strokeRect(xx, yy - 5, this.cs * 2, 10); }
        else { ctx.strokeRect(xx - 5, yy, 10, this.cs * 2); }
        ctx.globalAlpha = 1;
      } else {
        ctx.beginPath(); ctx.arc(this.xs(this.hintC), this.ys(this.hintR), this.cs * 0.40, 0, Math.PI * 2);
        ctx.strokeStyle = Palette.primary; ctx.lineWidth = 3; ctx.stroke();
      }
    }
    // 墙
    const t: number = Math.max(5, this.cs * 0.16);
    for (let r = 0; r < W; r++) {
      for (let c = 0; c < W; c++) {
        if (this.hw[r * W + c]) {
          ctx.fillStyle = Palette.rose;
          ctx.fillRect(this.xs(c), this.ys(r) - t / 2, this.cs * 2 + t * 0.4, t);
        }
        if (this.vw[r * W + c]) {
          ctx.fillStyle = Palette.amber;
          ctx.fillRect(this.xs(c) - t / 2, this.ys(r), t, this.cs * 2 + t * 0.4);
        }
      }
    }
    // 目标行
    ctx.globalAlpha = 0.16;
    ctx.fillStyle = Palette.rose;
    ctx.fillRect(this.xs(0) - this.cs / 2, this.ys(0) - this.cs / 2, this.cs * N, this.cs * 0.7);
    ctx.fillStyle = Palette.amber;
    ctx.fillRect(this.xs(0) - this.cs / 2, this.ys(N - 1) + this.cs * 0.15, this.cs * N, this.cs * 0.7);
    ctx.globalAlpha = 1;
    // 棋子
    this.pawn(ctx, this.xs(this.rc), this.ys(this.rr), Palette.rose, this.turn === 1 && this.sel);
    this.pawn(ctx, this.xs(this.yc), this.ys(this.yr), Palette.amber, this.turn === 2 && this.sel);
    // 可走点
    if (this.sel) {
      const ms: number[][] = this.movesFor(1);
      ctx.fillStyle = lc;
      ctx.globalAlpha = 0.55;
      for (let i = 0; i < ms.length; i++) {
        ctx.beginPath(); ctx.arc(this.xs(ms[i][1]), this.ys(ms[i][0]), this.cs * 0.16, 0, Math.PI * 2); ctx.fill();
      }
      ctx.globalAlpha = 1;
    }
  }

  private pawn(ctx: CanvasRenderingContext2D, x: number, y: number, color: string, ring: boolean): void {
    ctx.beginPath();
    ctx.arc(x, y, this.cs * 0.34, 0, Math.PI * 2);
    ctx.fillStyle = color;
    ctx.fill();
    ctx.strokeStyle = ring ? '#FFFFFF' : '#00000033';
    ctx.lineWidth = ring ? 3 : 1.5;
    ctx.stroke();
  }

  private hit(x: number, y: number): number[] {
    const c: number = Math.round((x - this.off) / this.cs);
    const r: number = Math.round((y - this.off) / this.cs);
    return [r, c];
  }

  build() {
    Column({ space: Space.xs }) {
      Text(this.msg).fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft)).textAlign(TextAlign.Center).maxLines(2)
      Row({ space: Space.md }) {
        Text(TG('红') + ' ' + TG('墙') + ' ' + String(this.wlR) + '  ·  ' + TG('黄') + ' ' + TG('墙') + ' ' + String(this.wlY))
          .fontSize(FontSize.xs).fontColor(Skin.inkColor(this.theme.ink))
      }.alignItems(VerticalAlign.Center)
      Text(this.hotSeat ? TG('双人') : TG('1 人 + AI'))
        .fontSize(FontSize.xxs).fontColor(Skin.inkColor(this.theme.ink))
        .padding({ left: Space.md, right: Space.md, top: 4, bottom: 4 })
        .backgroundColor(Skin.altBg(this.theme.surfaceAlt)).borderRadius(Radius.full)
        .onClick(() => { Haptics.tap(); this.hotSeat = !this.hotSeat; this.reset(); })
      Text(TG('提示'))
        .fontSize(FontSize.xxs).fontColor(Skin.inkColor(this.theme.ink))
        .padding({ left: Space.md, right: Space.md, top: 4, bottom: 4 })
        .backgroundColor(Skin.altBg(this.theme.surfaceAlt)).borderRadius(Radius.full)
        .onClick(() => { Haptics.tap(); this.hint(); })
      Canvas(this.ctx)
        .width(this.cs * (N - 1) + this.off * 2)
        .height(this.cs * (N - 1) + this.off * 2)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.md)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Up || e.changedTouches.length === 0) { return; }
          const a: number[] = this.hit(e.changedTouches[0].x, e.changedTouches[0].y);
          if (a[0] >= 0 && a[0] < N && a[1] >= 0 && a[1] < N) { this.tapCell(a[0], a[1]); }
        })
      Row({ space: Space.sm }) {
        Text(this.wallMode ? TG('放墙中') : TG('放墙'))
          .fontSize(FontSize.xxs).fontColor(Skin.inkColor(this.theme.ink))
          .padding({ left: Space.md, right: Space.md, top: 5, bottom: 5 })
          .backgroundColor(this.wallMode ? Palette.primary : Skin.altBg(this.theme.surfaceAlt))
          .borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.wallMode = !this.wallMode; this.sel = false; this.tick++; })
        Text(this.wallH ? TG('横墙') : TG('竖墙'))
          .fontSize(FontSize.xxs).fontColor(Skin.inkColor(this.theme.ink))
          .padding({ left: Space.md, right: Space.md, top: 5, bottom: 5 })
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt)).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.wallH = !this.wallH; this.tick++; })
      }
      Text(TG('点自己→点落点；放墙模式点格子左上角'))
        .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme.inkSoft)).textAlign(TextAlign.Center)
      if (this.over) {
        Text(TG('再来一局')).fontSize(FontSize.xs).fontColor(Accent.inkOn(Palette.primary))
          .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
          .backgroundColor(Palette.primary).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
    }
    .width('100%').height('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
