/**
 * 二进制（Takuzu / Binary Puzzle）—— 6×6 填 0 和 1
 *
 * 规则：
 *   · 每行每列 0 与 1 各 3 个
 *   · 任何一行/一列不能出现连续三个相同的数
 * 判据：36 格填满且三条规则都满足 ⇒ 通关；填满了但有冲突 ⇒ 失败（也可随时放弃）
 * 出题：随机回溯生成合法满盘，再逐格挖空并验证「解唯一」
 *
 * 契约：@Prop theme / @Prop @Watch('onRestart') restartToken / onFinish(r)
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Accent } from '../core/Design';
import { Sec } from '../core/I18n';
import { DemoBar } from '../components/DemoBar';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
// ★★★ 2026-10-23 第二期：通用提示层
import { Hint, HintResult } from '../ai/Hint';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const N: number = 6;
const CELLS: number = N * N;
// ★★ 2026-10-13 修复尺寸越界（困难档 ×1.3 ⇒ 8×8 = 64 格，
//   而数组原来按 CELLS = 36 开 ⇒【困难档必越界】✗）
const MAX_N: number = 8;
const MAX_CELLS: number = MAX_N * MAX_N;
const HALF: number = N / 2;
const EMPTY: number = -1;
/**
 * 题给数的比例（不是固定个数）
 *
 * ★★★ 2026-10-23 修 bug：原来是 `const GIVENS = 18` 写死，
 *   但难度会改棋盘边长：
 *     简单 4×4 = 16 格，need = 16 - 18 = **-2**
 *       ⇒ 挖空循环第一行就 break ⇒ 一格都不挖
 *       ⇒ **满盘全是题给数，玩家什么都填不了（游戏不可玩）**
 *     困难 8×8 = 64 格，need = 46 ⇒ 只留 18 个数，偏狠
 *   ⇒ 改成按比例：50% 题给数。
 *     4×4 → 8 个，6×6 → 18 个（与原来的 18 完全一致），8×8 → 32 个。
 */
const GIVEN_RATIO: number = 0.5;
const TICK_MS: number = 1000;
const GAP: number = 2;
const KEY_H: number = 40;   // ★ 2026-11-09：46 → 40

interface Puzzle {
  quiz: number[];
  answer: number[];
}

function shuffled(n: number): number[] {
  const a: number[] = [];
  for (let i = 0; i < n; i++) {
    a.push(i);
  }
  for (let i = n - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: number = a[i];
    a[i] = a[j];
    a[j] = t;
  }
  return a;
}

/**
 * 一行（或一列）是否还没违规：连续三连 + 0/1 数量上限
 *
 * ★★★ 2026-10-23 修 bug：原来这里写死了模块常量 N（=6）与 HALF（=3），
 *   但难度会改棋盘边长（简单 4 / 普通 6 / 困难 8）：
 *     · 简单 4×4：循环读到 vals[4]、vals[5] 是 undefined ⇒ 计入 zeros
 *       ⇒ zeros 恒 > HALF ⇒ **lineOk 永远 false ⇒ 简单档根本不可能通关**
 *     · 困难 8×8：只看前 6 格，第 7、8 格完全不校验 ⇒ 通关判定漏判
 *   ⇒ 改成接受 size 参数。这个 bug 是难度改造留下的回归。
 */
function lineOk(vals: number[], n: number): boolean {
  let ones: number = 0;
  let zeros: number = 0;
  for (let i = 0; i < n; i++) {
    const v: number = vals[i];
    if (v === EMPTY) {
      continue;
    }
    if (v === 1) {
      ones++;
    } else {
      zeros++;
    }
    if (i >= 2) {
      const a: number = vals[i - 2];
      const b: number = vals[i - 1];
      const c: number = vals[i];
      if (a !== EMPTY && a === b && b === c) {
        return false;
      }
    }
  }
  const half: number = Math.floor(n / 2);
  return ones <= half && zeros <= half;
}

/** idx 处放 v 是否合法（不改动 grid） */
function fits(grid: number[], idx: number, v: number, n: number): boolean {
  const r: number = Math.floor(idx / n);
  const c: number = idx % n;
  const old: number = grid[idx];
  grid[idx] = v;
  const row: number[] = [];
  const col: number[] = [];
  for (let i = 0; i < n; i++) {
    row.push(grid[r * n + i]);
    col.push(grid[i * n + c]);
  }
  const ok: boolean = lineOk(row, n) && lineOk(col, n);
  grid[idx] = old;
  return ok;
}

