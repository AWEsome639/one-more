/**
 * 三国军棋（明棋版）/ Three-Kingdom Junqi (open) —— 自创变体，第 394 款
 *
 * 规则（闭合）：
 *  · 9×9 棋盘；三方各占一个 3×3 营地：魏（左上）、蜀（右上）、吴（下中）；
 *  · 每方 9 子：旗 + 8 个等级（2 最低，9 最高）；旗不能移动、不能被自己人吃；
 *  · 每回合走一格（上下左右），可走入空格或攻击相邻敌子；
 *  · 战斗：攻方等级 > 守方 → 守方亡、攻方占位；相等 → 双亡；攻方 < 守方 → 攻方亡；
 *    旗没有战斗力，任何敌子攻击旗都直接夺旗；
 *  · 夺旗 → 该方出局；场上只剩一方有旗 ⇒ 该方获胜；若只剩两面旗且都无子可动 ⇒ 和棋；
 *  · 轮转顺序：魏 → 蜀 → 吴 → 魏（出局者跳过）。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const N: number = 9;
const CELLS: number = 81;
const SEATS: number = 3;
/** 棋子编码：0 空；1..9 = 魏的等级；11..19 = 蜀；21..29 = 吴；等级 1 是旗 */
const FLAG_RANK: number = 1;

function seatOf(v: number): number {
  if (v <= 0) { return -1; }
  return Math.floor((v - 1) / 10);
}
function rankOf(v: number): number {
  return ((v - 1) % 10) + 1;
}
function codeOf(seat: number, rank: number): number {
  return seat * 10 + rank;
}

@Component
export struct GThreeKingdoms {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private turn: number = 0;
  @State private sel: number = -1;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private alive: boolean[] = [true, true, true];
  @State private hintCell: number = -1;

