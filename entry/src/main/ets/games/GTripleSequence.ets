/** 三重序列 📈（id: triple_sequence）
 * 三行光点各自按固定节拍循环（周期 2/3/4 不等），一次猜出三行的下一拍位置；
 * 5 拍猜中 ≥11 个 ⇒ 通关，否则失败。 */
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
const ROWS: number[] = [0, 1, 2];
const CELLS: number[] = [0, 1, 2, 3, 4, 5];
const STEPS: number = 5;
const NEED: number = 11;
const PAUSE: number = 700;
@Component
export struct GTripleSequence {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：STEPS 按难度换算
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
  @State private diffTotal: number = GameDiff.sizeNow(STEPS);
  onFinish: (r: GameResult) => void = () => {};
  @State periods: number[] = [];
  @State step: number = 0;
  @State picks: number[] = [];
  @State lastAns: number[] = [];
  @State lastPick: number[] = [];
  @State hits: number = 0;
  @State rounds: number = 0;
  @State over: boolean = false;
  @State won: boolean = false;
  @State note: string = '';
  private startAt: number = 0;
  private done: boolean = false;
  private timer: number = -1;
  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GTripleSequence')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(STEPS);
     this.reset(); }
  aboutToDisappear(): void { this.clearTimer(); }
  private clearTimer(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; }
  }
  private reset(): void {
    this.clearTimer();
    const p: number[] = [];
    for (let i = 0; i < ROWS.length; i++) { p.push(2 + Math.floor(Math.random() * 3)); }
    this.periods = p;
    this.step = 0; this.picks = [-1, -1, -1]; this.lastAns = []; this.lastPick = [];
    this.hits = 0; this.rounds = 0; this.over = false; this.won = false; this.done = false;
    this.note = TG('每行节拍不同，猜出下一拍亮在哪一格'); this.startAt = Date.now();
  }
  private beacon(i: number): number {
    return i < this.periods.length ? this.step % this.periods[i] : -1;
  }
  /** 代打/提示共用：第 i 行下一拍该点的格（judge 里就是 (step + 1) % periods[i]） */
  private ansAt(i: number): number {
    return i < this.periods.length ? (this.step + 1) % this.periods[i] : -1;
  }

  /** 代打：还有哪一行没点（全点完就 0，等 judge 的定时器） */
  private autoRow(): number {
    for (let i = 0; i < ROWS.length; i++) {
      if (this.picks.length > i && this.picks[i] < 0) {
        return i;
      }
    }
    return 0;
  }

  private autoCol(): number {
    return this.ansAt(this.autoRow());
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
    if (this.picks.indexOf(-1) < 0) {
      return true;
    }
    this.pick(this.autoRow(), this.autoCol());
    return !this.over;
  }

  // 答案 = (step + 1) % periods[i]（judge 里就是这么比的），报的是格号内容
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.picks.indexOf(-1) < 0) {
      return Hint.none('none');
    }
    const cells: number[] = [];
    const parts: string[] = [];
    for (let i = 0; i < ROWS.length; i++) {
      const c: number = this.ansAt(i);
      if (c < 0) {
        return Hint.none('none');
      }
      cells.push(i * CELLS.length + c);
      // ★★★ 2026-11-01 i18n 断点：硬拼行列 ⇒ 改字典模板（「格」用「列」模板，语义同）
      parts.push(TG2('第 {0} 行第 {1} 列', i + 1, c + 1));
    }
    return Hint.make(cells, TG2('三行各点：{0}', parts.join('、')),
      'Tap ' + parts.join(' / '), t0);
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

  private pick(i: number, c: number): void {
    if (this.over || this.picks[i] >= 0) { return; }
    const p: number[] = this.picks.slice();
    p[i] = c;
    this.picks = p;
    if (this.picks.indexOf(-1) < 0) { this.judge(); }
  }
  private judge(): void {
    let hit: number = 0;
    const ans: number[] = [];
    for (let i = 0; i < ROWS.length; i++) {
      const a: number = (this.step + 1) % this.periods[i];
      ans.push(a);
      if (a === this.picks[i]) { hit++; }
    }
    this.hits += hit;
    this.lastAns = ans; this.lastPick = this.picks.slice();
    this.note = TG2('本轮 {0}/3 · 累计 {1}/{2}', String(hit), String(this.hits), String(NEED));
    this.clearTimer();
    this.timer = setTimeout(() => {
      this.timer = -1;
      this.lastAns = []; this.lastPick = [];
      this.step++; this.rounds++; this.picks = [-1, -1, -1];
      if (this.rounds >= this.diffTotal) { this.finish(this.hits >= NEED); }
    }, PAUSE);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true; this.over = true; this.won = solved;
    this.clearTimer();
    const r: GameResult = {
      gameId: 'triple_sequence', solved: solved, score: this.hits * 20,
      durationMs: Date.now() - this.startAt, levelReached: this.hits
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  private shown(i: number): number {
    if (this.lastPick.length > i) { return this.lastPick[i]; }
    return this.picks.length > i ? this.picks[i] : -1;
  }
  private markColor(i: number): string {
    if (this.lastPick.length > i) {
      return this.lastPick[i] === this.lastAns[i] ? Palette.emerald : Palette.rose;
    }
    return Palette.primary;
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
      Text(TG2('第 {0}/{1} 拍 · 命中 {2}', String(Math.min(this.rounds + 1, this.diffTotal)),Digits(String(this.diffTotal), this.langCode),Digits(String(this.hits), this.langCode)) +
        TG2('/{0} · 三行各点一格', String(NEED)))
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%')
        .padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md)
      Column({ space: Space.sm }) {
        ForEach(ROWS, (i: number) => {
          this.line(i)
        }, (i: number) => 'ln' + i)
      }
      .width('100%').padding(Space.sm).backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.lg).shadow(Shadow.card)
      Text(this.note).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
        .textAlign(TextAlign.Center).width('100%')
      Button(this.over ? (this.won ? TG('再来一局 🎉') : TG('再试一次')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md)
        .fontColor(Accent.inkOn(this.won ? Palette.emerald : Palette.primary)).borderRadius(Radius.md).width('100%').height(Cell.of(46))
        .backgroundColor(this.won ? Palette.emerald : Palette.primary)
        .onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L314'; })
        .onBlur(() => { if (this.tvFocus === 'L314') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L314'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }
  @Builder
  line(i: number) {
    Row({ space: Space.xs }) {
      ForEach(CELLS, (c: number) => {
        this.cell(i, c)
      }, (c: number) => 'tc' + i + '_' + c)
    }
    .width('100%').justifyContent(FlexAlign.Center)
  }
  /** ★ 2026-11-18（判据 2907）：格子尺寸**由算式保证**，不靠 layoutWeight/aspectRatio 分配。
   *   原因：宽度驱动的格子在矮屏上高度也跟着满宽推算 ⇒ 底行溢出 48px。*/
  private cp(): number {
    // ★ 2026-11-18（判据 2925）：**只按高度算会在宽屏上横向溢出**。
    //   实测：折叠屏 2224 宽、Bp.height≈832 ⇒ 原式得 184vp=552px × 6 列 = 3312px > 2224 ⇒ 横向爆掉。
    //   ⇒ 取「高度预算」与「宽度预算」的**较小者**。
    const byH: number = Math.floor((Bp.height - 280) / ROWS.length);
    const byW: number = Math.floor((Bp.width - 80) / CELLS.length);
    return Math.max(36, Math.min(byH, byW));
  }
  @Builder
  cell(i: number, c: number) {
    Stack() {
      Text(c === this.beacon(i) ? '●' : '').fontSize(FontSize.xxs).fontColor(Accent.inkOn(c === this.beacon(i) ? Palette.primary : this.theme.surface))
    }
    .width(this.cp()).height(this.cp()).borderRadius(Radius.xs)
    .backgroundColor(c === this.beacon(i) ? Palette.primary : this.theme.surface)
    .borderWidth(this.shown(i) === c ? 3 : 0).borderColor(this.markColor(i))
    .animation({ duration: Motion.fast, curve: Motion.snap() })
    // ★ 2026-10-15 补动画：ForEach 重建的元素加 transition（否则是硬切）
    .transition(TransitionEffect.OPACITY.animation({ duration: Motion.fast, curve: Motion.snap() })
      .combine(TransitionEffect.scale({ x: 0.85, y: 0.85 })))
    .onClick(() => { Haptics.tick(); this.pick(i, c); })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'L346'; })
    .onBlur(() => { if (this.tvFocus === 'L346') { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'L346', Radius.xs))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick(i, c); }); })
  }
}
