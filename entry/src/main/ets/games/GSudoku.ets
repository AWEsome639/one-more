/**
 * 数独 —— 9×9，每行/每列/每宫都是 1..9
 *
 * 玩法：
 *   · 内置 3 道**完整解**做底（写死在文件里），开局随机选一道、随机挖掉 40 格
 *   · 挖空时用「唯一解校验」（回溯 + MRV 启发 + 节点预算）保证题目**有且只有一个答案**
 *   · 点格子选中 → 点下方数字填入；再点同一个数字 = 擦掉
 * 判据：81 格填满且每行每列每宫都是 1..9 ⇒ 通关
 *
 * 契约：@Prop theme / @Prop @Watch('onRestart') restartToken / onFinish(r)
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { DemoBar } from '../components/DemoBar';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
// ★★★ 2026-10-23 路线 B：难度不再只看挖空数，用模型预测「真实难度」
import { SudokuDifficulty } from '../ai/SudokuDifficulty';
// ★★★ 2026-10-23 第二期：通用提示层
import { Hint, HintResult } from '../ai/Hint';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits, Sec } from '../core/I18n';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const SIDE: number = 9;
const BOX: number = 3;
const CELLS: number = SIDE * SIDE;      // 81
const BLANKS: number = 40;              // 挖空 40 格左右
const SOLVER_BUDGET: number = 4000;     // 单次"数解"的节点预算
const DIG_BUDGET: number = 120000;      // 整局挖空的总节点预算
const TICK_MS: number = 1000;

const IDX9: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 8];
const IDX3: number[] = [0, 1, 2];
const DIGITS: number[] = [1, 2, 3, 4, 5, 6, 7, 8, 9];

// RC703：可解释提示的纯推理层（不读组件状态、不改盘面/计时/失误/答案，只读当前公开 givens）。
const SD_HINT_NONE: number = 0;
const SD_HINT_NAKED: number = 1;
const SD_HINT_ROW: number = 2;
const SD_HINT_COL: number = 3;
const SD_HINT_BOX: number = 4;
const SD_HINT_GUESS: number = 5;

interface SudokuHint {
  kind: number;
  cell: number;
  value: number;
  /** 隐性唯一所在的行/列/宫（1..9）；裸单与兜底猜测为 0。 */
  unit: number;
}

/** 第 i 格的候选位掩码：bit d=1 表示按当前盘面该行/列/宫尚未排除数字 d。 */
function sudokuCandidateMask(g: number[], i: number): number {
  const r: number = Math.floor(i / SIDE);
  const c: number = i % SIDE;
  let used: number = 0;
  for (let k = 0; k < SIDE; k++) {
    const a: number = g[r * SIDE + k];
    if (a > 0) {
      used = used | (1 << a);
    }
    const b: number = g[k * SIDE + c];
    if (b > 0) {
      used = used | (1 << b);
    }
  }
  const br: number = Math.floor(r / BOX) * BOX;
  const bc: number = Math.floor(c / BOX) * BOX;
  for (let dr = 0; dr < BOX; dr++) {
    for (let dc = 0; dc < BOX; dc++) {
      const v: number = g[(br + dr) * SIDE + (bc + dc)];
      if (v > 0) {
        used = used | (1 << v);
      }
    }
  }
  let mask: number = 0;
  for (let d = 1; d <= SIDE; d++) {
    if ((used & (1 << d)) === 0) {
      mask = mask | (1 << d);
    }
  }
  return mask;
}

function sudokuOnlyDigit(mask: number): number {
  for (let d = 1; d <= SIDE; d++) {
    if ((mask & (1 << d)) !== 0) {
      return d;
    }
  }
  return 0;
}

/**
 * RC703：只做玩家也能手工验证的两级逻辑——裸单（这一格只剩一个候选）与隐性唯一
 * （某数字在一行/列/宫里只剩一个可放格）。顺序固定：全盘裸单 → 行 → 列 → 宫。
 * 找不到时返回 NONE，由 computeHint 明确标记“只能猜”的兜底，不把猜测伪装成逻辑。
 */
function sudokuFindLogicalHint(g: number[]): SudokuHint {
  // ① 裸单：其它数字都会被同行/同列/同宫已出现的数字撞掉。
  for (let i = 0; i < CELLS; i++) {
    if (g[i] !== 0) {
      continue;
    }
    const mask: number = sudokuCandidateMask(g, i);
    if (mask !== 0 && (mask & (mask - 1)) === 0) {
      return { kind: SD_HINT_NAKED, cell: i, value: sudokuOnlyDigit(mask), unit: 0 };
    }
  }
  // ② 隐性唯一·行：该行还没出现的某个数字，全行只有这一个空格能放它。
  for (let r = 0; r < SIDE; r++) {
    for (let d = 1; d <= SIDE; d++) {
      let present: boolean = false;
      for (let c = 0; c < SIDE; c++) {
        if (g[r * SIDE + c] === d) {
          present = true;
        }
      }
      if (present) {
        continue;
      }
      let only: number = -1;
      let count: number = 0;
      for (let c = 0; c < SIDE; c++) {
        const i: number = r * SIDE + c;
        if (g[i] === 0 && (sudokuCandidateMask(g, i) & (1 << d)) !== 0) {
          only = i;
          count++;
        }
      }
      if (count === 1) {
        return { kind: SD_HINT_ROW, cell: only, value: d, unit: r + 1 };
      }
    }
  }
  // ③ 隐性唯一·列。
  for (let c = 0; c < SIDE; c++) {
    for (let d = 1; d <= SIDE; d++) {
      let present: boolean = false;
      for (let r = 0; r < SIDE; r++) {
        if (g[r * SIDE + c] === d) {
          present = true;
        }
      }
      if (present) {
        continue;
      }
      let only: number = -1;
      let count: number = 0;
      for (let r = 0; r < SIDE; r++) {
        const i: number = r * SIDE + c;
        if (g[i] === 0 && (sudokuCandidateMask(g, i) & (1 << d)) !== 0) {
          only = i;
          count++;
        }
      }
      if (count === 1) {
        return { kind: SD_HINT_COL, cell: only, value: d, unit: c + 1 };
      }
    }
  }
  // ④ 隐性唯一·宫（按从左到右、从上到下编号 1..9）。
  for (let b = 0; b < SIDE; b++) {
    const br: number = Math.floor(b / BOX) * BOX;
    const bc: number = (b % BOX) * BOX;
    for (let d = 1; d <= SIDE; d++) {
      let present: boolean = false;
      for (let dr = 0; dr < BOX; dr++) {
        for (let dc = 0; dc < BOX; dc++) {
          if (g[(br + dr) * SIDE + (bc + dc)] === d) {
            present = true;
          }
        }
      }
      if (present) {
        continue;
      }
      let only: number = -1;
      let count: number = 0;
      for (let dr = 0; dr < BOX; dr++) {
        for (let dc = 0; dc < BOX; dc++) {
          const i: number = (br + dr) * SIDE + (bc + dc);
          if (g[i] === 0 && (sudokuCandidateMask(g, i) & (1 << d)) !== 0) {
            only = i;
            count++;
          }
        }
      }
      if (count === 1) {
        return { kind: SD_HINT_BOX, cell: only, value: d, unit: b + 1 };
      }
    }
  }
  return { kind: SD_HINT_NONE, cell: -1, value: 0, unit: 0 };
}

