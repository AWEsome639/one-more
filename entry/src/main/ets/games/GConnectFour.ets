/**
 * 四子棋 —— 7 列 × 6 行，轮流投子，先连成四个（横竖斜）者胜
 *
 * 玩法：点最上面一行的箭头/任意一列 ⇒ 你的 🔴 落到该列最底下；电脑回一手 🟡
 * 胜负：你先连四 ⇒ solved=true；电脑先连四或棋盘填满 ⇒ solved=false
 */

import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { LanMatch, Side } from '../core/LanMatch';
import { promptAction } from '@kit.ArkUI';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const COLS: number = 7;
const ROWS: number = 6;
const ME: number = 1;
const AI: number = 2;
const AI_DELAY: number = 420;

function range(n: number): number[] {
  const a: number[] = [];
  for (let i = 0; i < n; i++) {
    a.push(i);
  }
  return a;
}

@Component
export struct GConnectFour {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：棋盘边长（原 ROWS=6）
  //   ⚠️ 渲染原本用 ForEach(this.rows)，已改成 ForEach(this.rowIdx())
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
  @State private diffTotal: number = GameDiff.sizeNow(6);

  /** 0..diffTotal-1（读 @State 建依赖） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private moves: number = 0;
  /** 联机悔棋：按落子顺序记格号 */
  private history: number[] = [];
  @State private msg: string = TG('点一列投子');
  @State private over: boolean = false;
  /** 干扰：每方 1 枚，炸掉某列最上面的对方棋子（不消耗本回合） */
  @State private bombLeft: number = 1;
  @State private bombArmed: boolean = false;
  /** 复盘面板（联机两端历史一致） */
  @State private replayOn: boolean = false;
  @State private won: boolean = false;
  @State private busy: boolean = false;
  private aiWinPick: boolean = false;
  private aiBlockPick: boolean = false;
  @State private winLine: number[] = [];

  private startAt: number = 0;
  private finished: boolean = false;
  private aiTimer: number = -1;
  private rows: number[] = range(this.diffTotal);
  private cols: number[] = range(COLS);

  /** 棋盘实际宽度（vp）：宽度受父容器与 maxHeight 双重约束，三角行必须跟它同宽。 */
  private boardW(): number {
    const rows: number = Math.max(1, this.diffTotal);
    const ratio: number = COLS / rows;
    const avail: number = Math.max(120, Bp.width - Space.lg * 2);
    const maxH: number = Math.max(140, Bp.height - 420);
    return Math.min(avail, maxH * ratio);
  }