function fill(grid: number[], pos: number, n: number): boolean {
  if (pos === n * n) {
    return true;
  }
  if (grid[pos] !== EMPTY) {
    return fill(grid, pos + 1, n);
  }
  const order: number[] = Math.random() < 0.5 ? [0, 1] : [1, 0];
  for (let k = 0; k < order.length; k++) {
    const v: number = order[k];
    if (fits(grid, pos, v, n)) {
      grid[pos] = v;
      if (fill(grid, pos + 1, n)) {
        return true;
      }
      grid[pos] = EMPTY;
    }
  }
  return false;
}

// ★★ 2026-10-13 修复循环上界：原来用 CELLS（固定 base²）
//   ⇒ 困难档棋盘更大 ⇒ 只检查了前 base² 格；简单档更小 ⇒ 检查到棋盘外
//   ⇒ 加 size 参数（= 实际棋盘边长）
function count(grid: number[], limit: number, size: number): number {
  let pos: number = -1;
  for (let i = 0; i < size * size; i++) {
    if (grid[i] === EMPTY) {
      pos = i;
      break;
    }
  }
  if (pos < 0) {
    return 1;
  }
  let total: number = 0;
  for (let v = 0; v <= 1; v++) {
    if (fits(grid, pos, v, size)) {
      grid[pos] = v;
      total = total + count(grid, limit - total, size);
      grid[pos] = EMPTY;
      if (total >= limit) {
        return total;
      }
    }
  }
  return total;
}

function makePuzzle(size: number): Puzzle {
  const answer: number[] = new Array<number>(MAX_CELLS).fill(EMPTY);
  fill(answer, 0, size);
  const quiz: number[] = answer.slice();
  const order: number[] = shuffled(size * size);
  let removed: number = 0;
  const total: number = size * size;
  // 题给数 = 总数的 50%（向下取整），保证至少挖掉一半
  const givens: number = Math.floor(total * GIVEN_RATIO);
  const need: number = total - givens;
  for (let k = 0; k < order.length; k++) {
    if (removed >= need) {
      break;
    }
    const p: number = order[k];
    const keep: number = quiz[p];
    quiz[p] = EMPTY;
    const probe: number[] = quiz.slice();
    if (count(probe, 2, size) !== 1) {
      quiz[p] = keep;
    } else {
      removed++;
    }
  }
  const out: Puzzle = { quiz: quiz, answer: answer };
  return out;
}

@Component
export struct GBinaryPuzzle {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：棋盘边长（原 N=6；简单 ×0.7 / 普通 ×1 / 困难 ×1.3）
  //   ⚠️ 光改常量没用 —— 渲染原本用的是写死的 [0, 1, 2, 3, 4, 5]，上面已一并改成按尺寸生成
  @State private diffTotal: number = GameDiff.sizeNow(6);

  /** 0..diffTotal-1（读 @State 建依赖，ArkUI 才追踪得到） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};

  /** 出题时的完整解 */

  private solCells: number[] = [];
  /** ★ 2026-11-08 代打现场解出来的盘面（不读 solCells）；空 = 未算 */
  private aiSol: number[] = [];

  /** 代打计时器（-1 = 未运行）。必须 @State */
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

  @State private cells: number[] = [];
  @State private fixed: boolean[] = [];
  @State private mistakes: number = 0;
  @State private seconds: number = 0;
  @State private status: string = '';
  @State private done: boolean = false;
  /** ★ 第二期：提示说的话（空 = 没提示） */
  @State private hintMsg: string = '';
  /** 提示指向的格子（-1 = 无） */
  @State private hintIdx: number = -1;