/** 提示兜底用的 MRV 回溯：只在传入副本上填出第一个完整解；不参与判定/计分/失误。 */
function sudokuFillFirst(g: number[]): boolean {
  let best: number = -1;
  let bestCnt: number = 10;
  for (let i = 0; i < CELLS; i++) {
    if (g[i] !== 0) {
      continue;
    }
    const mask: number = sudokuCandidateMask(g, i);
    let cnt: number = 0;
    for (let k = 1; k <= SIDE; k++) {
      if ((mask & (1 << k)) !== 0) {
        cnt++;
      }
    }
    if (cnt === 0) {
      return false;
    }
    if (cnt < bestCnt) {
      bestCnt = cnt;
      best = i;
      if (cnt === 1) {
        break;
      }
    }
  }
  if (best < 0) {
    return true;
  }
  const mask: number = sudokuCandidateMask(g, best);
  for (let k = 1; k <= SIDE; k++) {
    if ((mask & (1 << k)) !== 0) {
      g[best] = k;
      if (sudokuFillFirst(g)) {
        return true;
      }
      g[best] = 0;
    }
  }
  return false;
}

/** 棋盘配色（棋盘专属，浅/深两套） */
const PEER_LIGHT: string = '#EAF0F8';
const PEER_DARK: string = '#141A22';
const SAME_TINT: string = '#2E0EA5E9';
const BAD_TINT: string = '#40F43F5E';
const BOARD_LIGHT: string = '#C9D4E8';
const BOARD_DARK: string = '#0E1116';
const GIVEN_TINT_LIGHT: string = '#E7EDF7';
const GIVEN_TINT_DARK: string = '#1A1A1A';

/**
 * 3 道完整解（自己构造：先取基础拉丁方 (r*3 + r/3 + c) % 9 + 1，再做数字置换）。
 * 每一道都满足"每行/每列/每宫 1..9 各一次"。
 */
const SOLUTIONS: number[][] = [
  [
    7, 8, 2, 5, 3, 1, 9, 4, 6,
    5, 3, 1, 9, 4, 6, 7, 8, 2,
    9, 4, 6, 7, 8, 2, 5, 3, 1,
    8, 2, 5, 3, 1, 9, 4, 6, 7,
    3, 1, 9, 4, 6, 7, 8, 2, 5,
    4, 6, 7, 8, 2, 5, 3, 1, 9,
    2, 5, 3, 1, 9, 4, 6, 7, 8,
    1, 9, 4, 6, 7, 8, 2, 5, 3,
    6, 7, 8, 2, 5, 3, 1, 9, 4
  ],
  [
    3, 1, 8, 4, 7, 2, 9, 5, 6,
    4, 7, 2, 9, 5, 6, 3, 1, 8,
    9, 5, 6, 3, 1, 8, 4, 7, 2,
    1, 8, 4, 7, 2, 9, 5, 6, 3,
    7, 2, 9, 5, 6, 3, 1, 8, 4,
    5, 6, 3, 1, 8, 4, 7, 2, 9,
    8, 4, 7, 2, 9, 5, 6, 3, 1,
    2, 9, 5, 6, 3, 1, 8, 4, 7,
    6, 3, 1, 8, 4, 7, 2, 9, 5
  ],
  [
    7, 6, 1, 2, 8, 4, 3, 5, 9,
    2, 8, 4, 3, 5, 9, 7, 6, 1,
    3, 5, 9, 7, 6, 1, 2, 8, 4,
    6, 1, 2, 8, 4, 3, 5, 9, 7,
    8, 4, 3, 5, 9, 7, 6, 1, 2,
    5, 9, 7, 6, 1, 2, 8, 4, 3,
    1, 2, 8, 4, 3, 5, 9, 7, 6,
    4, 3, 5, 9, 7, 6, 1, 2, 8,
    9, 7, 6, 1, 2, 8, 4, 3, 5
  ]
];

@Component
export struct GSudoku {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：挖空多少格（简单 28 格更好解 / 普通 40 / 困难 52 更难）
  //   BLANKS 是模块常量 ⇒ 必须用运行时的 this.blanksTotal
  private blanksTotal: number = GameDiff.sizeNow(BLANKS);
  onFinish: (r: GameResult) => void = () => {};

  @State private values: number[] = [];       // 当前盘面（0 = 空）
  @State private given: boolean[] = [];       // 是否为题目给定的格子
  @State private sel: number = -1;            // 选中的格子
  @State private mistakes: number = 0;        // 填错次数
  @State private filled: number = 0;          // 已填格数
  @State private seconds: number = 0;
  @State private done: boolean = false;
  @State private holes: number = 0;
  /** ★ 第二期：提示高亮的格子（-1 = 没有提示） */
  @State private hintCell: number = -1;
  /** 提示要填的数字（0 = 无） */
  @State private hintValue: number = 0;
  /** ★ 第二期：提示说了什么（空 = 没提示） */
  @State private hintMsg: string = '';
  /** 代打计时器（-1 = 未运行）。★ 必须是 @State，否则按钮文字不会变「停代打」 */
  /** ★ 第 1161 轮：焦点框自绘用的当前聚焦元素 id
   *   （`.focusBox()` 从不渲染 ⇒ 改用 `.outline()` 自己画）*/
  @State private tvFocus: string = '';
  @State private autoId: number = -1;
  /** 演示动画（项目 C）：-1 = 未运行 */
  @State private demoId: number = -1;
  @State private demoLeft: number = 0;
  // ★ 2026-11-01 演示三拍（共用组件 DemoBar 承载展示）
  @State private demoMsg: string = '';
  @State private demoPhase: number = 0;
  @State private demoRound: number = 0;
  private demoHintText: string = '';   // 演示第 1 轮算出的提示，后续复用
  /** ★ 路线 B：模型预测的本局难度（-1 = 模型不可用） */
  private aiDifficulty: number = -1;
  @State private label: string = '';          // 用的第几道底

  private answer: number[] = [];              // 本局完整解（判失误用）
  private nodes: number = 0;                  // 求解器节点计数
  private startAt: number = 0;
  private timer: number = -1;
  private finished: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    this.runWhyTest();    // RC703：只读固定盘面自测（不改本局 values/answer/计时）
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GSudoku')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  /** 宿主点了「换一局」 */
  onRestart(): void {
    this.blanksTotal = GameDiff.sizeNow(BLANKS);
    this.reset();
  }

  aboutToDisappear(): void {
    this.stopTimer();
  }

  // ────────────────────────── 生命周期 / 计时 ──────────────────────────