  aboutToAppear(): void {
    LanRace.noteStart();
    this.runWhyTest();  // ★ 竞速模式：本局开始计时
    // ★ 联机对局：对方走 AI 那一方 —— 收到列号就当成「电脑的那一步」应用
    LanMatch.setUndoHandlers(() => { this.askLanUndo(); }, (ok: boolean) => { if (ok) { this.applyLanUndo(); } });
    LanMatch.setItemHandler((d: string) => { this.onRemoteItem(Number(d)); });
    LanMatch.setHandler((d: string) => {
      const c: number = Number.parseInt(d, 10);
      if (isNaN(c) || this.over) {
        return;
      }
      const r: number = this.dropRow(this.cells, c);
      if (r < 0) {
        return;
      }
      if (this.place(r, c, AI)) {
        this.end(false);          // 对手连成四子 ⇒ 我输
        return;
      }
      if (this.moves >= this.diffTotal * COLS) {
        this.end(false);
        return;
      }
      this.msg = TG('轮到你落子');
    });
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (!LanMatch.isActive() && Hint.demoOnce('GConnectFour')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(6);
    this.reset();
  }

  aboutToDisappear(): void {
    this.clearTimer();
  }

  private clearTimer(): void {
    if (this.aiTimer >= 0) {
      clearTimeout(this.aiTimer);
      this.aiTimer = -1;
    }
  }

  private idx(r: number, c: number): number {
    return r * COLS + c;
  }

  private reset(): void {
    this.clearTimer();
    this.cells = new Array<number>(this.diffTotal * COLS).fill(0);
    this.moves = 0;
    this.history = [];
    this.history = [];
    this.over = false;
    this.won = false;
    this.busy = false;
    this.winLine = [];
    this.msg = TG('点一列投子');
    this.finished = false;
    this.startAt = Date.now();
  }

  /** 该列最下面那个空格的行号；列满返回 -1 */
  private dropRow(b: number[], c: number): number {
    for (let r = this.diffTotal - 1; r >= 0; r--) {
      if (b[this.idx(r, c)] === 0) {
        return r;
      }
    }
    return -1;
  }

  /** 以 (r,c) 为端点朝 (dr,dc) 方向连了几个同色 */
  private runLen(b: number[], r: number, c: number, dr: number, dc: number, who: number): number {
    let n: number = 0;
    let rr: number = r + dr;
    let cc: number = c + dc;
    while (rr >= 0 && rr < this.diffTotal && cc >= 0 && cc < COLS && b[this.idx(rr, cc)] === who) {
      n++;
      rr += dr;
      cc += dc;
    }
    return n;
  }

  /** 落子后是否连成四；是则把这条线写进 out */
  private isWin(b: number[], r: number, c: number, who: number, out: number[]): boolean {
    const dirs: number[][] = [[0, 1], [1, 0], [1, 1], [1, -1]];
    for (let d = 0; d < dirs.length; d++) {
      const dr: number = dirs[d][0];
      const dc: number = dirs[d][1];
      const a: number = this.runLen(b, r, c, dr, dc, who);
      const bb: number = this.runLen(b, r, c, -dr, -dc, who);
      if (a + bb + 1 >= 4) {
        out.splice(0, out.length);
        for (let k = -bb; k <= a; k++) {
          out.push(this.idx(r + dr * k, c + dc * k));
        }
        return true;
      }
    }
    return false;
  }

  private myColor(): number { return LanMatch.mySide() === Side.HOST ? ME : AI; }

  private canLanUndo(): boolean {
    if (!LanMatch.isActive() || this.over || this.busy || this.history.length === 0) { return false; }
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
    this.moves = this.history.length;
    this.over = false;
    this.won = false;
    this.winLine = [];
    const owner: Side = removed === this.myColor() ? LanMatch.mySide()
      : (LanMatch.mySide() === Side.HOST ? Side.GUEST : Side.HOST);
    LanMatch.setTurn(owner);
    this.msg = TG('已同意悔棋，该你落子');
  }

  private place(r: number, c: number, who: number): boolean {
    const b: number[] = this.cells.slice();
    b[this.idx(r, c)] = who;
    const line: number[] = [];
    const win: boolean = this.isWin(b, r, c, who, line);
    this.cells = b;
    this.moves++;
    this.history.push(this.idx(r, c));
    if (win) {
      this.winLine = line;
    }
    return win;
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
    if (this.busy) {
      return true;
    }
    this.tap(this.bestCol());
    return !this.over;
  }

  /** 代打/提示共用：给「我」选一列（① 我能赢 ② 堵电脑 ③ 两层预判） */
  private bestCol(): number {
    const b: number[] = this.cells;
    let pick: number = -1;
    for (let c = 0; c < COLS; c++) {
      const r: number = this.dropRow(b, c);
      if (r < 0) {
        continue;
      }
      const t: number[] = b.slice();
      t[this.idx(r, c)] = ME;
      const ln: number[] = [];
      if (this.isWin(t, r, c, ME, ln)) {
        return c;
      }
    }
    for (let c2: number = 0; c2 < COLS; c2++) {
      const r2: number = this.dropRow(b, c2);
      if (r2 < 0) {
        continue;
      }
      const t2: number[] = b.slice();
      t2[this.idx(r2, c2)] = AI;
      const ln2: number[] = [];
      if (this.isWin(t2, r2, c2, AI, ln2)) {
        pick = c2;
        break;
      }
    }
    if (pick >= 0) {
      return pick;
    }
    let bestS: number = -1e9;
    const center: number = Math.floor(COLS / 2);
    for (let c3: number = 0; c3 < COLS; c3++) {
      const r3: number = this.dropRow(b, c3);
      if (r3 < 0) {
        continue;
      }
      const t3: number[] = b.slice();
      t3[this.idx(r3, c3)] = ME;
      let oppWins: number = 0;
      for (let c4: number = 0; c4 < COLS; c4++) {
        const r4: number = this.dropRow(t3, c4);
        if (r4 < 0) {
          continue;
        }
        const t4: number[] = t3.slice();
        t4[this.idx(r4, c4)] = AI;
        const ln4: number[] = [];
        if (this.isWin(t4, r4, c4, AI, ln4)) {
          oppWins = oppWins + 1;
        }
      }
      let myWins: number = 0;
      for (let c5: number = 0; c5 < COLS; c5++) {
        const r5: number = this.dropRow(t3, c5);
        if (r5 < 0) {
          continue;
        }
        const t5: number[] = t3.slice();
        t5[this.idx(r5, c5)] = ME;
        const ln5: number[] = [];
        if (this.isWin(t5, r5, c5, ME, ln5)) {
          myWins = myWins + 1;
        }
      }
      const s: number = myWins * 80 - (oppWins > 0 ? 100000 : 0) - oppWins * 500 + (10 - Math.abs(c3 - center));
      if (s > bestS) {
        bestS = s;
        pick = c3;
      }
    }
    return pick;
  }

  /** 提示：报「下第几列」（列号就是玩家要点的东西） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.busy) {
      return Hint.none(TG('等电脑落子'));
    }
    const c: number = this.bestCol();
    if (c < 0) {
      return Hint.none('none');
    }
    return Hint.make([c],
      TG2('下第 {0} 列（从左数）', String(c + 1)),
      TG2('Play column {0} from the left', String(c + 1)), t0);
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

  private tap(c: number): void {
    // 干扰已上膛：炸掉该列最上面的对方棋子（必须在落子逻辑之前）
    if (this.bombArmed && LanMatch.isActive() && this.bombLeft > 0 && LanMatch.myTurn()) {
      const tr: number = this.topRowOf(c);
      if (tr >= 0 && this.cells[this.idx(tr, c)] === AI) {
        Haptics.tap();
        this.bombArmed = false;
        this.bombLeft = this.bombLeft - 1;
        const b: number[] = this.cells.slice();
        b[this.idx(tr, c)] = 0;
        this.cells = b;
        LanMatch.sendItem(String(c));
        return;
      }
      this.bombArmed = false;
      return;
    }
    if (this.over || this.busy) {
      return;
    }
    const r: number = this.dropRow(this.cells, c);
    if (r < 0) {
      this.msg = TG('这一列满了，换一列');
      return;
    }
    // ★ 联机时：不是我的回合就不接受点击
    if (LanMatch.isActive() && !LanMatch.myTurn()) {
      this.msg = TG('等对手落子…');
      return;
    }
    if (this.place(r, c, ME)) {
      this.end(true);
      return;
    }
    // ★ 联机时：把这一列发给对方，然后**不跑 AI**（对手就是那个人）
    if (LanMatch.isActive()) {
      LanMatch.record(String(c));
      this.msg = TG('等对手落子…');
      return;
    }
    if (this.moves >= this.diffTotal * COLS) {
      this.end(false);
      return;
    }
    this.busy = true;
    this.msg = TG('电脑思考中…');
    this.clearTimer();
    this.aiTimer = setTimeout(() => {
      this.aiTimer = -1;
      this.aiTurn();
    }, AI_DELAY);
  }

  /** 收到对方干扰：炸掉该列最上面的我方棋子 */
  onRemoteItem(c: number): void {
    const tr: number = this.topRowOf(c);
    if (tr >= 0 && this.cells[this.idx(tr, c)] === ME) {
      const b: number[] = this.cells.slice();
      b[this.idx(tr, c)] = 0;
      this.cells = b;
      Haptics.tap();
    }
  }

  /** 某列最上面（r 最小）的棋子行；空列 -1 */
  private topRowOf(c: number): number {
    for (let r = 0; r < this.diffTotal; r++) {
      if (this.cells[this.idx(r, c)] !== 0) {
        return r;
      }
    }
    return -1;
  }

  /** 一步的「为什么」（纯函数，可复算） */
  private whyC4(win: boolean, block: boolean, col: number): string {
    if (win) { return TG('连成四子'); }
    if (block) { return TG('挡住你的四'); }
    const center: number = Math.floor(COLS / 2);
    if (Math.abs(col - center) <= 1) { return TG('占中'); }
    return TG('扩张');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyC4(true, false, 0) === TG('连成四子');
    const b: boolean = this.whyC4(false, true, 0) === TG('挡住你的四');
    const c: boolean = this.whyC4(false, false, Math.floor(COLS / 2)) === TG('占中');
    const d: boolean = this.whyC4(false, false, 0) === TG('扩张');
    console.log('C4WHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL') + ' win=' + String(a) + ' block=' + String(b));
  }

