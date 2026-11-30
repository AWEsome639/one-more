/**
 * 停止信号 —— 多数回合是「冲」，偶尔亮红是「停」，红着时按下去就算错
 * 胜负：12 回合正确 ≥10 且「冲」的平均反应 < 800ms 通关
 */
import { Hint, HintResult } from '../ai/Hint';
import { Ms } from '../core/I18n';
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

const ROUNDS: number = 12;
const LIMIT_MS: number = 800;
const STOP_RATIO: number = 0.35;

@Component
export struct GStopSignal {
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

  @State private kind: number = 0;        // 0 准备 1 冲 2 停 3 回合间
  @State private round: number = 1;
  @State private right: number = 0;
  @State private total: number = 0;       // 冲的累计毫秒
  @State private goes: number = 0;        // 冲的次数
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private won: boolean = false;
  private startAt: number = 0;
  private cueTo: number = -1;
  private sigTo: number = -1;
  private nextTo: number = -1;
  private cueAt: number = 0;
  private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GStopSignal')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }

  private clearAll(): void {
    if (this.cueTo >= 0) { clearTimeout(this.cueTo); this.cueTo = -1; }
    if (this.sigTo >= 0) { clearTimeout(this.sigTo); this.sigTo = -1; }
    if (this.nextTo >= 0) { clearTimeout(this.nextTo); this.nextTo = -1; }
  }

  private reset(): void {
    this.clearAll();
    this.kind = 0; this.round = 1; this.right = 0; this.total = 0; this.goes = 0;
    this.over = false; this.won = false; this.done = false;
    this.startAt = Date.now();
    this.arm();
  }

  /** 先给 0.5~1.4s 的准备时间，再随机亮「冲」或「停」 */
  private arm(): void {
    this.kind = 0;
    this.msg = TG2("第 {0}/{1} 回合 · 预备", String(this.round), String(this.diffTotal));
    this.cueTo = setTimeout(() => {
      this.cueTo = -1;
      this.cueAt = Date.now();
      const isStop: boolean = Math.random() < STOP_RATIO;
      this.kind = isStop ? 2 : 1;
      this.msg = isStop ? TG("🛑 停！千万别按") : TG("⚡ 冲！快按");
      this.sigTo = setTimeout(() => { this.sigTo = -1; this.timeout(); },
        380 + Math.floor(Math.random() * 1600));
    }, 500 + Math.floor(Math.random() * 900));
  }

  private timeout(): void {
    if (this.over || this.kind === 3) { return; }
    if (this.kind === 2) {
      this.right = this.right + 1;
      this.msg = TG('✅ 忍住了');
    } else {
      this.total = this.total + 1500;
      this.goes = this.goes + 1;
      this.msg = TG('⏰ 该按没按，按 1500 ms 计');
    }
    this.advance();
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
    if (this.kind !== 1) {
      return true;
    }
    this.tap();
    return !this.over;
  }

