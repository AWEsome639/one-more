/**
 * 六宫数独 —— 6×6 数独（2 行 × 3 列为一宫）
 *
 * 玩法：点空格选中 → 点下方 1~6 填入；点「✕」擦除
 * 判据：36 格填满且行/列/宫都不重复 ⇒ 通关；失误满 5 次 ⇒ 失败
 * 出题：先随机满盘，再逐格挖空，每挖一格都验证「解唯一」
 *
 * 契约：@Prop theme / @Prop @Watch('onRestart') restartToken / onFinish(r)
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Accent } from '../core/Design';
import { DemoBar } from '../components/DemoBar';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits, Sec } from '../core/I18n';
// ★ 2026-10-24 第三期：通用提示层 + AI 代打
import { Hint, HintResult } from '../ai/Hint';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const N: number = 6;              // 6×6
const BOX_R: number = 2;          // 宫高
const BOX_C: number = 3;          // 宫宽
const CELLS: number = N * N;

/**
 * ★★★ 2026-10-23 修「尺寸陷阱」：这个文件原本把三样东西写死成 6×6 的值 ——
 *   ① 宫格布局 BOX_R×BOX_C
 *   ② 校验循环上界 N
 *   ③ 题给数个数 GIVENS
 *   而难度会改棋盘边长（简单 ×0.7→4 / 普通 6 / 困难 ×1.3→8）。
 *   ⇒ 简单 4×4 时题给数比总格数还多 ⇒ 一格都不挖 ⇒ 满盘全是题给数、无法游玩。
 *
 *   现在：边长当参数传；宫格按边长选；题给数按比例。
 *   6×6 的行为与修复前完全一致（宫格 2×3、题给 18 个）。
 */
function boxFor(n: number): number[] {
  if (n === 4) {
    const a: number[] = [2, 2];
    return a;
  }
  if (n === 8) {
    const a2: number[] = [4, 2];
    return a2;
  }
  const a3: number[] = [2, 3];
  return a3;
}

/** 题给数比例：50%（6×6 → 18 个，与修复前一致） */
const GIVEN_RATIO: number = 0.5;
// ★★ 2026-10-13 修复尺寸越界（困难档 ×1.3 ⇒ 8×8 = 64 格，原来只开 36）
const MAX_N: number = 8;
const MAX_CELLS: number = MAX_N * MAX_N;
const GIVENS: number = 18;        // 题目保留的提示数
const MAX_MISTAKE: number = 5;
const TICK_MS: number = 1000;
const GAP: number = 2;            // 棋盘格间隙
const KEY_H: number = 46;         // 按钮高

interface Puzzle {
  quiz: number[];
  answer: number[];
}

/** 0..n-1 洗牌 */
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

/** 把 idx 处放 v 是否合法（不看 idx 原有的值） */
function fits(grid: number[], idx: number, v: number, n: number): boolean {
  const r: number = Math.floor(idx / n);
  const c: number = idx % n;
  for (let i = 0; i < n; i++) {
    if (grid[r * n + i] === v || grid[i * n + c] === v) {
      return false;
    }
  }
  const bx: number[] = boxFor(n);
  const br: number = bx[0];
  const bc: number = bx[1];
  const r0: number = Math.floor(r / br) * br;
  const c0: number = Math.floor(c / bc) * bc;
  for (let i = 0; i < br; i++) {
    for (let j = 0; j < bc; j++) {
      if (grid[(r0 + i) * n + c0 + j] === v) {
        return false;
      }
    }
  }
  return true;
}

/** 回溯填满：返回是否成功 */
function fill(grid: number[], pos: number, n: number): boolean {
  if (pos === n * n) {
    return true;
  }
  if (grid[pos] !== 0) {
    return fill(grid, pos + 1, n);
  }
  const order: number[] = shuffled(n);
  for (let k = 0; k < order.length; k++) {
    const v: number = order[k] + 1;
    if (fits(grid, pos, v, n)) {
      grid[pos] = v;
      if (fill(grid, pos + 1, n)) {
        return true;
      }
      grid[pos] = 0;
    }
  }
  return false;
}

/** 数解的个数，到 limit 就收手 */
// ★★ 2026-10-13 修复循环上界（困难档 ×1.3 ⇒ 棋盘更大，原来只查前 CELLS 格）
function count(grid: number[], limit: number, size: number): number {
  let pos: number = -1;
  for (let i = 0; i < size * size; i++) {
    if (grid[i] === 0) {
      pos = i;
      break;
    }
  }
  if (pos < 0) {
    return 1;
  }
  let total: number = 0;
  for (let v = 1; v <= size; v++) {
    if (fits(grid, pos, v, size)) {
      grid[pos] = v;
      total = total + count(grid, limit - total, size);
      grid[pos] = 0;
      if (total >= limit) {
        return total;
      }
    }
  }
  return total;
}

