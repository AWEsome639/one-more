/**
 * 突破 / Breakthrough —— 8×8，先到对方底线者胜（第 396 款）
 *
 * 规则（Dan Troyka, 2000，2001 年 8×8 组冠军）：
 *  · 8×8 棋盘，每方 16 枚（占满己方两行）；白在下方（第 7、8 行），黑在上方（第 1、2 行）；
 *  · 一步：前进一格（直着向前）、或向侧面走一格（左右），目标必须是空格；
 *  · 吃子：只能斜前方吃对方棋子（吃掉后占据该格）；
 *  · 胜利：任意一枚走到对方底线（白到第 8 行 / 黑到第 1 行），或对方棋子被吃光；
 *  · 没有和棋（棋子只会减少，最终必然有人到达底线或被杀光）。
 *
 * AI：一层搜索 + 对手最佳反吃评估（材料 + 推进 + 底线威胁），不做弊、不读隐藏信息。
 * 自测：BTTEST（初始 16/16、合法走、侧移、斜吃、底线胜、吃光胜、确定性）、BTWHYTEST。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { promptAction } from '@kit.ArkUI';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanMatch, Side } from '../core/LanMatch';
import { LanRace } from '../core/LanRace';

const N: number = 8;
const EMPTY: number = 0;
const W: number = 1;
const B: number = 2;

@Component
export struct GBreakthrough {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private turn: number = W;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private sel: number = -1;
  @State private hotSeat: boolean = false;
  @State private hintIdx: number = -1;

  private cs: number = 40;
  private canvasW: number = 320;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private tick: number = 0;
  private hist: number[] = [];

  aboutToAppear(): void {
    LanRace.noteStart();
    this.fit();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.startedAt = Date.now();
    if (LanMatch.isActive()) { this.msg = TG('联机对局：等对手'); }
    this.runSelfTest();
    this.runWhyTest();
  }

  onRestart(): void {
    this.cancelAi();
    this.reset();
    this.startedAt = Date.now();
  }

  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private fit(): void {
    // 联机时底部有喊话浮层：棋盘收一圈，让自带按钮行落到浮层上方（§970）
    const hf: number = LanMatch.isActive() ? 0.40 : 0.52;
    this.cs = Math.max(26, Math.floor(Math.min(Bp.width - 40, Bp.height * hf) / N));
    this.canvasW = this.cs * N;
  }

  // ───────── 规则（数据层）─────────

  private initCells(): number[] {
    const c: number[] = [];
    for (let i = 0; i < N * N; i++) { c.push(EMPTY); }
    for (let col = 0; col < N; col++) {
      c[0 * N + col] = B;
      c[1 * N + col] = B;
      c[6 * N + col] = W;
      c[7 * N + col] = W;
    }
    return c;
  }

  private sideCount(c: number[], side: number): number {
    let n: number = 0;
    for (let i = 0; i < c.length; i++) { if (c[i] === side) { n++; } }
    return n;
  }

  private forwardOf(side: number): number { return side === W ? -1 : 1; }

  /** 某方全部走法：编码 from*100+to */
  private movesFor(c: number[], side: number): number[] {
    const out: number[] = [];
    const f: number = this.forwardOf(side);
    for (let r = 0; r < N; r++) {
      for (let col = 0; col < N; col++) {
        if (c[r * N + col] !== side) { continue; }
        const from: number = r * N + col;
        const cand: number[] = [];
        // 前进一格
        const fr: number = r + f;
        if (fr >= 0 && fr < N) { cand.push(fr * N + col); }
        // 左右一格
        if (col > 0) { cand.push(r * N + col - 1); }
        if (col < N - 1) { cand.push(r * N + col + 1); }
        // 斜前吃
        if (fr >= 0 && fr < N) {
          if (col > 0) { cand.push(fr * N + col - 1); }
          if (col < N - 1) { cand.push(fr * N + col + 1); }
        }
        for (let k = 0; k < cand.length; k++) {
          const to: number = cand[k];
          if (this.isLegalMove(c, side, from, to)) { out.push(from * 100 + to); }
        }
      }
    }
    return out;
  }

  private isLegalMove(c: number[], side: number, from: number, to: number): boolean {
    if (from === to) { return false; }
    if (c[from] !== side || c[to] === side) { return false; }
    if (c[to] !== EMPTY && c[to] !== (side === W ? B : W)) { return false; }
    const r0: number = Math.floor(from / N);
    const c0: number = from % N;
    const r1: number = Math.floor(to / N);
    const c1: number = to % N;
    const f: number = this.forwardOf(side);
    const dr: number = r1 - r0;
    const dc: number = c1 - c0;
    // 直进 / 侧移：只能走空格
    if (c[to] === EMPTY) {
      if (dr === f && dc === 0) { return true; }
      if (dr === 0 && Math.abs(dc) === 1) { return true; }
      return false;
    }
    // 斜前吃
    return dr === f && Math.abs(dc) === 1;
  }

  private applyMove(c: number[], from: number, to: number): boolean {
    if (!this.isLegalMove(c, c[from], from, to)) { return false; }
    c[to] = c[from];
    c[from] = EMPTY;
    return true;
  }

  /** 胜负：底线到达或对方被吃光；返回 0 表示无胜负 */
  private winnerOf(c: number[]): number {
    for (let col = 0; col < N; col++) {
      if (c[0 * N + col] === W) { return W; }
      if (c[7 * N + col] === B) { return B; }
    }
    if (this.sideCount(c, B) === 0) { return W; }
    if (this.sideCount(c, W) === 0) { return B; }
    return 0;
  }

  // ───────── UI ─────────

  private reset(): void {
    this.cells = this.initCells();
    this.turn = W;
    this.over = false;
    this.sel = -1;
    this.hintIdx = -1;
    this.hist = [];
    this.msg = TG('白方先走：点自己的棋子');
    this.tick++;
    this.draw();
  }

  private mySideNum(): number { return LanMatch.mySide() === Side.HOST ? W : B; }

  private canAct(): boolean {
    if (this.over) { return false; }
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === W;
  }

  private tapCell(i: number): void {
    if (this.over || !this.canAct()) { return; }
    if (this.cells[i] === this.turn) {
      this.sel = i;
      this.hintIdx = -1;
      this.msg = TG('已选中，点目标格');
      Haptics.tap();
      this.tick++;
      this.draw();
      return;
    }
    if (this.sel < 0) { return; }
    if (!this.isLegalMove(this.cells, this.turn, this.sel, i)) {
      this.msg = TG('不能这样走');
      this.sel = -1;
      this.tick++;
      this.draw();
      return;
    }
    this.doMove(this.sel, i, true);
  }

  private doMove(from: number, to: number, record: boolean): void {
    const c: number[] = this.cells.slice();
    if (!this.applyMove(c, from, to)) { return; }
    this.cells = c;
    this.hist.push(from * 100 + to);
    if (record && LanMatch.isActive()) { LanMatch.record('m' + String(from) + '-' + String(to)); }
    this.sel = -1;
    this.hintIdx = -1;
    Haptics.tap();
    const w: number = this.winnerOf(c);
    if (w !== 0) {
      this.finish(w);
      return;
    }
    this.turn = this.turn === W ? B : W;
    this.msg = (this.turn === W ? TG('白方') : TG('黑方')) + TG('走子');
    this.tick++;
    this.draw();
    this.scheduleAi();
  }

  private finish(winner: number): void {
    this.over = true;
    const mine: number = LanMatch.isActive() ? this.mySideNum() : W;
    this.msg = (winner === W ? TG('白方') : TG('黑方')) + TG('胜：抵达底线或吃光对手');
    this.tick++;
    this.draw();
    if (this.testing) { return; }
    const res: GameResult = {
      gameId: 'breakthrough', solved: winner === mine,
      score: winner === mine ? 650 : 180,
      durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 4) { return; }
    if (!this.applyRemoteData(d)) { return; }
    this.tick++;
    this.draw();
  }

  private applyRemoteData(d: string): boolean {
    if (d.charAt(0) !== 'm') { return false; }
    const parts: string[] = d.substring(1).split('-');
    if (parts.length !== 2) { return false; }
    const from: number = Number.parseInt(parts[0], 10);
    const to: number = Number.parseInt(parts[1], 10);
    const c: number[] = this.cells.slice();
    if (!this.applyMove(c, from, to)) { return false; }
    this.cells = c;
    this.hist.push(from * 100 + to);
    const w: number = this.winnerOf(c);
    if (w !== 0) { this.finish(w); return true; }
    this.turn = this.turn === W ? B : W;
    this.sel = -1;
    this.msg = (this.turn === W ? TG('白方') : TG('黑方')) + TG('走子');
    return true;
  }

  // ───────── AI ─────────

  private evalAfter(side: number, from: number, to: number): number {
    const c: number[] = this.cells.slice();
    if (!this.applyMove(c, from, to)) { return -9999; }
    const mine: number = this.sideCount(c, side);
    const opp: number = this.sideCount(c, side === W ? B : W);
    let score: number = (mine - opp) * 12;
    // 推进：越接近对方底线越好
    const f: number = this.forwardOf(side);
    for (let i = 0; i < c.length; i++) {
      if (c[i] !== side) { continue; }
      const r: number = Math.floor(i / N);
      score += (side === W ? (6 - r) : (r - 1)) * 0.6;
    }
    // 对手最佳反吃：扣掉被吃风险
    let worst: number = 0;
    const oppSide: number = side === W ? B : W;
    const replies: number[] = this.movesFor(c, oppSide);
    for (let k = 0; k < replies.length; k++) {
      const a: number = Math.floor(replies[k] / 100);
      const t: number = replies[k] % 100;
      if (c[t] === side) { worst = Math.max(worst, 10); }
    }
    return score - worst;
  }

  private bestMove(): number[] {
    const side: number = this.turn;
    const diff: number = GameDiff.of('breakthrough');
    const mv: number[] = this.movesFor(this.cells, side);
    if (mv.length === 0) { return []; }
    const t0: number = Date.now();
    const stride: number = diff === 0 ? Math.max(1, Math.ceil(mv.length / 24)) : 1;
    const cand: number[] = [];
    const scs: number[] = [];
    for (let i = 0; i < mv.length; i = i + stride) {
      const a: number = Math.floor(mv[i] / 100);
      const to: number = mv[i] % 100;
      cand.push(mv[i]);
      scs.push(this.evalAfter(side, a, to));
    }
    const order: number[] = [];
    for (let i = 0; i < cand.length; i++) { order.push(i); }
    order.sort((x: number, y: number) => scs[y] - scs[x]);
    const topN: number = diff === 0 ? Math.min(3, order.length) : Math.min(6, order.length);
    let best: number[] = [];
    let bestScore: number = -1e9;
    for (let k = 0; k < topN; k++) {
      if (diff === 2 && Date.now() - t0 > 600) { break; }
      const idx: number = order[k];
      const a: number = Math.floor(cand[idx] / 100);
      const to: number = cand[idx] % 100;
      let sc: number = scs[idx];
      if (diff === 2) {
        const c2: number[] = this.cells.slice();
        this.applyMove(c2, a, to);
        const oppSide: number = side === W ? B : W;
        const oppMoves: number[] = this.movesFor(c2, oppSide);
        let worst: number = 0;
        const cap: number = Math.min(oppMoves.length, 32);
        for (let j = 0; j < cap; j++) {
          const oa: number = Math.floor(oppMoves[j] / 100);
          const ot: number = oppMoves[j] % 100;
          const gain: number = c2[ot] === side ? 10 : 0;
          const rr: number = Math.floor(ot / N);
          const prog: number = oppSide === W ? (6 - rr) : (rr - 1);
          const v: number = gain + prog * 0.2;
          if (v > worst) { worst = v; }
        }
        sc = sc - worst * 0.8;
      }
      if (sc > bestScore) { bestScore = sc; best = [a, to]; }
    }
    if (diff === 0 && order.length > 1) {
      const pick: number = order[Math.floor(Math.random() * Math.min(3, order.length))];
      best = [Math.floor(cand[pick] / 100), cand[pick] % 100];
    }
    console.info('BTAI diff=' + String(diff) + ' cands=' + String(cand.length) + ' ms=' + String(Date.now() - t0));
    return best;
  }

  /** 悔棋：撤销最近一步；人机模式连撤「AI 回应 + 自己那步」 */
  private undoMove(): void {
    if (this.over || this.hist.length === 0 || LanMatch.isActive()) { return; }
    this.cancelAi();
    const revert = (code: number): void => {
      const from: number = Math.floor(code / 100);
      const to: number = code % 100;
      const c: number[] = this.cells.slice();
      c[from] = c[to];
      c[to] = EMPTY;
      this.cells = c;
      this.turn = c[from];
    };
    let last: number = this.hist.pop() as number;
    revert(last);
    if (!this.hotSeat && this.turn === B && this.hist.length > 0) {
      last = this.hist.pop() as number;
      revert(last);
    }
    this.sel = -1;
    this.hintIdx = -1;
    this.over = false;
    this.msg = (this.turn === W ? TG('白方') : TG('黑方')) + TG('走子') + ' · ' + TG('已悔棋');
    this.tick++;
    this.draw();
  }

  private hint(): void {
    if (this.over || !this.canAct()) { return; }
    const mv: number[] = this.bestMove();
    if (mv.length < 2) { return; }
    const from: number = mv[0];
    const to: number = mv[1];
    this.hintIdx = to;
    this.sel = from;
    const cap: boolean = this.cells[to] !== EMPTY;
    const rFrom: number = Math.floor(from / N);
    const rTo: number = Math.floor(to / N);
    // RC642：只有确实比原位置更接近对方底线才说推进，不再把“进入半场”当已更快抵达底线。
    const advances: boolean = this.turn === W ? rTo < rFrom : rTo > rFrom;
    const me: number = this.turn;
    const oppSide: number = me === W ? B : W;
    const beforeThreats: number[] = this.movesFor(this.cells, oppSide);
    let wasThreatened: boolean = false;
    for (let i = 0; i < beforeThreats.length; i++) {
      if (beforeThreats[i] % 100 === from) { wasThreatened = true; break; }
    }
    const after: number[] = this.cells.slice();
    this.applyMove(after, from, to);
    const afterThreats: number[] = this.movesFor(after, oppSide);
    let stillThreatened: boolean = false;
    for (let i = 0; i < afterThreats.length; i++) {
      if (afterThreats[i] % 100 === to) { stillThreatened = true; break; }
    }
    const code: number = this.btWhyCode(cap, advances, wasThreatened, !stillThreatened);
    this.msg = TG('建议：') + this.btHintText(code, GameDiff.of('breakthrough'));
    this.tick++;
    this.draw();
  }

  private scheduleAi(): void {
    if (this.testing || this.over || this.hotSeat || LanMatch.isActive()) { return; }
    if (this.turn !== B) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiPlay(); }, 340);
  }

  private aiPlay(): void {
    if (this.over || this.turn !== B) { return; }
    const mv: number[] = this.bestMove();
    if (mv.length < 2) { this.finish(W); return; }
    this.doMove(mv[0], mv[1], false);
  }

  private whyText(code: number): string {
    if (code === 1) { return TG('这一步能吃掉对手'); }
    if (code === 2) { return TG('这一步更快抵达底线'); }
    if (code === 3) { return TG('这一步避开被吃'); }
    return TG('这是当前评估给出的选择');
  }

  /** RC642：解释只报可验证事实，不改bestMove/evalAfter/任何候选取舍。 */
  private btWhyCode(cap: boolean, advances: boolean, wasThreatened: boolean, nowSafe: boolean): number {
    if (cap) { return 1; }
    if (advances) { return 2; }
    if (wasThreatened && nowSafe) { return 3; }
    return 0;
  }

  /** RC645：Easy在评分前3候选中随机抽，统一披露随机不一定最好；普通/困难仍用真实事实理由。 */
  private btHintText(code: number, diff: number): string {
    if (diff === 0) { return TG('简单档随机选的，不一定最好'); }
    return this.whyText(code);
  }

  private runWhyTest(): void {
    const a: boolean = this.whyText(1) === TG('这一步能吃掉对手');
    const b: boolean = this.whyText(2) === TG('这一步更快抵达底线');
    const c: boolean = this.whyText(3) === TG('这一步避开被吃');
    const d: boolean = this.whyText(0) === TG('这是当前评估给出的选择');
    const e: boolean = this.btWhyCode(true, false, false, false) === 1
      && this.btWhyCode(false, true, false, false) === 2
      && this.btWhyCode(false, false, true, true) === 3
      && this.btWhyCode(false, false, false, true) === 0
      && this.btWhyCode(false, false, true, false) === 0
      && this.btWhyCode(false, false, false, false) === 0;
    const f: boolean = this.btHintText(2, 0) === TG('简单档随机选的，不一定最好')
      && this.btHintText(0, 0) === TG('简单档随机选的，不一定最好')
      && this.btHintText(2, 2) === TG('这一步更快抵达底线')
      && this.btHintText(0, 1) === TG('这是当前评估给出的选择');
    console.info('BTWHYTEST self=' + ((a && b && c && d && e && f) ? 'PASS' : 'FAIL'));
  }

  private runSelfTest(): void {
    this.testing = true;
    const saved: number[] = this.cells;
    const savedTurn: number = this.turn;

    // 1) 初始 16 对 16
    const c0: number[] = this.initCells();
    const t1: boolean = this.sideCount(c0, W) === 16 && this.sideCount(c0, B) === 16;

    // 2) 直进 / 侧移合法；后退不合法
    const ts: number[] = this.initCells();
    ts[6 * N + 1] = EMPTY;   // 腾出侧边空格
    const t2: boolean = this.isLegalMove(ts, W, 6 * N + 0, 5 * N + 0)   // 直进
      && this.isLegalMove(ts, W, 6 * N + 0, 6 * N + 1)                  // 侧移（空格）
      && !this.isLegalMove(ts, W, 6 * N + 0, 7 * N + 0)                 // 后退
      && !this.isLegalMove(c0, W, 6 * N + 0, 6 * N + 1);                // 原位被己子占

    // 3) 斜前吃
    const c1: number[] = this.initCells();
    c1[5 * N + 1] = B;   // 白 (6,0) 斜前 (5,1) 有黑子
    const t3: boolean = this.isLegalMove(c1, W, 6 * N + 0, 5 * N + 1);

    // 4) 底线胜：白到第 0 行
    const c2: number[] = this.initCells();
    c2[1 * N + 3] = W;
    c2[0 * N + 3] = EMPTY;
    c2[1 * N + 3] = W;
    const moved: boolean = this.applyMove(c2, 1 * N + 3, 0 * N + 3);
    const t4: boolean = moved && this.winnerOf(c2) === W;

    // 5) 吃光胜
    const c3: number[] = this.initCells();
    for (let i = 0; i < c3.length; i++) { if (c3[i] === B) { c3[i] = EMPTY; } }
    const t5: boolean = this.winnerOf(c3) === W;

    // 6) 确定性
    const r1: number[] = this.initCells();
    const r2: number[] = this.initCells();
    this.applyMove(r1, 6 * N + 2, 5 * N + 2);
    this.applyMove(r2, 6 * N + 2, 5 * N + 2);
    let same: boolean = true;
    for (let i = 0; i < r1.length; i++) { if (r1[i] !== r2[i]) { same = false; break; } }
    const t6: boolean = same;

    const keep: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('breakthrough') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('breakthrough') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keep);
    const t7: boolean = hardOk && easyOk;

    this.cells = saved;
    this.turn = savedTurn;
    this.testing = false;
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7;
    console.info('BTTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3)
      + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6)
      + ' t7=' + String(t7));
  }

  // ───────── 绘制 ─────────

  private draw(): void {
    if (!this.ready) { return; }
    const w: number = this.canvasW;
    this.ctx.clearRect(0, 0, w, w);
    const light: string = Skin.def().boardLight;
    const dark: string = Skin.def().boardDark;
    const r: number = this.cs * 0.34;
    for (let row = 0; row < N; row++) {
      for (let col = 0; col < N; col++) {
        const x: number = col * this.cs;
        const y: number = row * this.cs;
        this.ctx.fillStyle = ((row + col) % 2 === 0) ? light : dark;
        this.ctx.fillRect(x, y, this.cs, this.cs);
        const idx: number = row * N + col;
        const v: number = this.cells[idx];
        if (v === EMPTY) { continue; }
        const cx: number = x + this.cs / 2;
        const cy: number = y + this.cs / 2;
        this.ctx.beginPath();
        this.ctx.arc(cx, cy, r, 0, Math.PI * 2);
        this.ctx.fillStyle = v === W ? Skin.def().pieceWhite : Skin.def().pieceBlack;
        this.ctx.fill();
        this.ctx.lineWidth = 2;
        this.ctx.strokeStyle = v === W ? '#2B2B2B' : '#D8D8D8';
        this.ctx.stroke();
        if (idx === this.sel || idx === this.hintIdx) {
          this.ctx.beginPath();
          this.ctx.arc(cx, cy, r + 4, 0, Math.PI * 2);
          this.ctx.lineWidth = 3;
          this.ctx.strokeStyle = Palette.violet;
          this.ctx.stroke();
        }
      }
    }
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(TG('突破')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).layoutWeight(1)
        Text(LanMatch.isActive() ? TG('联机') : (this.hotSeat ? TG('双人') : TG('人机')))
          .fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm)
        .fontColor(this.theme.inkSoft)
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Canvas(this.ctx)
        .width(this.canvasW).height(this.canvasW)
        .borderRadius(Radius.sm)
        .onReady(() => { this.ready = true; this.draw(); })
        .onClick((e: ClickEvent) => {
          const col: number = Math.floor(e.x / this.cs);
          const row: number = Math.floor(e.y / this.cs);
          if (col < 0 || col >= N || row < 0 || row >= N) { return; }
          this.tapCell(row * N + col);
        })

      Row({ space: Space.sm }) {
        Button(TG('提示')).fontSize(FontSize.sm)
          .backgroundColor(Palette.violet).fontColor('#FFFFFF')
          .height(34).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('悔棋')).fontSize(FontSize.sm)
          .visibility(LanMatch.isActive() ? Visibility.None : Visibility.Visible)
          .backgroundColor(Skin.surfaceBg(this.theme.surfaceAlt))
          .fontColor(Skin.inkColor(this.theme.ink))
          .height(34).layoutWeight(1)
          .onClick(() => {
            Haptics.tap();
            if (LanMatch.isActive()) {
              this.msg = TG('联机对局不允许悔棋');
              this.tick++;
              this.draw();
              return;
            }
            this.undoMove();
          })
      }
      .width('100%')
      // RC639：三键等宽一行会把英语“2 players”截成“2 ...”。模式切换独立整行，提示/悔棋各半宽；事件/文案/颜色/自测不变。
      Button(this.hotSeat ? (TG('双人') + ' ✓') : TG('双人')).fontSize(FontSize.sm)
        .visibility(LanMatch.isActive() ? Visibility.None : Visibility.Visible)
        .backgroundColor(this.hotSeat ? Palette.emerald : Skin.surfaceBg(this.theme.surfaceAlt))
        .fontColor(this.hotSeat ? '#FFFFFF' : Skin.inkColor(this.theme.ink))
        .height(34).width('100%')
        .onClick(() => {
          Haptics.tap();
          this.hotSeat = !this.hotSeat;
          this.cancelAi();
          this.msg = this.hotSeat ? TG('双人：轮流走') : TG('人机：你执白');
          this.tick++;
          this.draw();
          if (!this.hotSeat) { this.scheduleAi(); }
        })
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