  /** 提示：现在该按还是该忍（kind 1 = 冲 / 2 = 停） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.kind === 1) {
      return Hint.make([], TG('⚡ 该按：这是「冲」信号'), TG('⚡ Press now — GO'), t0);
    }
    if (this.kind === 2) {
      return Hint.make([], TG('🛑 别按：这是「停」信号'), TG('🛑 Do NOT press — STOP'), t0);
    }
    return Hint.make([], TG('还没亮灯，等这一拍'), TG('Wait for the cue'), t0);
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

  private tap(): void {
    if (this.over) { return; }
    if (this.kind === 2) {
      this.msg = TG('❌ 停止信号不能按');
      this.advance();
      return;
    }
    if (this.kind !== 1) { return; }
    const rt: number = Date.now() - this.cueAt;
    this.total = this.total + rt;
    this.goes = this.goes + 1;
    this.right = this.right + 1;
    this.msg = '✅ ' + String(rt) + ' ms';
    this.advance();
  }

  private advance(): void {
    this.clearAll();
    this.kind = 3;
    this.nextTo = setTimeout(() => {
      this.nextTo = -1;
      if (this.round >= this.diffTotal) { this.stop(); return; }
      this.round = this.round + 1;
      this.arm();
    }, 700);
  }

  private avg(): number {
    return this.goes === 0 ? 9999 : Math.round(this.total / this.goes);
  }

  private stop(): void {
    if (this.done) { return; }
    this.done = true;
    this.clearAll();
    const avg: number = this.avg();
    // ★ 2026-11-28（第五批）：简单档 8 回合 < 固定 10 对 ⇒ 必败；按回合缩放。
    const need: number = Math.max(1, Math.ceil(this.diffTotal * 10 / 12));
    const win: boolean = this.right >= need && avg < LIMIT_MS;
    this.over = true; this.won = win;
    this.msg = (win ? TG('🎉 通关 ') : TG('💤 结束 ')) +TG2("正确 {0}/{1}", String(this.right), String(this.diffTotal))
      + TG2(' · 冲均值 {0} ms', String(avg));
    const res: GameResult = {
      gameId: 'stop_signal', solved: win,
      score: Math.max(0, (LIMIT_MS * 2 - avg) * 3 + this.right * 40),
      durationMs: Date.now() - this.startAt, levelReached: this.right
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(res);
  }

  private panel(): string {
    if (this.kind === 1) { return Palette.emerald; }
    if (this.kind === 2) { return Palette.danger; }
    return this.theme.surface;
  }

  private icon(): string {
    if (this.kind === 1) { return '⚡'; }
    if (this.kind === 2) { return '🛑'; }
    if (this.kind === 0) { return '⏳'; }
    return '·';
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
      Row() {
        Text(TG2('回合 {0}/{1}', String(this.round), String(this.diffTotal))).fontSize(FontSize.sm).fontColor(this.theme.ink)
        Text(TG2('正确 {0}', String(this.right))).fontSize(FontSize.sm).fontColor(Accent.textOn(this.theme.isDark, Palette.emerald))
        Text(TG2("冲均值 {0}", (this.goes > 0 ? String(this.avg()) + Ms() : '—'))).fontSize(FontSize.sm).fontColor(this.theme.ink)
      }
      .width('100%').padding(Space.sm).backgroundColor(this.theme.surface)
      .borderRadius(Radius.md).shadow(Shadow.card).justifyContent(FlexAlign.SpaceBetween)
      Column({ space: Space.xs }) {
        Text(this.icon()).fontSize(FontSize.hero)
        Text(this.msg)
          .fontSize(FontSize.md).textAlign(TextAlign.Center)
          .fontColor(this.kind === 1 || this.kind === 2 ? '#FFFFFF' : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%').height(Bp.isShort() ? 130 : 170).justifyContent(FlexAlign.Center)
      .backgroundColor(this.panel()).borderRadius(Radius.lg).shadow(Shadow.card)
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .onClick(() => { Haptics.tick(); this.tap(); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L334'; })
      .onBlur(() => { if (this.tvFocus === 'L334') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L334', Radius.lg))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap(); }); })
      Button(this.kind === 2 ? TG('🛑 忍住') : TG('⚡ 冲'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.xxl).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : (this.kind === 2 ? Palette.danger : Palette.emerald)))
        .backgroundColor(this.over && !this.won ? Palette.rose : (this.kind === 2 ? Palette.danger : Palette.emerald))
        .borderRadius(Radius.lg).width('100%').height(Cell.of(84))
        .scale({ x: this.kind === 3 ? Motion.pressScale : 1, y: this.kind === 3 ? Motion.pressScale : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tap(); this.tap(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L345'; })
        .onBlur(() => { if (this.tvFocus === 'L345') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L345', Radius.lg))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.tap(); }); })
      if (this.over) {
        Button(TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.rose))
          .backgroundColor(Palette.rose)
          .borderRadius(Radius.md).width('100%').height(Bp.isShort() ? Cell.of(40) : Cell.tap(40))
          .onClick(() => { Haptics.tap(); this.reset(); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L355'; })
          .onBlur(() => { if (this.tvFocus === 'L355') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L355'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      }
      // ★ 2026-11-28（第五批）：判定已按回合缩放，文案不再印固定 10/12（复用已有模板键，零新增译文）。
      Text(TG2('判定：正确 ≥ {0}/{1}', String(Math.max(1, Math.ceil(10 * this.diffTotal / 12))), String(this.diffTotal)) + TG2(' · 冲均值 {0} ms', '800'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }
}
