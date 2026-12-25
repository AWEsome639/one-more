/**
 * 骑士巡游 / Knight's Tour（第 417 款，空间·路径谜题）
 *
 * 规则：马走日（横 2 竖 1 或横 1 竖 2，可越过其它格）；从起点 A1 出发，每一步跳到尚未走过的格子，每格恰好一次；
 *   走遍全盘（5×5=25 格 / 6×6=36 格）通关（solved）；没有合法落点且未走完全盘即失败；点已走过的格或非日字格只提示、不扣步。
 * 难度（GameDiff.of('knight')）：简单 5×5 / 提示 5 次；普通 5×5 / 提示 2 次；困难 6×6 / 提示 1 次。score = 已走格数 × 4。
 * AI 提示：solveFrom(cur, visited, n) 用 Warnsdorff（优先走「后继出口最少」的格）+ 回溯，找出能走完全盘的完整续走路线，
 *   告诉玩家下一步坐标，并说明之后还剩多少格可走完；若局面已无解则提示重开（不消耗次数）。
 * 自测 KNIGHTTEST t1..t8；日志 KNIGHT_MOVE / KNIGHT_HINT / KNIGHTEND。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const KNIGHT_OFF: number[] = [1, 2, 2, 1, -1, 2, -2, 1, 1, -2, 2, -1, -1, -2, -2, -1];

@Component
export struct GKnight {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private n: number = 5;
  @State private visited: number[] = [];
  @State private order: number[] = [];
  @State private cur: number = 0;
  @State private visitedCount: number = 1;
  @State private hintsLeft: number = 2;
  @State private hintsMax: number = 2;
  @State private hintCell: number = -1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private diff: number = 1;
  private testing: boolean = false;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    this.startedAt = Date.now();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); this.startedAt = Date.now(); }

  // ───────── 纯函数 ─────────

  private boardOf(diff: number): number {
    if (diff <= 0) { return 5; }
    if (diff === 1) { return 5; }
    return 6;
  }

  private hintsOf(diff: number): number {
    if (diff <= 0) { return 5; }
    if (diff === 1) { return 2; }
    return 1;
  }

  private totalOf(n: number): number { return n * n; }
  private scoreOf(count: number): number { return count * 4; }
  private isSolved(count: number, diff: number): boolean { return count === this.totalOf(this.boardOf(diff)); }

  /** 坐标标签：列 A..F + 行 1..n（A1 为左上角） */
  private labelOf(i: number, n: number): string {
    const col: number = i % n;
    const row: number = Math.floor(i / n);
    return String.fromCharCode(65 + col) + String(row + 1);
  }

  /** 从第 i 格出发的全部日字邻居（棋盘内） */
  private neighborCells(i: number, n: number): number[] {
    const r: number = Math.floor(i / n);
    const c: number = i % n;
    const out: number[] = [];
    for (let k = 0; k < 8; k++) {
      const nr: number = r + KNIGHT_OFF[k * 2];
      const nc: number = c + KNIGHT_OFF[k * 2 + 1];
      if (nr >= 0 && nr < n && nc >= 0 && nc < n) { out.push(nr * n + nc); }
    }
    return out;
  }

  private isKnightMove(from: number, to: number, n: number): boolean {
    const dr: number = Math.abs(Math.floor(to / n) - Math.floor(from / n));
    const dc: number = Math.abs((to % n) - (from % n));
    return (dr === 2 && dc === 1) || (dr === 1 && dc === 2);
  }

  private hasLegalMove(cur: number, visited: number[], n: number): boolean {
    const nb: number[] = this.neighborCells(cur, n);
    for (let k = 0; k < nb.length; k++) {
      if (visited[nb[k]] === 0) { return true; }
    }
    return false;
  }

  private onwardDegree(cell: number, visited: boolean[], n: number): number {
    const nb: number[] = this.neighborCells(cell, n);
    let d: number = 0;
    for (let k = 0; k < nb.length; k++) {
      if (!visited[nb[k]]) { d++; }
    }
    return d;
  }

  /**
   * 从 start 出发、在已访问 visited（visited[start] 必须为 true）的基础上找一条走完全盘的续走路线。
   * 返回路线（含 start 在内）；无解返回空数组。Warnsdorff 排序 + 回溯，节点预算 300000。
   */
  private solveFrom(start: number, visitedIn: number[], n: number): number[] {
    const total: number = n * n;
    const vis: boolean[] = [];
    let seenCount: number = 0;
    for (let i = 0; i < total; i++) {
      const b: boolean = visitedIn[i] !== 0;
      vis.push(b);
      if (b) { seenCount++; }
    }
    const path: number[] = [start];
    let nodes: number = 0;
    const self = this;
    const dfs = (cur: number): boolean => {
      if (path.length === total - seenCount + 1) { return true; }
      nodes++;
      if (nodes > 300000) { return false; }
      const cand: number[] = [];
      const nb: number[] = self.neighborCells(cur, n);
      for (let k = 0; k < nb.length; k++) {
        if (!vis[nb[k]]) { cand.push(nb[k]); }
      }
      // Warnsdorff：后继出口越少越先走；同度按格号升序，保证结果确定可复算
      cand.sort((a: number, b: number): number => {
        const da: number = self.onwardDegree(a, vis, n);
        const db: number = self.onwardDegree(b, vis, n);
        if (da !== db) { return da - db; }
        return a - b;
      });
      for (let k = 0; k < cand.length; k++) {
        const x: number = cand[k];
        vis[x] = true;
        path.push(x);
        if (dfs(x)) { return true; }
        path.pop();
        vis[x] = false;
      }
      return false;
    };
    const ok: boolean = dfs(start);
    return ok ? path : [];
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.diff = GameDiff.of('knight');
    this.n = this.boardOf(this.diff);
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.over = false;
    this.hintCell = -1;
    const total: number = this.totalOf(this.n);
    const v: number[] = [];
    for (let i = 0; i < total; i++) { v.push(0); }
    v[0] = 1;
    this.visited = v;
    this.cur = 0;
    this.visitedCount = 1;
    this.msg = TG('骑士巡游：马走日（横 2 竖 1 或横 1 竖 2）。从 A1 出发，每步跳到没走过的格子，每格恰好走一次；走遍全盘通关，走不动即失败。提示会用 Warnsdorff 思路找出能走完的路线，告诉下一步跳哪格。');
    this.order = this.buildOrder();
    this.tickN++;
  }

  private buildOrder(): number[] {
    const r: number[] = [];
    for (let i = 0; i < this.n * this.n; i++) { r.push(i); }
    return r;
  }

  private cellLabel(i: number): string {
    const v: number = this.visited[i];
    if (v > 0) { return String(v); }
    return this.labelOf(i, this.n);
  }

  private cellBg(i: number): string {
    if (i === this.cur && this.visited[i] > 0) { return Palette.violet; }
    if (i === this.hintCell && this.visited[i] === 0) { return Palette.amber; }
    return this.theme.surfaceAlt;
  }

  private cellFg(i: number): string {
    if (i === this.cur && this.visited[i] > 0) { return '#FFFFFF'; }
    if (i === this.hintCell && this.visited[i] === 0) { return '#FFFFFF'; }
    if (this.visited[i] > 0) { return this.theme.inkSoft; }
    return this.theme.ink;
  }

  private tapCell(i: number): void {
    if (this.over) { return; }
    if (this.visited[i] > 0) {
      this.msg = TG('这格已经走过啦。');
      this.tickN++;
      return;
    }
    if (!this.isKnightMove(this.cur, i, this.n)) {
      this.msg = TG('马走日：只能跳到横 2 竖 1（或横 1 竖 2）的格子。');
      this.tickN++;
      return;
    }
    Haptics.tap();
    const fromL: string = this.labelOf(this.cur, this.n);
    this.cur = i;
    this.visitedCount += 1;
    const v: number[] = this.visited.slice();
    v[i] = this.visitedCount;
    this.visited = v;
    this.hintCell = -1;
    this.msg = TG('继续：马走日，每格只走一次。');
    this.tickN++;
    console.info('KNIGHT_MOVE from=' + fromL + ' to=' + this.labelOf(i, this.n) + ' step=' + String(this.visitedCount) + ' total=' + String(this.n * this.n) + ' diff=' + String(this.diff));
    if (this.visitedCount === this.n * this.n) {
      this.finish(true);
    } else if (!this.hasLegalMove(this.cur, this.visited, this.n)) {
      this.finish(false);
    }
  }

  private hint(): void {
    if (this.over) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      return;
    }
    const path: number[] = this.solveFrom(this.cur, this.visited, this.n);
    if (path.length === 0) {
      this.msg = TG('提示：这个局面已经无法走完全盘，建议点「重开」。');
      this.tickN++;
      console.info('KNIGHT_HINT diff=' + String(this.diff) + ' from=' + this.labelOf(this.cur, this.n) + ' to=none remaining=0');
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    this.hintCell = path[1];
    const rem: number = this.n * this.n - this.visitedCount - 1;
    this.msg = TG('提示：马走日——从') + ' ' + this.labelOf(this.cur, this.n) + ' ' + TG('跳到') + ' ' + this.labelOf(this.hintCell, this.n) + TG('，可走完剩下的') + ' ' + String(rem) + ' ' + TG('格。');
    this.tickN++;
    console.info('KNIGHT_HINT diff=' + String(this.diff) + ' from=' + this.labelOf(this.cur, this.n) + ' to=' + this.labelOf(this.hintCell, this.n) + ' remaining=' + String(rem) + ' hintsLeft=' + String(this.hintsLeft));
  }

  private finish(solved: boolean): void {
    this.over = true;
    this.hintCell = -1;
    const total: number = this.n * this.n;
    this.msg = solved ? (TG('太棒了！骑士走遍全部') + ' ' + String(total) + ' ' + TG('格！')) : (TG('没有可走的格子了……已走') + ' ' + String(this.visitedCount) + ' / ' + String(total) + ' ' + TG('格，未通关。'));
    this.tickN++;
    if (this.testing) { return; }
    const score: number = this.scoreOf(this.visitedCount);
    console.info('KNIGHTEND solved=' + String(solved) + ' visited=' + String(this.visitedCount) + ' total=' + String(total) + ' score=' + String(score) + ' diff=' + String(this.diff));
    LanRace.noteDone();
    const res: GameResult = { gameId: 'knight', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  // ───────── 自测 ─────────

  private freshVisited(n: number): number[] {
    const v: number[] = [];
    for (let i = 0; i < n * n; i++) { v.push(0); }
    return v;
  }

  private pathOk(path: number[], n: number): boolean {
    const seen: boolean[] = [];
    for (let i = 0; i < n * n; i++) { seen.push(false); }
    for (let k = 0; k < path.length; k++) {
      const c: number = path[k];
      if (c < 0 || c >= n * n || seen[c]) { return false; }
      seen[c] = true;
      if (k > 0 && !this.isKnightMove(path[k - 1], c, n)) { return false; }
    }
    return true;
  }

  private runSelfTest(): void {
    this.testing = true;
    // t1 三档棋盘/提示次数/总格数
    const t1: boolean = this.boardOf(0) === 5 && this.boardOf(1) === 5 && this.boardOf(2) === 6
      && this.hintsOf(0) === 5 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1
      && this.totalOf(5) === 25 && this.totalOf(6) === 36;
    // t2 坐标标签
    const t2: boolean = this.labelOf(0, 5) === 'A1' && this.labelOf(4, 5) === 'E1' && this.labelOf(5, 5) === 'A2' && this.labelOf(24, 5) === 'E5'
      && this.labelOf(0, 6) === 'A1' && this.labelOf(29, 6) === 'F5' && this.labelOf(35, 6) === 'F6' && this.labelOf(7, 6) === 'B2';
    // t3 日字邻居与合法性
    const nb0: number[] = this.neighborCells(0, 5);
    const nbC: number[] = this.neighborCells(12, 5);
    const nb06: number[] = this.neighborCells(0, 6);
    const t3: boolean = nb0.length === 2 && nb0[0] === 7 && nb0[1] === 11 && nbC.length === 8 && nb06.length === 2 && nb06[0] === 8 && nb06[1] === 13
      && this.isKnightMove(0, 7, 5) && this.isKnightMove(0, 11, 5) && !this.isKnightMove(0, 6, 5) && !this.isKnightMove(0, 12, 5)
      && this.isKnightMove(12, 1, 5) && this.isKnightMove(13, 2, 6) && !this.isKnightMove(7, 8, 6)
      && !this.isKnightMove(12, 0, 5) && !this.isKnightMove(13, 8, 6);
    // t4 完整求解：5×5 从 A1 得 25 格；6×6 得 36 格；全为合法日字路线且不重复
    const vis5: number[] = this.freshVisited(5); vis5[0] = 1;
    const vis6: number[] = this.freshVisited(6); vis6[0] = 1;
    const p5: number[] = this.solveFrom(0, vis5, 5);
    const p6: number[] = this.solveFrom(0, vis6, 6);
    const t4: boolean = p5.length === 25 && p5[0] === 0 && this.pathOk(p5, 5) && p6.length === 36 && p6[0] === 0 && this.pathOk(p6, 6);
    // t5 残局续走：沿 5×5 解走 4 步后从该状态求解，续走路线含当前格共 22 个且与原路线重合
    const visP: number[] = this.freshVisited(5);
    for (let k = 0; k < 4; k++) { if (p5.length === 25) { visP[p5[k]] = k + 1; } }
    const curP: number = p5.length === 25 ? p5[3] : 0;
    const pP: number[] = this.solveFrom(curP, visP, 5);
    let t5: boolean = pP.length === 22 && pP[0] === curP && this.pathOk(pP, 5);
    if (t5) {
      for (let k = 0; k < pP.length; k++) { if (pP[k] !== p5[k + 3]) { t5 = false; } }
      for (let k = 4; k < 25; k++) { if (visP[p5[k]] !== 0) { t5 = false; } }
    }
    // t6 无路可走检测：A1 起点时有两个出口；若仅剩某不可达格未走而 A1 两个邻居均已访问 → 无合法步
    const visDead: number[] = this.freshVisited(5);
    for (let k = 0; k < 25; k++) { visDead[k] = 1; }
    visDead[0] = 1; visDead[12] = 0;
    const t6: boolean = this.hasLegalMove(0, vis5, 5) && !this.hasLegalMove(0, visDead, 5) && this.neighborCells(0, 5).indexOf(12) < 0;
    // t7 计分与通关判定
    const t7: boolean = this.scoreOf(1) === 4 && this.scoreOf(10) === 40 && this.scoreOf(25) === 100 && this.scoreOf(36) === 144
      && this.isSolved(25, 0) && this.isSolved(25, 1) && !this.isSolved(24, 1) && this.isSolved(36, 2) && !this.isSolved(35, 2) && !this.isSolved(25, 2);
    // t8 提示预算递减与无解状态处理：预算 5→0；构造已走完 24 格仅余不可达格的局面求解 → 空数组（提示不消耗）
    let b: number = 5;
    let budgetOk: boolean = true;
    for (let k = 0; k < 7; k++) {
      if (b !== 0) { b -= 1; }
      if ((k < 5 && b !== 4 - k) || (k >= 5 && b !== 0)) { budgetOk = false; }
    }
    const pDead: number[] = this.solveFrom(0, visDead, 5);
    const t8: boolean = budgetOk && this.hintsOf(0) === 5 && pDead.length === 0;
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('KNIGHTTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('骑士巡游')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('已走') + ' ' + String(this.visitedCount) + ' / ' + String(this.n * this.n)).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text('🐴 ' + TG('当前位置') + ' ' + this.labelOf(this.cur, this.n)).fontSize(FontSize.sm).fontColor(Palette.emerald).layoutWeight(1)
        Text(TG('提示') + ' ' + String(this.hintsLeft) + ' / ' + String(this.hintsMax)).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      Column({ space: Space.xxs }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: Space.xxs }) {
            ForEach(this.colIdx(), (c: number) => {
              Button(this.cellLabel(r * this.n + c)).fontSize(this.n === 6 ? 15 : 17).fontWeight(FontWeight.Bold)
                .backgroundColor(this.cellBg(r * this.n + c)).fontColor(this.cellFg(r * this.n + c))
                .height(this.n === 6 ? 50 : 58).layoutWeight(1).padding({ left: 0, right: 0 })
                .enabled(!this.over)
                .onClick(() => { this.tapCell(r * this.n + c); })
            }, (c: number) => 'cell' + String(r) + '_' + String(c) + '_' + String(this.n))
          }
          .width('100%')
        }, (r: number) => 'row' + String(r))
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .padding({ left: 2, right: 2 })
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .enabled(!this.over)
          .onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      Text(TG('规则：马走日（横 2 竖 1 或横 1 竖 2），每格恰好走一次；走遍全盘通关，走不动即失败。简单 5×5 提示 5 次；普通 5×5 提示 2 次；困难 6×6 提示 1 次。'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(4)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }

  private rowIdx(): number[] {
    const r: number[] = [];
    for (let i = 0; i < this.n; i++) { r.push(i); }
    return r;
  }

  private colIdx(): number[] {
    const r: number[] = [];
    for (let i = 0; i < this.n; i++) { r.push(i); }
    return r;
  }
}