  /**
   * ★★★ 2026-10-23 第二期；RC703 可解释提示升级。
   *
   * 顺序：①裸单（这一格只剩一个候选，其它数字都撞）→②行隐性唯一 →③列隐性唯一
   *      →④宫隐性唯一；全部只用当前盘面可复算的候选。
   * 只有四级逻辑都推不出时才回溯求一个完整解，并且明确告诉玩家“纯靠线索推不出来，只能猜”。
   * 不代填、不改盘面/答案/失误/计时；为什么文字由 whySudoku 统一生成并显示在状态行。
   */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    const logic: SudokuHint = sudokuFindLogicalHint(this.values);
    if (logic.kind !== SD_HINT_NONE) {
      this.hintValue = logic.value;
      const why: string = this.whySudoku(logic);
      return Hint.make([logic.cell], why, why, t0);
    }
    // 兜底：没有可解释的纯逻辑步，明确标注为猜测，绝不把解出来的数伪装成“这一格只能是”。
    const g: number[] = this.values.slice();
    if (sudokuFillFirst(g)) {
      for (let i = 0; i < CELLS; i++) {
        if (this.values[i] === 0 && g[i] !== 0) {
          this.hintValue = g[i];
          const guess: SudokuHint = { kind: SD_HINT_GUESS, cell: i, value: g[i], unit: 0 };
          const why: string = this.whySudoku(guess);
          return Hint.make([i], why, why, t0);
        }
      }
    }
    this.hintValue = 0;
    return Hint.none('none');
  }

  /** 回溯填满（返回是否成功）。只用于提示，不影响玩家棋盘。 */
  private fillSolved(g: number[]): boolean {
    return sudokuFillFirst(g);
  }

  /**
   * RC703：玩家可见的“为什么”。不是 AI 落子标签：每一句都来自刚才在公开盘面上找到的
   * 具体推理（裸单坐标/数字，或某行/列/宫唯一可放数字），兜底猜测明确承认没有逻辑步。
   */
  private whySudoku(h: SudokuHint): string {
    if (h.kind === SD_HINT_NAKED) {
      return TG2('第 {0} 行第 {1} 列只能填 {2} —— 其它数字都会撞',
        Math.floor(h.cell / SIDE) + 1, (h.cell % SIDE) + 1, h.value);
    }
    if (h.kind === SD_HINT_ROW) {
      return TG2('第 {0} 行只有这一格能放 {1}', h.unit, h.value);
    }
    if (h.kind === SD_HINT_COL) {
      return TG2('第 {0} 列只有这一格能放 {1}', h.unit, h.value);
    }
    if (h.kind === SD_HINT_BOX) {
      return TG2('第 {0} 宫只有这一格能放 {1}', h.unit, h.value);
    }
    if (h.kind === SD_HINT_GUESS) {
      return TG2('试试在这里填 {0}', h.value) + ' · ' + TG('这一步纯靠线索推不出来，只能猜一格了');
    }
    return '';
  }

  /** RC703：只读规则自测（固定盘面、不碰本局状态）。可由日志 SUDOKUWHYTEST 复算。 */
  private runWhyTest(): void {
    const t0: number = Date.now();
    const one: number[] = SOLUTIONS[0].slice();
    one[0] = 0;
    const naked: SudokuHint = sudokuFindLogicalHint(one);
    const nakedMsg: string = this.whySudoku(naked);
    const t1: boolean = naked.kind === SD_HINT_NAKED && naked.cell === 0 && naked.value === 7 &&
      naked.unit === 0 && nakedMsg === TG2('第 {0} 行第 {1} 列只能填 {2} —— 其它数字都会撞', 1, 1, 7);

    const rowBoard: number[] = '7,8,0,0,3,1,0,0,6,0,3,0,9,0,0,7,0,2,9,4,0,7,0,0,0,0,0,0,0,0,3,0,0,4,6,0,0,0,9,0,0,0,8,2,5,0,0,7,0,2,5,0,0,0,0,0,3,1,9,0,6,7,0,0,0,0,0,0,8,2,0,0,0,0,8,0,5,0,1,0,0'.split(',').map((x: string) => Number(x));
    const row: SudokuHint = sudokuFindLogicalHint(rowBoard);
    const t2: boolean = row.kind === SD_HINT_ROW && row.cell === 36 && row.value === 3 && row.unit === 5 &&
      this.whySudoku(row) === TG2('第 {0} 行只有这一格能放 {1}', 5, 3);

    const colBoard: number[] = '0,8,0,0,3,0,9,0,0,0,0,1,0,4,0,0,0,0,0,0,0,0,0,0,5,0,0,0,0,0,0,1,0,0,6,0,3,0,0,4,0,0,0,0,0,0,6,7,0,0,0,0,0,0,0,5,0,1,0,0,0,0,0,1,9,0,0,0,0,0,0,0,0,0,0,0,0,3,1,0,0'.split(',').map((x: string) => Number(x));
    const col: SudokuHint = sudokuFindLogicalHint(colBoard);
    const t3: boolean = col.kind === SD_HINT_COL && col.cell === 37 && col.value === 1 && col.unit === 2 &&
      this.whySudoku(col) === TG2('第 {0} 列只有这一格能放 {1}', 2, 1);

    const boxBoard: number[] = '0,0,8,0,0,0,0,0,0,0,7,0,9,0,0,0,0,8,0,5,0,0,0,0,0,0,0,0,0,0,0,0,9,5,0,3,0,0,0,0,0,0,1,0,0,0,0,0,1,0,4,0,0,9,0,0,0,0,9,5,6,0,0,0,0,5,0,3,0,0,4,0,6,0,0,0,0,0,0,9,5'.split(',').map((x: string) => Number(x));
    const box: SudokuHint = sudokuFindLogicalHint(boxBoard);
    const t4: boolean = box.kind === SD_HINT_BOX && box.cell === 44 && box.value === 4 && box.unit === 6 &&
      this.whySudoku(box) === TG2('第 {0} 宫只有这一格能放 {1}', 6, 4);

    const empty: number[] = [];
    for (let i = 0; i < CELLS; i++) {
      empty.push(0);
    }
    const noLogic: SudokuHint = sudokuFindLogicalHint(empty);
    const guessBoard: number[] = empty.slice();
    const solved: boolean = sudokuFillFirst(guessBoard);
    let filledOk: boolean = solved;
    for (let i = 0; i < CELLS; i++) {
      if (guessBoard[i] < 1 || guessBoard[i] > SIDE) {
        filledOk = false;
      }
    }
    const guess: SudokuHint = { kind: SD_HINT_GUESS, cell: 0, value: guessBoard[0], unit: 0 };
    const guessMsg: string = filledOk ? this.whySudoku(guess) : '';
    const guessExpected: string = TG2('试试在这里填 {0}', guessBoard[0]) + ' · ' +
      TG('这一步纯靠线索推不出来，只能猜一格了');
    const t5: boolean = noLogic.kind === SD_HINT_NONE && noLogic.cell === -1 && filledOk &&
      guess.kind === SD_HINT_GUESS && guess.cell === 0 && guessBoard[0] >= 1 && guessBoard[0] <= 9 &&
      guessMsg === guessExpected && this.whySudoku(noLogic) === '';
    const ok: boolean = t1 && t2 && t3 && t4 && t5;
    console.info('SUDOKUWHYTEST self=' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) +
      ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' ms=' + String(Date.now() - t0));
  }

  /** 玩家点「提示」 */
  /**
   * ★★ 2026-10-24 第二期：AI 代打（奥森提的想法）
   *
   * 一次只走一步：找出"唯一候选"的格子，选中它、填上正确数字。
   * 找不到唯一候选时，退而用 fillSolved 求完整解，取第一个空格。
   * 返回 false ⇒ 没有下一步了（代打自动停）。
   */
  // ═══════════ 演示动画（项目 C）═══════════
  // ★ 两条退出路径：
  //   ① 演完 6 步（demoFinish）⇒ **必须 reset()**：成绩/记录回到干净开局
  //   ② 玩家碰了（demoStop）  ⇒ **不 reset**：他们那一下就是要开始玩
  // ═══════════ 演示动画 · 三拍（2026-11-01）
  // ★ 旧版 `demoStep()` 一个 tick 直接 `autoStep()`，匀速连发 ⇒ 玩家看不出在演什么。
  // ★ 新版三拍：引导(720) → 执行(280) → 结果(1150)，3 轮 ≈ 6.5 秒。
  // ★ 引导拍的文案用**本游戏自己的 computeHint()** —— 它本来就知道该指哪里。
  // ★ 演示期间按钮置灰（本页 demoId 直传），结束后 reset 回干净开局。
  private demoBeat(): number {
    if (this.demoId < 0) { return -1; }

    if (this.demoPhase === 0) {
      if (this.demoRound >= 3) { this.demoFinish(); return -1; }
      // ★★ 2026-11-01：`computeHint()` 在部分游戏里很贵（数独要回溯求解）。
      //   演示 3 轮各调一次 = 3 次昂贵计算，可能把主线程拖到 ANR
      //   （真机上抓到过一次 THREAD_BLOCK_6S）。
      //   ⇒ **只在第 1 轮算一次**，后续轮次复用同一句；算不出来才退回通用文案。
      if (this.demoRound === 0) {
        const hr: HintResult = this.computeHint();
        this.demoHintText = (hr.ok && hr.zh.length > 0) ? hr.zh : '';
        // ★ 把提示指向的格号交给 hintCell ⇒ 盘面上直接亮出金色描边
        this.hintCell = (hr.ok && hr.cells.length > 0) ? hr.cells[0] : -1;
      }
      if (this.demoHintText.length > 0) {
        this.demoMsg = TG2('看这里：{0}', this.demoHintText);
      } else {
        this.demoMsg = TG2('看清楚：这是第 {0} 步', String(this.demoRound + 1));
      }
      Haptics.tick();
      this.demoPhase = 1;
      return Demo.GUIDE_MS;
    }

    if (this.demoPhase === 1) {
      this.hintCell = -1;               // 描边只在引导拍亮
      const more: boolean = this.autoStep();
      if (!more) { this.demoFinish(); return -1; }
      Haptics.tap();
      this.demoPhase = 2;
      return Demo.ACT_MS;
    }

    this.demoRound = this.demoRound + 1;
    this.demoMsg = this.demoRound >= 3
      ? TG('就是这样玩。碰一下屏幕，换你来')
      : TG('看到了吗？再看一遍');
    this.demoPhase = 0;
    if (this.demoRound >= 3) { this.demoFinish(); }
    return Demo.RESULT_MS;
  }

  private demoFinish(): void {
    this.demoPhase = 0;
    this.demoRound = 0;
    this.demoMsg = '';
    this.hintCell = -1;
    this.demoHintText = '';
    if (this.demoId >= 0) {
      Demo.stop(this.demoId);
      this.demoId = -1;
    }
    this.reset();
  }

  private demoStop(): void {
    this.demoFinish();
  }

  private demoStart(): void {
    if (this.demoId >= 0) { return; }
    this.demoPhase = 0;
    this.demoRound = 0;
    this.demoMsg = TG('看清楚：接下来演示给你看');
    this.demoId = Demo.run((_p: number) => this.demoBeat());
  }

  private autoStep(): boolean {
    if (this.done) {
      return false;
    }
    // ① 唯一候选法：和一键提示同一套逻辑
    for (let i = 0; i < CELLS; i++) {
      if (this.values[i] !== 0) {
        continue;
      }
      const mask: number = this.candMask(this.values, i);
      if (mask !== 0 && (mask & (mask - 1)) === 0) {
        let v: number = 0;
        for (let k = 1; k <= SIDE; k++) {
          if ((mask & (1 << k)) !== 0) {
            v = k;
            break;
          }
        }
        if (v > 0) {
          this.sel = i;
          this.fill(v);
          return !this.done;
        }
      }
    }
    // ② 兜底：求一个完整解，取第一个空格的正确值
    const g: number[] = this.values.slice();
    if (!this.fillSolved(g)) {
      return false;                    // 求不出解就停
    }
    for (let i = 0; i < CELLS; i++) {
      if (this.values[i] === 0 && g[i] > 0) {
        this.sel = i;
        this.fill(g[i]);
        return !this.done;
      }
    }
    return false;
  }

  private askAuto(): void {
    if (LanRace.isRacing()) { return; }   // 联机禁用（奥森硬约束）
    // ★★★ 2026-11-01 真机排查抓到（批量改造的残留）：
    //   这 16 款用的是**自绘按钮行**（不是 HintBar），所以 HintBar 那套 `disabled` 保护没轮到它们。
    //   后果：演示期间按「提示」会在正在变化的棋盘上算 computeHint（结果不可靠）；
    //         按「AI 代打」会**再起一个计时器**，和演示计时器同时改棋盘 ⇒ 局面乱套。
    //   ⇒ 这里让「先停演示，再执行」—— 比禁用更符合直觉（用户想操作就给他操作）。
    if (this.demoId >= 0) { this.demoStop(); }
    Haptics.tap();
    if (this.autoId >= 0) {
      this.stopAuto();
      Hint.toast(TG('已停止代打'));
      return;
    }
    Hint.toast(TG('AI 开始代打…'));
    this.autoId = Hint.autoRun(() => this.autoStep(), () => { this.autoId = -1; });
  }

  private stopAuto(): void {
    if (this.autoId >= 0) {
      Hint.autoStop(this.autoId);
      this.autoId = -1;
    }
  }

  private askHint(): void {
    // ★★★ 2026-11-01 真机排查抓到（批量改造的残留）：
    //   这 16 款用的是**自绘按钮行**（不是 HintBar），所以 HintBar 那套 `disabled` 保护没轮到它们。
    //   后果：演示期间按「提示」会在正在变化的棋盘上算 computeHint（结果不可靠）；
    //         按「AI 代打」会**再起一个计时器**，和演示计时器同时改棋盘 ⇒ 局面乱套。
    //   ⇒ 这里让「先停演示，再执行」—— 比禁用更符合直觉（用户想操作就给他操作）。
    if (this.demoId >= 0) { this.demoStop(); }
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    if (r.ok && r.cells.length > 0) {
      this.hintCell = r.cells[0];
      this.hintMsg = r.zh;
      // RC703：盘中金框由 hintCell 始终可见；状态行优先显示 hintMsg（见 statusText），
      // 即使玩家先选了某个格也不再遮住理由。这里不自动代填、不改 sel/values/answer。
      setTimeout(() => { this.hintCell = -1; this.hintMsg = ''; }, 4000);
      return;
    }
    this.hintCell = -1;
    this.hintValue = 0;
    this.hintMsg = TG('这局暂时想不出提示，再试试别的格');
    setTimeout(() => { this.hintMsg = ''; }, 4000);
  }

  private reset(): void {
    this.stopTimer();
    const pick: number = Math.floor(Math.random() * SOLUTIONS.length);
    const sol: number[] = SOLUTIONS[pick].slice();
    const puzzle: number[] = sol.slice();

    // 随机顺序试挖，挖完仍保证唯一解才真的挖掉
    const order: number[] = [];
    for (let i = 0; i < CELLS; i++) {
      order.push(i);
    }
    for (let i = order.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = order[i];
      order[i] = order[j];
      order[j] = t;
    }
    let blanks: number = 0;
    let budget: number = DIG_BUDGET;
    for (let k = 0; k < order.length; k++) {
      if (blanks >= this.blanksTotal || budget <= 0) {
        break;
      }
      const i: number = order[k];
      const keep: number = puzzle[i];
      puzzle[i] = 0;
      this.nodes = 0;
      const cnt: number = this.countSolutions(puzzle.slice(), 2);
      budget = budget - this.nodes;
      if (cnt === 1) {
        blanks++;
      } else {
        puzzle[i] = keep;      // 会出现多解 ⇒ 这一格留着
      }
    }

    // ★★★ 2026-10-23 路线 B：按【预测难度】补挖
    //   为什么：挖空数 ≠ 难度。实测同样挖 54 格，有的题 15 轮技巧推完、
    //   有的要 28 轮还夹搜索。原来困难档只是"挖 52 格"，运气不好出一局很水的题。
    //   现在：挖完后问模型"这局有多难"，离目标差得远就继续挖（最多多挖 8 格，
    //   且每一步仍然保证唯一解）⇒ 困难档真的难。
    //   模型不可用 ⇒ predict 返回 null ⇒ 完全跳过，行为与原来一致。
    let aiDiff: number = -1;
    try {
      const target: number = SudokuDifficulty.targetFor(GameDiff.now());
      let predicted: number | null = SudokuDifficulty.predict(puzzle);
      if (predicted !== null && predicted < target - 0.08 && budget > 0) {
        const extraCap: number = blanks + 8;
        for (let k = 0; k < order.length && budget > 0; k++) {
          if (blanks >= extraCap) {
            break;
          }
          const i: number = order[k];
          if (puzzle[i] === 0) {
            continue;
          }
          const keep: number = puzzle[i];
          puzzle[i] = 0;
          this.nodes = 0;
          const cnt: number = this.countSolutions(puzzle.slice(), 2);
          budget = budget - this.nodes;
          if (cnt === 1) {
            blanks++;
            const p2: number | null = SudokuDifficulty.predict(puzzle);
            if (p2 !== null && p2 >= target - 0.08) {
              predicted = p2;
              break;
            }
          } else {
            puzzle[i] = keep;
          }
        }
        if (predicted !== null) {
          const finalP: number | null = SudokuDifficulty.predict(puzzle);
          aiDiff = finalP === null ? predicted : finalP;
        }
      } else if (predicted !== null) {
        aiDiff = predicted;
      }
    } catch (e) {
      aiDiff = -1;
    }
    this.aiDifficulty = aiDiff;
    hilog.info(0x0000, 'SudokuDifficulty',
      '本局生成：挖空 %{public}d，模型难度 %{public}s，目标 %{public}s',
      blanks,
      aiDiff < 0 ? TG('不可用') : aiDiff.toFixed(3),
      SudokuDifficulty.targetFor(GameDiff.now()).toFixed(2));

    this.answer = sol;
    this.values = puzzle.slice();
    this.given = puzzle.map((v: number) => v !== 0);
    this.holes = blanks;
    this.label = TG2('底 {0}', (pick + 1));
    this.sel = -1;
    this.mistakes = 0;
    this.filled = 0;
    this.seconds = 0;
    this.done = false;
    this.finished = false;
    this.recount();
    this.startAt = Date.now();
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      if (!this.done && !this.finished) {
        this.seconds = this.seconds + 1;
      }
    }, TICK_MS);
  }

  private stopTimer(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  // ────────────────────────── 求解器（只用来校验唯一解） ──────────────────────────

  /** 第 i 格的候选位掩码：bit d = 1 表示数字 d 可填 */
  private candMask(g: number[], i: number): number {
    return sudokuCandidateMask(g, i);
  }

  /** 数解的个数（数到 cap 就收工）；超预算按"不唯一"处理，宁可少挖一格 */
  private countSolutions(g: number[], cap: number): number {
    this.nodes = this.nodes + 1;
    if (this.nodes > SOLVER_BUDGET) {
      return cap;
    }
    // MRV：挑候选最少的空格
    let best: number = -1;
    let bestMask: number = 0;
    let bestCnt: number = SIDE + 1;
    for (let i = 0; i < CELLS; i++) {
      if (g[i] !== 0) {
        continue;
      }
      const m: number = this.candMask(g, i);
      let cnt: number = 0;
      for (let d = 1; d <= SIDE; d++) {
        if ((m & (1 << d)) !== 0) {
          cnt++;
        }
      }
      if (cnt === 0) {
        return 0;                 // 这个分支死了
      }
      if (cnt < bestCnt) {
        bestCnt = cnt;
        best = i;
        bestMask = m;
        if (cnt === 1) {
          break;
        }
      }
    }
    if (best < 0) {
      return 1;                   // 盘面已满 ⇒ 找到一个解
    }
    let total: number = 0;
    for (let d = 1; d <= SIDE; d++) {
      if ((bestMask & (1 << d)) === 0) {
        continue;
      }
      g[best] = d;
      total = total + this.countSolutions(g, cap - total);
      g[best] = 0;
      if (total >= cap) {
        return total;
      }
    }
    return total;
  }

  // ────────────────────────── 玩法 ──────────────────────────

  private valueAt(i: number): number {
    if (i >= 0 && i < this.values.length) {
      return this.values[i];
    }
    return 0;
  }

  private givenAt(i: number): boolean {
    if (i >= 0 && i < this.given.length) {
      return this.given[i];
    }
    return false;
  }

  private recount(): void {
    let n: number = 0;
    for (let i = 0; i < this.values.length; i++) {
      if (this.values[i] !== 0) {
        n++;
      }
    }
    this.filled = n;
  }

  private fill(d: number): void {
    if (this.done || this.finished || this.sel < 0) {
      return;
    }
    if (this.givenAt(this.sel)) {
      return;
    }
    const vs: number[] = this.values.slice();
    if (vs[this.sel] === d) {
      vs[this.sel] = 0;                    // 再点一次同一个数字 = 擦掉
    } else {
      vs[this.sel] = d;
      if (d !== this.answer[this.sel]) {
        this.mistakes = this.mistakes + 1;
      }
    }
    this.values = vs;
    this.recount();
    if (this.filled === CELLS && this.isValid(vs)) {
      this.done = true;
      this.finish(true);
    }
  }

  private erase(): void {
    if (this.done || this.finished || this.sel < 0 || this.givenAt(this.sel)) {
      return;
    }
    const vs: number[] = this.values.slice();
    vs[this.sel] = 0;
    this.values = vs;
    this.recount();
  }

  /** 填满后校验：每行/每列/每宫都必须是 1..9 */
  private isValid(g: number[]): boolean {
    for (let r = 0; r < SIDE; r++) {
      let m: number = 0;
      for (let c = 0; c < SIDE; c++) {
        const v: number = g[r * SIDE + c];
        if (v < 1 || v > SIDE || (m & (1 << v)) !== 0) {
          return false;
        }
        m = m | (1 << v);
      }
    }
    for (let c = 0; c < SIDE; c++) {
      let mc: number = 0;
      for (let r = 0; r < SIDE; r++) {
        const v: number = g[r * SIDE + c];
        if (v < 1 || v > SIDE || (mc & (1 << v)) !== 0) {
          return false;
        }
        mc = mc | (1 << v);
      }
    }
    for (let b = 0; b < SIDE; b++) {
      let mb: number = 0;
      const r0: number = Math.floor(b / BOX) * BOX;
      const c0: number = (b % BOX) * BOX;
      for (let dr = 0; dr < BOX; dr++) {
        for (let dc = 0; dc < BOX; dc++) {
          const v: number = g[(r0 + dr) * SIDE + (c0 + dc)];
          if (v < 1 || v > SIDE || (mb & (1 << v)) !== 0) {
            return false;
          }
          mb = mb | (1 << v);
        }
      }
    }
    return true;
  }

  /** 与同行/同列/同宫里的其它格子撞了同一个数字 */
  private isConflict(i: number): boolean {
    const v: number = this.valueAt(i);
    if (v === 0) {
      return false;
    }
    const r: number = Math.floor(i / SIDE);
    const c: number = i % SIDE;
    for (let k = 0; k < SIDE; k++) {
      const a: number = r * SIDE + k;
      if (a !== i && this.valueAt(a) === v) {
        return true;
      }
      const b: number = k * SIDE + c;
      if (b !== i && this.valueAt(b) === v) {
        return true;
      }
    }
    const br: number = Math.floor(r / BOX) * BOX;
    const bc: number = Math.floor(c / BOX) * BOX;
    for (let dr = 0; dr < BOX; dr++) {
      for (let dc = 0; dc < BOX; dc++) {
        const k: number = (br + dr) * SIDE + (bc + dc);
        if (k !== i && this.valueAt(k) === v) {
          return true;
        }
      }
    }
    return false;
  }

  /** 与选中格同行/同列/同宫 */
  private isPeer(i: number): boolean {
    if (this.sel < 0 || i === this.sel) {
      return false;
    }
    const r: number = Math.floor(i / SIDE);
    const c: number = i % SIDE;
    const sr: number = Math.floor(this.sel / SIDE);
    const sc: number = this.sel % SIDE;
    if (r === sr || c === sc) {
      return true;
    }
    return Math.floor(r / BOX) === Math.floor(sr / BOX) && Math.floor(c / BOX) === Math.floor(sc / BOX);
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    this.stopTimer();
    const usedMs: number = Date.now() - this.startAt;
    const usedSec: number = Math.floor(usedMs / TICK_MS);
    const r: GameResult = {
      gameId: 'sudoku',
      solved: solved,
      score: solved ? Math.max(200, 1500 - this.mistakes * 60 - usedSec * 3) : 0,
      durationMs: usedMs,
      levelReached: this.holes
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  // ────────────────────────── 渲染 ──────────────────────────

  private cellBg(i: number): string {
    if (i === this.sel) {
      return Palette.tint('40');   // ★ 主题色跟随（原写死 '#406366F1'）
    }
    if (this.isConflict(i)) {
      return BAD_TINT;
    }
    const v: number = this.valueAt(i);
    if (v !== 0 && this.sel >= 0 && v === this.valueAt(this.sel)) {
      return SAME_TINT;
    }
    if (this.isPeer(i)) {
      return this.theme.isDark ? PEER_DARK : PEER_LIGHT;
    }
    if (this.givenAt(i)) {
      return this.theme.isDark ? GIVEN_TINT_DARK : GIVEN_TINT_LIGHT;
    }
    return this.theme.surface;
  }

  private cellInk(i: number): string {
    if (this.isConflict(i)) {
      return Palette.rose;
    }
    if (this.givenAt(i)) {
      return this.theme.ink;
    }
    return Palette.primary;
  }

  private statusText(): string {
    if (this.done) {
      return TG2("🎉 完成！失误 {0} 次 · 用时 {1} 秒",Digits(String(this.mistakes), this.langCode),Digits(String(this.seconds), this.langCode));
    }
    // RC703：提示理由优先于“已选中/题目给定数字”状态，避免先选格再点提示时理由被盖住。
    if (this.hintMsg.length > 0) {
      return this.hintMsg;
    }
    if (this.sel < 0) {
      return this.label + TG2(' · 挖空 {0} 格 · 唯一解 —— 点一个空格，再点下面的数字', this.holes);
    }
    if (this.givenAt(this.sel)) {
      return TG('这是题目给的数字，不能改 —— 换个空格试试');
    }
    return TG2("已选中第 {0} 行第 {1} 列", (Math.floor(this.sel / SIDE) + 1), (this.sel % SIDE + 1));
  }

  /**
   * ★★★ 2026-10-30 真机（平板横屏 853×533）抓到的真 bug：
   *   9×9 棋盘的格子是 `layoutWeight(1) + aspectRatio(1)`
   *   ⇒ **高度被宽度锁死**：横屏宽 853vp ⇒ 棋盘 853vp 高
   *   而容器只给 `maxHeight: '52%'` = 277vp ⇒ **内容溢出 3 倍**
   *   ⇒ 数字键盘与底部四个按钮被挤出屏幕（截图：键盘压在棋盘中间、按钮被截断）。
   *
   *   ⇒ 修：**宽高都由"可用高度"反推**，不再让 aspectRatio 独自决定：
   *      边长 = min(可用宽, 52% × 屏高)
   *   这样：
   *     · 手机竖 440×744：min(408, 387) = 387  ⇒ 与原来接近，零回归
   *     · 平板横 853×533：min(821, 277) = 277  ⇒ **棋盘变小，按钮回到屏内**
   *     · 平板竖 800×1280：min(768, 666) = 666 ⇒ 更大更清晰
   */
  private boardPx(): number {
    const w: number = Math.max(200, Bp.width - 40);
    // ★★★ 2026-10-30：`0.52` 在 960×540 上算 280vp ⇒ 数字键盘被屏幕底边切掉约 40%
    //   （数字键盘是**核心操作区**，被切一半不是"小瑕疵"，是"不好用"）。
    //   ⇒ 改为 0.44：
    //       960×540 ⇒ 237vp（原来 280）⇒ 省出 43vp 给键盘，键盘完整可见
    //       440×744 ⇒ 327vp（原来 387）⇒ 手机上棋盘仍很大，且键盘更宽松
    //       800×1280 ⇒ 352vp（原来 666 → 但会被 w 限到 760，所以手机上不受影响）
    //   ⚠️ 下限仍是 160：极小屏（手表）不会算出负数。
    // ★★★ 2026-11-09（perf-hunter 横屏 12 款抽检，真机 dump）：
    //   底部按钮/键盘行 bounds `[60,1462][2500,1600]` —— **越界内容区 84px、直接贴到屏底**
    //   （内容区到 1516，行尾到 1600）⇒ 系统手势条盖住 ⇒ 点不动。
    //   根因：`0.44 × 屏高` 只管棋盘"够大"，**没把「按钮行 + 信息行 + 键盘 + 状态行」这层 chrome 算进去**；
    //   棋盘按 0.44 已经占满，剩给底部的空间就不够了 ⇒ 最后两行被顶出内容区。
    //   ⇒ 判据 1802：**约束加在「棋盘容器」上**（不动任何子项），矮屏改按「屏高 − chrome」反推。
    //   ★ 手机零回归：`Bp.height >= 600` 仍走原来的 0.44，逐字未变。
    //   ★ 实测收益（屏高 533）：棋盘 234 → 193vp，让出 41vp ≈ 120px > 84px 缺口
    //     ⇒ 键盘行回到内容区，状态行底部 24vp 留白也真正露出（不再被顶到屏外）。
    const h: number = Bp.height < 600
      ? Math.max(160, Bp.height - 385)      // ★ 第二刀：340 → 385（棋盘 580 → 445px，再让 135px）
      : Math.max(160, Bp.height * 0.44);
    return Math.min(w, h);
  }

  build() {
    // ★★★ 2026-11-09 **第二刀**（verifier-dev 真机 dump，判据 1819 第五类「先问数字怎么量的」）：
    //   实测纵向预算（屏 2560×1600，内容根 Stack [0,117][2560,1516] 高 1399px）：
    //     ┌ 顶偏移 48px
    //     ├ 按钮行 [60,429][2500,561]  h=132px   ← 提示/AI代打/擦除/重开
    //     ├ 间距 48px
    //     ├ 信息行 [60,609][2500,780]  h=171px   ← 已填/失误/用时（**最大的 chrome**）
    //     ├ 间距 48px
    //     ├ 棋盘   [990,828][1570,1408] h=580px  = 193.3vp（与 Bp.height−340 吻合 ✓ 公式是对的）
    //     ├ 间距 48px
    //     └ 键盘行 [60,1456][2500,1588] h=132px  ← **下沿 1588 > 1516，越界 72px**
    //   ★ 关键：**键盘行 132px 一点没被压**（不是 flexShrink 问题），状态行整个在屏外
    //     ⇒ 是「棋盘 + 间距 + 其余 chrome」**总高仍超**，只能从**间距**和**棋盘常数**里让。
    //   ⇒ 矮屏把 Column 间距 md(16) → xs(6)：3 个间距 × 10vp = **省 30vp ≈ 88px**
    Column({ space: Bp.height < 600 ? Space.xs : Space.md }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      // RC704：原「提示」固定96vp占宽、其余三个各约59vp；带标签Button默认内距又把英文/德文长标签截成 A…/E…/R…。
      // 改为自定义Text子项：四键同高、按内容长度分配权重（动态AI状态最长，给1.35），Text在上限14fp内自适应缩字。
      // 只改排版/颜色承载方式，动作、启用条件、焦点环、Tv键盘、动画和可见性全部不变；所有文字沿用既有18语词条。
      Row({ space: Space.tiny }) {
        Button() {
          Text(TG('提示'))
            .fontSize(FontSize.sm)
            .fontWeight(FontWeight.Medium)
            .fontColor(Accent.inkOn(Palette.cyan))
            .width('100%')
            .textAlign(TextAlign.Center)
            .maxLines(1)
            .minFontSize(7)
            .maxFontSize(FontSize.sm)
            .heightAdaptivePolicy(TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .backgroundColor(Palette.cyan)
          .borderRadius(Radius.md)
          .layoutWeight(1.1)
          .height(Cell.tap(44))
          .padding({ left: 2, right: 2 })
          .accessibilityText(TG('提示'))
          .onClick(() => {
            this.askHint();
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L959'; })
          .onBlur(() => { if (this.tvFocus === 'L959') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L959'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
        Button() {
          Text(LanRace.isRacing() ? TG('联机禁用')
            : (this.demoId >= 0 ? TG('演示中…') : (this.autoId >= 0 ? TG('停代打') : TG('AI 代打'))))
            .fontSize(FontSize.sm)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.theme.ink)
            .width('100%')
            .textAlign(TextAlign.Center)
            .maxLines(1)
            .minFontSize(7)
            .maxFontSize(FontSize.sm)
            .heightAdaptivePolicy(TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
          .backgroundColor(Palette.cyan)
          .borderRadius(Radius.md)
          .layoutWeight(1.35)
          .height(44)
          .padding({ left: 2, right: 2 })
          .accessibilityText(LanRace.isRacing() ? TG('联机禁用')
            : (this.demoId >= 0 ? TG('演示中…') : (this.autoId >= 0 ? TG('停代打') : TG('AI 代打'))))
          .onClick(() => {
            this.askAuto();
          })
                    // ★★★ 2026-11-01 奥森硬约束：**AI 代打在联机对战中不能启用**
          //   这 16 款是自绘按钮行，HintBar 那套保护没走到它们身上
          .enabled(!LanRace.isRacing())
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L976'; })
          .onBlur(() => { if (this.tvFocus === 'L976') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L976'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askAuto(); }); })
        Button() {
          Text(TG('擦除'))
            .fontSize(FontSize.sm)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.theme.ink)
            .width('100%')
            .textAlign(TextAlign.Center)
            .maxLines(1)
            .minFontSize(7)
            .maxFontSize(FontSize.sm)
            .heightAdaptivePolicy(TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.tap(44))
          .padding({ left: 2, right: 2 })
          .accessibilityText(TG('擦除'))
          .onClick(() => {
            Haptics.tap();
            this.erase();
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L991'; })
          .onBlur(() => { if (this.tvFocus === 'L991') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L991'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.erase(); }); })
        // ★★★ 2026-10-30：文案从「重开（新题）」缩短为「重开」；RC704 起不再依赖默认标签省略号。
        Button() {
          Text(TG('重开'))
            .fontSize(FontSize.sm)
            .fontWeight(FontWeight.Medium)
            .fontColor(Palette.primaryInk)
            .width('100%')
            .textAlign(TextAlign.Center)
            .maxLines(1)
            .minFontSize(7)
            .maxFontSize(FontSize.sm)
            .heightAdaptivePolicy(TextHeightAdaptivePolicy.MIN_FONT_SIZE_FIRST)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .backgroundColor(Palette.primary)
          .borderRadius(Radius.md)
          .layoutWeight(1.05)
          .height(Cell.tap(44))
          .padding({ left: 2, right: 2 })
          .accessibilityText(TG('重开'))
          .onClick(() => {
            Haptics.tap();
            this.reset();
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L1012'; })
          .onBlur(() => { if (this.tvFocus === 'L1012') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L1012'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      }
      .width('100%')
      // ★ 2026-11-09 判据 1829（主轴版）：**控件行不许被压缩** —— 默认 `flexShrink(1)`
      //   ⇒ 内容一超高就先挤它（实测键位行被压到 51px 高，正常 130px）。给 0 保底。
      .flexShrink(0)
      Row({ space: Space.sm }) {
        this.infoBox(0)
        this.infoBox(1)
        this.infoBox(2)
      }
      .width('100%')

      // 棋盘：3×3 个宫，宫与宫之间留大缝，宫内的格子留小缝
      Column({ space: Space.xs }) {
        ForEach(IDX3, (br: number) => {
          Row({ space: Space.xs }) {
            ForEach(IDX3, (bc: number) => {
              Column({ space: 2 }) {
                ForEach(IDX3, (rr: number) => {
                  Row({ space: 2 }) {
                    ForEach(IDX3, (cc: number) => {
                      this.cellView((br * BOX + rr) * SIDE + (bc * BOX + cc))
                    }, (cc: number) => 'cc' + cc)
                  }
                  .width('100%')
                }, (rr: number) => 'rr' + rr)
              }
              .layoutWeight(1)
            }, (bc: number) => 'bc' + bc)
          }
          .width('100%')
        }, (br: number) => 'br' + br)
      }
      .width('100%')
      .padding(Space.xs)
      .backgroundColor(this.theme.isDark ? BOARD_DARK : BOARD_LIGHT)
      .borderRadius(Radius.lg)
      // ★★★ 2026-10-29 真机 dump 布局树定位到的根因：
      //   9×9 棋盘的格子是 `layoutWeight(1) + aspectRatio(1)` ⇒ **高度被宽度锁死**
      //   （1260px），把后面「数字键 + 底部按钮行」全挤出父容器（溢出 144px）。
      //   表现：底部三个按钮 bounds 下沿 = 2232 = 屏高 ⇒ 被系统手势区吃掉 ⇒ **点不动**。
      //   （同页证据：棋盘与数字键都能点，已填 41→42）
      // ⇒ 给棋盘**限高**，让它让出空间，按钮行自然回到可点区域。
      .width(this.boardPx())
      .height(this.boardPx())
      .alignSelf(ItemAlign.Center)

      // 数字键盘
      Row({ space: Space.xs }) {
        ForEach(DIGITS, (d: number) => {
          Button(String(d))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
            .fontSize(FontSize.md)
            .fontWeight(FontWeight.Bold)
            // ★★★ 2026-10-30：数字键从「饱和 teal」改成「浅底 + 深字 + 细边」
            //   按"它凭什么算顶尖"审：数字键是**输入工具**，棋盘才是数据。
            //   原来的青色与棋盘的**多色格子**抢注意力；
            //   工具应当低调、数据应当突出 ⇒ 与「擦除」形成同一套「工具=浅色」语义。
            .fontColor(this.theme.ink)
            .backgroundColor(this.theme.surface)
            // ⚠️ 不要加 `.border()`：实测加了之后 Button 内容区变小，
            //    **数字被竖向截断**（只露出上半部分，真机截图抓到）。
            //    ⇒ 只用「浅底 + 深字」就够低调，边框反而带来布局问题。
            .borderRadius(Radius.sm)
            .layoutWeight(1)
            .height(Cell.tap(44))
            .onClick(() => {
              Haptics.tap();
              this.fill(d);
            })
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L936'; })
            .onBlur(() => { if (this.tvFocus === 'L936') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L936', Radius.sm))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.fill(d); }); })
        }, (d: number) => 'd' + d)
      }
      .width('100%')
      // ★ 2026-11-09 判据 1829（主轴版）：**控件行不许被压缩** —— 默认 `flexShrink(1)`
      //   ⇒ 内容一超高就先挤它（实测键位行被压到 51px 高，正常 130px）。给 0 保底。
      .flexShrink(0)

      Text(this.statusText())
        .fontSize(FontSize.sm)
        .fontColor(this.done ? Palette.emerald : this.theme.inkFaint)

      // ★ 2026-10-29：用 margin 把这一行从底部推开（padding 会被 layoutWeight 棋盘吸收）
      // ★ 第二刀：矮屏 24 → 8vp（原 24vp 是想把按钮行推离手势条，但状态行现在整体在屏外，等于白占）
      .margin({ bottom: Bp.height < 600 ? 8 : 24 })
      // ★★★ 2026-10-29 真机抓到：这一行按钮**贴着屏幕底**（y=2178 / 屏高 2232），
      //   被系统手势区吃掉 ⇒ **点不动**。
      //   实测证据（同一个页面）：棋盘和数字键都能点（已填 41→42），
      //   唯独这一行三个按钮点不动 ⇒ 不是点击工具问题，是布局问题。
      //   ⇒ 加**底部安全边距**，把这一行抬进可点区域。
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }

  /** kind: 0=已填 1=失误 2=用时（值在 Builder 内部读状态，保证刷新） */
  @Builder
  infoBox(kind: number) {
    Column({ space: 2 }) {
      Text(kind === 0 ? TG('已填') : (kind === 1 ? TG('失误') : TG('用时')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
      Text(kind === 0 ? this.filled + '/' + CELLS
        : (kind === 1 ? String(this.mistakes) : this.seconds + Sec()))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
    }
    .layoutWeight(1)
    .padding(Space.sm)
    .backgroundColor(this.theme.surface)
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  @Builder
  cellView(i: number) {
    Stack() {
      Text(this.valueAt(i) === 0 ? '' : String(this.valueAt(i)))
        .fontSize(FontSize.md)
        .fontWeight(this.givenAt(i) ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.cellInk(i))
    }
    .layoutWeight(1)
    .aspectRatio(1)
    // ★ 2026-11-01：`hintCell` 原来**只设不画** —— 提示只出一个文字，盘面上没有指向。
    //   补上金色描边：提示与演示都能看见"是哪一格"。
    .border({ width: this.hintCell === i ? 3 : 0, color: Palette.amber })
    .backgroundColor(this.cellBg(i))
    .borderRadius(Radius.xs)
    .animation({ duration: Motion.fast, curve: Motion.snap() })
    .onClick(() => {
      Haptics.tick();
      this.sel = i;
    })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'L1074'; })
    .onBlur(() => { if (this.tvFocus === 'L1074') { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'L1074', Radius.xs))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.sel = i; }); })
  }
}
