/**
 * 多米诺拼盘（Dominosa）🧩
 *
 * 规则：点两个相邻格子把它们配成一块骨牌；每种点数组合（0-0 … 3-3，共 10 种）只能用一次。
 * 胜负：铺满棋盘且 10 种骨牌各不相同 = 通关；步数用尽 = 失败。
 */

import { Bp } from '../core/Bp';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2, TG4 } from '../core/GameI18n';
// ★ 2026-10-23 第二期：通用提示层
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const H: number = 4;
const W: number = 5;
const NV: number = 4;
const TOTAL: number = 10;
const MAX_MOVES: number = 80;

function shuffleArr(a: number[]): void {
  for (let i = a.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: number = a[i];
    a[i] = a[j];
    a[j] = t;
  }
}

/** 用「最靠前的空格」配对的回溯铺砖，必然能铺满 4×5 */
function domFill(used: boolean[], partner: number[]): boolean {
  let f: number = -1;
  for (let i = 0; i < H * W; i++) {
    if (!used[i]) {
      f = i;
      break;
    }
  }
  if (f < 0) {
    return true;
  }
  used[f] = true;
  const r: number = Math.floor(f / W);
  const c: number = f - r * W;
  const opts: number[] = [];
  if (c + 1 < W && !used[f + 1]) {
    opts.push(f + 1);
  }
  if (r + 1 < H && !used[f + W]) {
    opts.push(f + W);
  }
  shuffleArr(opts);
  for (let k = 0; k < opts.length; k++) {
    const j: number = opts[k];
    used[j] = true;
    partner[f] = j;
    partner[j] = f;
    if (domFill(used, partner)) {
      return true;
    }
    partner[f] = -1;
    partner[j] = -1;
    used[j] = false;
  }
  used[f] = false;
  return false;
}

@Component
export struct GDominosa {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：TOTAL 按难度换算（简单/普通/困难）
  /**
   * ★★★ 2026-10-23 修「尺寸陷阱」第 20 个（这一类的第一次"两种难度都不可通关"）：
   *   棋盘固定 4×5 = 20 格 ⇒ 永远只能配成 10 对骨牌。
   *   但 diffTotal = sizeNow(TOTAL) = 7/10/13，
   *   而胜利条件是 `paired() === diffTotal`：
   *     · 简单 7：盘上 20 格，配到 10 也 != 7 ⇒ **永远赢不了**
   *     · 困难 13：最多 10 对，凑不到 13 ⇒ **永远赢不了**
   *   ⇒ 只有普通档（正好 10）能通关。
   *
   *   修法：**对数固定为 TOTAL=10**（棋盘决定的），
   *   难度改到**步数上限**上（MAX_MOVES 本来就是为此准备的）。
   */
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
  @State private diffTotal: number = TOTAL;
  /** 本局可用步数：简单 120 / 普通 80 / 困难 56 */
  @State private moveCap: number = GDominosa.capNow();

  private static capNow(): number {
    const d: number = GameDiff.now();
    if (d === 0) {
      return 120;
    }
    if (d === 2) {
      return 56;
    }
    return 80;
  }
  onFinish: (r: GameResult) => void = () => {};