  private startAt: number = 0;
  private timer: number = -1;
  private finished: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GBinaryPuzzle')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(6);
    this.reset();
  }

  aboutToDisappear(): void {
    this.stopTimer();
  }

  private reset(): void {
    this.stopTimer();
    const p: Puzzle = makePuzzle(this.diffTotal);
    // ★ 2026-10-24 第三期：出题时就有完整解（p.answer），以前丢掉了
    this.solCells = p.answer.slice();
    this.aiSol = [];   // ★ 新题：代打解作废
    const cells: number[] = p.quiz.slice();
    const fixed: boolean[] = [];
    for (let i = 0; i < this.diffTotal * this.diffTotal; i++) {
      fixed.push(cells[i] !== EMPTY);
    }
    this.cells = cells;
    this.fixed = fixed;
    this.mistakes = 0;
    this.seconds = 0;
    this.status = TG('点格子循环切换：空 → 0 → 1');
    this.done = false;
    this.finished = false;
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

  private valAt(i: number): number {
    return i >= 0 && i < this.cells.length ? this.cells[i] : EMPTY;
  }

  private isFixed(i: number): boolean {
    return i >= 0 && i < this.fixed.length ? this.fixed[i] : false;
  }

  private filled(): number {
    let n: number = 0;
    for (let i = 0; i < this.cells.length; i++) {
      if (this.cells[i] !== EMPTY) {
        n++;
      }
    }
    return n;
  }

  /** 该格现在是否违规 */
  private bad(i: number): boolean {
    const v: number = this.valAt(i);
    if (v === EMPTY) {
      return false;
    }
    const probe: number[] = this.cells.slice();
    probe[i] = EMPTY;
    return !fits(probe, i, v, this.diffTotal);
  }


  /**
   * ★★★ 2026-10-23 第二期：二进制（Takuzu）提示
   *
   * 规则只有两条（见文件里的 lineOk）：每行列 0/1 数量相等、不能三连。
   * ⇒ 这是**逐行可判**的，所以能用和数织同一套技术：
   *    枚举这一行的所有合法排列（2^n，n ≤ 8 时最多 256 个），
   *    只保留与玩家已填内容不矛盾的，
   *    再求交集 —— 在所有候选里都一样的格，就是确定的。
   *
   * ⚠️ 判断依据只用「规则 + 玩家已填」，**不看题目答案**。
   *    这跟扫雷、数织是同一条底线。
   *
   * 全盘都推不出 ⇒ Hint.none()，界面直说"这一步推不出来"。
   * （Takuzu 确实存在需要试探的局面。）
   */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    const n: number = this.diffTotal;
    const half: number = Math.floor(n / 2);
    for (let horiz = 1; horiz >= 0; horiz--) {
      for (let k = 0; k < n; k++) {
        // 取这一行/列的当前值
        const marks: number[] = [];
        for (let i = 0; i < n; i++) {
          marks.push(horiz === 1 ? this.valAt(k * n + i) : this.valAt(i * n + k));
        }
        const total: number = 1 << n;
        let acc: number[] = [];
        let cnt: number = 0;
        for (let mask = 0; mask < total; mask++) {
          const bits: number[] = [];
          let ones: number = 0;
          let ok: boolean = true;
          let run: number = 1;
          for (let i = 0; i < n; i++) {
            const v: number = (mask >> i) & 1;
            bits.push(v);
            if (v === 1) {
              ones++;
            }
            if (marks[i] !== EMPTY && marks[i] !== v) {
              ok = false;
              break;
            }
            if (i > 0 && bits[i] === bits[i - 1]) {
              run++;
              if (run >= 3) {
                ok = false;
                break;
              }
            } else {
              run = 1;
            }
          }
          if (!ok || ones !== half) {
            continue;
          }
          if (cnt === 0) {
            acc = bits.slice();
          } else {
            for (let i = 0; i < n; i++) {
              if (acc[i] !== bits[i]) {
                acc[i] = -1;
              }
            }
          }
          cnt++;
        }
        if (cnt <= 1) {
          continue;
        }
        for (let i = 0; i < n; i++) {
          if (acc[i] < 0) {
            continue;
          }
          if (marks[i] === acc[i]) {
            continue;                     // 玩家已经填对了
          }
          const idx: number = horiz === 1 ? k * n + i : i * n + k;
          const r: number = horiz === 1 ? k + 1 : i + 1;
          const c: number = horiz === 1 ? i + 1 : k + 1;
          return Hint.make([idx],
            TG2('第 {0} 行第 {1} 列一定是 {2}', String(r), String(c), String(acc[i])),
            TG2('Row {0}, column {1} must be {2}', String(r), String(c), String(acc[i])), t0);
        }
      }
    }
    return Hint.none('none');
  }

  /**
   * ★★ 2026-10-24 第三期：AI 代打
   * 用出题时保留的完整解，一格一格点到位。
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
        this.hintIdx = (hr.ok && hr.cells.length > 0) ? hr.cells[0] : -1;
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
      this.hintIdx = -1;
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
    if (this.done || this.finished) {
      return false;
    }
    const n: number = this.diffTotal;
    // ★ 2026-11-08（ai-fixer-a）**不再抄出题解 solCells**：
    //   复用文件里现成的规则回溯 `fill()`（只吃 fits 的两条规则：每行列数量相等 + 不能三连）。
    if (this.aiSol.length !== n * n) {
      this.aiSol = this.solveByRules(n);
    }
    if (this.aiSol.length !== n * n) {
      return false;
    }
    for (let i = 0; i < n * n; i++) {
      if (this.cells[i] !== this.aiSol[i] && !this.fixed[i]) {
        this.tap(i);
        return true;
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
      this.hintIdx = r.cells[0];
      this.hintMsg = r.zh;
      setTimeout(() => { this.hintIdx = -1; this.hintMsg = ''; }, 4500);
      return;
    }
    this.hintIdx = -1;
    this.hintMsg = TG('这一步纯靠规则推不出来，得试着填一格看看');
    setTimeout(() => { this.hintMsg = ''; }, 4500);
  }

  /** ★ 2026-11-08 代打求解：只用题面固定格 + 两条规则（fill/fits），不碰 solCells */
  private solveByRules(n: number): number[] {
    const board: number[] = new Array<number>(n * n).fill(EMPTY);
    for (let i = 0; i < n * n; i++) {
      if (this.fixed[i]) {
        board[i] = this.cells[i];
      }
    }
    return fill(board, 0, n) ? board : [];
  }

  private tap(i: number): void {
    if (this.done || this.finished) {
      return;
    }
    if (this.isFixed(i)) {
      this.status = TG('题目自带的数字不能改');
      return;
    }
    const cur: number = this.valAt(i);
    const next: number = cur === EMPTY ? 0 : (cur === 0 ? 1 : EMPTY);
    const cells: number[] = this.cells.slice();
    cells[i] = next;
    this.cells = cells;

    if (next === EMPTY) {
      this.status = TG('清空了这一格');
      return;
    }
    if (!fits(cells, i, next, this.diffTotal)) {
      this.mistakes = this.mistakes + 1;
      this.status = TG('这格现在违规：三连或 0/1 数量不等');
    } else {
      this.status = TG('合法，继续');
    }
    // 填满且合法 ⇒ 立刻通关；填满了但有冲突 ⇒ 只提示，让玩家自己改（点「交卷」才认输）
    if (this.isWin()) {
      this.done = true;
      this.status = TG('🎉 每行每列都平衡，通关！');
      this.finish(true);
    } else if (this.allFilled()) {
      this.status = TG('填满了但有冲突：红色格子改一改，或点「交卷」认输');
    }
  }

  /** 交卷：满了且合法算通关，否则认输 */
  private submit(): void {
    if (this.done || this.finished) {
      return;
    }
    if (this.isWin()) {
      this.done = true;
      this.status = TG('🎉 每行每列都平衡，通关！');
      this.finish(true);
      return;
    }
    this.done = true;
    this.status = TG('交卷：盘面还有冲突，这一局没通关');
    this.finish(false);
  }

  private allFilled(): boolean {
    for (let i = 0; i < this.cells.length; i++) {
      if (this.cells[i] === EMPTY) {
        return false;
      }
    }
    return true;
  }

  private isWin(): boolean {
    for (let i = 0; i < this.diffTotal * this.diffTotal; i++) {
      if (this.cells[i] === EMPTY) {
        return false;
      }
    }
    for (let r = 0; r < this.diffTotal; r++) {
      const row: number[] = [];
      const col: number[] = [];
      for (let c = 0; c < this.diffTotal; c++) {
        row.push(this.cells[r * this.diffTotal + c]);
        col.push(this.cells[c * this.diffTotal + r]);
      }
      if (!lineOk(row, this.diffTotal) || !lineOk(col, this.diffTotal)) {
        return false;
      }
    }
    return true;
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    this.stopTimer();
    const r: GameResult = {
      gameId: 'binary_puzzle',
      solved: solved,
      score: solved ? Math.max(150, 1100 - this.seconds * 3 - this.mistakes * 100) : 0,
      durationMs: Date.now() - this.startAt,
      levelReached: this.filled()
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  /**
   * 棋盘边长(vp)：宽度与可用高度取小者 —— 不许 aspectRatio 自行决定高度。
   *
   * ★★★ 2026-10-30 为什么改：原来是 `.width('86%')` + `.aspectRatio(1)`，
   *   **没有任何高度约束**：平板横屏 853×533 上 86% × 813 ≈ 699vp 宽
   *   （813 = 853 − 左右 padding 各 20），aspectRatio 把高也锁成 699vp，
   *   而这块地方真正能用的高只有 ~425vp（533 − 顶栏 88 − 底 padding 20）
   *   ⇒ **溢出 1.64 倍**：
   *   下面的按钮/状态被挤出屏外，点不到。
   *   （第 452 轮只扫了 `width('100%')` 那一族，`width('8x%')` 这一族一直漏着）
   *
   * reserve 怎么算（本文件）：
   *   顶栏 88 + 底 padding 20 + 信息行 56（实测：卡片上下 padding 10 + 两行字）
   *   + 板下 2 行 = 按钮行 46 + 状态文字 20 = 66
   *   + 子元素间隙：4 个子元素 ⇒ 3 × 16vp = 48
   *   ⇒ reserve = 88 + 20 + 56 + 66 + 48 = 278
   *   · 手机竖 420×744 ⇒ min(380, 466) = 380
   *   · 平板横 853×533 ⇒ min(813, 255) = 255
   *   · 平板竖 800×1280 ⇒ min(768, 1002) = 768
   */
  private boardPx(reserve: number): number {
    const w: number = Math.max(160, Bp.width - 40);
    const h: number = Math.max(160, Bp.height - reserve);
    return Math.min(w, h);
  }

  build() {
    Column({ space: Space.xs }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text(true ? TG('已填') : (false ? TG('失误') : TG('用时')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
        Text(true ? (this.filled() + '/' + String(this.diffTotal * this.diffTotal))
        : (false ? String(this.mistakes) : (this.seconds + Sec())))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text(false ? TG('已填') : (true ? TG('失误') : TG('用时')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
        Text(false ? (this.filled() + '/' + String(this.diffTotal * this.diffTotal))
        : (true ? String(this.mistakes) : (this.seconds + Sec())))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text(false ? TG('已填') : (false ? TG('失误') : TG('用时')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
        Text(false ? (this.filled() + '/' + String(this.diffTotal * this.diffTotal))
        : (false ? String(this.mistakes) : (this.seconds + Sec())))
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
      .width('100%')

      Column({ space: GAP }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: GAP }) {
            ForEach(this.rowIdx(), (c: number) => {
              Stack() {
              Text(this.textOf((r * this.diffTotal + c)))
              .fontSize(FontSize.xxl)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.inkOf((r * this.diffTotal + c)))
              }
              .layoutWeight(1)
              .aspectRatio(1)
              // ★ 2026-11-01：hintIdx 原来只设不画 ⇒ 提示/演示在盘面上没有指向。
              .border({ width: this.hintIdx === (r * this.diffTotal + c) ? 3 : 0, color: Palette.amber })
              .backgroundColor(this.bgOf((r * this.diffTotal + c)))
              .borderRadius(Radius.sm)
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L752'; })
              .onBlur(() => { if (this.tvFocus === 'L752') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L752', Radius.sm))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((r * this.diffTotal + c)); }); })
              .onClick(() => {
              Haptics.tick();
              this.tap((r * this.diffTotal + c));
              })
            }, (c: number) => 'c' + c)
          }
          .width('100%')
        }, (r: number) => 'r' + r)
      }
      // ★ 2026-10-30：宽高都从「可用高度」反推（见 boardPx 注释），不再让 aspectRatio 决定高度
      .width(this.boardPx(400))   // ★ 2026-11-09：278 → 350（棋盘 255vp 太高，把底部按钮行挤出屏）
      .height(this.boardPx(278))
      .alignSelf(ItemAlign.Center)
      .padding(Space.xs)
      .backgroundColor('#1A4F46E5')
      .borderRadius(Radius.lg)

      Row({ space: Space.sm }) {
        Button(TG('提示'))
          .labelStyle({ maxLines: 2, overflow: TextOverflow.Ellipsis })
          // ★ 2026-11-09：矮屏不渲染页内「提示」（`HintBar` 已有同名入口，判据 1859/1867）
          .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
          .fontSize(10)
          .padding({ left: 2, right: 2 })
          .fontColor(Accent.inkOn(Palette.cyan))
          .backgroundColor(Palette.cyan)
          .borderRadius(Radius.md)
          .height(44)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L779'; })
          .onBlur(() => { if (this.tvFocus === 'L779') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L779'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
          .onClick(() => {
            this.askHint();
          })
        Button(TG('清空'))
          .labelStyle({ maxLines: 2, overflow: TextOverflow.Ellipsis })
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(10)
          .padding({ left: 2, right: 2 })
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(KEY_H)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L793'; })
          .onBlur(() => { if (this.tvFocus === 'L793') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L793'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); if (this.done || this.finished) { return; } const cells: number[] = this.cells.slice(); for (let i = 0; i < this.diffTotal * this.diffTotal; i++) { if (!this.isFixed(i)) { cells[i] = EMPTY; } } this.cells = cells; this.status = TG('已清空你填的格子'); }); })
          .onClick(() => {
            Haptics.tap();
            if (this.done || this.finished) {
              return;
            }
            const cells: number[] = this.cells.slice();
            for (let i = 0; i < this.diffTotal * this.diffTotal; i++) {
              if (!this.isFixed(i)) {
                cells[i] = EMPTY;
              }
            }
            this.cells = cells;
            this.status = TG('已清空你填的格子');
          })
        Button(LanRace.isRacing() ? TG('联机禁用')
          : (this.demoId >= 0 ? TG('演示中…') : (this.autoId >= 0 ? TG('停代打') : TG('AI 代打'))))
          .layoutWeight(1)
          .height(44)
          // ★★★ 2026-10-31（按 Button 分块修）：这个「AI 代打」按钮**没有 backgroundColor**
          //   ⇒ 用 ArkUI 平台默认蓝，与 HintBar 的 Palette.cyan 不一致。
          .backgroundColor(Palette.cyan)
          .fontColor(Accent.inkOn(Palette.cyan))
                    // ★★★ 2026-11-01 奥森硬约束：**AI 代打在联机对战中不能启用**
          //   这 16 款是自绘按钮行，HintBar 那套保护没走到它们身上
          .enabled(!LanRace.isRacing())
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L821'; })
          .onBlur(() => { if (this.tvFocus === 'L821') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L821'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askAuto(); }); })
          .onClick(() => {
            this.askAuto();
          })
        Button(TG('换一题'))
          .labelStyle({ maxLines: 2, overflow: TextOverflow.Ellipsis })
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(10)
          .padding({ left: 2, right: 2 })
          .fontColor(Accent.inkOn(Palette.cyan))
          .backgroundColor(Palette.cyan)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(KEY_H)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L835'; })
          .onBlur(() => { if (this.tvFocus === 'L835') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L835'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
          .onClick(() => {
            Haptics.tap();
            this.reset();
          })
        Button(TG('交卷'))
          .labelStyle({ maxLines: 2, overflow: TextOverflow.Ellipsis })
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(10)
          .padding({ left: 2, right: 2 })
          .fontColor(this.theme.inkSoft)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(KEY_H)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L850'; })
          .onBlur(() => { if (this.tvFocus === 'L850') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L850'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.submit(); }); })
          .onClick(() => {
            Haptics.tap();
            this.submit();
          })
      }
      .width('100%')

      Text(this.hintMsg.length > 0 ? this.hintMsg : this.status)
        .fontSize(FontSize.sm)
        .fontColor(this.done ? Palette.emerald : this.theme.inkSoft)
        .width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }

  /** kind: 0=已填 1=失误 2=用时 */




  private textOf(i: number): string {
    const v: number = this.valAt(i);
    return v === EMPTY ? '' : String(v);
  }

  private bgOf(i: number): string {
    if (this.bad(i)) {
      return '#FECDD3';
    }
    const v: number = this.valAt(i);
    if (v === 1) {
      return Palette.primaryDeep;
    }
    if (v === 0) {
      return this.theme.isDark ? '#1E1E2E' : '#E2E8F0';
    }
    return this.isFixed(i) ? this.theme.surfaceAlt : this.theme.surface;
  }

  private inkOf(i: number): string {
    if (this.bad(i)) {
      return Palette.danger;
    }
    return this.valAt(i) === 1 ? '#FFFFFF' : this.theme.ink;
  }
}
