/**
 * 数量直觉 —— 一团圆点只亮 420 ms，来不及数，只能"一眼看出"有几个
 * 胜负：10 题答对 ≥8 题通关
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
import { Tv } from '../core/Tv';

const N: number = 3;
const CELLS: number = N * N;
const ROUNDS: number = 10;
const SHOW_MS: number = 420;

const LEVELS: number[] = [2, 3, 4, 5, 5, 6, 6, 7, 8, 9];

function has(a: number[], v: number): boolean { return a.indexOf(v) >= 0; }

@Component
export struct GSubitizingRush {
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
  @State private pulse: number = 1;   // ★ 2026-10-16 得分跳动
  onFinish: (r: GameResult) => void = () => {};

  @State private dots: number[] = [];
  /**
   * ★★★ 2026-11-08 代打「不抄答案」：
   *   原来 `this.answer(this.cnt)` —— 直接读出题时存下的个数。
   *   ⇒ 改成 AI 在**圆点消失那一刻**自己数一遍（`this.dots.length`，屏幕上亮着的那些）记进 `aiCnt`，
   *     作答答自己的计数。
   */
  private aiCnt: number = 0;
  @State private cnt: number = 0;
  @State private shown: boolean = true;   // 圆点是否还亮着
  @State private round: number = 1;
  @State private right: number = 0;
  @State private best: number = 0;
  @State private pick: number = -1;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private won: boolean = false;
  private startAt: number = 0;
  private hideTo: number = -1;
  private nextTo: number = -1;
  private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GSubitizingRush')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }

  private clearAll(): void {
    if (this.hideTo >= 0) { clearTimeout(this.hideTo); this.hideTo = -1; }
    if (this.nextTo >= 0) { clearTimeout(this.nextTo); this.nextTo = -1; }
  }

  private reset(): void {
    this.clearAll();
    this.dots = []; this.cnt = 0; this.shown = true; this.round = 1; this.right = 0;
    this.best = 0; this.pick = -1;
    this.over = false; this.won = false; this.done = false;
    this.startAt = Date.now();
    this.newTrial();
  }

  /** 随机撒 n 个点，亮 420 ms 就收起 */
  private newTrial(): void {
    const n: number = LEVELS[(this.round - 1) % LEVELS.length];
    const pool: number[] = [];
    for (let i = 0; i < CELLS; i++) { pool.push(i); }
    const out: number[] = [];
    for (let i = 0; i < n; i++) {
      const j: number = Math.floor(Math.random() * pool.length);
      out.push(pool[j]);
      pool.splice(j, 1);
    }
    this.dots = out;
    this.cnt = n;
    this.shown = true;
    this.pick = -1;
    this.msg = TG(TG(TG('一眼看出有几个点')));
    this.hideTo = setTimeout(() => {
      this.hideTo = -1;
      this.aiCnt = this.dots.length;   // ★ 圆点消失的一瞬：AI 把自己看到的个数记下来
      this.shown = false;
      this.msg = TG(TG(TG('刚才有几个点？')));
    }, SHOW_MS);
  }

  /** 三个选项：正确答案 + 两个邻近数 */
  private option(k: number): number {
    const offs: number[] = [0, -1, 2];
    let v: number = this.cnt + offs[k];
    if (v < 2) { v = this.cnt + 1; }
    if (v > 9) { v = this.cnt - 2; }
    return v;
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // ═══════════ 演示动画（项目 C）═══════════
  // ★ 两条退出路径：
  //   ① 演完 6 步（demoFinish）⇒ **必须 reset()**：成绩/记录回到干净开局
  //   ② 玩家碰了（demoStop）  ⇒ **不 reset**：他们那一下就是要开始玩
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
    if (this.pick >= 0 || this.shown) {
      return true;
    }
    this.answer(this.aiCnt);
    return !this.over;
  }

  /** 提示：直接报个数 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.pick >= 0 || this.shown) {
      return Hint.none('none');
    }
    return Hint.make([], TG2('一共 {0} 个', String(this.cnt)),
      TG2('There are {0} items', String(this.cnt)), t0);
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

  private answer(v: number): void {
    if (this.over || this.pick >= 0 || this.shown) { return; }
    const truth: number = this.cnt;
    this.pick = v;
    if (v === truth) {
      this.right = this.right + 1; this.pulse = 1.045; setTimeout(() => { this.pulse = 1; }, 110);
      this.msg = '✅ 就是 ' + String(truth) + TG(' 个');
    } else {
      this.msg = '❌ 其实是 ' + String(truth) + TG(' 个');
    }
    this.nextTo = setTimeout(() => { this.nextTo = -1; this.advance(); }, 680);
  }

  private advance(): void {
    if (this.round >= this.diffTotal) {
      // ★ 第八批：简单 7 题 < 通关线 8，按题数缩放。
    const win: boolean = this.right >= Math.max(1, Math.round(8 * this.diffTotal / ROUNDS));
      this.over = true; this.won = win;
      if (this.right > this.best) { this.best = this.right; }
      this.msg = (win ? TG('🎉 通关 ') : TG('💤 结束 ')) +TG2("答对 {0}/{1} 题", String(this.right), String(this.diffTotal));
      const res: GameResult = {
        gameId: 'subitizing_rush', solved: win,
        score: this.right * 110 + (win ? 200 : 0),
        durationMs: Date.now() - this.startAt, levelReached: this.round
      };
      if (!this.done) { this.done = true; LanRace.noteDone(); this.onFinish(res); }
      return;
    }
    this.round = this.round + 1;
    this.newTrial();
  }

  build() {
    Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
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
      Row() {
        Text(TG2("题号 {0}/{1}", String(this.round), String(this.diffTotal))).fontSize(FontSize.sm).fontColor(this.theme.ink).scale({ x: this.pulse, y: this.pulse }).animation({ duration: Motion.fast, curve: Motion.snap() })
        Text(TG2('答对 {0}', String(this.right))).fontSize(FontSize.sm).fontColor(Palette.violet)
        Text(TG2('最佳 {0}', this.best > 0 ? String(this.best) : '—')).fontSize(FontSize.sm).fontColor(this.theme.ink)
      }
      .width('100%').padding(Space.sm).backgroundColor(this.theme.surface)
      .borderRadius(Radius.md).shadow(Shadow.card).justifyContent(FlexAlign.SpaceBetween)
      Column({ space: Space.xs }) {
        ForEach([0, 1, 2], (r: number) => {
          Row({ space: Space.xs }) {
            ForEach([0, 1, 2], (c: number) => {
              this.cellView(r * N + c)
            }, (c: number) => 'c' + c)
          }.width('100%')
        }, (r: number) => 'r' + r)
      }
      .width('100%').aspectRatio(1).padding(Space.sm)
      // ★ 2026-10-31 真机（横屏 853×533）：宽驱动 aspectRatio 无上限 ⇒ 棋盘撑到 813vp 高，
      //   而游戏区可用只有 377vp（屏高 533 − 顶栏 156）⇒ 下方按钮与说明整体在窗外。限高让 aspectRatio 反推宽度。
      .constraintSize({ maxHeight: Math.max(140, Bp.height - (Bp.isShort() ? 400 : 430)) })
      .backgroundColor(this.theme.isDark ? '#141414' : '#E2E8F0').borderRadius(Radius.lg)
      Text(this.msg)
        .fontSize(FontSize.md).fontColor(this.pick >= 0 ? Palette.violet : this.theme.inkSoft)
        .width('100%').textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.sm }) {
        this.optBtn(0)
        this.optBtn(1)
        this.optBtn(2)
      }.width('100%')
      Button(this.over ? TG('再来一局') : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.violet))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.violet)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L327'; })
        .onBlur(() => { if (this.tvFocus === 'L327') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L327'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      Text(TG2('判定：正确 ≥ {0}/{1}；≤ 4 个靠直觉，≥ 5 个得靠分组', String(Math.max(1, Math.round(8 * this.diffTotal / ROUNDS))), String(this.diffTotal)))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

  @Builder
  cellView(i: number) {
    Stack() {
      Text(this.shown && has(this.dots, i) ? '●' : '')
        .fontSize(FontSize.xxl).fontColor(Palette.violet)
    }
    .layoutWeight(1).aspectRatio(1).backgroundColor(this.theme.surface).borderRadius(Radius.sm)
  }

  @Builder
  optBtn(k: number) {
    Button(String(this.option(k)))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
      .fontSize(FontSize.xl).fontColor(Accent.inkOn(this.pick === this.option(k) ? Palette.primaryDeep : Palette.violet))
      .backgroundColor(this.pick === this.option(k) ? Palette.primaryDeep : Palette.violet)
      .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(56))
      .opacity(this.shown ? 0.45 : 1)
      .scale({ x: this.pick === this.option(k) ? Motion.pressScale : 1, y: this.pick === this.option(k) ? Motion.pressScale : 1 })
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .onClick(() => { Haptics.tap(); this.answer(this.option(k)); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L361'; })
      .onBlur(() => { if (this.tvFocus === 'L361') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L361'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(this.option(k)); }); })
  }
}