  private cs: number = 34;
  private off: number = 6;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private aiTimer: number = -1;
  private lastWhy: string = '';
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    const cap: number = Math.min(Bp.width - 24, Bp.height * 0.62, 430);
    this.cs = Math.max(26, Math.floor((cap - this.off * 2) / N));
    LanRace.noteStart();
    this.reset();
    this.runSelfTest();
    this.runWhyTest();
    this.startedAt = Date.now();
  }

  aboutToDisappear(): void { this.cancelAi(); }
  onRestart(): void { this.cancelAi(); this.testing = false; this.reset(); this.startedAt = Date.now(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private idx(r: number, c: number): number { return r * N + c; }

  private reset(): void {
    this.cancelAi();
    const c: number[] = [];
    for (let i = 0; i < CELLS; i++) { c.push(0); }
    // 魏：行 0..2、列 0..2；蜀：行 0..2、列 6..8；吴：行 6..8、列 3..5
    const camps: number[][] = [
      [this.idx(0, 0), this.idx(0, 1), this.idx(0, 2), this.idx(1, 0), this.idx(1, 1), this.idx(1, 2), this.idx(2, 0), this.idx(2, 1), this.idx(2, 2)],
      [this.idx(0, 6), this.idx(0, 7), this.idx(0, 8), this.idx(1, 6), this.idx(1, 7), this.idx(1, 8), this.idx(2, 6), this.idx(2, 7), this.idx(2, 8)],
      [this.idx(6, 3), this.idx(6, 4), this.idx(6, 5), this.idx(7, 3), this.idx(7, 4), this.idx(7, 5), this.idx(8, 3), this.idx(8, 4), this.idx(8, 5)]
    ];
    for (let s = 0; s < SEATS; s++) {
      const ranks: number[] = [1, 2, 3, 4, 5, 6, 7, 8, 9];
      for (let k = 0; k < ranks.length; k++) {
        c[camps[s][k]] = codeOf(s, ranks[k]);
      }
    }
    this.cells = c;
    this.turn = 0;
    this.sel = -1;
    this.over = false;
    this.alive = [true, true, true];
    this.hintCell = -1;
    this.msg = TG('魏先手：点自己的子，再点相邻格');
    this.draw();
  }

  private neighbors(i: number): number[] {
    const r: number = Math.floor(i / N);
    const c: number = i % N;
    const out: number[] = [];
    if (r > 0) { out.push(i - N); }
    if (r < N - 1) { out.push(i + N); }
    if (c > 0) { out.push(i - 1); }
    if (c < N - 1) { out.push(i + 1); }
    return out;
  }

  private flagIndex(s: number): number {
    for (let i = 0; i < CELLS; i++) {
      if (this.cells[i] === codeOf(s, FLAG_RANK)) { return i; }
    }
    return -1;
  }

  private aliveSeats(): number {
    let n: number = 0;
    for (let s = 0; s < SEATS; s++) { if (this.alive[s]) { n++; } }
    return n;
  }

  private targetsFor(i: number): number[] {
    const v: number = this.cells[i];
    if (v <= 0) { return []; }
    const s: number = seatOf(v);
    if (!this.alive[s]) { return []; }
    if (rankOf(v) === FLAG_RANK) { return []; }
    const out: number[] = [];
    const ns: number[] = this.neighbors(i);
    for (let k = 0; k < ns.length; k++) {
      const t: number = ns[k];
      const tv: number = this.cells[t];
      if (tv === 0) { out.push(t); continue; }
      if (seatOf(tv) !== s) { out.push(t); }
    }
    return out;
  }

  private hasMove(seat: number): boolean {
    for (let i = 0; i < CELLS; i++) {
      const v: number = this.cells[i];
      if (v <= 0 || seatOf(v) !== seat) { continue; }
      if (this.targetsFor(i).length > 0) { return true; }
    }
    return false;
  }

  private apply(from: number, to: number): void {
    const v: number = this.cells[from];
    const s: number = seatOf(v);
    const tv: number = this.cells[to];
    const c: number[] = this.cells.slice();
    let capturedFlag: number = -1;
    if (tv !== 0) {
      const defSeat: number = seatOf(tv);
      const defRank: number = rankOf(tv);
      if (defRank === FLAG_RANK) {
        capturedFlag = defSeat;
        c[to] = v; c[from] = 0;
      } else if (rankOf(v) > defRank) {
        c[to] = v; c[from] = 0;
      } else if (rankOf(v) === defRank) {
        c[to] = 0; c[from] = 0;
      } else {
        c[to] = tv; c[from] = 0;
      }
    } else {
      c[to] = v; c[from] = 0;
    }
    this.cells = c;
    this.sel = -1;
    if (capturedFlag >= 0) {
      const a: boolean[] = this.alive.slice();
      a[capturedFlag] = false;
      this.alive = a;
      this.msg = TG('夺旗！') + ' ' + this.seatName(capturedFlag) + ' ' + TG('出局');
      // 清掉该方残余子
      const c2: number[] = this.cells.slice();
      for (let i = 0; i < CELLS; i++) { if (c2[i] > 0 && seatOf(c2[i]) === capturedFlag) { c2[i] = 0; } }
      this.cells = c2;
    }
    if (this.checkOver()) { return; }
    this.nextSeat(s);
  }

  private seatName(s: number): string {
    if (s === 0) { return TG('魏'); }
    if (s === 1) { return TG('蜀'); }
    return TG('吴');
  }

  private nextSeat(from: number): void {
    let n: number = from;
    let skipped: string = '';
    for (let k = 0; k < SEATS; k++) {
      n = (n + 1) % SEATS;
      if (!this.alive[n]) { continue; }
      if (this.hasMove(n)) { break; }
      // 无子可动：跳过该方（旗不能动、子被堵死）
      skipped += this.seatName(n) + TG('无子可动，跳过') + ' ';
    }
    this.turn = n;
    if (n === 0 && this.lastWhy.length > 0) {
      this.msg = skipped + TG('AI：') + ' ' + this.lastWhy + ' · ' + this.seatName(0) + ' ' + TG('回合：点自己的子，再点相邻格');
    } else {
      this.msg = skipped + this.seatName(n) + ' ' + TG('回合：点自己的子，再点相邻格');
    }
    this.draw();
    this.scheduleAi();
  }

  private checkOver(): boolean {
    if (this.aliveSeats() <= 1) {
      let winner: number = -1;
      for (let s = 0; s < SEATS; s++) { if (this.alive[s]) { winner = s; } }
      this.finish(winner);
      return true;
    }
    // 所有存活方都无子可动 ⇒ 和棋
    let any: boolean = false;
    for (let s = 0; s < SEATS; s++) {
      if (!this.alive[s]) { continue; }
      if (this.flagIndex(s) < 0) { continue; }
      if (this.hasMove(s)) { any = true; }
    }
    if (!any) { this.finish(-1); return true; }
    return false;
  }

  private tap(i: number): void {
    if (this.over) { return; }
    const v: number = this.cells[i];
    if (this.sel >= 0) {
      if (this.targetsFor(this.sel).indexOf(i) >= 0) {
        this.apply(this.sel, i);
        return;
      }
      if (v > 0 && rankOf(v) !== FLAG_RANK && seatOf(v) === this.turn) {
        this.sel = i;
        this.msg = TG('点相邻格');
        this.draw();
        return;
      }
      this.sel = -1;
      this.draw();
      return;
    }
    if (v > 0 && rankOf(v) !== FLAG_RANK && seatOf(v) === this.turn) {
      this.sel = i;
      this.msg = TG('点相邻格');
      this.draw();
    }
  }

  private scheduleAi(): void {
    if (this.over || this.turn === 0) { return; }
    this.cancelAi();
    const seat: number = this.turn;
    this.aiTimer = setTimeout(() => {
      this.aiTimer = -1;
      // ★ 只替「当初排定的那一方」走；重置/换手后不得代人类走子
      if (!this.over && this.turn === seat && seat !== 0) { this.aiMove(seat); }
    }, 420);
  }

  private aiMove(seat: number): void {
    if (this.over || seat === 0 || this.turn !== seat) { return; }
    const moves: number[][] = [];
    for (let i = 0; i < CELLS; i++) {
      const v: number = this.cells[i];
      if (v <= 0 || seatOf(v) !== seat) { continue; }
      const ts: number[] = this.targetsFor(i);
      for (let k = 0; k < ts.length; k++) { moves.push([i, ts[k]]); }
    }
    if (moves.length === 0) {
      this.nextSeat(seat);
      return;
    }
    let best: number[] = moves[0];
    let bestSc: number = -1e9;
    for (let k = 0; k < moves.length; k++) {
      const from: number = moves[k][0];
      const to: number = moves[k][1];
      const tv: number = this.cells[to];
      let sc: number = 0;
      if (tv !== 0) {
        const defSeat: number = seatOf(tv);
        const dr: number = rankOf(tv);
        if (dr === FLAG_RANK) { sc += 10000; }
        else if (rankOf(this.cells[from]) > dr) { sc += dr * 10; }
        else if (rankOf(this.cells[from]) === dr) { sc += 2; }
        else { sc -= 60; }
        if (defSeat >= 0) {
          // 优先打离胜利最近的对手（旗最少的）
          let flags: number = 0;
          for (let s = 0; s < SEATS; s++) { if (s !== defSeat && this.alive[s]) { flags++; } }
          sc += (3 - flags) * 5;
        }
      } else {
        // 避免送子：落点若有更强的敌子相邻，扣分
        const myRank: number = rankOf(this.cells[from]);
        const nbs: number[] = this.neighbors(to);
        for (let q = 0; q < nbs.length; q++) {
          const ev: number = this.cells[nbs[q]];
          if (ev > 0 && seatOf(ev) !== seat && rankOf(ev) > myRank) { sc -= rankOf(ev) * 8; }
        }
        // 靠近最近的敌方旗
        let nearest: number = 99;
        for (let s = 0; s < SEATS; s++) {
          if (s === seat || !this.alive[s]) { continue; }
          const fi: number = this.flagIndex(s);
          if (fi < 0) { continue; }
          const d: number = Math.abs(Math.floor(fi / N) - Math.floor(to / N)) + Math.abs(fi % N - to % N);
          if (d < nearest) { nearest = d; }
        }
        sc -= nearest;
      }
      sc += Math.random() * (GameDiff.of('three_kingdoms') === 0 ? 6 : 1);
      if (sc > bestSc) { bestSc = sc; best = moves[k]; }
    }
    const fv: number = this.cells[best[0]];
    const tv2: number = this.cells[best[1]];
    let code: number = 4;
    if (tv2 > 0) {
      if (rankOf(tv2) === FLAG_RANK) { code = 1; }
      else if (rankOf(fv) > rankOf(tv2)) { code = 2; }
      else { code = 3; }
    } else {
      // 走完后离最近敌旗更近 ⇒ 压上
      let before: number = 99;
      let after: number = 99;
      for (let s2 = 0; s2 < SEATS; s2++) {
        if (s2 === seat || !this.alive[s2]) { continue; }
        const fi: number = this.flagIndex(s2);
        if (fi < 0) { continue; }
        const d0: number = Math.abs(Math.floor(fi / N) - Math.floor(best[0] / N)) + Math.abs(fi % N - best[0] % N);
        const d1: number = Math.abs(Math.floor(fi / N) - Math.floor(best[1] / N)) + Math.abs(fi % N - best[1] % N);
        if (d0 < before) { before = d0; }
        if (d1 < after) { after = d1; }
      }
      code = after < before ? 3 : 4;
    }
    this.lastWhy = this.whyThree(code);
    this.apply(best[0], best[1]);
  }

  private hint(): void {
    if (this.over || this.turn !== 0) { return; }
    let best: number = -1;
    let bestT: number = -1;
    let bestSc: number = -1e9;
    for (let i = 0; i < CELLS; i++) {
      const v: number = this.cells[i];
      if (v <= 0 || seatOf(v) !== 0) { continue; }
      const ts: number[] = this.targetsFor(i);
      for (let k = 0; k < ts.length; k++) {
        const tv: number = this.cells[ts[k]];
        let sc: number = tv === 0 ? 1 : (rankOf(tv) === FLAG_RANK ? 1000 : rankOf(tv) * 5);
        if (sc > bestSc) { bestSc = sc; best = i; bestT = ts[k]; }
      }
    }
    if (best >= 0) {
      this.sel = best;
      this.hintCell = bestT;
      this.msg = TG('建议：走这里');
      this.draw();
    }
  }

  private finish(winner: number): void {
    this.over = true;
    this.sel = -1;
    this.msg = winner < 0 ? TG('三方僵持，和棋') : (this.seatName(winner) + TG('夺旗称王'));
    this.draw();
    const solved: boolean = winner === 0;
    const res: GameResult = {
      gameId: 'three_kingdoms',
      solved: solved,
      score: solved ? 1800 : (winner < 0 ? 300 : 120),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
    LanRace.noteDone();
    this.onFinish(res);
  }

  private countOf(seat: number): number {
    let n: number = 0;
    for (let i = 0; i < CELLS; i++) { if (this.cells[i] > 0 && seatOf(this.cells[i]) === seat) { n++; } }
    return n;
  }

  private runSelfTest(): void {
    this.testing = true;
    this.reset();
    const a: boolean = this.countOf(0) === 9 && this.countOf(1) === 9 && this.countOf(2) === 9;
    // 旗不能动
    const f: number = this.flagIndex(0);
    const b: boolean = this.targetsFor(f).length === 0;
    // 战斗：魏 9 吃 蜀 2；魏 2 攻蜀 9 反死
    const c: number[] = [];
    for (let i = 0; i < CELLS; i++) { c.push(0); }
    c[this.idx(4, 4)] = codeOf(0, 9); c[this.idx(4, 5)] = codeOf(1, 2);
    this.cells = c;
    this.apply(this.idx(4, 4), this.idx(4, 5));
    const d: boolean = this.cells[this.idx(4, 5)] === codeOf(0, 9) && this.countOf(1) === 0;
    // 同级双亡
    const e: number[] = [];
    for (let i = 0; i < CELLS; i++) { e.push(0); }
    e[this.idx(3, 3)] = codeOf(0, 5); e[this.idx(3, 4)] = codeOf(2, 5);
    this.cells = e;
    this.apply(this.idx(3, 3), this.idx(3, 4));
    const g: boolean = this.cells[this.idx(3, 3)] === 0 && this.cells[this.idx(3, 4)] === 0;
    // 夺旗淘汰
    const h: number[] = [];
    for (let i = 0; i < CELLS; i++) { h.push(0); }
    h[this.idx(2, 2)] = codeOf(0, 3); h[this.idx(2, 3)] = codeOf(1, FLAG_RANK);
    this.cells = h;
    this.alive = [true, true, true];
    this.over = false;
    this.apply(this.idx(2, 2), this.idx(2, 3));
    const i2: boolean = this.alive[1] === false;
    // 无子可动跳过：蜀只剩旗，魏走一步后应轮到吴
    const j: number[] = [];
    for (let i = 0; i < CELLS; i++) { j.push(0); }
    j[this.idx(0, 0)] = codeOf(0, FLAG_RANK);
    j[this.idx(4, 4)] = codeOf(0, 5);
    j[this.idx(0, 6)] = codeOf(1, FLAG_RANK);
    j[this.idx(8, 3)] = codeOf(2, FLAG_RANK);
    j[this.idx(6, 4)] = codeOf(2, 5);
    this.cells = j;
    this.alive = [true, true, true];
    this.over = false;
    this.turn = 0;
    this.apply(this.idx(4, 4), this.idx(4, 5));
    const k2: boolean = this.turn === 2;
    this.testing = false;
    console.info('TKJTEST self=' + ((a && b && d && g && i2 && k2) ? 'PASS' : 'FAIL')
      + ' count=' + String(a) + ' flagStill=' + String(b) + ' atkHigh=' + String(d)
      + ' equal=' + String(g) + ' captureFlag=' + String(i2) + ' skip=' + String(k2));
    this.reset();
  }

  private whyThree(code: number): string {
    if (code === 1) { return TG('夺旗'); }
    if (code === 2) { return TG('吃子'); }
    if (code === 3) { return TG('压上'); }
    return TG('调子');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyThree(1) === TG('夺旗');
    const b: boolean = this.whyThree(2) === TG('吃子');
    const c: boolean = this.whyThree(3) === TG('压上');
    const d: boolean = this.whyThree(4) === TG('调子');
    console.info('TKHWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL'));
  }

  private boardW(): number { return this.cs * N + this.off * 2; }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx: CanvasRenderingContext2D = this.ctx;
    const w: number = this.boardW();
    const h: number = w;
    ctx.clearRect(0, 0, w, h);
    ctx.fillStyle = Skin.surfaceBg(this.theme.surface);
    ctx.fillRect(0, 0, w, h);
    const campColors: string[] = ['#F3E3D3', '#DCE8F3', '#E2F0E0'];
    for (let s = 0; s < SEATS; s++) {
      ctx.fillStyle = campColors[s];
      const boxes: number[][] = [[0, 0], [0, 6], [6, 3]];
      ctx.fillRect(this.off + boxes[s][1] * this.cs, this.off + boxes[s][0] * this.cs, this.cs * 3, this.cs * 3);
    }
    ctx.strokeStyle = Skin.def().line;
    ctx.lineWidth = 1;
    for (let r = 0; r <= N; r++) {
      ctx.beginPath(); ctx.moveTo(this.off, this.off + r * this.cs); ctx.lineTo(this.off + N * this.cs, this.off + r * this.cs); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(this.off + r * this.cs, this.off); ctx.lineTo(this.off + r * this.cs, this.off + N * this.cs); ctx.stroke();
    }
    for (let i = 0; i < CELLS; i++) {
      const v: number = this.cells[i];
      if (v <= 0) { continue; }
      const r: number = Math.floor(i / N);
      const c: number = i % N;
      const cx: number = this.off + c * this.cs + this.cs / 2;
      const cy: number = this.off + r * this.cs + this.cs / 2;
      const rad: number = this.cs * 0.38;
      const s: number = seatOf(v);
      ctx.beginPath();
      ctx.arc(cx, cy, rad, 0, Math.PI * 2);
      ctx.fillStyle = s === 0 ? '#C4453C' : (s === 1 ? '#2E5FA3' : '#2F7D4F');
      ctx.fill();
      if (this.sel === i) { ctx.strokeStyle = '#F2C14E'; ctx.lineWidth = 3; ctx.stroke(); }
      if (this.hintCell === i) { ctx.strokeStyle = '#3CB371'; ctx.lineWidth = 3; ctx.stroke(); }
      ctx.fillStyle = '#FFFFFF';
      ctx.font = 'bold 13px sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      const rk: number = rankOf(v);
      ctx.fillText(rk === FLAG_RANK ? '🚩' : String(rk), cx, cy);
    }
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(this.alive[0] ? (this.turn === 0 ? TG('魏（你）') : TG('魏')) : TG('魏 ✕'))
          .fontSize(FontSize.xs).fontColor(Palette.rose).fontWeight(FontWeight.Bold)
        Text(this.alive[1] ? (this.turn === 1 ? TG('蜀') : TG('蜀')) : TG('蜀 ✕'))
          .fontSize(FontSize.xs).fontColor(Palette.sky).fontWeight(FontWeight.Bold)
        Text(this.alive[2] ? (this.turn === 2 ? TG('吴') : TG('吴')) : TG('吴 ✕'))
          .fontSize(FontSize.xs).fontColor(Palette.emerald).fontWeight(FontWeight.Bold)
        Text(this.msg).fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).maxLines(2).layoutWeight(1)
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Row({ space: Space.sm }) {
        Button(TG('提示')).fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).layoutWeight(1)
          .backgroundColor(Skin.altBg(this.theme.surfaceAlt))
          .borderWidth(1).borderColor(Skin.def().line)
          .fontColor(this.theme.ink)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Canvas(this.ctx)
        .width(this.boardW())
        .height(this.boardW())
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Down || this.over || this.turn !== 0) { return; }
          const x: number = e.touches[0].x;
          const y: number = e.touches[0].y;
          const c: number = Math.floor((x - this.off) / this.cs);
          const r: number = Math.floor((y - this.off) / this.cs);
          if (r < 0 || r >= N || c < 0 || c >= N) { return; }
          Haptics.tap();
          this.tap(this.idx(r, c));
        })

      Text(TG('三方混战；夺旗淘汰；最后存旗者胜'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
