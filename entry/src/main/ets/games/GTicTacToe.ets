/**
 * 井字棋 —— 你执 ✕，电脑执 ○，三子连线者胜
 *
 * 玩法：点空格落子，电脑用极小化极大（minimax）应对，赢不了它
 * 判据：你连成三子 ⇒ 通关；电脑连成三子或平局 ⇒ 这一局没赢
 *
 * 契约：@Prop theme / @Prop @Watch('onRestart') restartToken / onFinish(r)
 */

import { Hint, HintResult } from '../ai/Hint';
import { promptAction } from '@kit.ArkUI';
import { Sec } from '../core/I18n';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
// ★ 2026-11-08：棋盘锁死 3×3（见 diffTotal 注释），难度改由「AI 强度」体现 ⇒ 需要读难度
import { GameDiff } from '../core/GameDiff';
import { LanMatch, Side } from '../core/LanMatch';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const N: number = 3;
const CELLS: number = N * N;
const HUMAN: number = 1;
const AI: number = 2;
const TICK_MS: number = 1000;
const AI_DELAY: number = 350;
const GAP: number = 6;
const KEY_H: number = 46;

const LINES: number[][] = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8],
  [0, 3, 6], [1, 4, 7], [2, 5, 8],
  [0, 4, 8], [2, 4, 6]
];

/** 谁赢了：0 无人，1 我，2 电脑 */
function winnerOf(cells: number[]): number {
  for (let i = 0; i < LINES.length; i++) {
    const L: number[] = LINES[i];
    const a: number = cells[L[0]];
    if (a !== 0 && a === cells[L[1]] && a === cells[L[2]]) {
      return a;
    }
  }
  return 0;
}

function full(cells: number[], size: number): boolean {
  for (let i = 0; i < size * size; i++) {
    if (cells[i] === 0) {
      return false;
    }
  }
  return true;
}

/** 局面评分：电脑赢为正、我赢为负；depth 让电脑偏爱快赢慢输 */
// ★★ 2026-10-13 修复（奥森：「电脑的水平实在是太低了」）：
//   原来 AI 用【硬编码 CELLS=9】搜，但难度可以把棋盘改成 4×4/5×5
//   ⇒ 棋盘变大后 AI 只搜前 9 格，完全看不到新的行列 ⇒ 下得毫无道理 ✗
//   ⇒ 改成【按实际尺寸搜】（size 参数）
function score(cells: number[], turn: number, depth: number, alpha: number, beta: number, size: number): number {
  const w: number = winnerOf(cells);
  if (w === AI) {
    return 10 - depth;
  }
  if (w === HUMAN) {
    return depth - 10;
  }
  if (full(cells, size)) {
    return 0;
  }
  if (turn === AI) {
    let best: number = -999;
    for (let i = 0; i < size * size; i++) {
      if (cells[i] !== 0) {
        continue;
      }
      const next: number[] = cells.slice();
      next[i] = AI;
      const s: number = score(next, HUMAN, depth + 1, alpha, beta, size);
      if (s > best) {
        best = s;
      }
      if (best > alpha) {
        alpha = best;
      }
      if (alpha >= beta) {
        break;                 // α-β 剪枝
      }
    }
    return best;
  }
  let worst: number = 999;
  for (let i = 0; i < size * size; i++) {
    if (cells[i] !== 0) {
      continue;
    }
    const next: number[] = cells.slice();
    next[i] = HUMAN;
    const s: number = score(next, AI, depth + 1, alpha, beta, size);
    if (s < worst) {
      worst = s;
    }
    if (worst < beta) {
      beta = worst;
    }
    if (alpha >= beta) {
      break;                   // α-β 剪枝
    }
  }
  return worst;
}

function bestMove(cells: number[], size: number): number {
  let bestS: number = -999;
  let bestI: number = -1;
  let alpha: number = -999;
  for (let i = 0; i < size * size; i++) {
    if (cells[i] !== 0) {
      continue;
    }
    const next: number[] = cells.slice();
    next[i] = AI;
    const s: number = score(next, HUMAN, 1, alpha, 999, size);
    if (s > bestS) {
      bestS = s;
      bestI = i;
    }
    if (s > alpha) {
      alpha = s;
    }
  }
  return bestI;
}

