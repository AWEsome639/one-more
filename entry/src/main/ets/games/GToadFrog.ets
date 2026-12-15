/**
 * 蟾蜍与青蛙 / Toads and Frogs（第 409 款，逻辑类·滑块跳跃谜题）
 *
 * 经典 Toads and Frogs 谜题（Conway 研究过的「蟾蜍与青蛙」）：
 *  开局 T…T _ F…F（T=蟾蜍，F=青蛙，中间 1 个空位）；目标 F…F _ T…T（左右完全互换）。
 *  规则：蟾蜍只向右、青蛙只向左；每次可滑进相邻空位，或跳过紧邻的一只「对方」棋子落到空位。
 *  最少步数 = n² + 2n（n 对：2→8、3→15、4→24、5→35；本机 BFS 校验过 n=1..6 → 3/8/15/24/35/48）。
 *  关卡 2..5 对；「提示」用 BFS 求当前局面的最短步数与最佳下一步（高亮 from/to）；「撤销」栈回退；
 *  完成后给出步数 vs 最优 par，正好最优时提示「完美」。
 *  自测：TOADTEST t1..t9；结算日志 TOADFROGEND。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';

const INTRO: string = '把蟾蜍和青蛙左右互换：T 蟾蜍只向右、F 青蛙只向左；可滑进空位，或跳过一只对方棋子落到空位';

@Component
export struct GToadFrog {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private n: number = 3;
  @State private board: number[] = [];
  @State private moves: number = 0;
  @State private over: boolean = false;
  @State private selected: number = -1;
  @State private hintFrom: number = -1;
  @State private hintTo: number = -1;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private hist: number[][] = [];
  private histMoves: number[] = [];
  private startedAt: number = 0;
  private testing: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.startedAt = Date.now();
    this.setLevel(3);
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.startedAt = Date.now(); this.setLevel(this.n); }

  // ───────── 规则纯函数 ─────────

  /** 开局：n 只蟾蜍(T=1)、空位(0)、n 只青蛙(F=2) */
  private initBoard(n: number): number[] {
    const a: number[] = [];
    for (let i = 0; i < n; i++) { a.push(1); }
    a.push(0);
    for (let i = 0; i < n; i++) { a.push(2); }
    return a;
  }

  /** 目标：F…F _ T…T */
  private goalOf(n: number): number[] {
    const a: number[] = [];
    for (let i = 0; i < n; i++) { a.push(2); }
    a.push(0);
    for (let i = 0; i < n; i++) { a.push(1); }
    return a;
  }

  /** 理论最少步数 n² + 2n */
  private parOf(n: number): number { return n * n + 2 * n; }

  private isSolved(a: number[], n: number): boolean {
    for (let i = 0; i < n; i++) { if (a[i] !== 2) { return false; } }
    if (a[n] !== 0) { return false; }
    for (let i = n + 1; i < 2 * n + 1; i++) { if (a[i] !== 1) { return false; } }
    return true;
  }

  /** 全部合法着法，编码 from*100+to：蟾蜍右滑1/右跳2（跨过一只青蛙）；青蛙左滑1/左跳2（跨过一只蟾蜍） */
  private movesOf(a: number[]): number[] {
    const L: number = a.length;
    const out: number[] = [];
    for (let i = 0; i < L; i++) {
      if (a[i] === 1) {
        if (i + 1 < L && a[i + 1] === 0) { out.push(i * 100 + (i + 1)); }
        if (i + 2 < L && a[i + 1] === 2 && a[i + 2] === 0) { out.push(i * 100 + (i + 2)); }
      } else if (a[i] === 2) {
        if (i - 1 >= 0 && a[i - 1] === 0) { out.push(i * 100 + (i - 1)); }
        if (i - 2 >= 0 && a[i - 1] === 1 && a[i - 2] === 0) { out.push(i * 100 + (i - 2)); }
      }
    }
    return out;
  }

  private enc(a: number[]): string {
    let s: string = '';
    for (let i = 0; i < a.length; i++) { s = s + String(a[i]); }
    return s;
  }

  private dec(s: string): number[] {
    const a: number[] = [];
    for (let i = 0; i < s.length; i++) { a.push(Number.parseInt(s.charAt(i), 10)); }
    return a;
  }

  private applyArr(a: number[], code: number): number[] {
    const b: number[] = a.slice();
    const from: number = Math.floor(code / 100);
    const to: number = code % 100;
    b[to] = b[from];
    b[from] = 0;
    return b;
  }

  /** BFS：当前局面到目标的最短步数 + 最佳第一步。返回 [from,to,dist]；已达目标/无解返回 [] */
  private bestMove(a: number[], n: number): number[] {
    const goalKey: string = this.enc(this.goalOf(n));
    const startKey: string = this.enc(a);
    if (startKey === goalKey) { return []; }
    const dist: Map<string, number> = new Map();
    const first: Map<string, number> = new Map();
    const queue: string[] = [startKey];
    dist.set(startKey, 0);
    first.set(startKey, -1);
    let head: number = 0;
    while (head < queue.length) {
      const key: string = queue[head];
      head++;
      const cur: number[] = this.dec(key);
      const dv: number | undefined = dist.get(key);
      const d: number = dv === undefined ? 0 : dv;
      const fv: number | undefined = first.get(key);
      const f0: number = fv === undefined ? -1 : fv;
      const ms: number[] = this.movesOf(cur);
      for (let k = 0; k < ms.length; k++) {
        const mv: number = ms[k];
        const nk: string = this.enc(this.applyArr(cur, mv));
        if (dist.has(nk)) { continue; }
        dist.set(nk, d + 1);
        const fm: number = d === 0 ? mv : f0;
        first.set(nk, fm);
        if (nk === goalKey) {
          const from: number = Math.floor(fm / 100);
          const to: number = fm % 100;
          return [from, to, d + 1];
        }
        queue.push(nk);
      }
    }
    return [];
  }

  // ───────── 流程 ─────────

  private setLevel(n: number): void {
    this.n = n;
    this.board = this.initBoard(n);
    this.moves = 0;
    this.over = false;
    this.selected = -1;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.hist = [];
    this.histMoves = [];
    this.msg = TG(INTRO);
    this.tickN++;
  }

  private applyHuman(from: number, to: number): void {
    if (this.over) { return; }
    this.hist.push(this.board.slice());
    this.histMoves.push(this.moves);
    if (this.hist.length > 240) { this.hist.shift(); this.histMoves.shift(); }
    const b: number[] = this.board.slice();
    b[to] = b[from];
    b[from] = 0;
    this.board = b;
    this.moves = this.moves + 1;
    this.selected = -1;
    this.hintFrom = -1;
    this.hintTo = -1;
    Haptics.tap();
    if (this.isSolved(b, this.n)) {
      this.over = true;
      const par: number = this.parOf(this.n);
      const extra: string = this.moves === par ? (' · ' + TG('完美！正好是最优步数')) : '';
      this.msg = TG('完成！用了') + ' ' + String(this.moves) + ' ' + TG('步') + ' · ' + TG('最优') + ' ' + String(par) + ' ' + TG('步') + extra;
      this.tickN++;
      if (!this.testing) {
        LanRace.noteDone();
        console.info('TOADFROGEND n=' + String(this.n) + ' moves=' + String(this.moves) + ' par=' + String(par));
        const res: GameResult = {
          gameId: 'toadfrog', solved: true, score: Math.max(1, par * 10 - (this.moves - par) * 3), durationMs: Date.now() - this.startedAt
        };
        this.onFinish(res);
      }
      return;
    }
    this.msg = TG('走了') + ' ' + String(this.moves) + ' ' + TG('步');
    this.tickN++;
  }

  private tapCell(i: number): void {
    if (this.over || i < 0 || i >= this.board.length) { return; }
    if (this.selected >= 0) {
      const ms: number[] = this.movesOf(this.board);
      for (let k = 0; k < ms.length; k++) {
        if (Math.floor(ms[k] / 100) === this.selected && ms[k] % 100 === i) {
          this.applyHuman(this.selected, i);
          return;
        }
      }
    }
    const v: number = this.board[i];
    if (v === 0) {
      this.selected = -1;
      this.msg = TG('先点一只棋子');
      this.tickN++;
      return;
    }
    const ms2: number[] = this.movesOf(this.board);
    const dests: number[] = [];
    for (let k = 0; k < ms2.length; k++) {
      if (Math.floor(ms2[k] / 100) === i) { dests.push(ms2[k] % 100); }
    }
    if (dests.length === 0) {
      this.selected = -1;
      this.msg = TG('这只棋子现在不能移动');
      this.tickN++;
      return;
    }
    if (dests.length === 1) {
      // 只有一种走法：直接走（更少点击）
      this.applyHuman(i, dests[0]);
      return;
    }
    this.selected = i;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.msg = TG('选择要落到的空位');
    this.tickN++;
  }

  private isDest(i: number): boolean {
    if (this.selected < 0) { return false; }
    const ms: number[] = this.movesOf(this.board);
    for (let k = 0; k < ms.length; k++) {
      if (Math.floor(ms[k] / 100) === this.selected && ms[k] % 100 === i) { return true; }
    }
    return false;
  }

  private undo(): void {
    if (this.over) {
      this.msg = TG('已完成，重开或换一关');
      this.tickN++;
      return;
    }
    if (this.hist.length === 0) { return; }
    const prev: number[] | undefined = this.hist.pop();
    const pm: number | undefined = this.histMoves.pop();
    if (prev === undefined) { return; }
    this.board = prev;
    this.moves = pm === undefined ? this.moves : pm;
    this.selected = -1;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.msg = TG('已撤销');
    Haptics.tap();
    this.tickN++;
  }

  private hint(): void {
    if (this.over) {
      this.msg = TG('已完成，重开或换一关');
      this.tickN++;
      return;
    }
    const res: number[] = this.bestMove(this.board, this.n);
    if (res.length < 3) { return; }
    this.hintFrom = res[0];
    this.hintTo = res[1];
    this.selected = -1;
    this.msg = TG('提示：最少还需') + ' ' + String(res[2]) + ' ' + TG('步（已高亮建议的走法）');
    this.tickN++;
  }

  // ───────── 自测 ─────────

  private includesCode(arr: number[], code: number): boolean {
    for (let i = 0; i < arr.length; i++) { if (arr[i] === code) { return true; } }
    return false;
  }

  private runSelfTest(): void {
    this.testing = true;
    // t1 开局/目标/最优公式
    const b2: number[] = this.initBoard(2);
    const t1: boolean = b2.length === 5 && b2[0] === 1 && b2[1] === 1 && b2[2] === 0 && b2[3] === 2 && b2[4] === 2
      && this.parOf(2) === 8 && this.parOf(3) === 15 && this.parOf(4) === 24 && this.parOf(5) === 35
      && this.isSolved(this.goalOf(3), 3) && !this.isSolved(b2, 2);
    // t2 初始合法着法：T 1→2（滑）、F 3→2（滑）；不可跳同类
    const m0: number[] = this.movesOf(b2);
    const t2: boolean = m0.length === 2 && this.includesCode(m0, 102) && this.includesCode(m0, 302) && !this.includesCode(m0, 2);
    // t3 跳跃：T 0→2 跨过 F@1（局面 T F _ F T）
    const j1: number[] = [1, 2, 0, 2, 1];
    const mj: number[] = this.movesOf(j1);
    const t3: boolean = this.includesCode(mj, 2) && this.includesCode(mj, 302);
    // t4 applyArr 正确
    const after: number[] = this.applyArr(b2, 102);
    const t4: boolean = after[0] === 1 && after[1] === 0 && after[2] === 1 && after[3] === 2 && after[4] === 2;
    // t5 初始 BFS 最佳：dist=8 且首步合法
    const bm: number[] = this.bestMove(b2, 2);
    const t5: boolean = bm.length === 3 && bm[2] === 8 && this.includesCode(m0, bm[0] * 100 + bm[1]);
    // t6 沿最佳走法解 n=2：恰好 8 步到目标
    let cur: number[] = b2.slice();
    let cnt: number = 0;
    while (!this.isSolved(cur, 2) && cnt < 30) {
      const r: number[] = this.bestMove(cur, 2);
      if (r.length < 3) { break; }
      cur = this.applyArr(cur, r[0] * 100 + r[1]);
      cnt++;
    }
    const t6: boolean = cnt === 8 && this.isSolved(cur, 2);
    // t7 各关最优距离：n=3→15、n=4→24、n=5→35
    const d3: number[] = this.bestMove(this.initBoard(3), 3);
    const d4: number[] = this.bestMove(this.initBoard(4), 4);
    const d5: number[] = this.bestMove(this.initBoard(5), 5);
    const t7: boolean = d3.length === 3 && d3[2] === 15 && d4.length === 3 && d4[2] === 24 && d5.length === 3 && d5[2] === 35;
    // t8 流程：切关重置 / 走一步 / 撤销
    this.setLevel(3);
    const r0: boolean = this.n === 3 && this.board.length === 7 && this.moves === 0 && !this.over;
    this.tapCell(2); // 唯一着法：T 2→3
    const r1: boolean = this.moves === 1 && this.board[2] === 0 && this.board[3] === 1;
    this.undo();
    const r2: boolean = this.moves === 0 && this.board[2] === 1 && this.board[3] === 0 && this.hist.length === 0;
    const t8: boolean = r0 && r1 && r2;
    // t9 提示 + 完整通关（n=2 走 8 步，正好最优）
    this.setLevel(2);
    this.hint();
    const hintOk: boolean = this.hintFrom >= 0 && this.hintTo >= 0 && this.includesCode(this.movesOf(this.board), this.hintFrom * 100 + this.hintTo)
      && this.msg.indexOf(String(8)) >= 0;
    let guard: number = 0;
    while (!this.over && guard < 30) {
      const r: number[] = this.bestMove(this.board, 2);
      if (r.length < 3) { break; }
      this.tapCell(r[0]);
      if (this.over) { break; }
      this.tapCell(r[1]);
      guard++;
    }
    const perfect: string = TG('完成！用了') + ' 8 ' + TG('步') + ' · ' + TG('最优') + ' 8 ' + TG('步') + ' · ' + TG('完美！正好是最优步数');
    const t9: boolean = hintOk && this.over && this.moves === 8 && this.msg === perfect;

    this.testing = false;
    this.setLevel(3);
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9;
    console.info('TOADTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5)
      + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t9=' + String(t9));
  }

  // ───────── 界面 ─────────

  private idxList(): number[] {
    const a: number[] = [];
    for (let i = 0; i < this.board.length; i++) { a.push(i); }
    return a;
  }

  private levelList(): number[] { return [2, 3, 4, 5]; }

  private cellGap(): number { return this.n >= 4 ? Space.xxs : Space.xs; }

  private cellW(): number {
    const cells: number = 2 * this.n + 1;
    const avail: number = Bp.width - 72;
    let w: number = Math.floor((avail - (cells - 1) * this.cellGap()) / cells);
    if (w > 48) { w = 48; }
    if (w < 22) { w = 22; }
    return w;
  }

  private glyph(i: number): string {
    if (this.board[i] === 1) { return 'T'; }
    if (this.board[i] === 2) { return 'F'; }
    return '·';
  }

  private cellBg(i: number): string {
    if (this.board[i] === 1) { return Palette.amber; }
    if (this.board[i] === 2) { return Palette.emerald; }
    return Skin.surfaceBg(this.theme.surfaceAlt);
  }

  private cellFg(i: number): string {
    return this.board[i] === 0 ? this.theme.inkSoft : '#FFFFFF';
  }

  private cellBorder(i: number): string {
    if (this.selected === i || this.hintFrom === i) { return Palette.primary; }
    if (this.isDest(i) || this.hintTo === i) { return Palette.violet; }
    return this.theme.surfaceAlt;
  }

  private cellBorderW(i: number): number {
    if (this.selected === i || this.hintFrom === i || this.isDest(i) || this.hintTo === i) { return 3; }
    return 1;
  }

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('蟾蜍与青蛙')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('关卡') + ' ' + String(this.n) + '×' + String(this.n)).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(TG('步数') + ' ' + String(this.moves) + ' / ' + TG('最优') + ' ' + String(this.parOf(this.n)))
          .fontSize(FontSize.sm).fontColor(Palette.emerald).layoutWeight(1)
        Text(this.over ? '✓' : (this.selected >= 0 ? TG('选择要落到的空位') : '')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')

      Row({ space: this.cellGap() }) {
        ForEach(this.idxList(), (i: number) => {
          Text(this.glyph(i)).fontSize(this.cellW() >= 34 ? FontSize.lg : FontSize.sm).fontWeight(FontWeight.Bold)
            .fontColor(this.cellFg(i)).textAlign(TextAlign.Center)
            .width(this.cellW()).height(this.cellW()).borderRadius(Radius.sm)
            .backgroundColor(this.cellBg(i))
            .border({ width: this.cellBorderW(i), color: this.cellBorder(i) })
            .onClick(() => { this.tapCell(i); })
        }, (i: number) => 'tf' + String(i) + '-' + String(this.n))
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Row({ space: Space.xs }) {
        ForEach(this.levelList(), (lv: number) => {
          Button(String(lv) + '×' + String(lv)).fontSize(FontSize.xs)
            .backgroundColor(lv === this.n ? Palette.emerald : this.theme.surfaceAlt)
            .fontColor(lv === this.n ? '#FFFFFF' : this.theme.ink).height(34).layoutWeight(1)
            .onClick(() => { Haptics.tap(); this.setLevel(lv); })
        }, (lv: number) => 'lv' + String(lv))
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Button(TG('撤销一步')).fontSize(FontSize.sm)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.undo(); })
        Button(TG('提示')).fontSize(FontSize.sm)
          .backgroundColor(Palette.emerald).fontColor('#FFFFFF').height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.setLevel(this.n); })
      }
      .width('100%')

      Text(TG('T=蟾蜍（向右） F=青蛙（向左）；点棋子，再点高亮的空位（只有一步可走时自动走）'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(3)
      Text(TG('最优') + ' ' + String(this.n) + '×' + String(this.n) + ' = ' + String(this.parOf(this.n)))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