  @State private vals: number[] = [];
  @State private owner: number[] = [];   // 配对伙伴下标，-1 = 未配对
  @State private sel: number = -1;
  @State private moves: number = 0;
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private pressed: number = -1;

  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GDominosa')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.moveCap = GDominosa.capNow();
    this.reset();
  }

  private reset(): void {
    let heads: number[] = [];
    let partner: number[] = [];
    let guard: number = 0;
    while (heads.length !== this.diffTotal && guard < 30) {
      guard++;
      const used: boolean[] = new Array<boolean>(H * W).fill(false);
      partner = new Array<number>(H * W).fill(-1);
      domFill(used, partner);
      heads = [];
      for (let i = 0; i < H * W; i++) {
        if (partner[i] > i) {
          heads.push(i);
        }
      }
    }
    const codes: number[] = [];
    for (let a = 0; a < NV; a++) {
      for (let b = a; b < NV; b++) {
        codes.push(a * NV + b);
      }
    }
    shuffleArr(codes);
    const vals: number[] = new Array<number>(H * W).fill(0);
    for (let k = 0; k < heads.length && k < codes.length; k++) {
      const h: number = heads[k];
      const t: number = partner[h];
      const code: number = codes[k];
      const a: number = Math.floor(code / NV);
      const b: number = code - a * NV;
      vals[h] = a;
      vals[t] = b;
    }
    this.vals = vals;
    this.owner = new Array<number>(H * W).fill(-1);
    this.sel = -1;
    this.moves = 0;
    this.over = false;
    this.won = false;
    this.pressed = -1;
    this.startAt = Date.now();
  }

  private paired(): number {
    let n: number = 0;
    for (let i = 0; i < this.owner.length; i++) {
      if (this.owner[i] >= 0) {
        n++;
      }
    }
    return Math.floor(n / 2);
  }

  /** 重复的骨牌种类数 */
  private dups(): number {
    const seen: boolean[] = new Array<boolean>(NV * NV).fill(false);
    let dup: number = 0;
    for (let i = 0; i < this.owner.length; i++) {
      const j: number = this.owner[i];
      if (j < i) {
        continue;
      }
      let a: number = this.vals[i];
      let b: number = this.vals[j];
      if (a > b) {
        const t: number = a;
        a = b;
        b = t;
      }
      const code: number = a * NV + b;
      if (seen[code]) {
        dup++;
      } else {
        seen[code] = true;
      }
    }
    return dup;
  }

  private isSolved(): boolean {
    return this.paired() === this.diffTotal && this.dups() === 0;
  }


  /**
   * ★ 2026-10-23 第二期：多米诺拼盘提示
   *
   * 规则：把 4×5 铺满骨牌，每种 (a,b) 只能用一次。
   * 局部规则：**某个未配对的格子，只剩一个可能的配对伙伴**
   *   ⇒ 这一对必须连起来。
   *
   * 「可能的伙伴」= 上下左右未配对的邻居，且
   *   · 这对的数字组合还没被别的骨牌占用
   * 这就是严格成立的：若只剩一个候选，它必是所有解的那一对。
   */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    // 已用掉的数字组合
    const usedPair: boolean[] = new Array<boolean>(100).fill(false);
    for (let i = 0; i < H * W; i++) {
      const j: number = this.owner[i];
      if (j > i) {
        const a: number = this.vals[i];
        const b: number = this.vals[j];
        const lo: number = a < b ? a : b;
        const hi: number = a < b ? b : a;
        usedPair[lo * 10 + hi] = true;
      }
    }
    for (let i = 0; i < H * W; i++) {
      if (this.owner[i] >= 0) {
        continue;
      }
      const r: number = Math.floor(i / W);
      const c: number = i - r * W;
      const cand: number[] = [];
      if (c + 1 < W && this.owner[i + 1] < 0) {
        cand.push(i + 1);
      }
      if (c > 0 && this.owner[i - 1] < 0) {
        cand.push(i - 1);
      }
      if (r + 1 < H && this.owner[i + W] < 0) {
        cand.push(i + W);
      }
      if (r > 0 && this.owner[i - W] < 0) {
        cand.push(i - W);
      }
      // 过滤掉组合已被用掉的
      const ok: number[] = [];
      for (let k = 0; k < cand.length; k++) {
        const j: number = cand[k];
        const a: number = this.vals[i];
        const b: number = this.vals[j];
        const lo: number = a < b ? a : b;
        const hi: number = a < b ? b : a;
        if (!usedPair[lo * 10 + hi]) {
          ok.push(j);
        }
      }
      if (ok.length !== 1) {
        continue;
      }
      const j: number = ok[0];
      const r2: number = Math.floor(j / W) + 1;
      const c2: number = (j - Math.floor(j / W) * W) + 1;
      const r1: number = r + 1;
      const c1: number = c + 1;
      return Hint.make([i, j],
        TG4('第 {0} 行第 {1} 列的格子只能和第 {2} 行第 {3} 列配（换一组就重了）',
          String(r1), String(c1), String(r2), String(c2)),
        TG4('Cell row {0}, column {1} can only pair with row {2}, column {3}',
          String(r1), String(c1), String(r2), String(c2)), t0);
    }
    return Hint.none('none');
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一步看不出哪一对是唯一的'));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  /** 求解：从当前局面铺满棋盘（每种点数组合只能用一次） */
  private domSolve(used: boolean[], partner: number[], seen: boolean[], budget: number[]): boolean {
    if (budget[0] <= 0) {
      return false;
    }
    budget[0] = budget[0] - 1;
    let f: number = -1;
    for (let i = 0; i < H * W; i++) {
      if (!used[i]) {
        f = i;
        break;
      }
    }
    if (f < 0) {
      return true;
    }
    used[f] = true;
    const r: number = Math.floor(f / W);
    const c: number = f - r * W;
    const opts: number[] = [];
    if (c + 1 < W && !used[f + 1]) { opts.push(f + 1); }
    if (r + 1 < H && !used[f + W]) { opts.push(f + W); }
    if (c > 0 && !used[f - 1]) { opts.push(f - 1); }
    if (r > 0 && !used[f - W]) { opts.push(f - W); }
    for (let k = 0; k < opts.length; k++) {
      const j: number = opts[k];
      let a: number = this.vals[f];
      let b: number = this.vals[j];
      if (a > b) { const t: number = a; a = b; b = t; }
      const code: number = a * NV + b;
      if (seen[code]) { continue; }
      seen[code] = true;
      used[j] = true;
      partner[f] = j;
      partner[j] = f;
      if (this.domSolve(used, partner, seen, budget)) { return true; }
      seen[code] = false;
      used[j] = false;
      partner[f] = -1;
      partner[j] = -1;
    }
    used[f] = false;
    return false;
  }

  /** 当前局面的一整套配对（解不出 → 空数组） */
  private domPlan(): number[] {
    const n: number = H * W;
    const used: boolean[] = [];
    const partner: number[] = [];
    const seen: boolean[] = new Array<boolean>(NV * NV).fill(false);
    for (let i = 0; i < n; i++) {
      const o: number = this.owner[i];
      used.push(o >= 0);
      partner.push(o);
    }
    for (let i = 0; i < n; i++) {
      const j: number = this.owner[i];
      if (j > i) {
        let a: number = this.vals[i];
        let b: number = this.vals[j];
        if (a > b) { const t: number = a; a = b; b = t; }
        seen[a * NV + b] = true;
      }
    }
    const budget: number[] = [6000];
    if (!this.domSolve(used, partner, seen, budget)) {
      return [];
    }
    return partner;
  }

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
    const plan: number[] = this.domPlan();
    if (plan.length === 0) {
      this.sel = -1;
      return false;
    }
    if (this.sel >= 0) {
      const j: number = plan[this.sel];
      if (j < 0 || j >= plan.length) {
        this.sel = -1;
        return true;
      }
      this.tap(j);
      return !this.over;
    }
    let f: number = -1;
    for (let i = 0; i < H * W; i++) {
      if (this.owner[i] < 0 && plan[i] >= 0) {
        f = i;
        break;
      }
    }
    if (f < 0) {
      return false;
    }
    this.tap(f);
    return !this.over;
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
  private tap(i: number): void {
    if (this.over) {
      return;
    }
    const own: number[] = this.owner.slice();
    if (own[i] >= 0) {
      const j: number = own[i];
      own[i] = -1;
      own[j] = -1;
      this.owner = own;
      this.sel = -1;
      this.moves++;
      return;
    }
    if (this.sel < 0) {
      this.sel = i;
      return;
    }
    if (this.sel === i) {
      this.sel = -1;
      return;
    }
    const r1: number = Math.floor(this.sel / W);
    const c1: number = this.sel - r1 * W;
    const r2: number = Math.floor(i / W);
    const c2: number = i - r2 * W;
    const near: boolean = (r1 === r2 && Math.abs(c1 - c2) === 1) || (c1 === c2 && Math.abs(r1 - r2) === 1);
    if (!near) {
      this.sel = i;
      return;
    }
    own[this.sel] = i;
    own[i] = this.sel;
    this.owner = own;
    this.sel = -1;
    this.moves++;
    if (this.isSolved()) {
      this.over = true;
      this.won = true;
      this.finish(true);
      return;
    }
    if (this.moves >= this.moveCap) {
      this.over = true; this.won = false;
      this.finish(false);
    }
  }

  private finish(solved: boolean): void {
    const r: GameResult = {
      gameId: 'dominosa',
      solved: solved,
      score: solved ? Math.max(200, 1200 - this.moves * 10) : this.paired() * 80,
      durationMs: Date.now() - this.startAt,
      levelReached: this.paired()
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  private cellBg(i: number): string {
    if (this.owner[i] >= 0) {
      const m: number = Math.min(i, this.owner[i]);
      return Palette.wheel[m % Palette.wheel.length];
    }
    if (this.sel === i) {
      return this.theme.isDark ? '#2A2A44' : '#E0E7FF';
    }
    return this.theme.surface;
  }

  build() {
    Column({ space: Space.xxs }) {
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
      Row({ space: Space.md }) {
        Column({ space: 2 }) {
        Text((TG('已配对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.paired()) + '/' + String(this.diffTotal)))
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
        Text((TG('重复'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.dups())))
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
        Text((TG('步数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.moves), this.langCode))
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

      Column({ space: Space.xs }) {
        ForEach([0, 1, 2, 3], (r: number) => {
          Row({ space: Space.xs }) {
            ForEach([0, 1, 2, 3, 4], (c: number) => {
              Stack() {
              Text(String(this.vals[(r * W + c)]))
              .fontSize(FontSize.xxl)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.owner[(r * W + c)] >= 0 ? '#FFFFFF' : this.theme.ink)
              }
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.cellBg((r * W + c)))
              .borderRadius(Radius.sm)
              .scale({
              x: this.pressed === (r * W + c) ? Motion.pressScale : 1,
              y: this.pressed === (r * W + c) ? Motion.pressScale : 1
              })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              .onTouch((e: TouchEvent) => {
              if (e.type === TouchType.Down) {
              this.pressed = (r * W + c);
              } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
              this.pressed = -1;
              }
              })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L663'; })
              .onBlur(() => { if (this.tvFocus === 'L663') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L663', Radius.sm))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((r * W + c)); }); })
              .onClick(() => {
              Haptics.tick();
              this.tap((r * W + c));
              })
            }, (c: number) => 'dm' + r + '-' + c)
          }
          .width(Math.min(Bp.width - 2 * Space.lg, Math.max(240, Bp.height - 360)))
        }, (r: number) => 'dmr' + r)
      }
      .width('100%')
      .padding(Space.sm)
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.md)

      Row({ space: Space.md }) {
        Button(this.over ? (this.won ? TG('🎉 已通关') : TG('已结束')) : (Bp.tinyScreen() || Bp.isWatch() ? TG('点相邻两格') : TG('点相邻两格 = 一块骨牌')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.sm)
          .fontColor(this.theme.inkSoft)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(44))
          .enabled(false)
        Button(TG('提示'))
          .fontSize(FontSize.sm)
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .width(64)
          .height(44)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L697'; })
          .onBlur(() => { if (this.tvFocus === 'L697') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L697'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
          .onClick(() => {
            this.askHint();
          })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md)
          .fontColor(Palette.primaryInk)
          .backgroundColor(Palette.primary)
          .borderRadius(Radius.md)
          .width(96)
          .height(Cell.tap(44))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L711'; })
          .onBlur(() => { if (this.tvFocus === 'L711') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L711'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
          .onClick(() => {
            Haptics.tap();
            this.reset();
          })
      }
      .width('100%')

      Text(TG('骨牌上两个数字就是点数组合；同色 = 已配对（再点一次可拆开）'))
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




}
