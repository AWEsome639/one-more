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
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const COLS: number = 7;
const ROWS: number = 6;
const ME: number = 1;
const AI: number = 2;
const AI_DELAY: number = 420;

/** RC600：玩家提示的可解释中间量（只分析已选列，不参与选列或对手AI）。 */
interface C4Advice {
  valid: boolean;
  kind: string;
  col: number;
  row: number;
  winNow: number;
  blockNow: number;
  myNext: number;
  oppNext: number;
  centerBonus: number;
  score: number;
}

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
    // RC600：固定残局自测用6行棋盘；从普通档默认进入时执行，不改棋局/难度。
    if (this.diffTotal === ROWS) {
      this.runC4AdviceTest();
    }
    // ★ 联机对局：对方走 AI 那一方 —— 收到列号就当成「电脑的那一步」应用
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

  /** 代打/提示共用：给「我」选一列（① 我能赢 ② 堵电脑 ③ 两层预判）。RC600仅无损提取纯入参入口。 */
  private bestCol(): number {
    return this.bestColIn(this.cells);
  }

  /** RC600：与原bestCol完全相同的搜索体，接受显式棋盘供纯自测；不读改@State。 */
  private bestColIn(b: number[]): number {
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

  /** RC600：零值/非法建议占位；kind='none'时whyC4Advice不输出理由。 */
  private blankC4Advice(): C4Advice {
    return {
      valid: false, kind: 'none', col: -1, row: -1,
      winNow: 0, blockNow: 0, myNext: 0, oppNext: 0, centerBonus: 0, score: 0
    };
  }

  /** RC600：当前棋盘上who落一子即可连四的列数；纯计数，不落子。 */
  private c4ImmediateWins(b: number[], who: number): number {
    let count: number = 0;
    for (let c = 0; c < COLS; c++) {
      const r: number = this.dropRow(b, c);
      if (r < 0) { continue; }
      const t: number[] = b.slice();
      t[this.idx(r, c)] = who;
      if (this.isWin(t, r, c, who, [])) { count++; }
    }
    return count;
  }

  /**
   * RC600：只分析bestCol已选的列，不重新选择、不改棋盘。优先级与bestColIn一致：
   * win_now（我可立即连四，报当前可胜列数）；block_one/block_multi（对手当前可立即连四，
   * 报威胁列数与首堵列）；否则对该列实际执行两层评分，报myNext/oppNext/中路加分/总分。
   * 若selected不是实际取胜/封堵列或为空列，拒绝编理由返回none。
   */
  private analyzeC4(b: number[], selected: number): C4Advice {
    const none: C4Advice = this.blankC4Advice();
    if (selected < 0 || selected >= COLS) { return none; }
    const row: number = this.dropRow(b, selected);
    if (row < 0) { return none; }
    const center: number = Math.floor(COLS / 2);
    const winNow: number = this.c4ImmediateWins(b, ME);
    if (winNow > 0) {
      const tWin: number[] = b.slice();
      tWin[this.idx(row, selected)] = ME;
      if (!this.isWin(tWin, row, selected, ME, [])) { return none; }
      return {
        valid: true, kind: 'win_now', col: selected, row: row,
        winNow: winNow, blockNow: 0, myNext: 0, oppNext: 0, centerBonus: 0, score: 0
      };
    }
    const blockNow: number = this.c4ImmediateWins(b, AI);
    if (blockNow > 0) {
      const tBlock: number[] = b.slice();
      tBlock[this.idx(row, selected)] = AI;
      if (!this.isWin(tBlock, row, selected, AI, [])) { return none; }
      return {
        valid: true, kind: blockNow === 1 ? 'block_one' : 'block_multi', col: selected, row: row,
        winNow: 0, blockNow: blockNow, myNext: 0, oppNext: 0, centerBonus: 0, score: 0
      };
    }
    const after: number[] = b.slice();
    after[this.idx(row, selected)] = ME;
    const myNext: number = this.c4ImmediateWins(after, ME);
    const oppNext: number = this.c4ImmediateWins(after, AI);
    const bonus: number = 10 - Math.abs(selected - center);
    const score: number = myNext * 80 - (oppNext > 0 ? 100000 : 0) - oppNext * 500 + bonus;
    return {
      valid: true, kind: oppNext > 0 ? 'score_risky' : 'score_safe', col: selected, row: row,
      winNow: 0, blockNow: 0, myNext: myNext, oppNext: oppNext, centerBonus: bonus, score: score
    };
  }

  /** RC600：把实际分支/中间量渲染成18语透明说明；风险分支如实警告，不宣称必胜。 */
  private whyC4Advice(b: number[], selected: number): string {
    const a: C4Advice = this.analyzeC4(b, selected);
    if (!a.valid) { return ''; }
    const col: string = String(a.col + 1);
    if (a.kind === 'win_now') {
      return TG2('思路：下第 {0} 列可立刻连成四子；全场有 {1} 列能一手取胜，按从左到右取第一列。',
        col, String(a.winNow));
    }
    if (a.kind === 'block_one') {
      return TG2('思路：你现在不能一手连四；只有第 {0} 列能让对手立刻连成四子，先下这里堵住。', col);
    }
    if (a.kind === 'block_multi') {
      return TG2('思路：对手有 {1} 列能立刻连成四子，先堵从左数第一处（第 {0} 列）；但一手堵不完，不能保证守住。',
        col, String(a.blockNow));
    }
    if (a.kind === 'score_safe') {
      return TG4('思路：暂无一手胜点，按两层启发式评分选列。下第 {0} 列后：你下一手可连四 {1} 个点（×80），对手可立即连四 0 个点，中路加权 +{2}，合计 {3} 分。这是风险参考，不是必胜证明。',
        col, String(a.myNext), String(a.centerBonus), String(a.score));
    }
    if (a.kind === 'score_risky') {
      // TG4 回填 {0}..{3}；第五个值 score 由本游戏局部填入 {4}，不改共享 TG2/TG4。
      let out: string = TG4('思路：两层启发式评分选中第 {0} 列：你下一手可连四 {1} 个点（×80）；但对手仍有 {2} 个点能立即连四（每个−500，总计再−100000），中路加权 +{3}，合计 {4} 分。注意：这一手仍挡不住对手立即取胜。',
        col, String(a.myNext), String(a.oppNext), String(a.centerBonus));
      out = out.split('{4}').join(String(a.score));
      return out;
    }
    return '';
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
    // RC600：toast仍是原简短推荐；底部原msg持久显示推荐+为什么，便于慢慢读、可复算。
    if (r.ok && r.cells.length > 0) {
      const c: number = r.cells[0];
      const why: string = this.whyC4Advice(this.cells, c);
      const a: C4Advice = this.analyzeC4(this.cells, c);
      if (why.length > 0) {
        this.msg = r.zh + '\n' + why;
        console.info('C4_HINT_WHY self=ADVICE kind=' + a.kind + ' pickCol=' + String(c + 1)
          + ' row=' + String(a.row) + ' winNow=' + String(a.winNow) + ' blockNow=' + String(a.blockNow)
          + ' myNext=' + String(a.myNext) + ' oppNext=' + String(a.oppNext)
          + ' centerBonus=' + String(a.centerBonus) + ' score=' + String(a.score) + ' whyShown=true');
      }
    }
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
    // RC671：只有真实一步胜/必须堵才下事实判断；其余是评分选择，列距不能证明占中/扩张，统一中性句。
    return TG('这是当前评估给出的选择');
  }

  /** RC600：固定6行残局文本（X=我，O=对手，.=空）到棋盘；仅自测用，不写状态。 */
  private c4BoardFromRows(rows: string[]): number[] {
    const b: number[] = new Array<number>(this.diffTotal * COLS).fill(0);
    for (let r = 0; r < rows.length; r++) {
      for (let c = 0; c < COLS; c++) {
        const ch: string = rows[r].charAt(c);
        if (ch === 'X') { b[this.idx(r, c)] = ME; }
        else if (ch === 'O') { b[this.idx(r, c)] = AI; }
      }
    }
    return b;
  }

  /**
   * RC600 可复算固定残局自测：普通6行棋盘进入时运行。五局面均为重力合法落子序列的中间态，
   * 调用实际 bestColIn/analyzeC4/whyC4Advice；只读固定数组，不写@State、不落子、不跑对手AI。
   */
  private runC4AdviceTest(): void {
    const started: number = Date.now();
    const rowsWin: string[] = ['.......', '.......', '.......', '....X..', 'O...X..', 'O.X.X.O'];
    const wb: number[] = this.c4BoardFromRows(rowsWin);
    const wc: number = this.bestColIn(wb);
    const wa: C4Advice = this.analyzeC4(wb, wc);
    const wy: string = this.whyC4Advice(wb, wc);
    const t1: boolean = wc === 4 && wa.valid && wa.kind === 'win_now' && wa.col === 4 && wa.row === 2
      && wa.winNow === 1 && wa.blockNow === 0 && wy.length > 0 && wy.indexOf('{') < 0 && wy.indexOf('5') >= 0;

    const rowsOne: string[] = ['.......', 'X......', 'X......', 'O....O.', 'X....O.', 'X.OOOXX'];
    const b1: number[] = this.c4BoardFromRows(rowsOne);
    const c1: number = this.bestColIn(b1);
    const a1: C4Advice = this.analyzeC4(b1, c1);
    const y1: string = this.whyC4Advice(b1, c1);
    const t2: boolean = c1 === 1 && a1.valid && a1.kind === 'block_one' && a1.col === 1 && a1.row === 5
      && a1.blockNow === 1 && a1.winNow === 0 && y1.length > 0 && y1.indexOf('{') < 0 && y1.indexOf('2') >= 0;

    const rowsMany: string[] = ['.......', 'X......', 'X....O.', 'O....O.', 'X...XO.', 'X.OOOXX'];
    const bm: number[] = this.c4BoardFromRows(rowsMany);
    const cm: number = this.bestColIn(bm);
    const am: C4Advice = this.analyzeC4(bm, cm);
    const ym: string = this.whyC4Advice(bm, cm);
    const t3: boolean = cm === 1 && am.valid && am.kind === 'block_multi' && am.col === 1 && am.blockNow === 2
      && am.winNow === 0 && ym.length > 0 && ym.indexOf('{') < 0 && ym.indexOf('2') >= 0;

    const rowsEmpty: string[] = ['.......', '.......', '.......', '.......', '.......', '.......'];
    const be: number[] = this.c4BoardFromRows(rowsEmpty);
    const ce: number = this.bestColIn(be);
    const ae: C4Advice = this.analyzeC4(be, ce);
    const ye: string = this.whyC4Advice(be, ce);
    const t4: boolean = ce === 3 && ae.valid && ae.kind === 'score_safe' && ae.col === 3 && ae.row === 5
      && ae.myNext === 0 && ae.oppNext === 0 && ae.centerBonus === 10 && ae.score === 10
      && ye.length > 0 && ye.indexOf('{') < 0 && ye.indexOf('10') >= 0;

    const rowsRisk: string[] = ['OOX.OXO', 'OXX.XXX', 'XOO.OOO', 'OOX.XOX', 'XXOOXOX', 'XXXOOXO'];
    const br: number[] = this.c4BoardFromRows(rowsRisk);
    const cr: number = this.bestColIn(br);
    const ar: C4Advice = this.analyzeC4(br, cr);
    const yr: string = this.whyC4Advice(br, cr);
    const t5: boolean = cr === 3 && ar.valid && ar.kind === 'score_risky' && ar.col === 3 && ar.row === 3
      && ar.myNext === 1 && ar.oppNext === 1 && ar.centerBonus === 10 && ar.score === -100410
      && yr.length > 0 && yr.indexOf('{') < 0 && yr.indexOf('-100410') >= 0 && yr.indexOf('100000') >= 0;

    const ok: boolean = t1 && t2 && t3 && t4 && t5;
    console.info('C4ADVICETEST self=' + (ok ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5)
      + ' ms=' + String(Date.now() - started)
      + ' refs=win:pickCol5,row2,winNow1|block_one:pickCol2,threats1|block_multi:pickCol2,threats2|safe:pickCol4,my0,opp0,bonus10,score10|risky:pickCol4,row3,my1,opp1,bonus10,score-100410');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyC4(true, false, 0) === TG('连成四子');
    const b: boolean = this.whyC4(false, true, 0) === TG('挡住你的四');
    const c: boolean = this.whyC4(false, false, Math.floor(COLS / 2)) === TG('这是当前评估给出的选择');
    const d: boolean = this.whyC4(false, false, 0) === TG('这是当前评估给出的选择');
    console.log('C4WHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL') + ' win=' + String(a) + ' block=' + String(b) + ' neutral=' + String(c && d));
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
          .visibility(Visibility.None)
          .onClick(() => {
            // 联机不允许悔棋（奥森 2026-12-14 指示）
            this.msg = TG('联机对局不允许悔棋');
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
        .visibility(Visibility.None)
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

      // RC600：原msg可容纳“推荐+真实搜索理由”多行；正常状态短消息仍按实际行数布局。
      Text(this.msg)
        .fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(8).textOverflow({ overflow: TextOverflow.Ellipsis })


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