  private aiTurn(): void {
    if (this.over) {
      return;
    }
    const b: number[] = this.cells;
    // ① 自己能赢就赢 ② 对方能赢就堵 ③ 否则按"离中心近"加权随机
    let pick: number = -1;
    for (let c = 0; c < COLS; c++) {
      const r: number = this.dropRow(b, c);
      if (r < 0) {
        continue;
      }
      const t: number[] = b.slice();
      t[this.idx(r, c)] = AI;
      const line: number[] = [];
      if (this.isWin(t, r, c, AI, line)) {
        pick = c;
        this.aiWinPick = true;
        break;
      }
    }
    if (pick < 0) {
      for (let c = 0; c < COLS; c++) {
        const r: number = this.dropRow(b, c);
        if (r < 0) {
          continue;
        }
        const t: number[] = b.slice();
        t[this.idx(r, c)] = ME;
        const line: number[] = [];
        if (this.isWin(t, r, c, ME, line)) {
          pick = c;
          this.aiBlockPick = true;
          break;
        }
      }
    }
    if (pick < 0) {
      // ★★ 2026-10-13 AI 拔高（奥森：「电脑的水平实在是太低了」）
      //   原来兜底 = 「离中心近 + 随机」⇒ 纯 1 层贪心，看不到"我下这里你就造双威胁"
      //   改成【两层预判】：给每列算分，选最不容易被反杀的
      //     · 我下完之后，对手【能立刻赢的列数】> 0 ⇒ 这手是送死，重罚
      //     · 我下完之后，对手【能造双威胁的点数】越多 ⇒ 越危险，中罚
      //     · 我自己的"三连带空"威胁数 ⇒ 加分（进攻）
      //     · 离中心近 ⇒ 小加权（保留原来的合理部分）
      //   依据：knowledge/cards/棋类AI-算法与难度分级.md §一③
      let best: number = -1e9;
      let pickBest: number = -1;
      const center: number = Math.floor(COLS / 2);
      for (let c = 0; c < COLS; c++) {
        const r: number = this.dropRow(b, c);
        if (r < 0) {
          continue;
        }
        const t: number[] = b.slice();
        t[this.idx(r, c)] = AI;

        // ① 对手在我下完之后，能立刻赢的列数
        let oppWins: number = 0;
        for (let c2 = 0; c2 < COLS; c2++) {
          const r2: number = this.dropRow(t, c2);
          if (r2 < 0) {
            continue;
          }
          const t2: number[] = t.slice();
          t2[this.idx(r2, c2)] = ME;
          const ln: number[] = [];
          if (this.isWin(t2, r2, c2, ME, ln)) {
            oppWins++;
          }
        }

        // ② 我自己的威胁数（几步之内能连四的机会）
        let myThreats: number = 0;
        for (let c3 = 0; c3 < COLS; c3++) {
          const r3: number = this.dropRow(t, c3);
          if (r3 < 0) {
            continue;
          }
          const t3: number[] = t.slice();
          t3[this.idx(r3, c3)] = AI;
          const ln3: number[] = [];
          if (this.isWin(t3, r3, c3, AI, ln3)) {
            myThreats++;
          }
        }

        const score: number = myThreats * 60           // 进攻：我下一步能赢的点
          - (oppWins > 0 ? 100000 : 0)                 // ★ 送给对手立刻赢 ⇒ 几乎禁用
          - oppWins * 500                              // 对手能赢的点越少越好
          + (10 - Math.abs(c - center));               // 保留"靠中心"的小加权
        if (score > best) {
          best = score;
          pickBest = c;
        }
      }
      if (pickBest >= 0) {
        pick = pickBest;
      }
    }
    if (pick < 0) {
      this.end(false);
      return;
    }
    const rr: number = this.dropRow(this.cells, pick);
    if (this.place(rr, pick, AI)) {
      this.end(false);
      return;
    }
    this.busy = false;
    if (this.moves >= this.diffTotal * COLS) {
      this.end(false);
      return;
    }
    this.msg = TG('AI：') + this.whyC4(this.aiWinPick, this.aiBlockPick, pick) + ' · '
      + TG2('轮到你了（第 {0} 手）', (this.moves + 1));
    this.aiWinPick = false;
    this.aiBlockPick = false;
  }

