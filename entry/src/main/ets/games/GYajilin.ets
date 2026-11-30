/** 矢印（Yajilin）—— 箭头提示黑格，其余白格须连成单回路（每格 2 个白邻格且整体连通）
 *  玩法：点白格涂黑；带箭头的线索格不可取消。过关判据：4 题全部成环
 */

import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const N: number = 4;
const CELLS: number = N * N;
const ROUNDS: number = 4;

interface QClue { r: number; c: number; dr: number; dc: number; n: number }
interface QPuz { black: number[]; clues: QClue[] }

/** 已用穷举验证过「补全后白格恰好成单回路」的题库 */
const PUZZLES: QPuz[] = [
  { black: [0, 6, 9, 10], clues: [{ r: 1, c: 2, dr: 1, dc: 0, n: 1 }, { r: 2, c: 1, dr: 0, dc: 1, n: 1 }] },
  { black: [0, 6, 9, 15], clues: [{ r: 0, c: 0, dr: 0, dc: 1, n: 0 }, { r: 1, c: 2, dr: 0, dc: 1, n: 0 }] },
  { black: [3, 5, 9, 10], clues: [{ r: 1, c: 1, dr: 1, dc: 0, n: 1 }, { r: 2, c: 1, dr: 0, dc: 1, n: 1 }] },
  { black: [5, 6, 9, 10], clues: [{ r: 1, c: 1, dr: 0, dc: 1, n: 1 }, { r: 1, c: 2, dr: 0, dc: -1, n: 1 }] },
  { black: [0, 1, 2, 3, 9, 10], clues: [{ r: 0, c: 0, dr: 0, dc: 1, n: 3 }, { r: 0, c: 3, dr: 0, dc: -1, n: 3 }] },
  { black: [3, 5, 7, 9, 11, 15], clues: [{ r: 0, c: 3, dr: 1, dc: 0, n: 3 }, { r: 3, c: 3, dr: -1, dc: 0, n: 3 }] }
];

@Component
export struct GYajilin {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：ROUNDS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(ROUNDS);
  onFinish: (r: GameResult) => void = () => {};

  @State private fixed: boolean[] = [];
  @State private mine: boolean[] = [];
  @State private level: number = 0;
  @State private score: number = 0;
  /** ★ 2026-10-15 得分跳动 */
  @State private scorePulse: number = 1;
  @State private over: boolean = false;
  /** ★ 2026-11-08 重入闩锁（结算函数可能被多路径调用；over 由调用方先置，不能当守卫） */
  private settled: boolean = false;
  @State private tip: string = TG('点白格涂黑，凑出单回路');

  private startAt: number = 0;
  private cur: QPuz = PUZZLES[0];

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GYajilin')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }

  private reset(): void {
    this.startAt = Date.now();
    this.score = 0;
    this.level = 0;
    this.over = false;
    this.settled = false;
    this.tip = TG('点白格涂黑，凑出单回路');
    this.load(0);
  }

  private load(lv: number): void {
    this.cur = PUZZLES[lv % PUZZLES.length];
    const lock: boolean[] = new Array<boolean>(CELLS).fill(false);
    for (let k = 0; k < this.cur.clues.length; k++) {
      const q: QClue = this.cur.clues[k];
      lock[q.r * N + q.c] = true;
    }
    this.fixed = lock;
    this.mine = new Array<boolean>(CELLS).fill(false);
  }

  private blackAt(i: number): boolean {
    return this.fixed[i] || this.mine[i];
  }

  private blackCount(): number {
    let n: number = 0;
    for (let i = 0; i < CELLS; i++) {
      if (this.blackAt(i)) { n++; }
    }
    return n;
  }

  private deg(i: number): number {
    const r: number = Math.floor(i / N);
    const c: number = i % N;
    let d: number = 0;
    if (r > 0 && !this.blackAt(i - N)) { d++; }
    if (r < N - 1 && !this.blackAt(i + N)) { d++; }
    if (c > 0 && !this.blackAt(i - 1)) { d++; }
    if (c < N - 1 && !this.blackAt(i + 1)) { d++; }
    return d;
  }

