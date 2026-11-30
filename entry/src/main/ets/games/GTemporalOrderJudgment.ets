/**
 * 时序判断 —— 左右两侧先后各亮一个图形，判断哪一个先出现
 * 胜负：10 次答对 ≥ 7 ⇒ 通关（越快分越高）　｜　进度：试次 / 答对 / 得分
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const TRIALS: number = 10; const PASS: number = 7;
const A_MS: number = 430; const GAP_MS: number = 280; const B_MS: number = 430; const FEED_MS: number = 560;
const POOL: string[] = ['🍎', '⭐', '🔔', '🎈', '🍀', '🔷', '🌙', '🍋'];

@Component
export struct GTemporalOrderJudgment {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：TRIALS 按难度换算（简单/普通/困难）
  /** 代打计时器（-1 = 未运行）。必须 @State */
  /** ★ 第 1161 轮：焦点框自绘用的当前聚焦元素 id
   *   （`.focusBox()` 从不渲染 ⇒ 改用 `.outline()` 自己画）*/
  @State private tvFocus: string = '';
  // ★ 2026-11-08 常驻结果行：反应时/实验类不拉长试次节奏，「上一次对错」单独存一份。
  @State private lastFb: string = '';
  @State private lastOk: boolean = true;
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
  @State embA: string = ''; @State embB: string = ''; @State sideA: number = 0;
  /**
   * ★★★ 2026-11-08 代打「不抄答案」：
   *   原来 `this.answer(this.sideA)` —— 直接读答案（先出现的那一侧）。
   *   ⇒ 改成 AI 在**第一个图案消失那一刻**记下"它出现在哪一侧"（`aiFirstSide`），
   *     作答时答自己的记忆。
   */
  private aiFirstSide: number = 0;
  @State lit: number = -1;       // -1 无　0 第一次闪现　1 第二次闪现
  @State phase: number = 0;      // 0 第一下　1 间隔　2 第二下　3 作答　4 反馈
  @State trial: number = 1; @State hits: number = 0; @State score: number = 0;
  @State over: boolean = false; @State won: boolean = false; @State msg: string = '';
  private startAt: number = 0; private shownAt: number = 0; private timer: number = -1; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GTemporalOrderJudgment')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(TRIALS);
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }
  private clearAll(): void { if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; } }

  private reset(): void {
    this.clearAll(); this.trial = 1; this.hits = 0; this.score = 0;
    this.over = false; this.won = false; this.done = false; this.startAt = Date.now();
    this.lastFb = ''; this.lastOk = true;   // ★ 重开清常驻结果行
    this.newTrial();
  }

  private newTrial(): void {
    const i: number = Math.floor(Math.random() * POOL.length);
    let j: number = Math.floor(Math.random() * POOL.length);
    while (j === i) { j = Math.floor(Math.random() * POOL.length); }
    this.embA = POOL[i]; this.embB = POOL[j];
    this.sideA = Math.random() < 0.5 ? 0 : 1;
    this.lit = 0; this.phase = 0;
    this.msg = TG2("第 {0} / {1} 次：看清先后",Digits(String(this.trial), this.langCode),Digits(String(this.diffTotal), this.langCode));
    this.timer = setTimeout(() => {
      this.timer = -1;
      this.aiFirstSide = this.sideA;     // ★ 第一个图案刚消失：记住它在哪一侧
      this.lit = -1; this.phase = 1;
      this.timer = setTimeout(() => {
        this.timer = -1; this.lit = 1; this.phase = 2;
        this.timer = setTimeout(() => {
          this.timer = -1; this.lit = -1; this.phase = 3; this.shownAt = Date.now();
          this.msg = TG('哪一个先出现？点它那一侧');
        }, B_MS);
      }, GAP_MS);
    }, A_MS);
  }

  /** 提示：直接报答案（代打用的就是这个字段） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    return Hint.make([this.sideA],
      TG2('答案是第 {0} 个', String(this.sideA + 1)),
      TG2('The answer is option {0}', String(this.sideA + 1)), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 答案：this.sideA   ｜ 守卫取自它自己的 if (...) { return; }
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
    if (this.phase !== 3 || this.over) {
      return true;
    }
    this.answer(this.aiFirstSide);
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

  private answer(side: number): void {
    if (this.phase !== 3 || this.over) { return; }
    const rt: number = Date.now() - this.shownAt;
    this.phase = 4;
    if (side === this.sideA) {
      this.hits = this.hits + 1; this.score = this.score + Math.max(25, 120 - Math.floor(rt / 25));
      this.msg = '✅ ' + rt + ' ms'; this.lastFb = this.msg; this.lastOk = true;
    } else {
      this.msg = TG2('❌ 先出现的是 {0}', this.embA); this.lastFb = this.msg; this.lastOk = false;
    }
    this.timer = setTimeout(() => { this.timer = -1; this.next(); }, FEED_MS);
  }

  private next(): void {
    if (this.trial >= this.diffTotal) {
      // ★ 2026-11-28（第六批·中）：简单档 7 次要 7 对（100%）⇒ 按次数缩放。
    this.over = true; this.won = this.hits >= Math.max(1, Math.round(PASS * this.diffTotal / TRIALS));
      this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("答对 {0} / {1}", this.hits, this.diffTotal);
      this.finish(this.won); return;
    }
    this.trial = this.trial + 1; this.newTrial();
  }

  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'temporal_order_judgment', solved: solved, score: this.score, durationMs: Date.now() - this.startAt, levelReached: this.trial };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  private embAt(side: number): string { return side === this.sideA ? this.embA : this.embB; }
  private isLit(side: number): boolean {
    if (this.lit < 0) { return false; }
    return this.lit === 0 ? side === this.sideA : side !== this.sideA;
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
      Row({ space: Space.sm }) {
        Column({ space: Space.xs }) {
        Text((TG('试次'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.trial + ' / ' + this.diffTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.primaryDeep))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.hits + ' / ' + Math.max(1, Math.round(PASS * this.diffTotal / TRIALS)))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.lime))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Row({ space: Space.sm }) {
        Stack() {
        if (this.isLit((0))) {
        Text(this.embAt((0))).fontSize(FontSize.hero)
        } else if (this.phase >= 3) {
        Text(this.embAt((0))).fontSize(FontSize.xxl).fontColor(this.theme.inkFaint)
        } else {
        Text('·').accessibilityLevel('no').fontSize(FontSize.lg).fontColor(this.theme.inkFaint)
        }
        }.layoutWeight(1).height('100%')
        .backgroundColor(this.isLit((0)) ? (this.lit === 0 ? Palette.amber : Palette.sky) : this.theme.surfaceAlt)
        .borderRadius(Radius.lg).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
        Stack() {
        if (this.isLit((1))) {
        Text(this.embAt((1))).fontSize(FontSize.hero)
        } else if (this.phase >= 3) {
        Text(this.embAt((1))).fontSize(FontSize.xxl).fontColor(this.theme.inkFaint)
        } else {
        Text('·').fontSize(FontSize.lg).fontColor(this.theme.inkFaint)
          .accessibilityLevel('no')
        }
        }.layoutWeight(1).height('100%')
        .backgroundColor(this.isLit((1)) ? (this.lit === 0 ? Palette.amber : Palette.sky) : this.theme.surfaceAlt)
        .borderRadius(Radius.lg).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
      }.width('100%').height(Bp.isShort() ? 120 : 180)
      // 2026-11-13 真机截图：底部第二行（`lastFb` 反馈行）被手势条压住
      //   ⇒ 这块卡再让 20vp（140 → 120）。**不能隐藏那行** —— 它是答题对错反馈
      Row({ space: Space.sm }) {
        Button((true ? '⬅️ ' : '➡️ ') + this.embAt((0)) + (true ? TG(' 左边先') : TG(' 右边先')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.sm).fontColor(Accent.inkOn(true ? Palette.sky : Palette.violet)).backgroundColor(true ? Palette.sky : Palette.violet)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(54)).enabled(this.phase === 3 && !this.over)
        .onClick(() => { Haptics.tap(); this.answer((0)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L314'; })
        .onBlur(() => { if (this.tvFocus === 'L314') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L314'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer((0)); }); })
        Button((false ? '⬅️ ' : '➡️ ') + this.embAt((1)) + (false ? TG(' 左边先') : TG(' 右边先')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.sm).fontColor(Accent.inkOn(false ? Palette.sky : Palette.violet)).backgroundColor(false ? Palette.sky : Palette.violet)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(54)).enabled(this.phase === 3 && !this.over)
        .onClick(() => { Haptics.tap(); this.answer((1)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L322'; })
        .onBlur(() => { if (this.tvFocus === 'L322') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L322'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer((1)); }); })
      }.width('100%')
      Text(this.msg).fontSize(FontSize.sm).width('100%').textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L331'; })
        .onBlur(() => { if (this.tvFocus === 'L331') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L331'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      // ★ 常驻结果行：答过之后这一行固定显示上一次对错（不再被下一试次冲掉）
      Text(this.lastFb.length > 0 ? this.lastFb : TG('两次闪现之间夹着一小段空白，别看错先后'))
        .fontSize(FontSize.xxs)
        .fontColor(this.lastFb.length > 0 ? (this.lastOk ? Palette.emerald : Palette.rose) : this.theme.inkFaint)
        .width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }






}