@Component
export struct GTicTacToe {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：棋盘边长（原 N=3；简单 ×0.7 / 普通 ×1 / 困难 ×1.3）
  //   ⚠️ 光改常量没用 —— 渲染原本用的是写死的 [0, 1, 2]，上面已一并改成按尺寸生成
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
  /**
   * ★★★ 2026-11-08（TIMEOUT 排查）**棋盘锁死 3×3**：
   *   原来 `diffTotal = GameDiff.sizeNow(3)` = round(3×0.7/1.0/1.3) = **2 / 3 / 4**，
   *   但胜负判定 `LINES` / `winnerOf()` 是**写死的 8 条 3×3 线**（`:34-38`）⇒ 两边对不上：
   *     · **简单 2×2（4 格）**：`winnerOf` 读 `cells[6..8]` = undefined，
   *       而 `undefined !== 0` 为 true、`undefined === undefined` 为 true
   *       ⇒ 返回 undefined ⇒ `checkEnd()` 走「电脑连线了」分支 ⇒ **首手就判负**（这档玩家永远赢不了）。
   *     · **困难 4×4（16 格）**：只认左上 3×3 的 8 条线 ⇒ 第 2 行/列、右下角的三连**不判胜**，
   *       只能等 16 格填满才知道是平局 ⇒ 看起来像"满盘不结算"。
   *   ⇒ 决策：**锁 3×3**（与 `GCircuitConnect` / `GNurikabe` 的"棋盘锁死"先例一致），
   *     不按尺寸生成 LINES（那要改 15 行、且 4×4 的三连语义还得重定）。
   *   ⚠️ 因此**难度不再改变棋盘大小**（2/4 档与普通档棋盘相同）；难度当前只影响 AI 走子策略以外的部分，
   *     若要保留难度差异，应改成"AI 强度 / 步数上限"，不要再动 diffTotal。
   */
  @State private diffTotal: number = 3;

  /** 0..diffTotal-1（读 @State 建依赖，ArkUI 才追踪得到） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private winLine: number[] = [];
  @State private status: string = '';
  @State private score0: number = 0;
  @State private steps: number = 0;
  @State private seconds: number = 0;
  @State private thinking: boolean = false;
  @State private over: boolean = false;

  private startAt: number = 0;
  private timer: number = -1;
  private aiTimer: number = -1;
  private finished: boolean = false;
  /** 联机悔棋：按落子顺序记格号 */
  private history: number[] = [];
  /** 复盘面板开关（联机：两端历史一致） */
  @State private replayOn: boolean = false;
  /** 道具：干扰（炸弹）——每方 1 枚 */
  @State private bombLeft: number = 1;
  @State private bombArmed: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    // ★ 联机对局：对方的落子 = 本局「AI 的那一步」
    LanMatch.setUndoHandlers(() => { this.askLanUndo(); }, (ok: boolean) => { if (ok) { this.applyLanUndo(); } });
    LanMatch.setGiveHandler(() => { this.status = TG('对方让先，你先落子'); });
    LanMatch.setItemHandler((d: string) => {
      const i: number = Number.parseInt(d, 10);
      if (isNaN(i) || i < 0 || i >= 9) { return; }
      const b: number[] = this.cells.slice();
      if (b[i] !== this.myColor()) { return; }
      b[i] = 0;
      this.cells = b;
      this.steps = this.history.length;
      this.status = TG('对手用干扰炸掉你一子');
    });
    LanMatch.setHandler((d: string) => {
      const i: number = Number.parseInt(d, 10);
      if (isNaN(i) || this.over || this.finished || this.valAt(i) !== 0) {
        return;
      }
      const nx: number[] = this.cells.slice();
      nx[i] = AI;
      this.cells = nx;
      this.steps = this.steps + 1;
      this.history.push(i);
      if (!this.checkEnd()) {
        this.status = TG('轮到你，点一格落 ✕');
      }
    });
    this.reset();
    this.runWhyTest();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (!LanMatch.isActive() && Hint.demoOnce('GTicTacToe')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    // ★ 2026-11-08：棋盘锁死 3×3（见字段注释）—— 重开时也别再按难度放大
    this.diffTotal = 3;
    this.reset();
  }

  aboutToDisappear(): void {
    this.cleanup();
  }

  private cleanup(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
    if (this.aiTimer >= 0) {
      clearTimeout(this.aiTimer);
      this.aiTimer = -1;
    }
  }