  private clueText(i: number): string {
    if (!this.fixed[i]) { return ''; }
    for (let k = 0; k < this.cur.clues.length; k++) {
      const q: QClue = this.cur.clues[k];
      if (q.r * N + q.c !== i) { continue; }
      let mark: string = '←';
      if (q.dr === 1) { mark = '↓'; } else if (q.dr === -1) { mark = '↑'; } else if (q.dc === 1) { mark = '→'; }
      return mark + String(q.n);
    }
    return '';
  }

  private cluesOk(): boolean {
    for (let k = 0; k < this.cur.clues.length; k++) {
      const q: QClue = this.cur.clues[k];
      let r: number = q.r + q.dr;
      let c: number = q.c + q.dc;
      let hit: number = 0;
      while (r >= 0 && r < N && c >= 0 && c < N) {
        if (this.blackAt(r * N + c)) { hit++; }
        r += q.dr;
        c += q.dc;
      }
      if (hit !== q.n) { return false; }
    }
    return true;
  }

  /** 白格每格度数 2 且全部连通 ⇒ 单回路 */
  private loopOk(): boolean {
    const kept: number[] = [];
    for (let i = 0; i < CELLS; i++) {
      if (!this.blackAt(i)) { kept.push(i); }
    }
    if (kept.length < 4) { return false; }
    for (let k = 0; k < kept.length; k++) {
      if (this.deg(kept[k]) !== 2) { return false; }
    }
    const seen: boolean[] = new Array<boolean>(CELLS).fill(false);
    const stack: number[] = [kept[0]];
    seen[kept[0]] = true;
    let count: number = 1;
    while (stack.length > 0) {
      const i: number = stack.pop() as number;
      const r: number = Math.floor(i / N);
      const c: number = i % N;
      const cand: number[] = [];
      if (r > 0) { cand.push(i - N); }
      if (r < N - 1) { cand.push(i + N); }
      if (c > 0) { cand.push(i - 1); }
      if (c < N - 1) { cand.push(i + 1); }
      for (let j = 0; j < cand.length; j++) {
        const q: number = cand[j];
        if (!this.blackAt(q) && !seen[q]) { seen[q] = true; count++; stack.push(q); }
      }
    }
    return count === kept.length;
  }

  /** 代打/提示共用：本题答案里还没涂黑的格子（没有一个就 -1） */
  private autoCell(): number {
    for (let k = 0; k < this.cur.black.length; k++) {
      const i: number = this.cur.black[k];
      if (!this.blackAt(i)) {
        return i;
      }
    }
    return -1;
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
    if (this.over || this.autoCell() < 0) {
      return true;
    }
    this.tap(this.autoCell());
    return !this.over;
  }

  // 真值就在 this.cur.black（题库里每题的黑格答案；settle 判单回路）
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const i: number = this.autoCell();
    if (i < 0) {
      return Hint.none('none');
    }
    let left: number = 0;
    for (let k = 0; k < this.cur.black.length; k++) {
      if (!this.blackAt(this.cur.black[k])) {
        left++;
      }
    }
    return Hint.make([i],
      // ★★★ 2026-11-01 i18n 断点：硬拼行列 ⇒ 改字典模板
      TG2('第 {0} 行第 {1} 列涂黑（本题还差 {2} 格）', Math.floor(i / N) + 1, i % N + 1, left),
      'Blacken row ' + String(Math.floor(i / N) + 1) + ', column ' + String(i % N + 1), t0);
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

  private tap(i: number): void {
    if (this.over || this.fixed[i]) { return; }
    const next: boolean[] = this.mine.slice();
    next[i] = !next[i];
    this.mine = next;
    this.settle();
  }

  private settle(): void {
    if (!this.loopOk() || !this.cluesOk()) {
      this.tip = this.cluesOk() ? TG("白格还不是单回路（每格要 2 个白邻格）") : TG("箭头计数还没满足");
      return;
    }
    this.score += 10; this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
    this.level++;
    if (this.level >= this.diffTotal) {
      this.over = true;
      this.tip = TG('全部通关 🎉');
      this.finish(true);
      return;
    }
    this.load(this.level);
    this.tip = TG2('✓ 第 {0} 题完成，继续', String(this.level));
  }

  private hint(): void {
    if (this.over) { return; }
    let target: number = -1;
    for (let k = 0; k < this.cur.black.length; k++) {
      const i: number = this.cur.black[k];
      if (target < 0 && !this.blackAt(i)) { target = i; }
    }
    if (target < 0) {
      this.tip = TG('没有可提示的格子了');
      return;
    }
    const next: boolean[] = this.mine.slice();
    next[target] = true;
    this.mine = next;
    this.score = Math.max(0, this.score - 5); this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
    this.settle();
  }

