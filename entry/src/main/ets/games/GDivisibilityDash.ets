/** 整除冲刺（Divisibility Dash）—— 限时判断整除
 *  玩法：快速点「能整除 / 不能整除」。过关判据：45 秒内答对 ≥ 12 题
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
// ★ 2026-10-23 第二期：通用提示层
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits, Sec } from '../core/I18n';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const LIMIT: number = 45;
const NEED: number = 12;

@Component
export struct GDivisibilityDash {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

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
  @State private num: number = 24;
  @State private div: number = 4;
  @State private yes: boolean = true;
  @State private right: number = 0;
  @State private wrong: number = 0;
  @State private score: number = 0;
  /** ★ 2026-10-15 得分跳动 */
  @State private scorePulse: number = 1;
  @State private streak: number = 0;
  // ★ 难度作用到玩法：本局时限 = 基础 × 难度倍率（简单 1.5× / 普通 1× / 困难 0.7×）
  private total: number = GameDiff.timeNow(LIMIT);
  @State private left: number = 0;
  @State private over: boolean = false;
  @State private tip: string = TG('整除吗？');
  /**
   * ★★★ 2026-11-07（判据 1782 家族 · 渲染路径）：对错状态用**状态字段**，不用译文首字符。
   *   原来颜色判断是 `this.tip.startsWith('✓')` —— 赌「✓ 一定在译文里」：
   *   zh 原词带 ✓、英文入参带 ✓，但 10 语言字典任一处删了 emoji（或加空格）就静默失效。
   *   ⇒ 显式记住「最后一次答得对不对」，颜色只读它，与语言彻底解耦。
   */
  @State private lastRight: boolean = false;

  private startAt: number = 0;
  private tick: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    this.tick = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      if (this.over) { return; }
      this.left--;
      if (this.left <= 0) {
        this.left = 0;
        this.over = true;
        this.tip = TG2("时间到｜答对 {0} 题", String(this.right));
        this.finish(false);
      }
    }, 1000);
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GDivisibilityDash')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.total = GameDiff.timeNow(LIMIT);   // 难度可能刚变过，必须重算
     this.reset(); }

  aboutToDisappear(): void {
    if (this.tick >= 0) { clearInterval(this.tick); this.tick = -1; }
  }

  private reset(): void {
    this.startAt = Date.now();
    this.left = this.total;
    this.right = 0;
    this.wrong = 0;
    this.score = 0;
    this.streak = 0;
    this.over = false;
    this.lastRight = false;
    this.tip = TG('整除吗？');
    this.roll();
  }

  private roll(): void {
    const d: number = 2 + Math.floor(Math.random() * 11);
    const base: number = d * (2 + Math.floor(Math.random() * 28));
    const clean: boolean = Math.random() < 0.5;
    const n: number = clean ? base : base + 1 + Math.floor(Math.random() * (d - 1));
    this.div = d;
    this.num = n;
    this.yes = n % d === 0;
  }


  /**
   * ★ 2026-10-23 第二期：整除冲刺提示
   *
   * 这是判断题，直接说"能/不能"就等于给答案。
   * ⇒ 改给**整除规则**：玩家照着规则自己判断。
   *   除数只可能是 2..12，规则全都能用一句话说清。
   */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    const d: number = this.div;
    const n: string = String(this.num);
    let zh: string = '';
    let en: string = '';
    if (d === 2) {
      zh = TG('看末位：末位是偶数就能被 2 整除'); en = 'Look at the last digit: even ⇒ divisible by 2';
    } else if (d === 3) {
      zh = TG('把各位数字加起来，和能被 3 整除就行'); en = 'Sum the digits; if the sum divides by 3, so does the number';
    } else if (d === 4) {
      zh = TG('只看末两位，末两位能被 4 整除就行'); en = 'Look at the last two digits only: divisible by 4 ⇒ yes';
    } else if (d === 5) {
      zh = TG('看末位：末位是 0 或 5 就能被 5 整除'); en = 'Last digit 0 or 5 ⇒ divisible by 5';
    } else if (d === 6) {
      zh = TG('同时满足两条：能被 2 整除，也能被 3 整除'); en = 'Both at once: divisible by 2 AND by 3';
    } else if (d === 7) {
      zh = TG('7 没有简便规则，最快是直接除一下'); en = 'No shortcut for 7 — just divide it';
    } else if (d === 8) {
      zh = TG('只看末三位，末三位能被 8 整除就行'); en = 'Look at the last three digits only: divisible by 8 ⇒ yes';
    } else if (d === 9) {
      zh = TG('把各位数字加起来，和能被 9 整除就行'); en = 'Sum the digits; if the sum divides by 9, so does the number';
    } else if (d === 10) {
      zh = TG('看末位：末位是 0 就能被 10 整除'); en = 'Last digit 0 ⇒ divisible by 10';
    } else if (d === 11) {
      zh = TG('奇数位之和减偶数位之和，差能被 11 整除就行'); en = 'Alternating digit sum difference divisible by 11 ⇒ yes';
    } else if (d === 12) {
      zh = TG('同时满足两条：能被 3 整除，也能被 4 整除'); en = 'Both at once: divisible by 3 AND by 4';
    } else {
      return Hint.none('none');
    }
    return Hint.make([],
      TG2('判断 {0} 能不能被 {1} 整除 —— {2}', n, String(d), zh),
      TG2('Can {0} divide by {1}? — {2}', n, String(d), en), t0);
  }

  /** ★ 2026-11-08 自己判断整除（不读 yes） */
  private aiDivisible(): boolean {
    return this.div !== 0 && this.num % this.div === 0;
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一步算不出来'));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 布尔直取：整除判定，答案就在 this.yes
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
    // ★ 2026-11-08（ai-fixer-a）**不再读 this.yes（答案）**：
    //   屏幕上是「num ÷ div」，自己算余数是否为 0。
    this.answer(this.aiDivisible());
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

  private answer(said: boolean): void {
    if (this.over) { return; }
    const good: boolean = said === this.yes;
    this.lastRight = good;                      // ★ 颜色只读它（不再看 tip 首字符）
    if (good) {
      this.right++;
      this.streak++;
      this.score += 10 + (this.streak >= 5 ? 5 : 0); this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
      this.tip = TG2('✓ 对了，连击 {0}', String(this.streak));
      if (this.right >= NEED) {
        this.over = true;
        this.tip = TG2('达标！答对 {0} 题 🎉', String(this.right));
        this.finish(true);
        return;
      }
    } else {
      this.wrong++;
      this.streak = 0;
      this.score = Math.max(0, this.score - 5); this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
      this.tip = '✗ ' + String(this.num) + ' ÷ ' + String(this.div) + ' ' +
        (this.yes ? TG('能整除') : TG('不能整除'));
    }
    this.roll();
  }

  private finish(solved: boolean): void {
    const res: GameResult = {
      gameId: 'divisibility_dash', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.right
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(res);
  }

  build() {
    Column({ space: Space.xs }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
        onAutoTap: () => { this.askAuto(); },
        showHint: false,
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('剩余'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.left) + Sec())).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.right) + '/' + String(NEED))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg)
        // ★ 得分跳动
        .scale({ x: this.scorePulse, y: this.scorePulse })
        .animation({ duration: Motion.fast, curve: Motion.spring() }).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')

      Column({ space: Space.xs }) {
        Text(TG('🔢 整除吗？')).fontSize(FontSize.sm).fontColor(this.theme.inkFaint)
        Text(String(this.num) + ' ÷ ' + String(this.div))
          .fontSize(FontSize.hero).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        Text(TG2("连击 {0}", String(this.streak))).fontSize(FontSize.xs).fontColor(this.streak >= 5 ? Palette.orange : this.theme.inkFaint).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%').padding(Space.lg).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
      .animation({ duration: Motion.fast, curve: Motion.snap() })

      Row({ space: Space.md }) {
        Button(TG('能整除'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(Accent.inkOn(Palette.emerald))
          .backgroundColor(Palette.emerald).borderRadius(Radius.md).layoutWeight(1).height(Cell.of(72)).enabled(!this.over)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L343'; })
          .onBlur(() => { if (this.tvFocus === 'L343') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L343'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(true); }); })
          .onClick(() => { Haptics.tap(); this.answer(true); })
        Button(TG('不能整除'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(Accent.inkOn(Palette.orange))
          .backgroundColor(Palette.orange).borderRadius(Radius.md).layoutWeight(1).height(Cell.of(72)).enabled(!this.over)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L350'; })
          .onBlur(() => { if (this.tvFocus === 'L350') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L350'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(false); }); })
          .onClick(() => { Haptics.tap(); this.answer(false); })
      }.width('100%')

      Text(this.tip).fontSize(FontSize.sm).fontColor(this.lastRight ? Palette.emerald : this.theme.inkSoft)
        .constraintSize({ minHeight: 20 }).maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })

      Row({ space: Space.sm }) {
        Button(TG('提示'))
          .fontSize(FontSize.sm)
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(40))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L366'; })
          .onBlur(() => { if (this.tvFocus === 'L366') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L366'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
          .onClick(() => {
            this.askHint();
          })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.orange))
          .backgroundColor(Palette.orange).borderRadius(Radius.md).width(120).height(Cell.tap(44)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L373'; })
          .onBlur(() => { if (this.tvFocus === 'L373') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L373')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
        Text(TG('答错 -5 分；连击 5 次起加分')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      }.width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


}
