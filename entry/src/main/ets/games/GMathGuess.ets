/**
 * 猜数字 —— 7 次机会二分逼近 1~100 的秘密数字
 * 胜负：7 次内猜中 ⇒ 通关；次数用尽 ⇒ 失败｜进度：已用次数 / 当前范围
 */
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Theme, Shadow, Motion, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const LO: number = 1;
const HI: number = 100;
const MAX_TRIES: number = 7;
const KEEP: number = 4;

@Component
export struct GMathGuess {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（lives）：原 MAX_TRIES=7，按难度换算
  /**
   * ★★★ 2026-11-08（game-balancer）**困难档给不出 7 次 = 数学上不可能赢**：
   *   本款是纯二分猜数（1~100，只回"大了/小了"）⇒ 理论下限 `ceil(log2 100) = 7` 次。
   *   而 `GameDiff.lives()` 困难档 = `floor(7 × 0.6) = 4` ⇒ 4 次最多区分 2⁴ = 16 种
   *   ⇒ 100 个数里 **84% 猜不中**（实测只能靠 4% 随机运气）。
   *   ⇒ 用 MAX_TRIES 兜底：**任何档都不少于信息论下限**（简单 11 / 普通 7 / 困难 7）。
   *   ⚠️ 别改成「困难档给更多次」——那只是把难度抹平；这一款的难度本应做在**数的范围**上（见 lowBound/highBound）。
   */
  private static triesOf(): number {
    const v: number = GameDiff.livesNow(MAX_TRIES);
    return v < MAX_TRIES ? MAX_TRIES : v;
  }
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
  @State private diffTotal: number = GMathGuess.triesOf();
  onFinish: (r: GameResult) => void = () => {};

  @State secret: number = 0; @State guess: number = 50; @State tries: number = 0;
  @State lowBound: number = LO; @State highBound: number = HI;
  @State history: string[] = []; @State hint: string = ''; @State score: number = 0;
  @State over: boolean = false; @State won: boolean = false;
  /** ★ 2026-10-14 动效（奥森：「动画要拉满」）：猜数变化时弹一下 */
  @State private bump: number = 1;
  private startAt: number = 0; private done: boolean = false;

  aboutToAppear(): void {
    console.info('LANGBG game=math_guess lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GMathGuess')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GMathGuess.triesOf();
     this.reset(); }

  /** ★ 弹一下：先放大再回弹（140ms 一个来回） */
  private doBump(): void {
    this.bump = 1.12;
    setTimeout(() => { this.bump = 1; }, 140);
  }

  private reset(): void {
    this.secret = LO + Math.floor(Math.random() * (HI - LO + 1));
    this.guess = Math.floor((LO + HI) / 2);
    this.tries = 0; this.lowBound = LO; this.highBound = HI;
    this.history = []; this.hint = TG('提示：每猜一次就能砍掉一半范围');
    this.score = 0; this.over = false; this.won = false;
    this.done = false; this.startAt = Date.now();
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
    // ★ 2026-11-08（ai-fixer-a）**不再直接读答案**：按游戏自己的规则做二分——
    //   nudge(0) 把 guess 跳到 [lowBound, highBound] 的中位（这正是玩家能做的操作），
    //   再 submit。1~100 至多 7 步收敛，而游戏正好给 7 次。
    this.nudge(0);
    this.submit();
    return !this.over;
  }