  private finish(solved: boolean): void {
    if (this.settled) {
      return;
    }
    const res: GameResult = {
      gameId: 'yajilin', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.level
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.settled = true;
    this.onFinish(res);
  }

  build() {
    Column({ space: Space.sm }) {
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
        Text((TG('进度'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.level) + '/' + String(this.diffTotal))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg)
        // ★ 得分跳动
        .scale({ x: this.scorePulse, y: this.scorePulse })
        .animation({ duration: Motion.fast, curve: Motion.spring() }).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('黑格'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.blackCount()))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')

      Column({ space: Space.xs }) {
        ForEach([0, 1, 2, 3], (r: number) => {
          Row({ space: Space.xs }) {
            ForEach([0, 1, 2, 3], (c: number) => {
              Stack() {
              Text(this.blackAt((r * N + c)) ? (this.fixed[(r * N + c)] ? this.clueText((r * N + c)) : '■') : String(this.deg((r * N + c))))
              .fontSize(this.fixed[(r * N + c)] ? FontSize.xs : FontSize.lg).fontWeight(FontWeight.Bold)
              .fontColor(this.blackAt((r * N + c)) ? '#FFFFFF' : (this.deg((r * N + c)) === 2 ? Palette.emerald : this.theme.inkSoft))
              }.layoutWeight(1).aspectRatio(1)
              .backgroundColor(this.blackAt((r * N + c)) ? (this.theme.isDark ? '#1E1E1E' : '#0F172A') : this.theme.surface)
              .borderRadius(Radius.sm).borderWidth(this.blackAt((r * N + c)) ? 0 : 2).borderColor(this.deg((r * N + c)) === 2 ? Palette.emerald : this.theme.line)
              .animation({ duration: Motion.fast, curve: Motion.snap() }).onClick(() => { Haptics.tick(); this.tap((r * N + c)); })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L429'; })
              .onBlur(() => { if (this.tvFocus === 'L429') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L429', Radius.sm))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((r * N + c)); }); })
              // ★ 2026-10-15 补动画：ForEach 重建的元素加 transition（否则是硬切）
              .transition(TransitionEffect.OPACITY.animation({ duration: Motion.fast, curve: Motion.snap() })
                .combine(TransitionEffect.scale({ x: 0.85, y: 0.85 })))
            }, (c: number) => 'y' + c)
          }.width('100%')
        }, (r: number) => 'x' + r)
      }.width('100%').aspectRatio(1).padding(Space.xs).backgroundColor(this.theme.surfaceAlt)
      // ★ 2026-10-31 真机（横屏 853×533）：宽驱动 aspectRatio 无上限 ⇒ 棋盘撑到 813vp 高，
      //   而游戏区可用只有 377vp（屏高 533 − 顶栏 156）⇒ 下方按钮与说明整体在窗外。限高让 aspectRatio 反推宽度。
      // ★ 2026-11-09：真机 dump 实测「提示」按钮到 1600（屏底）⇒ 溢出
    //   原写法 Math.max(140, Bp.height - 360) 的【下限 140 会反噬】：
    //   -360 只限制了「棋盘的 maxHeight」，没算「HUD + 说明 + 提示 + 按钮行」
    //   ⇒ 下限 140、N 360 一起调（判据 1826 + 1848 候选）
    .constraintSize({ maxHeight: Math.max(120, Bp.height - 380) })
      .borderRadius(Radius.lg).shadow(Shadow.card)

      Text(this.tip).fontSize(FontSize.xs).fontColor(this.theme.inkFaint).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Row({ space: Space.sm }) {
        Button(TG('提示 (-5)'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.sm).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Cell.tap(44))
          .enabled(!this.over).onClick(() => { Haptics.tap(); this.hint(); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L451'; })
          .onBlur(() => { if (this.tvFocus === 'L451') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L451'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.hint(); }); })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.teal))
          .backgroundColor(Palette.teal).borderRadius(Radius.md).width(96).height(Cell.tap(44)).onClick(() => { Haptics.tap(); this.reset(); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L457'; })
          .onBlur(() => { if (this.tvFocus === 'L457') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L457'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      }.width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }




}