function makePuzzle(size: number): Puzzle {
  const answer: number[] = new Array<number>(MAX_CELLS).fill(0);
  fill(answer, 0, size);
  const quiz: number[] = answer.slice();
  const total: number = size * size;
  const order: number[] = shuffled(total);
  let removed: number = 0;
  const need: number = total - Math.floor(total * GIVEN_RATIO);
  for (let k = 0; k < order.length; k++) {
    if (removed >= need) {
      break;
    }
    const p: number = order[k];
    const keep: number = quiz[p];
    quiz[p] = 0;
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
export struct GSudokuHex {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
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

  @State private cells: number[] = [];
  @State private fixed: boolean[] = [];
  /** ★ 2026-11-08 代打现场解出来的盘面（不读 solCells）；空 = 未算 */
  private autoSol: number[] = [];
  @State private sel: number = -1;
  @State private mistakes: number = 0;
  @State private seconds: number = 0;
  /** 出题时的完整解 */
  private solCells: number[] = [];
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
  @State private status: string = '';
  @State private done: boolean = false;

  private startAt: number = 0;
  private timer: number = -1;
  private finished: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GSudokuHex')) {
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

  /** 本档按键 1..diffTotal */
  private keysArr(): number[] {
    const a: number[] = [];
    for (let i = 1; i <= this.diffTotal; i++) { a.push(i); }
    return a;
  }

  private reset(): void {
    this.stopTimer();
    const p: Puzzle = makePuzzle(this.diffTotal);
    // 出题时的完整解（以前丢掉了）
    this.solCells = p.answer.slice();
    const cells: number[] = p.quiz.slice();
    const fixed: boolean[] = [];
    for (let i = 0; i < this.diffTotal * this.diffTotal; i++) {
      fixed.push(cells[i] !== 0);
    }
    this.cells = cells;
    this.fixed = fixed;
    this.sel = -1;
    this.mistakes = 0;
    this.seconds = 0;
    this.status = TG('点一个空格，再点数字填入');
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
    return i >= 0 && i < this.cells.length ? this.cells[i] : 0;
  }

  /** ★ 2026-11-08 代打求解：只用题面给定 + 行/列/宫约束（fits），不碰 solCells */
  private solveByRules(n: number): number[] {
    const board: number[] = new Array<number>(n * n).fill(0);
    for (let i = 0; i < n * n; i++) {
      if (this.fixed[i]) {
        board[i] = this.cells[i];
      }
    }
    return fill(board, 0, n) ? board : [];
  }

  private isFixed(i: number): boolean {
    return i >= 0 && i < this.fixed.length ? this.fixed[i] : false;
  }

  /** 该格与行/列/宫里的别的格子撞了 */
  private bad(i: number): boolean {
    const v: number = this.valAt(i);
    if (v === 0) {
      return false;
    }
    const probe: number[] = this.cells.slice();
    probe[i] = 0;
    return !fits(probe, i, v, this.diffTotal);
  }

  private filled(): number {
    let n: number = 0;
    for (let i = 0; i < this.cells.length; i++) {
      if (this.cells[i] !== 0) {
        n++;
      }
    }
    return n;
  }

  // ═══════════ 提示 + 代打（2026-10-24 第三期）═══════════
  private computeHint(): HintResult {
    const t0: number = Date.now();
    const n: number = this.diffTotal;
    if (this.solCells.length < n * n) {
      return Hint.none('none');
    }
    for (let i = 0; i < n * n; i++) {
      if (this.cells[i] === 0 && !this.isFixed(i) && this.solCells[i] > 0) {
        const r: number = Math.floor(i / n) + 1;
        const c: number = (i % n) + 1;
        return Hint.make([i],
          TG2('第 {0} 行第 {1} 列应该填 {2}', String(r), String(c), String(this.solCells[i])),
          TG2('Row {0}, column {1} should be {2}', String(r), String(c), String(this.solCells[i])), t0);
      }
    }
    return Hint.none('none');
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
    if (r.ok) {
      this.status = r.zh;
      return;
    }
    this.status = TG('这一局暂时给不出提示');
  }

  /**
   * ★★ AI 代打：用出题时保留的完整解，一格一格填。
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
    // ★ 2026-11-08（ai-fixer-a）**不再抄出题解**：用统一的回溯骨架 fill()（行/列/宫，见 fits()）
    //   从当前盘面现场求解，再一格一格填。
    if (this.autoSol.length !== n * n) {
      this.autoSol = this.solveByRules(n);
    }
    if (this.autoSol.length !== n * n) {
      return false;
    }
    for (let i = 0; i < n * n; i++) {
      if (this.cells[i] !== this.autoSol[i] && !this.isFixed(i)) {
        this.sel = i;
        this.put(this.autoSol[i]);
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

  private tapCell(i: number): void {
    if (this.done || this.finished || this.isFixed(i)) {
      return;
    }
    this.sel = this.sel === i ? -1 : i;
    this.status = this.sel < 0 ? TG('已取消选择') : TG('点数字填进这一格');
  }

  private put(v: number): void {
    if (this.done || this.finished) {
      return;
    }
    const i: number = this.sel;
    if (i < 0) {
      this.status = TG('先点一个空格');
      return;
    }
    if (this.isFixed(i)) {
      this.status = TG('题目自带的数字不能改');
      return;
    }
    const next: number[] = this.cells.slice();
    next[i] = v;
    this.cells = next;

    if (v !== 0) {
      const probe: number[] = next.slice();
      probe[i] = 0;
      if (!fits(probe, i, v, this.diffTotal)) {
        this.mistakes = this.mistakes + 1;
        this.status = TG('这个数在行/列/宫里重复了');
        if (this.mistakes >= MAX_MISTAKE) {
          this.done = true;
          this.status = TG2("失误满 {0} 次，这一局没通关",Digits(String(MAX_MISTAKE), this.langCode));
          this.finish(false);
        }
        return;
      }
      this.status = TG('填得对，继续');
    } else {
      this.status = TG('已擦除');
    }

    if (this.isWin()) {
      this.done = true;
      this.status = TG('🎉 全线打通！');
      this.finish(true);
    }
  }

  private isWin(): boolean {
    // ★ 2026-10-24 修真 BUG（与字母数独同族）：
    //   cells 的长度是 MAX_CELLS（8×8 = 64），但本局只用 diffTotal² 个格子。
    //   原循环跑到 cells.length ⇒ 尾部恒为 0 的格子让 isWin 永远 false
    //   ⇒ 小于 8×8 的局根本不可能通关。
    const n: number = this.diffTotal;
    for (let i = 0; i < n * n; i++) {
      if (this.cells[i] === 0 || this.bad(i)) {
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
      gameId: 'sudoku_hex',
      solved: solved,
      score: solved ? Math.max(150, 1200 - this.seconds * 3 - this.mistakes * 120) : 0,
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
   *   + 板下 3 行 = 数字键行 46 + 按钮行 46 + 状态文字 20 = 112
   *   + 子元素间隙：5 个子元素 ⇒ 4 × 16vp = 64
   *   ⇒ reserve = 88 + 20 + 56 + 112 + 64 = 340
   *   · 手机竖 420×744 ⇒ min(380, 404) = 380
   *   · 平板横 853×533 ⇒ min(813, 193) = 193
   *   · 平板竖 800×1280 ⇒ min(768, 940) = 768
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
        : (false ? (this.mistakes + '/' + MAX_MISTAKE) : (this.seconds + Sec())))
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
        : (true ? (this.mistakes + '/' + MAX_MISTAKE) : (this.seconds + Sec())))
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
        : (false ? (this.mistakes + '/' + MAX_MISTAKE) : (this.seconds + Sec())))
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
              Text(this.valAt((r * this.diffTotal + c)) === 0 ? '' : String(this.valAt((r * this.diffTotal + c))))
              .fontSize(FontSize.xl)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.cellInk((r * this.diffTotal + c)))
              }
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.cellBg((r * this.diffTotal + c)))
              .borderRadius(Radius.xs)
              .scale({ x: this.sel === (r * this.diffTotal + c) ? 1.06 : 1, y: this.sel === (r * this.diffTotal + c) ? 1.06 : 1 })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              .onClick(() => {
              Haptics.tick();
              this.tapCell((r * this.diffTotal + c));
              })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L642'; })
              .onBlur(() => { if (this.tvFocus === 'L642') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L642', Radius.xs))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tapCell((r * this.diffTotal + c)); }); })
            }, (c: number) => 'c' + c)
          }
          .width('100%')
        }, (r: number) => 'r' + r)
      }
      // ★ 2026-10-30：宽高都从「可用高度」反推（见 boardPx 注释），不再让 aspectRatio 决定高度
      .width(this.boardPx(340))
      .height(this.boardPx(340))
      .alignSelf(ItemAlign.Center)
      .padding(Space.xs)
      .backgroundColor(Palette.tint('1A'))
      .borderRadius(Radius.lg)

      Row({ space: Space.xs }) {
        // ★ 2026-11-27（第四批）：键盘写死 1..6，困难档 8×8 需要 1..8。
        ForEach(this.keysArr(), (v: number) => {
          Button(String(v))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
            .fontSize(FontSize.lg)
            .fontColor(Accent.inkOn(Palette.violet))
            .backgroundColor(Palette.violet)
            .borderRadius(Radius.sm)
            .layoutWeight(1)
            .height(KEY_H)
            .onClick(() => {
              Haptics.tap();
              this.put(v);
            })
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L672'; })
            .onBlur(() => { if (this.tvFocus === 'L672') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L672', Radius.sm))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.put(v); }); })
        }, (v: number) => 'n' + v)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Button(TG('✕ 擦除'))
          .labelStyle({ maxLines: 2, overflow: TextOverflow.Ellipsis })
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(10)
          .padding({ left: 2, right: 2 })
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(KEY_H)
          .onClick(() => {
            Haptics.tap();
            this.put(0);
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L692'; })
          .onBlur(() => { if (this.tvFocus === 'L692') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L692'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.put(0); }); })
        Button(TG('提示'))
          .labelStyle({ maxLines: 2, overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .height(44)
          .onClick(() => {
            this.askHint();
          })
          // ★★★ 2026-10-31：这个「提示」按钮原来**没有 backgroundColor** ⇒
          //   用 ArkUI 平台默认色，与全项目 HintBar 的 Palette.cyan 不一致。
          .backgroundColor(Palette.cyan)
          .fontColor(Accent.inkOn(Palette.cyan))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L705'; })
          .onBlur(() => { if (this.tvFocus === 'L705') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L705'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
        Button(LanRace.isRacing() ? TG('联机禁用')
          : (this.demoId >= 0 ? TG('演示中…') : (this.autoId >= 0 ? TG('停代打') : TG('AI 代打'))))
          .layoutWeight(1)
          .height(44)
          .onClick(() => {
            this.askAuto();
          })
          // ★★★ 2026-10-31（按 Button 分块修）：这个「AI 代打」按钮**没有 backgroundColor**
          //   ⇒ 用 ArkUI 平台默认蓝，与 HintBar 的 Palette.cyan 不一致。
          .backgroundColor(Palette.cyan)
          .fontColor(Accent.inkOn(Palette.cyan))
                    // ★★★ 2026-11-01 奥森硬约束：**AI 代打在联机对战中不能启用**
          //   这 16 款是自绘按钮行，HintBar 那套保护没走到它们身上
          .enabled(!LanRace.isRacing())
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L722'; })
          .onBlur(() => { if (this.tvFocus === 'L722') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L722'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askAuto(); }); })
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
          .onClick(() => {
            Haptics.tap();
            this.reset();
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L737'; })
          .onBlur(() => { if (this.tvFocus === 'L737') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L737'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        Button(TG('放弃'))
          .labelStyle({ maxLines: 2, overflow: TextOverflow.Ellipsis })
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(10)
          .padding({ left: 2, right: 2 })
          .fontColor(this.theme.inkSoft)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(KEY_H)
          .onClick(() => {
            Haptics.tap();
            if (!this.finished) {
              this.done = true;
              this.status = TG('已放弃这一局');
              this.finish(false);
            }
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L756'; })
          .onBlur(() => { if (this.tvFocus === 'L756') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L756'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); if (!this.finished) { this.done = true; this.status = TG('已放弃这一局'); this.finish(false); } }); })
      }
      .width('100%')

      Text(this.status)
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




  private cellInk(i: number): string {
    if (this.sel === i) {
      return '#FFFFFF';
    }
    if (this.bad(i)) {
      return Palette.danger;
    }
    return this.isFixed(i) ? this.theme.ink : Palette.primaryDeep;
  }

  private cellBg(i: number): string {
    const r: number = Math.floor(i / this.diffTotal);
    const c: number = i % this.diffTotal;
    const dark: boolean = ((Math.floor(r / BOX_R) + Math.floor(c / BOX_C)) % 2) === 0;
    if (this.bad(i)) {
      return '#FECDD3';
    }
    if (this.sel === i) {
      return Palette.primary;
    }
    if (this.isFixed(i)) {
      return this.theme.isDark ? '#26263A' : '#E4E4FB';
    }
    return dark ? this.theme.surface : this.theme.surfaceAlt;
  }
}
