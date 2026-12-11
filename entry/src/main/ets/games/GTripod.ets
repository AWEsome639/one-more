/**
 * 鼎足 / Tripod —— 三人三角盘混战（2026-12-06，第 375 款）
 *
 * 规则（闭合）：
 *  · 三角盘 28 格（第 r 行 r+1 格，r=0..6）；六向相邻；
 *  · 三方 A/B/C 各 3 子，互为 120° 旋转；
 *  · 行动三选一：走（到相邻空格）/ 跳（跳过相邻敌子落在同方向第 2 格，须为空）/ 过（无合法行动）；
 *  · 被跳过的敌子移出；吃子 +1 分；若被吃者当时是「仍在场唯一最高分」，再 +1（赏金）；
 *  · 3 子全被吃 → 出局，分数冻结，轮到时跳过；
 *  · 先到 4 分立即胜；只剩一名有子玩家时该玩家胜；
 *  · 72 手后（每人 24 手）分数最高者胜 → 同分比场上子数 → 仍同则和局；三人连续两轮都过 → 和局。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const N: number = 7;
const CELLS: number = 28;
const PLAYERS: number = 3;
const A: number = 0;
const B: number = 1;
const C: number = 2;

@Component
export struct GTripod {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];     // -1 空，否则玩家 0/1/2
  @State private scores: number[] = [0, 0, 0];
  @State private alive: boolean[] = [true, true, true];
  @State private turn: number = A;
  @State private plies: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tick: number = 0;
  @State private picked: number = -1;

  private cs: number = 34;
  private top: number = 0;
  private startedAt: number = 0;
  private aiTimer: number = -1;
  private testing: boolean = false;
  private passStreak: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.cs = Math.min((Bp.width - 40) / 7, (Bp.height - 360) / 8, 46);
    this.top = this.cs * 0.6;
    this.startedAt = Date.now();
    this.reset();
    this.runSelfTest();
  }

  onRestart(): void { this.cancelAi(); this.startedAt = Date.now(); this.reset(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  /** id -> (r,c) */
  private cellIndex(r: number, c: number): number { return r * (r + 1) / 2 + c; }
  private rowOf(i: number): number { let r = 0; while ((r + 1) * (r + 2) / 2 <= i) { r++; } return r; }
  private colOf(i: number): number { const r = this.rowOf(i); return i - r * (r + 1) / 2; }

  private neighbors(i: number): number[] {
    const r: number = this.rowOf(i), c: number = this.colOf(i);
    const cand: number[][] = [[r, c - 1], [r, c + 1], [r - 1, c - 1], [r - 1, c], [r + 1, c], [r + 1, c + 1]];
    const out: number[] = [];
    for (let k = 0; k < cand.length; k++) {
      const rr = cand[k][0], cc = cand[k][1];
      if (rr >= 0 && rr < N && cc >= 0 && cc <= rr) { out.push(this.cellIndex(rr, cc)); }
    }
    return out;
  }

  private reset(): void {
    const b: number[] = [];
    for (let i = 0; i < CELLS; i++) { b.push(-1); }
    b[this.cellIndex(0, 0)] = A; b[this.cellIndex(1, 0)] = A; b[this.cellIndex(1, 1)] = A;
    b[this.cellIndex(6, 0)] = B; b[this.cellIndex(6, 1)] = B; b[this.cellIndex(5, 0)] = B;
    b[this.cellIndex(6, 6)] = C; b[this.cellIndex(5, 5)] = C; b[this.cellIndex(6, 5)] = C;
    this.board = b;
    this.scores = [0, 0, 0];
    this.alive = [true, true, true];
    this.turn = A; this.plies = 0; this.over = false; this.picked = -1; this.passStreak = 0;
    this.msg = TG('走一格或跳过敌子；先到 4 分');
    this.tick++;
    this.draw();
    this.preTurn();
  }

  private movesOf(p: number): number[][] {
    const out: number[][] = [];
    for (let i = 0; i < CELLS; i++) {
      if (this.board[i] !== p) { continue; }
      const ns: number[] = this.neighbors(i);
      for (let k = 0; k < ns.length; k++) {
        if (this.board[ns[k]] < 0) { out.push([i, ns[k], -1]); }
      }
      // 跳
      const r: number = this.rowOf(i), c: number = this.colOf(i);
      const dirs: number[][] = [[0, -1], [0, 1], [-1, -1], [-1, 0], [1, 0], [1, 1]];
      for (let d = 0; d < dirs.length; d++) {
        const mr = r + dirs[d][0], mc = c + dirs[d][1];
        const jr = r + dirs[d][0] * 2, jc = c + dirs[d][1] * 2;
        if (jr < 0 || jr >= N || jc < 0 || jc > jr) { continue; }
        const mid: number = this.cellIndex(mr, mc);
        const land: number = this.cellIndex(jr, jc);
        if (this.board[mid] >= 0 && this.board[mid] !== p && this.board[land] < 0) {
          out.push([i, land, mid]);
        }
      }
    }
    return out;
  }

  private preTurn(): void {
    if (this.over) { return; }
    if (!this.alive[this.turn]) { this.turn = (this.turn + 1) % PLAYERS; this.preTurn(); return; }
    if (this.movesOf(this.turn).length === 0) {
      this.passStreak = this.passStreak + 1;
      if (this.passStreak >= 6) { this.finish(-1, TG('连续两轮都过，和局')); return; }
      this.turn = (this.turn + 1) % PLAYERS;
      this.msg = TG('无合法行动，过');
      this.tick++;
      this.preTurn();
      return;
    }
    this.passStreak = 0;
    if (this.turn !== A) { this.scheduleAi(); }
  }

  private scheduleAi(): void {
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(); }, 380);
  }

  /** 一步的「为什么」：到 4 分 / 猎领先者 / 吃子 / 占位（纯函数） */
  private whyTripod(code: number): string {
    if (code === 1) { return TG('吃子到 4 分'); }
    if (code === 2) { return TG('猎领先者'); }
    if (code === 3) { return TG('吃子'); }
    return TG('占位');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyTripod(1) === TG('吃子到 4 分');
    const b: boolean = this.whyTripod(2) === TG('猎领先者');
    const c: boolean = this.whyTripod(3) === TG('吃子');
    const d: boolean = this.whyTripod(4) === TG('占位');
    console.info('TRIPODWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL'));
  }

  private aiMove(): void {
    if (this.over) { return; }
    const p: number = this.turn;
    const mv: number[][] = this.movesOf(p);
    if (mv.length === 0) { this.preTurn(); return; }
    const diff: number = GameDiff.of('tripod');
    let best: number[] = mv[0];
    let bestSc: number = -1e9;
    let bestWin: boolean = false;
    let bestLeader: boolean = false;
    let bestCap: boolean = false;
    for (let k = 0; k < mv.length; k++) {
      let sc: number = 0;
      const mid: number = mv[k][2];
      if (mid >= 0) {
        const victim: number = this.board[mid];
        sc += 10;
        if (this.isUniqueLeader(victim)) { sc += 8; }
        if (this.scores[p] + (this.isUniqueLeader(victim) ? 2 : 1) >= 4) { sc += 1000; }
      }
      if (diff === 0) { sc += Math.random() * 6; }
      if (sc > bestSc) {
        bestSc = sc; best = mv[k];
        bestCap = mid >= 0;
        bestLeader = bestCap && this.isUniqueLeader(this.board[mid]);
        bestWin = bestCap && this.scores[p] + (bestLeader ? 2 : 1) >= 4;
      }
    }
    this.play(best[0], best[1], best[2]);
    if (!this.over) {
      this.msg = TG('AI：') + this.whyTripod(bestWin ? 1 : (bestLeader ? 2 : (bestCap ? 3 : 4)));
    }
  }

  private isUniqueLeader(p: number): boolean {
    const top: number = Math.max(this.scores[0], this.scores[1], this.scores[2]);
    let cnt: number = 0;
    for (let i = 0; i < PLAYERS; i++) { if (this.alive[i] && this.scores[i] === top) { cnt++; } }
    return this.alive[p] && this.scores[p] === top && cnt === 1;
  }

  private tapCell(i: number): void {
    if (this.over || this.turn !== A) { return; }
    if (this.picked < 0) {
      if (this.board[i] !== A) { this.msg = TG('先点自己的子'); this.tick++; return; }
      this.picked = i;
      this.msg = TG('点落点（相邻空格或跳吃）');
      this.tick++;
      return;
    }
    const mv: number[][] = this.movesOf(A);
    for (let k = 0; k < mv.length; k++) {
      if (mv[k][0] === this.picked && mv[k][1] === i) {
        this.play(mv[k][0], mv[k][1], mv[k][2]);
        return;
      }
    }
    this.picked = -1;
    this.msg = TG('走不到那里');
    this.tick++;
  }

  private play(from: number, to: number, mid: number): void {
    Haptics.tap();
    const p: number = this.turn;
    const b: number[] = this.board.slice();
    b[from] = -1;
    b[to] = p;
    let gained: number = 0;
    if (mid >= 0) {
      const victim: number = b[mid];
      b[mid] = -1;
      const bounty: boolean = this.isUniqueLeader(victim);
      gained = bounty ? 2 : 1;
      const sc: number[] = this.scores.slice();
      sc[p] = sc[p] + gained;
      this.scores = sc;
      // 出局判断
      let left: number = 0;
      for (let i = 0; i < CELLS; i++) { if (b[i] === victim) { left++; } }
      if (left === 0) {
        const al: boolean[] = this.alive.slice();
        al[victim] = false;
        this.alive = al;
      }
    }
    this.board = b;
    this.picked = -1;
    this.plies = this.plies + 1;
    this.tick++;
    this.draw();
    if (this.scores[p] >= 4) { this.finish(p, TG('先到 4 分')); return; }
    let living: number = 0;
    let last: number = -1;
    for (let i = 0; i < PLAYERS; i++) { if (this.alive[i]) { living++; last = i; } }
    if (living === 1) { this.finish(last, TG('只剩一家')); return; }
    if (this.plies >= 72) { this.finishByScore(); return; }
    this.turn = (p + 1) % PLAYERS;
    this.msg = this.turn === A ? TG('红方回合') : (this.turn === B ? TG('绿方回合') : TG('蓝方回合'));
    this.tick++;
    this.preTurn();
  }

  private finishByScore(): void {
    const top: number = Math.max(this.scores[0], this.scores[1], this.scores[2]);
    let winners: number = 0;
    let w: number = -1;
    for (let i = 0; i < PLAYERS; i++) { if (this.alive[i] && this.scores[i] === top) { winners++; w = i; } }
    if (winners === 1) { this.finish(w, TG('72 手后分数最高')); return; }
    // 比场上子数
    const cnt: number[] = [0, 0, 0];
    for (let i = 0; i < CELLS; i++) { if (this.board[i] >= 0) { cnt[this.board[i]]++; } }
    let best: number = -1;
    for (let i = 0; i < PLAYERS; i++) { if (this.alive[i] && cnt[i] > best) { best = cnt[i]; } }
    let n: number = 0;
    for (let i = 0; i < PLAYERS; i++) { if (this.alive[i] && cnt[i] === best) { n++; w = i; } }
    this.finish(n === 1 ? w : -1, n === 1 ? TG('比场上子数') : TG('完全同分，和局'));
  }

  private finish(winner: number, why: string): void {
    this.over = true;
    this.msg = why;
    this.tick++;
    this.draw();
    const r: GameResult = {
      gameId: 'tripod', solved: winner === A,
      score: winner === A ? 600 : (winner < 0 ? 150 : 0),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(r);
  }

  private runSelfTest(): void {
    let ok: boolean = true;
    this.testing = true;
    this.reset();
    // 28 格、三家各 3 子
    let a: number = 0, b: number = 0, c: number = 0;
    for (let i = 0; i < CELLS; i++) {
      if (this.board[i] === A) { a++; } else if (this.board[i] === B) { b++; } else if (this.board[i] === C) { c++; }
    }
    if (a !== 3 || b !== 3 || c !== 3) { ok = false; }
    // 开局每家 4 个合法行动
    if (this.movesOf(A).length !== 4 || this.movesOf(B).length !== 4 || this.movesOf(C).length !== 4) { ok = false; }
    // 相邻表对称
    for (let i = 0; i < CELLS; i++) {
      const ns: number[] = this.neighbors(i);
      for (let k = 0; k < ns.length; k++) {
        if (this.neighbors(ns[k]).indexOf(i) < 0) { ok = false; }
      }
    }
    this.testing = false;
    this.reset();
    console.log('TRIPODTEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  private centerX(i: number): number {
    const r: number = this.rowOf(i), c: number = this.colOf(i);
    return (this.cs * 7) / 2 + (c - r / 2) * this.cs;
  }

  private centerY(i: number): number {
    return this.top + this.rowOf(i) * this.cs * 0.92;
  }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.ctx;
    const sk = Skin.def();
    ctx.clearRect(0, 0, this.cs * 7, this.cs * 7 + this.top);
    for (let i = 0; i < CELLS; i++) {
      const x: number = this.centerX(i);
      const y: number = this.centerY(i);
      ctx.beginPath();
      ctx.arc(x, y, this.cs * 0.42, 0, Math.PI * 2);
      ctx.fillStyle = sk.boardLight;
      ctx.fill();
      ctx.strokeStyle = sk.boardLine;
      ctx.lineWidth = 1;
      ctx.stroke();
      const p: number = this.board[i];
      if (p >= 0) {
        ctx.beginPath();
        ctx.arc(x, y, this.cs * 0.3, 0, Math.PI * 2);
        ctx.fillStyle = p === A ? Palette.rose : (p === B ? Palette.emerald : Palette.primary);
        ctx.fill();
        if (i === this.picked) {
          ctx.strokeStyle = Palette.amber;
          ctx.lineWidth = 4;
          ctx.stroke();
        }
      }
    }
  }

  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  build() {
    Column({ space: Space.sm }) {
      Text(TG('鼎足')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(Skin.inkColor(this.theme.ink))
      Text(this.msg).fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
      Row({ space: Space.md }) {
        ForEach([0, 1, 2], (p: number) => {
          Text((p === 0 ? '🔴' : (p === 1 ? '🟢' : '🔵')) + ' ' + String(this.scores[p]))
            .fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
            .fontColor(p === this.turn ? this.theme.ink : this.theme.inkSoft)
        }, (p: number) => 'score' + String(p))
      }
      Stack() {
        Canvas(this.ctx)
          .width(this.cs * 7).height(this.cs * 7 + this.top)
          .onReady(() => { this.ready = true; this.draw(); })
      }
      .width(this.cs * 7).height(this.cs * 7 + this.top)
      .onTouch((e: TouchEvent) => {
        if (e.type !== TouchType.Up || e.changedTouches.length === 0) { return; }
        const x: number = e.changedTouches[0].x;
        const y: number = e.changedTouches[0].y;
        let best: number = -1;
        let bd: number = 1e9;
        for (let i = 0; i < CELLS; i++) {
          const dx: number = x - this.centerX(i);
          const dy: number = y - this.centerY(i);
          const d: number = dx * dx + dy * dy;
          if (d < bd) { bd = d; best = i; }
        }
        if (best >= 0 && bd <= this.cs * this.cs) { this.tapCell(best); }
      })
      Text(TG('三方混战：跳吃敌子 +1，吃掉唯一领先者再 +1；先到 4 分。'))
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
