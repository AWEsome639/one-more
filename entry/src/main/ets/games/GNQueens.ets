/**
 * N 皇后 / N-Queens（第 418 款，逻辑·约束搜索）
 *
 * 规则：在 N×N 棋盘上放 N 位皇后，使它们互不攻击（任意两位不同行、不同列、不同斜线）。点空格放皇后（若会与已放皇后同行/同列/同斜线则拒绝并说明与谁冲突）；点已放的皇后拿走。
 *   放满 N 位且互不攻击即通关（solved=true）；score = 已放皇后数²（满盘 N²：4→16、6→36、8→64）。本作没有判负：摆成无解局面时可拿走棋子再试。
 * 难度（GameDiff.of('n_queens')）：简单 4×4 / 提示 5 次；普通 6×6 / 提示 2 次；困难 8×8 / 提示 1 次。
 * AI 提示：solveFrom(queens, n) 把已放皇后当作固定条件，用逐行回溯找出能放满全部 N 行的解；给出「最小空行」应放的坐标并高亮、说明之后能补满；
 *   若当前摆法已无解则提示拿走棋子再试且【不扣提示次数】；次数用尽给出说明。日志 QUEEN_PLACE / QUEEN_REMOVE / QUEEN_REJECT / QUEEN_HINT / QUEENEND。
 * 自测 QUEENTEST t1..t8。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

@Component
export struct GNQueens {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private n: number = 6;
  @State private queens: number[] = [];
  @State private placed: number = 0;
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
    if (diff <= 0) { return 4; }
    if (diff === 1) { return 6; }
    return 8;
  }

  private hintsOf(diff: number): number {
    if (diff <= 0) { return 5; }
    if (diff === 1) { return 2; }
    return 1;
  }

  private scoreOf(placed: number): number { return placed * placed; }
  private isSolved(placed: number, diff: number): boolean { return placed === this.boardOf(diff); }

  /** 坐标：列 A..H + 行 1..N（A1 左上） */
  private labelOf(i: number, n: number): string {
    const col: number = i % n;
    const row: number = Math.floor(i / n);
    return String.fromCharCode(65 + col) + String(row + 1);
  }

  private blankBoard(n: number): number[] {
    const b: number[] = [];
    for (let i = 0; i < n * n; i++) { b.push(0); }
    return b;
  }

  /** 该行所有列上已放的皇后里，若在 (row,col) 放皇后会冲突，返回攻击者的格号；否则返回 -1 */
  private attackerAt(board: number[], row: number, col: number, n: number): number {
    for (let rr = 0; rr < n; rr++) {
      for (let cc = 0; cc < n; cc++) {
        if (board[rr * n + cc] === 1) {
          if (rr === row || cc === col || Math.abs(rr - row) === Math.abs(cc - col)) {
            return rr * n + cc;
          }
        }
      }
    }
    return -1;
  }

  private safeAt(board: number[], row: number, col: number, n: number): boolean {
    return this.attackerAt(board, row, col, n) < 0;
  }

  /** 列排列是否构成合法 N 皇后解（每行一列；列/斜线不冲突） */
  private validCols(cols: number[], n: number): boolean {
    if (cols.length !== n) { return false; }
    for (let r = 0; r < n; r++) {
      if (cols[r] < 0 || cols[r] >= n) { return false; }
      for (let rr = r + 1; rr < n; rr++) {
        if (cols[r] === cols[rr] || Math.abs(cols[r] - cols[rr]) === Math.abs(r - rr)) { return false; }
      }
    }
    return true;
  }

  /** 空盘 N 皇后的解总数（独立计数回溯，用于自测对表） */
  private countSolutions(n: number): number {
    let count: number = 0;
    const cols: number[] = [];
    for (let i = 0; i < n; i++) { cols.push(-1); }
    const dfs = (r: number): void => {
      if (r === n) { count++; return; }
      for (let c = 0; c < n; c++) {
        let ok: boolean = true;
        for (let rr = 0; rr < r; rr++) {
          if (cols[rr] === c || Math.abs(cols[rr] - c) === (r - rr)) { ok = false; break; }
        }
        if (ok) {
          cols[r] = c;
          dfs(r + 1);
          cols[r] = -1;
        }
      }
    };
    dfs(0);
    return count;
  }

  /**
   * 以 fixedBoard 上的皇后为固定条件，找一组能放满 N 行的解；返回每行皇后所在列（长度 N）；无解返回 []。
   * 逐行回溯（列升序），所有已固定皇后在任意行都参与冲突检查。
   */
  private solveFrom(fixedBoard: number[], n: number): number[] {
    const cols: number[] = [];
    for (let i = 0; i < n; i++) { cols.push(-1); }
    let fixedCount: number = 0;
    for (let r = 0; r < n; r++) {
      for (let c = 0; c < n; c++) {
        if (fixedBoard[r * n + c] === 1) {
          if (cols[r] !== -1) { return []; }
          cols[r] = c;
          fixedCount++;
        }
      }
    }
    // 校验固定皇后之间不互相攻击
    for (let r = 0; r < n; r++) {
      for (let rr = r + 1; rr < n; rr++) {
        if (cols[r] !== -1 && cols[rr] !== -1) {
          if (cols[r] === cols[rr] || Math.abs(cols[r] - cols[rr]) === (rr - r)) { return []; }
        }
      }
    }
    const dfs = (r: number): boolean => {
      if (r === n) { return true; }
      if (cols[r] !== -1) { return dfs(r + 1); }
      for (let c = 0; c < n; c++) {
        let ok: boolean = true;
        for (let rr = 0; rr < n; rr++) {
          if (rr !== r && cols[rr] !== -1) {
            if (cols[rr] === c || Math.abs(cols[rr] - c) === Math.abs(rr - r)) { ok = false; break; }
          }
        }
        if (ok) {
          cols[r] = c;
          if (dfs(r + 1)) { return true; }
          cols[r] = -1;
        }
      }
      return false;
    };
    const ok: boolean = dfs(0);
    return ok ? cols : [];
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.diff = GameDiff.of('n_queens');
    this.n = this.boardOf(this.diff);
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.queens = this.blankBoard(this.n);
    this.placed = 0;
    this.hintCell = -1;
    this.over = false;
    this.msg = TG('N 皇后：在 N×N 棋盘放 N 位皇后，使它们互不同行、同列、同斜线。点空格放皇后，点皇后拿走；放满 N 位即通关。提示会用回溯给出下一步。');
    this.tickN++;
  }

  private cellLabel(i: number): string {
    if (this.queens[i] === 1) { return '♛'; }
    return this.labelOf(i, this.n);
  }

  private cellBg(i: number): string {
    if (this.queens[i] === 1) { return Palette.violet; }
    if (i === this.hintCell && this.queens[i] !== 1) { return Palette.amber; }
    return this.theme.surfaceAlt;
  }

  private cellFg(i: number): string {
    if (this.queens[i] === 1) { return '#FFFFFF'; }
    if (i === this.hintCell) { return '#FFFFFF'; }
    return this.theme.ink;
  }

  private tapCell(i: number): void {
    if (this.over) { return; }
    const n: number = this.n;
    const row: number = Math.floor(i / n);
    const col: number = i % n;
    const lbl: string = this.labelOf(i, n);
    const board: number[] = this.queens.slice();
    if (board[i] === 1) {
      Haptics.tap();
      board[i] = 0;
      this.queens = board;
      this.placed -= 1;
      this.hintCell = -1;
      this.msg = TG('拿走了') + ' ' + lbl + ' ' + TG('的皇后。');
      this.tickN++;
      console.info('QUEEN_REMOVE cell=' + lbl + ' placed=' + String(this.placed) + ' diff=' + String(this.diff));
      return;
    }
    const atk: number = this.attackerAt(board, row, col, n);
    if (atk >= 0) {
      this.msg = TG('不能放在') + ' ' + lbl + TG('：会与') + ' ' + this.labelOf(atk, n) + ' ' + TG('的皇后互相攻击（同行、同列或同斜线）。');
      this.tickN++;
      console.info('QUEEN_REJECT cell=' + lbl + ' by=' + this.labelOf(atk, n) + ' placed=' + String(this.placed));
      return;
    }
    Haptics.tap();
    board[i] = 1;
    this.queens = board;
    this.placed += 1;
    this.hintCell = -1;
    this.msg = TG('放好了！继续找不让皇后互相攻击的位置。');
    this.tickN++;
    console.info('QUEEN_PLACE cell=' + lbl + ' placed=' + String(this.placed) + ' total=' + String(n) + ' diff=' + String(this.diff));
    if (this.placed === n) {
      this.finish(true);
    }
  }

  private hint(): void {
    if (this.over) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      console.info('QUEEN_HINT diff=' + String(this.diff) + ' placed=' + String(this.placed) + ' result=exhausted hintsLeft=0');
      return;
    }
    const sol: number[] = this.solveFrom(this.queens, this.n);
    if (sol.length === 0) {
      this.msg = TG('提示：从当前摆法已经无法排满全部皇后，请拿走几位再试试（不扣提示次数）。');
      this.tickN++;
      console.info('QUEEN_HINT diff=' + String(this.diff) + ' placed=' + String(this.placed) + ' result=none hintsLeft=' + String(this.hintsLeft));
      return;
    }
    let hr: number = -1;
    for (let r = 0; r < this.n; r++) {
      if (this.queens[r * this.n + sol[r]] !== 1) { hr = r; break; }
    }
    if (hr < 0) { this.finish(true); return; }
    Haptics.tap();
    this.hintsLeft -= 1;
    this.hintCell = hr * this.n + sol[hr];
    this.msg = TG('提示：第') + ' ' + String(hr + 1) + ' ' + TG('行放') + ' ' + this.labelOf(this.hintCell, this.n) + TG('（不与已放皇后冲突，且之后能补满全部') + ' ' + String(this.n) + ' ' + TG('行）。');
    this.tickN++;
    console.info('QUEEN_HINT diff=' + String(this.diff) + ' placed=' + String(this.placed) + ' row=' + String(hr + 1) + ' col=' + String(sol[hr]) + ' cell=' + this.labelOf(this.hintCell, this.n) + ' hintsLeft=' + String(this.hintsLeft));
  }

  private finish(solved: boolean): void {
    if (!solved) { return; }
    this.over = true;
    this.hintCell = -1;
    this.msg = TG('太棒了！') + ' ' + String(this.n) + ' ' + TG('位皇后全部就位，互不攻击！');
    this.tickN++;
    if (this.testing) { return; }
    const score: number = this.scoreOf(this.placed);
    console.info('QUEENEND solved=true placed=' + String(this.placed) + ' total=' + String(this.n) + ' score=' + String(score) + ' diff=' + String(this.diff));
    LanRace.noteDone();
    const res: GameResult = { gameId: 'n_queens', solved: true, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  // ───────── 自测 ─────────

  private withQueen(board: number[], n: number, row: number, col: number): number[] {
    const b: number[] = board.slice();
    b[row * n + col] = 1;
    return b;
  }

  private runSelfTest(): void {
    this.testing = true;
    // t1 三档 N / 提示次数
    const t1: boolean = this.boardOf(0) === 4 && this.boardOf(1) === 6 && this.boardOf(2) === 8
      && this.hintsOf(0) === 5 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1;
    // t2 坐标标签
    const t2: boolean = this.labelOf(0, 4) === 'A1' && this.labelOf(3, 4) === 'D1' && this.labelOf(4, 4) === 'A2' && this.labelOf(15, 4) === 'D4'
      && this.labelOf(0, 8) === 'A1' && this.labelOf(7, 8) === 'H1' && this.labelOf(9, 8) === 'B2' && this.labelOf(63, 8) === 'H8'
      && this.labelOf(1, 6) === 'B1' && this.labelOf(23, 6) === 'F4' && this.labelOf(21, 6) === 'D4';
    // t3 攻击检测：4×4 已放 B1（row0,col1）→ A1 同行、B2 同列、C2/A2 斜线均不安全；A3/D4/C3 安全
    const b4: number[] = this.withQueen(this.blankBoard(4), 4, 0, 1);
    const atkC1: number = this.attackerAt(b4, 0, 0, 4);
    const atkB2: number = this.attackerAt(b4, 1, 1, 4);
    const atkC2: number = this.attackerAt(b4, 1, 2, 4);
    const atkA2: number = this.attackerAt(b4, 1, 0, 4);
    const t3: boolean = atkC1 === 1 && atkB2 === 1 && atkC2 === 1 && atkA2 === 1
      && this.safeAt(b4, 2, 0, 4) && this.safeAt(b4, 3, 3, 4) && this.safeAt(b4, 2, 2, 4)
      && this.safeAt(this.blankBoard(4), 0, 0, 4) && !this.safeAt(b4, 0, 1, 4);
    // t4 空盘解数对表：4→2、5→10、6→4、7→40、8→92
    const t4: boolean = this.countSolutions(4) === 2 && this.countSolutions(5) === 10 && this.countSolutions(6) === 4
      && this.countSolutions(7) === 40 && this.countSolutions(8) === 92;
    // t5 空盘首解（列升序回溯）：4→[1,3,0,2]、6→[1,3,5,0,2,4]、8→[0,4,7,5,2,6,1,3]；并合法
    const s4: number[] = this.solveFrom(this.blankBoard(4), 4);
    const s6: number[] = this.solveFrom(this.blankBoard(6), 6);
    const s8: number[] = this.solveFrom(this.blankBoard(8), 8);
    const t5: boolean = s4.length === 4 && s4[0] === 1 && s4[1] === 3 && s4[2] === 0 && s4[3] === 2 && this.validCols(s4, 4)
      && s6.length === 6 && s6[0] === 1 && s6[1] === 3 && s6[2] === 5 && s6[3] === 0 && s6[4] === 2 && s6[5] === 4 && this.validCols(s6, 6)
      && s8.length === 8 && s8[0] === 0 && s8[1] === 4 && s8[2] === 7 && s8[3] === 5 && s8[4] === 2 && s8[5] === 6 && s8[6] === 1 && s8[7] === 3 && this.validCols(s8, 8);
    // t6 死局与可解固定：A1 在 4×4/6×6 均无解；B1 在 4×4/6×6 可解
    const fA4: number[] = this.solveFrom(this.withQueen(this.blankBoard(4), 4, 0, 0), 4);
    const fB4: number[] = this.solveFrom(b4, 4);
    const fA6: number[] = this.solveFrom(this.withQueen(this.blankBoard(6), 6, 0, 0), 6);
    const b6B1: number[] = this.withQueen(this.blankBoard(6), 6, 0, 1);
    const fB6: number[] = this.solveFrom(b6B1, 6);
    const t6: boolean = fA4.length === 0 && fA6.length === 0 && fB4.length === 4 && fB4[0] === 1 && this.validCols(fB4, 4)
      && fB6.length === 6 && fB6[0] === 1 && this.validCols(fB6, 6);
    // t7 计分与通关边界
    const t7: boolean = this.scoreOf(0) === 0 && this.scoreOf(3) === 9 && this.scoreOf(4) === 16 && this.scoreOf(5) === 25
      && this.scoreOf(6) === 36 && this.scoreOf(7) === 49 && this.scoreOf(8) === 64
      && this.isSolved(4, 0) && !this.isSolved(3, 0) && this.isSolved(6, 1) && !this.isSolved(5, 1) && this.isSolved(8, 2) && !this.isSolved(7, 2)
      && !this.isSolved(4, 1) && !this.isSolved(6, 2);
    // t8 部分固定后提示：6×6 已放 B1 与 D2 → 仍有解且第 3 行（下标 2）应放 F3（列 5）；8×8 空盘第 1 行提示 A1（列 0）
    const b6two: number[] = this.withQueen(b6B1, 6, 1, 3);
    const s6two: number[] = this.solveFrom(b6two, 6);
    const s8h: number[] = this.solveFrom(this.blankBoard(8), 8);
    let nextRow: number = -1;
    for (let r = 0; r < 6; r++) {
      if (b6two[r * 6 + (s6two.length === 6 ? s6two[r] : 0)] !== 1) { nextRow = r; break; }
    }
    const t8: boolean = s6two.length === 6 && this.validCols(s6two, 6) && s6two[0] === 1 && s6two[1] === 3 && s6two[2] === 5 && nextRow === 2
      && s8h.length === 8 && s8h[0] === 0 && this.labelOf(2 * 6 + 5, 6) === 'F3';
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('QUEENTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('N 皇后')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('已放') + ' ' + String(this.placed) + ' / ' + String(this.n)).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text('♛ ' + TG('提示') + ' ' + String(this.hintsLeft) + ' / ' + String(this.hintsMax)).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).layoutWeight(1)
        Text(String(this.n) + ' × ' + String(this.n)).fontSize(FontSize.sm).fontColor(Palette.emerald)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      Column({ space: Space.xxs }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: Space.xxs }) {
            ForEach(this.colIdx(), (c: number) => {
              Button(this.cellLabel(r * this.n + c)).fontSize(this.n === 4 ? 22 : (this.n === 6 ? 17 : 14)).fontWeight(FontWeight.Bold)
                .backgroundColor(this.cellBg(r * this.n + c)).fontColor(this.cellFg(r * this.n + c))
                .height(this.n === 4 ? 68 : (this.n === 6 ? 56 : 44)).layoutWeight(1).padding({ left: 0, right: 0 })
                .enabled(!this.over)
                .onClick(() => { this.tapCell(r * this.n + c); })
            }, (c: number) => 'qcell' + String(r) + '_' + String(c) + '_' + String(this.n))
          }
          .width('100%')
        }, (r: number) => 'qrow' + String(r))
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

      Text(TG('规则：N 位皇后互不攻击；放满 N 位通关。简单 4×4 提示 5 次；普通 6×6 提示 2 次；困难 8×8 提示 1 次。'))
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