  private end(playerWon: boolean): void {
    this.over = true;
    this.won = playerWon;
    this.busy = false;
    this.clearTimer();
    this.msg = playerWon ? TG("🎉 连成四个，你赢了！") : (LanMatch.isActive() ? TG("对手赢了，再来一局") : TG("电脑赢了，再来一局"));
    const r: GameResult = {
      gameId: 'connect_four',
      solved: playerWon,
      score: playerWon ? Math.max(60, 300 - this.moves * 4) : 0,
      durationMs: Date.now() - this.startAt,
      levelReached: this.moves
    };
    if (!this.finished) {
      this.finished = true;
      LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
      this.onFinish(r);
    }
  }

  build() {
    Column({ space: Space.sm }) {
      Row() {
        Button(TG('悔棋'))
          .fontSize(FontSize.xs)
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .height(Cell.of(32))
          .layoutWeight(1)
          .visibility(LanMatch.isActive() ? Visibility.Visible : Visibility.None)
          .onClick(() => {
            if (!LanMatch.isActive() || !this.canLanUndo()) { return; }
            Haptics.tap();
            LanMatch.requestUndo();
          })
      }
      .width('100%')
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
        Text((TG('手数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.moves), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.primary))
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('你 🔴'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.countOf(ME)))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text(((LanMatch.isActive() ? TG('对手') : TG('电脑')) + ' 🟡')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.countOf(AI)))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('复盘'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text('↺').fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1.1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        .visibility(LanMatch.isActive() ? Visibility.Visible : Visibility.None)
        .onClick(() => { Haptics.tap(); this.replayOn = !this.replayOn; })
      }
      .width('100%')

      // 复盘面板（联机）——放统计行下、棋盘上方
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

      // 落子按钮行
      // ★ 2026-11-29（视觉审计 #1）：三角按「内容整宽」均分，而棋盘被 maxHeight 限宽
      //   ⇒ 折叠屏/横屏上 7 个 ▼ 与棋盘 7 列错位（最外侧悬在棋盘外）。
      //   修法：给三角行套一个与棋盘同宽的容器（maxWidth = 棋盘推出来的宽），再按列等分。
      Column() {
        Row({ space: 2 }) {
          ForEach(this.cols, (c: number) => {
            Text('▼')
              .accessibilityLevel('no')
              .fontSize(FontSize.sm)
              .fontColor(this.theme.inkFaint)
              .textAlign(TextAlign.Center)
              .layoutWeight(1)
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L634'; })
              .onBlur(() => { if (this.tvFocus === 'L634') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L634'))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap(c); }); })
              .onClick(() => {
                Haptics.tick();
                this.tap(c);
              })
          }, (c: number) => 't' + c)
        }
        .width('100%')
        .padding({ left: Space.xs, right: Space.xs })
      }
      .width('100%')
      .constraintSize({ maxWidth: this.boardW() })

      // 让先：开局前把先手让给对方（C4 的回合完全由 LanMatch.myTurn() 判定）
      Button(TG('让先'))
      .visibility(LanMatch.isActive() && this.moves === 0 ? Visibility.Visible : Visibility.None)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.sm)
        .fontColor(this.theme.ink)
        .backgroundColor(this.theme.surfaceAlt)
        .borderRadius(Radius.md)
        .width('100%')
        .height(Cell.of(46))
        .onClick(() => {
          if (!LanMatch.isActive() || this.moves > 0) { return; }
          Haptics.tap();
          LanMatch.sendGive();
        })

      // 干扰：炸掉某列最上面的对方棋子（每方 1 枚，不消耗本回合）
      Button(TG('干扰'))
      .visibility(LanMatch.isActive() && this.bombLeft > 0 && this.moves > 0 ? Visibility.Visible : Visibility.None)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.sm)
        .fontColor(this.theme.ink)
        .backgroundColor(this.theme.surfaceAlt)
        .borderRadius(Radius.md)
        .width('100%')
        .height(46)
        .onClick(() => {
          if (!LanMatch.isActive() || this.bombLeft <= 0 || this.moves <= 0) { return; }
          if (!LanMatch.myTurn()) { return; }
          Haptics.tap();
          this.bombArmed = !this.bombArmed;
        })

      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md)
        .fontColor(Palette.primaryInk)
        .backgroundColor(Palette.primary)
        .borderRadius(Radius.md)
        .width('100%')
        .height(Cell.of(46))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L705'; })
        .onBlur(() => { if (this.tvFocus === 'L705') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L705'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })

      Column({ space: 2 }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: 2 }) {
            ForEach(this.cols, (c: number) => {
              Stack() {
              if (this.cells.length > (this.idx(r, c)) && this.cells[(this.idx(r, c))] !== 0) {
              Row()
              .width('78%')
              .aspectRatio(1)
              .backgroundColor(this.cells[(this.idx(r, c))] === ME ? Palette.rose : Palette.amber)
              .borderRadius(Radius.full)
              .border({
              width: this.winLine.indexOf((this.idx(r, c))) >= 0 ? 3 : 0,
              color: Palette.emerald
              })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              // ★ 2026-10-15 补动画：ForEach 重建的元素加 transition（否则是硬切）
              .transition(TransitionEffect.OPACITY.animation({ duration: Motion.fast, curve: Motion.snap() })
                .combine(TransitionEffect.scale({ x: 0.85, y: 0.85 })))
              }
              }
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.theme.surface)
              .borderRadius(Radius.full)
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L670'; })
              .onBlur(() => { if (this.tvFocus === 'L670') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L670', Radius.full))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((c)); }); })
              .onClick(() => {
              Haptics.tick();
              this.tap((c));
              })
            }, (c: number) => 'c' + c)
          }
          .width('100%')
          .layoutWeight(1)
        }, (r: number) => 'r' + r)
      }
      .width('100%')
      .aspectRatio(COLS / this.diffTotal)
      // ★ 2026-10-31 真机：宽驱动 + 无高度上限 ⇒ 横屏 853×533 上棋盘撑到 813vp 高，
      //   把「重开」等按钮挤出屏幕。限高让它按 aspectRatio 反推宽度。
      .constraintSize({ maxHeight: Math.max(140, Bp.height - 420) })
      .padding(Space.xs)
      .backgroundColor(Palette.primary)
      .borderRadius(Radius.lg)
      .shadow(Shadow.card)

      Text(this.msg)
        .fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })


      Text(TG('点任意一列（或箭头）投子，横、竖、斜先连成四个就赢'))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }

  private countOf(who: number): number {
    let n: number = 0;
    for (let i = 0; i < this.cells.length; i++) {
      if (this.cells[i] === who) {
        n++;
      }
    }
    return n;
  }




}