  // ═══════════ AI 代打（2026-10-28 第七批）═══════════
  // 秘密数字就存在 this.secret 里（真值直取）
  /** 提示：直接报秘密数字 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    return Hint.make([this.secret - LO],
      TG2('秘密数字是 {0}', String(this.secret)),
      TG2('The secret number is {0}', String(this.secret)), t0);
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

  private submit(): void {
    if (this.over) { return; }
    const v: number = Math.round(this.guess);
    this.tries = this.tries + 1;
    const left: number = this.diffTotal - this.tries;
    const line: string = TG2("第 {0} 猜：{1}", this.tries, v);
    this.doBump();   // ★ 提交也弹一下
    if (v === this.secret) {
      const gain: number = 100 + left * 150;
      this.score = this.score + gain;
      this.history = this.history.concat([line + TG(' ✅ 命中')]);
      this.over = true; this.won = true;
      this.hint = TG2('🎉 就是 {0}！还剩 {1} 次没用，+{2}', v, left, gain);
      this.finish(true);
      return;
    }
    if (v < this.secret) {
      if (v + 1 > this.lowBound) { this.lowBound = v + 1; }
      this.hint = TG('⬆️ 小了，往大猜');
    } else {
      if (v - 1 < this.highBound) { this.highBound = v - 1; }
      this.hint = TG('⬇️ 大了，往小猜');
    }
    this.history = this.history.concat([line + (v < this.secret ? ' ↑' : ' ↓')]);
    if (left <= 0) {
      this.over = true; this.won = false;
      this.hint = TG2('💤 机会用完，答案是 {0}', this.secret);
      this.finish(false);
      return;
    }
    this.nudge(0);
  }

  /** delta=0 跳到范围中位；±1 微调。结果始终夹在 [lowBound, highBound] */
  private nudge(delta: number): void {
    if (this.over) { return; }
    const mid: number = Math.floor((this.lowBound + this.highBound) / 2);
    let v: number = delta === 0 ? mid : Math.round(this.guess) + delta;
    if (v < this.lowBound) { v = this.lowBound; }
    if (v > this.highBound) { v = this.highBound; }
    this.guess = v;
    this.doBump();   // ★ 弹一下
  }

  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'math_guess', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.tries };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  private recentText(): string {
    if (this.history.length === 0) { return TG('（还没有猜测记录）'); }
    return this.history.slice(Math.max(0, this.history.length - KEEP)).join('\n');
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC753：语言文化背景推广批次3——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC747：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸）；演示/自动代打时隐藏，不参与猜数/提示/计分。
      // RC729：豆包CLI原生原创水粉插画《眼镜小乌龟的紫金算盘》。仅在尚无猜测记录的欢迎态作无字纯装饰，首猜后隐藏让位给记录，重开无记录时回来；不参与猜数、提示或计分。
      if (this.history.length === 0 && this.demoId < 0 && this.autoId < 0) {
        Image(LangCultureBg.art($r('app.media.math_guess_turtles_abacus_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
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
      Text(TG2('已用 {0}/{1}　范围 {2}', String(this.tries), String(this.diffTotal), String(this.lowBound))
        + TG2('~{0}　分 {1}',Digits(String(this.highBound), this.langCode),Digits(String(this.score), this.langCode)))
        .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.isDark ? Palette.primary : Palette.primaryDeep)
        .width('100%').textAlign(TextAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      Column({ space: Space.xs }) {
        Text(String(Math.round(this.guess)))
          .fontSize(FontSize.hero).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.primaryDeep))
          // ★ 动效：猜数一变就弹一下（原来是硬切）
          .scale({ x: this.bump, y: this.bump })
          .animation({ duration: Motion.fast, curve: Motion.spring() })
        Text(this.hint).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
      }
      .width('100%').padding(Space.md).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.lg)
      Row({ space: Space.sm }) {
        Button('−1')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.tap(44)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L294'; })
          .onBlur(() => { if (this.tvFocus === 'L294') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L294')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.nudge(-1); }); }).onClick(() => { Haptics.tap(); this.nudge(-1); })
        Button(TG('中位'))
      // RC731：全18语实拍发现俄语 Медиана 被省略成「Медиа…」。仅缩一号字并减小水平内边距，让较长译名完整显示，不改文案/按钮宽高/操作。
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.sm).padding({ left: 2, right: 2 }).fontColor(Accent.inkOn(Palette.violet)).backgroundColor(Palette.violet)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.tap(44)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L297'; })
          .onBlur(() => { if (this.tvFocus === 'L297') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L297')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.nudge(0); }); }).onClick(() => { Haptics.tap(); this.nudge(0); })
        Button('+1')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.tap(44)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L300'; })
          .onBlur(() => { if (this.tvFocus === 'L300') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L300')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.nudge(1); }); }).onClick(() => { Haptics.tap(); this.nudge(1); })
      }.width('100%')
      Button(TG2('就猜 {0}', Math.round(this.guess)))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.primaryDeep)).backgroundColor(Palette.primaryDeep)
        .borderRadius(Radius.md).width('100%').height(Cell.of(48))
        .enabled(!this.over).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L306'; })
        .onBlur(() => { if (this.tvFocus === 'L306') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L306')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.submit(); }); }).onClick(() => { Haptics.tap(); this.submit(); })
      Text(this.recentText())
        .fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%')
        .padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md)
      Row({ space: Space.md }) {
        Text(this.over ? (this.won ? TG('已通关 🎉') : TG('已结束 💤')) : TG('二分法 7 次足够覆盖 1~100')).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontSize(FontSize.xs).fontColor(this.theme.inkFaint).layoutWeight(1)
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      // RC731：全18语实拍发现日/法/德/阿/土/越/印尼/印地/荷语重开按钮被截成省略号。加宽按钮并略收字号、减小内边距，完整显示各语种译文；文字仍为既有TG('重开')。
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.sm).padding({ left: 2, right: 2 }).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
          .borderRadius(Radius.md).width(128).height(Cell.tap(44)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L315'; })
      .onBlur(() => { if (this.tvFocus === 'L315') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L315')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      }.width('100%')

    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
    }
    .width('100%').height('100%')
  }
}