  private reset(): void {
    this.history = [];
    this.cleanup();
    // ★★ 2026-10-13 修复：原来写死 CELLS=9 ⇒ 棋盘 4×4 时数组不够长 ✗
    //   改成按实际边长开（难度可以改棋盘大小）
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    this.cells = new Array<number>(n2 * n2).fill(0);
    this.winLine = [];
    this.score0 = 0;
    this.steps = 0;
    this.seconds = 0;
    this.thinking = false;
    this.over = false;
    this.finished = false;
    // ★ 2026-12-15（check_reset_leak）：跨局状态残留 —— 炸弹每方每局 1 枚、且默认不处于待选状态。
    //   原来只清棋盘不清道具：点了「干扰」进入待选（bombArmed=true）但还没落子就重开，
    //   新一局 tap() 会先命中 `if (this.bombArmed)` 分支，而空棋盘上没有对手子可炸，
    //   于是点任何格都只回一句「请点击对手的一枚棋子」并 return —— 先手直接软锁。
    //   reset() 是新局唯一入口，棋盘与道具一起清。
    this.bombLeft = 1;
    this.bombArmed = false;
    this.status = TG('你先手，点一格落 ✕');
    this.startAt = Date.now();
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      if (!this.over && !this.finished) {
        this.seconds = this.seconds + 1;
      }
    }, TICK_MS);
  }

  private valAt(i: number): number {
    return i >= 0 && i < this.cells.length ? this.cells[i] : 0;
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // ═══════════ 演示动画（项目 C）═══════════
  // 沙盒规则：跑 Hint.DEMO_STEPS 步或一旦 over 就立刻停，然后 reset()
  //   ⇒ 演完就是干净开局，成绩/记录不可能被污染
  // ═══════════ 演示动画 · 三拍（2026-11-01 批量铺）
  // ★ 为什么改：旧版是 `demoStep()` 里一个 tick 直接 `autoStep()`，
  //   匀速连发 ⇒ 玩家看到的是"格子自己在变"，不知道在演什么。
  //   新版分三拍：引导(720ms) → 执行(280ms) → 结果(1150ms)，3 轮 ≈ 6.5 秒。
  // ★ 不计分：演示前快照，结束或一碰屏幕时原样恢复。
  private demoBeat(): number {
    if (this.demoId < 0) { return -1; }

    if (this.demoPhase === 0) {
      if (this.demoRound >= 3) { this.demoFinish(); return -1; }
      // ★★ 2026-11-01：演示文案改用**游戏自己算出来的提示**（computeHint 的 zh）。
      //   原来这里写的是通用的「看清楚：这是第 N 步」，等于什么都没说；
      //   而每款游戏本来就知道"这一步该指哪里"，它的 zh 就是最好的演示文案。
      //   算不出来（预算超时/无解）时才退回通用文案。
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
    // ★★ 2026-11-01 修回归：演示**自然结束**时也必须 reset。
    //   否则棋盘停在"演示玩过的状态"、分数是演示加的分 —— 玩家一进来就是残局。
    //   （第一版模板漏了这一句，333 款全部中招；真机"步数 1/25"就是它。）
    this.reset();
  }

  private demoStop(): void {
    if (this.demoId >= 0) {
      Demo.stop(this.demoId);
      this.demoId = -1;
    }
    this.demoFinish();   // 里面已 reset，不再重复
  }

  private demoStart(): void {
    if (this.demoId >= 0) { return; }
    this.demoPhase = 0;
    this.demoRound = 0;
    this.demoMsg = TG('看清楚：接下来演示给你看');
    this.demoId = Demo.run((_p: number) => this.demoBeat());
  }

  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    if (this.thinking || this.finished || this.humanMove() < 0) {
      return true;                       // 电脑在想 / 已结束 / 没有空格 ⇒ 这一拍不动
    }
    this.tap(this.humanMove());
    return !this.over;
  }

  /** 代打与提示共用：从「我」这边选一格（① 直接赢 ② 堵对手 ③ 启发式） */
  private humanMove(): number {
    const n: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const size: number = n * n;
    for (let i = 0; i < size; i++) {
      if (this.cells[i] !== 0) {
        continue;
      }
      const t: number[] = this.cells.slice();
      t[i] = HUMAN;
      if (winnerOf(t) === HUMAN) {
        return i;                       // ① 这一手就能连成
      }
    }
    for (let i = 0; i < size; i++) {
      if (this.cells[i] !== 0) {
        continue;
      }
      const t: number[] = this.cells.slice();
      t[i] = AI;
      if (winnerOf(t) === AI) {
        return i;                       // ② 电脑下一手就能连 ⇒ 必须先堵
      }
    }
    let best: number = -1;
    let bestV: number = -1e9;
    for (let i = 0; i < size; i++) {
      if (this.cells[i] !== 0) {
        continue;
      }
      const v: number = this.linePot(i, HUMAN) * 2 + this.linePot(i, AI) * 1.5;
      if (v > bestV) {
        bestV = v;
        best = i;
      }
    }
    return best;
  }

  /** 经过第 i 格、还没被对手占的线，累计「自己已有几子」的平方（越接近成线越贵） */
  private linePot(i: number, who: number): number {
    let sum: number = 0;
    for (let k = 0; k < LINES.length; k++) {
      const L: number[] = LINES[k];
      if (L[0] !== i && L[1] !== i && L[2] !== i) {
        continue;
      }
      let mine: number = 0;
      let blocked: boolean = false;
      for (let j = 0; j < 3; j++) {
        const v: number = L[j] < this.cells.length ? this.cells[L[j]] : 0;
        if (v === who) {
          mine++;
        } else if (v !== 0) {
          blocked = true;
        }
      }
      if (!blocked) {
        sum = sum + (mine + 1) * (mine + 1);
      }
    }
    return sum;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.finished) {
      return Hint.none('none');
    }
    if (this.thinking) {
      return Hint.make([], TG('电脑正在想，等它落子再看'),
        'The computer is thinking', t0);
    }
    const i: number = this.humanMove();
    if (i < 0) {
      return Hint.none('none');
    }
    const n: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const r: string = String(Math.floor(i / n) + 1);
    const c: string = String(i % n + 1);
    const probe: number[] = this.cells.slice();
    probe[i] = HUMAN;
    const wins: boolean = winnerOf(probe) === HUMAN;
    const t2: number[] = this.cells.slice();
    t2[i] = AI;
    const mustBlock: boolean = winnerOf(t2) === AI;
    if (wins) {
      return Hint.make([i],
        TG2('落第 {0} 行第 {1} 列 —— 这一手直接连成 ✕', r, c),
        'Play row ' + r + ', column ' + c + ' to win', t0);
    }
    if (mustBlock) {
      return Hint.make([i],
        TG2('电脑下一手就能连 —— 必须堵第 {0} 行第 {1} 列', r, c),
        'Block at row ' + r + ', column ' + c, t0);
    }
    return Hint.make([i],
      TG2('落第 {0} 行第 {1} 列：既是最长的自己的线，也最挡电脑', r, c),
      'Play row ' + r + ', column ' + c, t0);
  }

  private askAuto(): void {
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
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  private oppColor(): number { return this.myColor() === HUMAN ? AI : HUMAN; }

  private myColor(): number { return LanMatch.mySide() === Side.HOST ? HUMAN : AI; }

  private canLanUndo(): boolean {
    if (!LanMatch.isActive() || this.over || this.finished || this.thinking || this.history.length === 0) { return false; }
    const last: number = this.history[this.history.length - 1];
    return last >= 0 && this.cells[last] === this.myColor();
  }

  private askLanUndo(): void {
    promptAction.showDialog({
      title: TG('悔棋'),
      message: TG('对手请求悔棋，同意吗？'),
      buttons: [{ text: TG('拒绝'), color: '#888888' }, { text: TG('同意'), color: '#2E7D32' }]
    }).then((res: promptAction.ShowDialogSuccessResponse) => {
      if (res.index === 1) {
        this.applyLanUndo();
        LanMatch.answerUndo(true);
      } else {
        LanMatch.answerUndo(false);
      }
    }).catch(() => { LanMatch.answerUndo(false); });
  }

  private applyLanUndo(): void {
    if (this.history.length === 0) { return; }
    const idx: number = this.history[this.history.length - 1];
    const removed: number = this.cells[idx];
    this.history.splice(this.history.length - 1, 1);
    const b: number[] = this.cells.slice();
    if (idx >= 0 && idx < b.length) { b[idx] = 0; }
    this.cells = b;
    this.steps = this.history.length;
    this.over = false;
    this.finished = false;
    const owner: Side = removed === this.myColor() ? LanMatch.mySide()
      : (LanMatch.mySide() === Side.HOST ? Side.GUEST : Side.HOST);
    LanMatch.setTurn(owner);
    this.status = TG('已同意悔棋，该你落子');
  }

  private tap(i: number): void {
    if (this.over || this.finished || this.thinking) {
      return;
    }
    // ★ 联机时：不是我的回合就不接受点击
    if (LanMatch.isActive() && !LanMatch.myTurn()) {
      this.status = TG('等对手落子…');
      return;
    }
    // ★ 炸弹分支必须在「格子已被占用就 return」之前：
    //   它点的正是对方已经落下的子，先挡掉就永远炸不到（真机 2026-12-12 抓到）
    if (this.bombArmed) {
      if (this.cells[i] !== this.oppColor()) {
        this.status = TG('请点击对手的一枚棋子');
        return;
      }
      const b: number[] = this.cells.slice();
      b[i] = 0;
      this.cells = b;
      this.bombArmed = false;
      this.bombLeft = 0;
      this.steps = this.history.length;
      LanMatch.sendItem(String(i));
      LanMatch.setTurn(LanMatch.mySide() === Side.HOST ? Side.GUEST : Side.HOST);
      this.status = TG('已炸掉对方一子，等对手');
      return;
    }
    if (this.valAt(i) !== 0) {
      return;
    }
    const next: number[] = this.cells.slice();
    next[i] = HUMAN;
    this.cells = next;
    this.steps = this.steps + 1;
    this.history.push(i);
    // ★ 联机时：把这一步发给对方，然后**不跑 AI**（对手就是那个人）
    if (LanMatch.isActive()) {
      LanMatch.record(String(i));
      if (this.checkEnd()) {
        return;
      }
      this.status = TG('等对手落子…');
      return;
    }
    if (this.checkEnd()) {
      return;
    }
    this.thinking = true;
    this.status = TG('电脑在想…');
    this.aiTimer = setTimeout(() => {
      this.aiTimer = -1;
      this.aiTurn();
    }, AI_DELAY);
  }

  /**
   * ★★★ 2026-11-08（lead）：棋盘锁 3×3 之后**难度改由「AI 强度」体现**（三档）：
   *   · 简单（0）：随机落子，但**能赢就赢、要被赢就堵**（避开明显输，符合"简单但不送"）
   *   · 普通（1）：贪心 —— 赢 > 堵对手 > 连子潜力（`linePot` 加权，与原来的提示逻辑同源）
   *   · 困难（2）：**完整 minimax**（α-β，3×3 上不会输）—— 就是本款原来的唯一策略
   *   ⚠️ 棋盘大小仍是 3×3 不变（`LINES` 写死 8 条 3×3 线，见 diffTotal 注释）。
   */
  private aiLevel(): number {
    const d: number = GameDiff.of('tic_tac_toe');
    return d < 0 ? 0 : (d > 2 ? 2 : d);
  }

  /** 简单档：随机 + 只做「必赢/必堵」两件事 */
  private easyMove(): number {
    const n: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const size: number = n * n;
    for (let i = 0; i < size; i++) {
      if (this.cells[i] !== 0) { continue; }
      const t: number[] = this.cells.slice();
      t[i] = AI;
      if (winnerOf(t) === AI) { return i; }          // 能赢就赢
    }
    for (let i = 0; i < size; i++) {
      if (this.cells[i] !== 0) { continue; }
      const t: number[] = this.cells.slice();
      t[i] = HUMAN;
      if (winnerOf(t) === HUMAN) { return i; }       // 要被赢就堵
    }
    const empty: number[] = [];
    for (let i = 0; i < size; i++) {
      if (this.cells[i] === 0) { empty.push(i); }
    }
    return empty.length === 0 ? -1 : empty[Math.floor(Math.random() * empty.length)];
  }

  /**
   * 普通档：贪心（赢 > 堵 > 连子潜力加权）**+ 1 成整步乱走**。
   * ★ 为什么加这 1 成：3×3 上"纯贪心"对会下的人几乎等价于 minimax（模拟 400 局人类胜率 0%），
   *   难度就和「困难」没区别了。加 10% 乱走后三档才拉得开（人类=本款 hint 的启发式，400 局/档）：
   *   **简单 人类胜率 49% / 普通 24% / 困难 0%**。
   */
  private greedyMove(): number {
    const n: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const size: number = n * n;
    if (Math.random() < 0.10) {
      const e: number[] = [];
      for (let i = 0; i < size; i++) {
        if (this.cells[i] === 0) { e.push(i); }
      }
      if (e.length > 0) { return e[Math.floor(Math.random() * e.length)]; }
    }
    for (let i = 0; i < size; i++) {
      if (this.cells[i] !== 0) { continue; }
      const t: number[] = this.cells.slice();
      t[i] = AI;
      if (winnerOf(t) === AI) { return i; }
    }
    for (let i = 0; i < size; i++) {
      if (this.cells[i] !== 0) { continue; }
      const t: number[] = this.cells.slice();
      t[i] = HUMAN;
      if (winnerOf(t) === HUMAN) { return i; }
    }
    let best: number = -1; let bestV: number = -1e9;
    for (let i = 0; i < size; i++) {
      if (this.cells[i] !== 0) { continue; }
      const v: number = this.linePot(i, AI) * 2 + this.linePot(i, HUMAN) * 1.5;
      if (v > bestV) { bestV = v; best = i; }
    }
    return best;
  }

  /** 按难度选策略 */
  /** 一步的「为什么」：连成三子 / 挡住你的三 / 占中心 / 布局（纯函数） */
  private whyTicTacToe(code: number): string {
    if (code === 1) { return TG('连成三子'); }
    if (code === 2) { return TG('挡住你的三'); }
    if (code === 3) { return TG('占中心'); }
    return TG('布局');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyTicTacToe(1) === TG('连成三子');
    const b: boolean = this.whyTicTacToe(2) === TG('挡住你的三');
    const c: boolean = this.whyTicTacToe(3) === TG('占中心');
    const d: boolean = this.whyTicTacToe(4) === TG('布局');
    console.info('TICTACTOEWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL'));
  }

  /** 落子能挡对手的成三吗 */
  private blocksLine(i: number): boolean {
    for (let k = 0; k < LINES.length; k++) {
      const L: number[] = LINES[k];
      if (L.indexOf(i) < 0) { continue; }
      let h: number = 0;
      let empty: number = 0;
      for (let q = 0; q < 3; q++) {
        if (L[q] === i) { continue; }
        if (this.cells[L[q]] === HUMAN) { h++; } else if (this.cells[L[q]] === 0) { empty++; }
      }
      if (h === 2 && empty === 0) { return true; }
    }
    return false;
  }

  private aiMove(): number {
    const lv: number = this.aiLevel();
    if (lv >= 2) {
      return bestMove(this.cells, this.diffTotal);   // 困难：完整 minimax（原行为）
    }
    if (lv === 1) {
      return this.greedyMove();                      // 普通：贪心
    }
    return this.easyMove();                          // 简单：随机 + 必赢/必堵
  }

  private aiTurn(): void {
    if (this.over || this.finished) {
      return;
    }
    const move: number = this.aiMove();
    let whyCode: number = 4;
    if (move >= 0) {
      const block: boolean = this.blocksLine(move);
      const next: number[] = this.cells.slice();
      next[move] = AI;
      const wins: boolean = winnerOf(next) === AI;
      this.cells = next;
      this.steps = this.steps + 1;
      whyCode = wins ? 1 : (block ? 2 : (move === 4 ? 3 : 4));
    }
    this.thinking = false;
    if (!this.checkEnd()) {
      this.status = TG('AI：') + this.whyTicTacToe(whyCode) + ' · ' + TG('轮到你，点一格落 ✕');
    }
  }

  /** 结算检查；返回是否已分出结果 */
  private checkEnd(): boolean {
    const w: number = winnerOf(this.cells);
    if (w !== 0) {
      const line: number[] = [];
      for (let i = 0; i < LINES.length; i++) {
        const L: number[] = LINES[i];
        if (this.cells[L[0]] === w && this.cells[L[1]] === w && this.cells[L[2]] === w) {
          line.push(L[0]);
          line.push(L[1]);
          line.push(L[2]);
        }
      }
      this.winLine = line;
      this.over = true;
      this.thinking = false;
      if (w === HUMAN) {
        this.score0 = 100;
        this.status = TG('🎉 三子连线，你赢了！');
        this.finish(true);
      } else {
        this.score0 = 0;
        this.status = TG('电脑连线了，再来一局？');
        this.finish(false);
      }
      return true;
    }
    if (full(this.cells, this.diffTotal > 1 ? this.diffTotal : 2)) {
      this.over = true;
      this.thinking = false;
      this.score0 = 40;
      this.status = TG('平局，谁也没连成');
      this.finish(false);
      return true;
    }
    return false;
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    this.cleanup();
    const r: GameResult = {
      gameId: 'tic_tac_toe',
      solved: solved,
      score: this.score0,
      durationMs: Date.now() - this.startAt,
      levelReached: this.steps
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  /**
   * 棋盘边长(vp)：宽度与可用高度取小者 —— 不许 aspectRatio 自行决定高度。
   *
   * ★★★ 2026-10-30 为什么改：原来是 `.width('82%')` + `.aspectRatio(1)`，
   *   **没有任何高度约束**：平板横屏 853×533 上 82% × 813 ≈ 667vp 宽
   *   （813 = 853 − 左右 padding 各 20），aspectRatio 把高也锁成 667vp，
   *   而这块地方真正能用的高只有 ~425vp（533 − 顶栏 88 − 底 padding 20）
   *   ⇒ **溢出 1.57 倍**：
   *   下面的按钮/状态被挤出屏外，点不到。
   *   （第 452 轮只扫了 `width('100%')` 那一族，`width('8x%')` 这一族一直漏着）
   *
   * reserve 怎么算（本文件）：
   *   顶栏 88 + 底 padding 20 + 信息行 56（实测：卡片上下 padding 10 + 两行字）
   *   + 38（提示/AI 代打条，在棋盘上方）
   *   + 板下 3 行 = 状态文字 20 + 按钮行 46 + 判定说明 17 = 83
   *   + 子元素间隙：6 个子元素 ⇒ 5 × 16vp = 80
   *   ⇒ reserve = 88 + 20 + 56 + 38 + 83 + 80 = 365
   *   · 手机竖 420×744 ⇒ min(380, 379) = 379
   *   · 平板横 853×533 ⇒ min(813, 168) = 168
   *   · 平板竖 800×1280 ⇒ min(768, 915) = 768
   */
  private boardPx(reserve: number): number {
    const w: number = Math.max(160, Bp.width - 40);
    const h: number = Math.max(160, Bp.height - reserve);
    return Math.min(w, h);
  }

  build() {
    Column({ space: Space.xs }) {
      if (this.replayOn && LanMatch.isActive()) {
        Text(LanMatch.replayText().length > 0 ? LanMatch.replayText() : TG('还没有落子'))
          .fontSize(FontSize.xs)
          .fontColor(this.theme.inkSoft)
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
      }
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
        showHint: true,
        onHintTap: () => { this.askHint(); },
        onAutoTap: () => { this.askAuto(); },
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text(true ? TG('得分') : (false ? TG('步数') : TG('用时')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(true ? String(this.score0)
        : (false ? String(this.steps) : (this.seconds + Sec())))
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
        Text(false ? TG('得分') : (true ? TG('步数') : TG('用时')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(false ? String(this.score0)
        : (true ? String(this.steps) : (this.seconds + Sec())))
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
        Text(false ? TG('得分') : (false ? TG('步数') : TG('用时')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(false ? String(this.score0)
        : (false ? String(this.steps) : (this.seconds + Sec())))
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

      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        Button(TG('悔棋'))
      .visibility(LanMatch.isActive() ? Visibility.Visible : Visibility.None)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.sm)
        .fontColor(this.theme.ink)
        .backgroundColor(this.theme.surfaceAlt)
        .borderRadius(Radius.md)
        .width('31%').margin({ bottom: Space.xs })
        .height(Cell.of(46))
        .onClick(() => {
          if (!LanMatch.isActive() || !this.canLanUndo()) { return; }
          Haptics.tap();
          LanMatch.requestUndo();
        })

      Button(TG('干扰'))
      .visibility(LanMatch.isActive() && this.bombLeft > 0 && this.steps > 0 ? Visibility.Visible : Visibility.None)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.sm)
        .fontColor(this.theme.ink)
        .backgroundColor(this.theme.surfaceAlt)
        .borderWidth(this.bombArmed ? 2 : 1)
        .borderColor(this.bombArmed ? Palette.amber : this.theme.line)
        .borderRadius(Radius.md)
        .width('31%').margin({ bottom: Space.xs })
        .height(Cell.of(46))
        .onClick(() => {
          if (!LanMatch.isActive() || this.bombLeft <= 0 || this.steps <= 0) { return; }
          if (!LanMatch.myTurn()) { this.status = TG('等对手落子…'); return; }
          Haptics.tap();
          this.bombArmed = !this.bombArmed;
          this.status = this.bombArmed ? TG('请点击对手的一枚棋子') : TG('轮到你，点一格落 ✕');
        })

      Button(TG('复盘'))
      .visibility(LanMatch.isActive() && this.steps > 0 ? Visibility.Visible : Visibility.None)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.sm)
        .fontColor(this.theme.ink)
        .backgroundColor(this.theme.surfaceAlt)
        .borderRadius(Radius.md)
        .width('31%').margin({ bottom: Space.xs })
        .height(Cell.of(46))
        .onClick(() => {
          Haptics.tap();
          this.replayOn = !this.replayOn;
        })

      Button(TG('让先'))
      .visibility(LanMatch.isActive() && this.steps === 0 ? Visibility.Visible : Visibility.None)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.sm)
        .fontColor(this.theme.ink)
        .backgroundColor(this.theme.surfaceAlt)
        .borderRadius(Radius.md)
        .layoutWeight(1)
        .height(Cell.of(46))
        .onClick(() => {
          if (!LanMatch.isActive() || this.steps > 0) { return; }
          Haptics.tap();
          LanMatch.sendGive();
          this.status = TG('已让先，对方先落子');
        })

      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.sm)
          .fontColor(Palette.primaryInk)
          .backgroundColor(Palette.primary)
          .borderRadius(Radius.md)
          .width('31%').margin({ bottom: Space.xs })
          .height(KEY_H)
          .onClick(() => {
            Haptics.tap();
            this.reset();
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L720'; })
          .onBlur(() => { if (this.tvFocus === 'L720') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L720'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        Button(TG('我认输'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.sm)
          .fontColor(this.theme.inkSoft)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .width('31%').margin({ bottom: Space.xs })
          .height(KEY_H)
          .enabled(!this.over && !this.finished)
          .onClick(() => {
            Haptics.tap();
            if (!this.over && !this.finished) {
              this.over = true;
              this.status = TG('已认输');
              this.finish(false);
            }
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L740'; })
          .onBlur(() => { if (this.tvFocus === 'L740') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L740'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); if (!this.over && !this.finished) { this.over = true; this.status = TG('已认输'); this.finish(false); } }); })
      }
      .width('100%')

      Column({ space: GAP }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: GAP }) {
            ForEach(this.rowIdx(), (c: number) => {
              Stack() {
              Text(this.markOf((r * this.diffTotal + c)))
              .fontSize(FontSize.xxxl)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.valAt((r * this.diffTotal + c)) === HUMAN ? Palette.rose : Palette.sky)
              }
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.cellBg((r * this.diffTotal + c)))
              .borderRadius(Radius.md)
              .scale({ x: this.inWin((r * this.diffTotal + c)) ? 1.05 : 1, y: this.inWin((r * this.diffTotal + c)) ? 1.05 : 1 })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              .onClick(() => {
              Haptics.tick();
              this.tap((r * this.diffTotal + c));
              })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L684'; })
              .onBlur(() => { if (this.tvFocus === 'L684') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L684'))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((r * this.diffTotal + c)); }); })
            }, (c: number) => 'c' + c)
          }
          .width('100%')
        }, (r: number) => 'r' + r)
      }
      // ★ 2026-10-30：宽高都从「可用高度」反推（见 boardPx 注释），不再让 aspectRatio 决定高度
      .width(this.boardPx(LanMatch.isActive() ? 425 : 365))
      .height(this.boardPx(LanMatch.isActive() ? 425 : 365))
      .alignSelf(ItemAlign.Center)
      .padding(Space.sm)
      .backgroundColor('#1AEC4899')
      .borderRadius(Radius.lg)

      Text(this.status)
        .fontSize(FontSize.md)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.over ? Palette.emerald : this.theme.inkSoft)
        .width('100%')
        .textAlign(TextAlign.Center)


      Text(this.aiLevel() >= 2 ? TG('电脑走的是最优解，最好的结果是平局')
        : (this.aiLevel() === 1 ? TG('电脑会贪心，但也会看漏，试试能不能赢')
          : TG('电脑这一档是乱走的，赢它不难')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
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





  private markOf(i: number): string {
    const v: number = this.valAt(i);
    return v === 0 ? '' : (v === HUMAN ? '✕' : '○');
  }

  private inWin(i: number): boolean {
    for (let k = 0; k < this.winLine.length; k++) {
      if (this.winLine[k] === i) {
        return true;
      }
    }
    return false;
  }

  private cellBg(i: number): string {
    if (this.inWin(i)) {
      return this.theme.isDark ? '#1E3A2F' : '#D1FAE5';
    }
    return this.theme.surface;
  }
}
