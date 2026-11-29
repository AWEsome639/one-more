/**
 * 坐标绘图 📊
 * 玩法：网格是 5×5 画布，按给出的坐标顺序依次点格子，点完就围出一个菱形。
 * 坐标写作（列, 行），列从左往右 1→5、行从上往下 1→5。
 * 胜负：8 个点全部按顺序点亮 = 通关；点错 3 次 = 失败。
 */
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { Bp } from '../core/Bp';
import { FontSize, Space, Radius, Palette, Motion, Theme, Cell } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';

const N: number = 5;
const NEED: number = 8;
const LIVES: number = 3;
const CELL: number = 46;
const RC: number[] = [0, 1, 2, 3, 4];
/** 菱形轮廓的 8 个点：(列, 行)，均为 0 基 */
const PX: number[] = [2, 3, 4, 3, 2, 1, 0, 1];
const PY: number[] = [0, 1, 2, 3, 4, 3, 2, 1];

@Component
export struct GGraphCoordinatePlot {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（lives）：LIVES 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.livesNow(LIVES);
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  onFinish: (r: GameResult) => void = () => {};

  @State private done: boolean[] = [];
  @State private step: number = 0;
  @State private wrong: number = 0;
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private note: string = '';

  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GGraphCoordinatePlot')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.livesNow(LIVES);
     this.reset(); }

  private reset(): void {
    const flags: boolean[] = [];
    for (let i = 0; i < N * N; i++) { flags.push(false); }
    this.done = flags;
    this.step = 0;
    this.wrong = 0;
    this.over = false;
    this.won = false;
    this.note = TG(TG(TG('照坐标顺序点，把菱形围出来 ✏️')));
    this.startAt = Date.now();
  }

  private hintList(): string {
    let s: string = '';
    for (let i = 0; i < NEED; i++) {
      s = s + '(' + (PX[i] + 1) + ',' + (PY[i] + 1) + ')';
      if (i < NEED - 1) { s = s + '→'; }
    }
    return s;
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
    if (this.step >= NEED) {
      return true;
    }
    this.tap(PY[this.step] * N + PX[this.step]);
    return !this.over;
  }

  /** 提示：按顺序报下一个点（坐标是内容，不是下标） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.step >= NEED) {
      return Hint.none('none');
    }
    const c: number = PX[this.step] + 1;
    const r: number = PY[this.step] + 1;
    const i: number = PY[this.step] * N + PX[this.step];
    return Hint.make([i],
      TG2('下一个点 ({0},{1})（列 {0} 行 {1}）', String(c), String(r)),
      TG2('Next point ({0},{1})', String(c), String(r)), t0);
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
    if (this.over) { return; }
    if (this.done[i]) {
      this.note = TG(TG(TG('这里已经画过了 ✏️')));
      return;
    }
    const need: number = this.step;
    const col: number = i % N;
    const row: number = Math.floor(i / N);
    if (col === PX[need] && row === PY[need]) {
      const flags: boolean[] = this.done.slice();
      flags[i] = true;
      this.done = flags;
      this.step++;
      if (this.step >= NEED) {
        this.note = TG(TG(TG('菱形画完，通关 🎉')));
        this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
        return;
      }
      this.note = TG2('好，下一个 ({0},{1}) ✅', (PX[this.step] + 1), (PY[this.step] + 1));
      return;
    }
    this.wrong++;
    this.note = TG2('不是这个点 ✏️（失误 {0}/{1}）', this.wrong, this.diffTotal);
    if (this.wrong >= this.diffTotal) {
      this.finish(false);
    }
  }

  private finish(solved: boolean): void {
    this.over = true;
    this.won = solved;
    this.note = solved ? TG("菱形画完，通关 🎉") : TG("画歪三次，这局结束 😵");
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish({
      gameId: 'graph_coordinate_plot',
      solved: solved,
      score: solved ? 40 + this.step * 6 - this.wrong * 10 : this.step * 5,
      durationMs: Date.now() - this.startAt,
      levelReached: this.step + 1
    });
  }

  build() {
    Column({ space: Space.xs }) {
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
      // ★ 2026-11-07（剩余提示缺口 C 类）：错误上限原来完全不可见 —— 玩家不知道还能错几次
      Text(TG2('　违规 {0}/{1}', this.wrong, this.diffTotal)).fontSize(FontSize.sm)
        .fontColor(this.wrong >= this.diffTotal - 1 ? Palette.rose : this.theme.inkSoft)
        .visibility(Bp.tinyScreen() || Bp.isWatch() ? Visibility.None : Visibility.Visible)
      Text(TG2("已绘 {0}/{1}", this.step, NEED))
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%')
      Text(TG2('指令：{0}', this.hintList()))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%')
      Column({ space: Space.xs }) {
        ForEach(RC, (r: number) => {
          Row({ space: Space.xs }) {
            ForEach(RC, (c: number) => {
              this.tile(r * N + c)
            }, (c: number) => 'c' + c)
          }.width('100%')
        }, (r: number) => 'r' + r)
      }.width('100%')
      Text(this.note)
        .fontSize(FontSize.xs)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() }).fontColor(this.theme.inkFaint)
        .width('100%').textAlign(TextAlign.Center)
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.tap(44))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L300'; })
        .onBlur(() => { if (this.tvFocus === 'L300') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L300'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => { Haptics.tap(); this.reset(); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

  @Builder
  tile(i: number) {
    Stack() {
      Text(this.done[i] ? '🔸' : '')
        .fontSize(FontSize.sm)
    }
    .layoutWeight(1).height(CELL)
    .backgroundColor(this.done[i] ? Palette.amber : this.theme.surface).animation({ duration: Motion.fast, curve: Motion.snap() })
    .borderRadius(Radius.sm)
    .borderWidth(1).borderColor(this.theme.line)
    .animation({ duration: Motion.fast, curve: Motion.snap() })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'L323'; })
    .onBlur(() => { if (this.tvFocus === 'L323') { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'L323', Radius.sm))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap(i); }); })
    .onClick(() => { Haptics.tick(); this.tap(i); })
  }
}
