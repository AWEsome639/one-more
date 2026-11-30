/**
 * 切换代价（task_switching）—— 同一刺激，按提示在「判形状」与「判颜色」间切换，对比两种试次反应时
 * 胜负：16 轮答对 ≥12 ⇒ 通关；进度：轮次 / 答对 / 重复-切换平均反应时与代价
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
import { Digits, Ms } from '../core/I18n';
import { Tv } from '../core/Tv';

const TRIALS: number = 16;
const NEED: number = 12;

@Component
export struct GTaskSwitching {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：TRIALS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(TRIALS);
  onFinish: (r: GameResult) => void = () => {};
  @State trialNo: number = 1;
  @State right: number = 0;
  @State wrong: number = 0;
  @State rule: number = 0;          // 0=判形状 1=判颜色
  @State shape: number = 0;         // 0=圆 ● 1=方 ■
  @State hue: number = 0;           // 0=红 1=蓝
  @State pick: number = -1;
  @State switched: boolean = false;
  @State msg: string = '';
  @State over: boolean = false;
  @State won: boolean = false;
  private prevRule: number = -1;
  private qAt: number = 0;
  private repSum: number = 0;
  private repN: number = 0;
  private swSum: number = 0;
  private swN: number = 0;
  private startAt: number = 0;
  private to: number = -1;
  private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GTaskSwitching')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(TRIALS);
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }
  private clearAll(): void { if (this.to >= 0) { clearTimeout(this.to); this.to = -1; } }

  private reset(): void {
    this.clearAll();
    this.trialNo = 1; this.right = 0; this.wrong = 0; this.pick = -1; this.over = false;
    this.won = false; this.done = false; this.prevRule = -1;
    this.repSum = 0; this.repN = 0; this.swSum = 0; this.swN = 0;
    this.msg = TG('先看规则，再判刺激');
    this.startAt = Date.now();
    this.newTrial();
  }

  private newTrial(): void {
    const keep: boolean = this.prevRule >= 0 && Math.random() < 0.5;
    this.rule = this.prevRule < 0 ? 0 : (keep ? this.prevRule : 1 - this.prevRule);
    this.switched = this.prevRule >= 0 && this.rule !== this.prevRule;
    this.prevRule = this.rule;
    this.shape = Math.random() < 0.5 ? 0 : 1;
    this.hue = Math.random() < 0.5 ? 0 : 1;
    this.pick = -1;
    this.qAt = Date.now();
  }

  private ruleName(): string { return this.rule === 0 ? TG('判形状') : TG('判颜色'); }
  private avgRep(): number { return this.repN > 0 ? Math.round(this.repSum / this.repN) : 0; }
  private avgSw(): number { return this.swN > 0 ? Math.round(this.swSum / this.swN) : 0; }
  private cost(): number { return this.avgSw() - this.avgRep(); }
  private optName(i: number): string {
    return this.rule === 0 ? (i === 0 ? TG('● 圆') : TG('■ 方')) : (i === 0 ? TG('🔴 红') : TG('🔵 蓝'));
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
    if (this.pick >= 0) {
      return true;
    }
    this.answer(this.rule === 0 ? this.shape : this.hue);
    return !this.over;
  }

  /** 提示：按本轮规则报该选哪个（want = rule 0 判形状 / 1 判颜色） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.pick >= 0) {
      return Hint.none('none');
    }
    const want: number = this.rule === 0 ? this.shape : this.hue;
    return Hint.make([], TG2('{0} ⇒ 选「{1}」', this.ruleName(), this.optName(want)),
      TG2('{0} → pick {1}', this.ruleName(), this.optName(want)), t0);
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

  private answer(i: number): void {
    if (this.pick >= 0 || this.over) { return; }
    this.pick = i;
    const rt: number = Date.now() - this.qAt;
    if (this.switched) { this.swSum = this.swSum + rt; this.swN = this.swN + 1; }
    else { this.repSum = this.repSum + rt; this.repN = this.repN + 1; }
    const want: number = this.rule === 0 ? this.shape : this.hue;
    if (i === want) { this.right = this.right + 1; this.msg = '✅ ' + String(rt) + Ms(); }
    else { this.wrong = this.wrong + 1; this.msg = TG2('❌ {0}ms，应选 {1}', String(rt), this.optName(want)); }
    this.to = setTimeout(() => {
      this.to = -1;
      if (this.trialNo >= this.diffTotal) { this.finishUp(); return; }
      this.trialNo = this.trialNo + 1;
      this.newTrial();
    }, 520);
  }

  private finishUp(): void {
    if (this.done) { return; }
    this.done = true;
    this.over = true;
    // ★ 2026-11-27：同 GSymbolicFlanker —— 门槛随轮数缩放，简单档才可能通关。
    this.won = this.right >= Math.max(1, Math.round(NEED * this.diffTotal / TRIALS));
    this.msg = (this.won ? TG('🎉 通关 ') : TG('💤 结束 ')) +TG2("答对 {0}/{1}", String(this.right), String(this.diffTotal))
      + TG2(' · 切换代价 {0}ms', String(this.cost()));
    this.clearAll();
    const r: GameResult = {
      gameId: 'task_switching', solved: this.won, score: this.right * 100 - this.wrong * 40,
      durationMs: Date.now() - this.startAt, levelReached: this.right
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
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
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('轮次'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((this.trialNo + '/' + this.diffTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.right), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答错'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.wrong), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')

      Column({ space: Space.xs }) {
        Text(TG2("本轮规则：{0}{1}", this.ruleName(), (this.switched ? ' 🔀' : ' ↻'))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.cyan))
        Text(this.shape === 0 ? '●' : '■').fontSize(FontSize.hero).fontWeight(FontWeight.Bold).fontColor(this.hue === 0 ? Palette.rose : Palette.sky)
      }.width('100%').height(136).justifyContent(FlexAlign.Center).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Row({ space: Space.sm }) {
        Text(this.optName((0))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.pick === (0) ? Accent.inkOn(this.pick === (0) ? Palette.cyan : this.theme.surfaceAlt) : this.theme.ink)
        .textAlign(TextAlign.Center).layoutWeight(1).height(Cell.of(64)).backgroundColor(this.pick === (0) ? Palette.cyan : this.theme.surfaceAlt)
        .borderRadius(Radius.md).shadow(Shadow.card).scale({ x: this.pick === (0) ? Motion.pressScale : 1, y: this.pick === (0) ? Motion.pressScale : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.answer((0)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L307'; })
        .onBlur(() => { if (this.tvFocus === 'L307') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L307'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((0)); }); })
        Text(this.optName((1))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.pick === (1) ? Accent.inkOn(this.pick === (1) ? Palette.cyan : this.theme.surfaceAlt) : this.theme.ink)
        .textAlign(TextAlign.Center).layoutWeight(1).height(Cell.of(64)).backgroundColor(this.pick === (1) ? Palette.cyan : this.theme.surfaceAlt)
        .borderRadius(Radius.md).shadow(Shadow.card).scale({ x: this.pick === (1) ? Motion.pressScale : 1, y: this.pick === (1) ? Motion.pressScale : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.answer((1)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L315'; })
        .onBlur(() => { if (this.tvFocus === 'L315') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L315'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((1)); }); })
      }.width('100%')

      Text(TG2('重复 {0}ms · 切换 {1}ms · 代价 ', String(this.avgRep()), String(this.avgSw()))
        + String(this.cost()) + Ms())
        .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.cyan)).width('100%').textAlign(TextAlign.Center).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Button(this.over ? TG('再来一局') : TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.cyan))
        .backgroundColor(Palette.cyan).borderRadius(Radius.md).width('100%').height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L327'; })
        .onBlur(() => { if (this.tvFocus === 'L327') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L327'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })

      Text(TG('提示：切换试次比重复试次慢多少，就是这一局的「切换代价」')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }




}
