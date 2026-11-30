/**
 * 瞬脱探针 —— 两问：流里那个数字 T1 是几？T1 之后有没有闪过「探针 ✦」？
 * 胜负：4 轮共 8 分，拿到 6 分以上 ⇒ 通关；进度：轮次 / 得分 / 阶段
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

const TRIALS: number = 4;
const NEED: number = 6;
const LEN: number = 14;
const GAP: number = 3;               // 探针出现在 T1 之后第 3 个位置（正是瞬脱窗口）
const LETTERS: string[] = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'K', 'M', 'P', 'R', 'S', 'T', 'V', 'X', 'Z'];
const SLOTS: number[] = [0, 1, 2, 3];

@Component
export struct GAttentionalBlinkProbe {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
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
  @State private seq: string[] = [];
  @State private t1: string = '0';
  @State private hasProbe: boolean = false;
  @State private idx: number = -1;
  @State private showing: boolean = false;
  @State private phase: number = 0;    // 0=播流 1=问T1 2=问探针
  @State private trialNo: number = 1;
  @State private score: number = 0;
  /** ★ 2026-10-15 得分跳动 */
  @State private scorePulse: number = 1;
  @State private opts: string[] = [];
  @State private pick: number = -1;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private won: boolean = false;
  private startAt: number = 0;
  private tickTo: number = -1;
  private nextTo: number = -1;
  private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GAttentionalBlinkProbe')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(TRIALS);
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }
  private clearAll(): void {
    if (this.tickTo >= 0) { clearTimeout(this.tickTo); this.tickTo = -1; }
    if (this.nextTo >= 0) { clearTimeout(this.nextTo); this.nextTo = -1; }
  }
  private reset(): void {
    this.clearAll();
    this.trialNo = 1; this.score = 0; this.over = false; this.won = false; this.done = false;
    this.startAt = Date.now();
    this.newTrial();
  }
  private newTrial(): void {
    const digits: string[] = ['1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const list: string[] = [];
    for (let i = 0; i < LEN; i++) { list.push(LETTERS[Math.floor(Math.random() * LETTERS.length)]); }
    const at: number = 3 + Math.floor(Math.random() * 4);
    const t1: string = digits[Math.floor(Math.random() * digits.length)];
    list[at] = t1;
    const probe: boolean = Math.random() < 0.5;
    if (probe && at + GAP < LEN) { list[at + GAP] = '✦'; }
    const pool: string[] = [t1];
    while (pool.length < 4) {
      const x: string = digits[Math.floor(Math.random() * digits.length)];
      if (pool.indexOf(x) < 0) { pool.push(x); }
    }
    const mixed: string[] = [];
    while (pool.length > 0) { mixed.push(pool.splice(Math.floor(Math.random() * pool.length), 1)[0]); }
    this.seq = list;
    this.t1 = t1;
    this.hasProbe = probe;
    this.opts = mixed;
    this.pick = -1; this.idx = -1; this.showing = false; this.phase = 0;
    this.msg = TG2("第 {0} 轮：记住数字，并留意它之后有没有 ✦", String(this.trialNo));
    this.nextTo = setTimeout(() => { this.nextTo = -1; this.play(0); }, 700);
  }
  private play(k: number): void {
    if (k >= this.seq.length) {
      this.idx = LEN;
      this.showing = false;
      this.phase = 1;
      this.msg = TG('第一问：刚才的数字是几？');
      return;
    }
    this.idx = k;
    this.showing = true;
    this.tickTo = setTimeout(() => {
      this.tickTo = -1;
      this.showing = false;
      this.tickTo = setTimeout(() => { this.tickTo = -1; this.play(k + 1); }, 60);
    }, 190);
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
    if (this.phase === 0 || this.pick >= 0) {
      return true;
    }
    if (this.phase === 1) {
      const k: number = this.opts.indexOf(this.t1);
      if (k < 0) {
        return false;
      }
      this.answerDigit(k);
      return !this.over;
    }
    this.answerProbe(this.hasProbe);
    return !this.over;
  }

  /** 提示：两问分别报「数字是几」「有没有 ✦」 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.phase === 1) {
      const k: number = this.opts.indexOf(this.t1);
      return Hint.make([k < 0 ? 0 : k],
        TG2('刚才的数字是 {0}', this.t1),
        TG2('The number was {0}', this.t1), t0);
    }
    if (this.phase === 2) {
      return this.hasProbe
        ? Hint.make([1], TG('这一轮有 ✦ 探针'), TG('There was a ✦ probe'), t0)
        : Hint.make([0], TG('这一轮没有 ✦ 探针'), TG('There was no ✦ probe'), t0);
    }
    return Hint.none(TG('序列还在闪现，等出题之后再提示'));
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

  private answerDigit(i: number): void {
    if (this.phase !== 1 || this.pick >= 0) { return; }
    this.pick = i;
    if (this.opts[i] === this.t1) {
      this.score = this.score + 1; this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
      this.msg = TG('✅ 数字对了（+1）');
    } else {
      this.msg = TG2('❌ 数字是 {0}', this.t1);
    }
    this.nextTo = setTimeout(() => {
      this.nextTo = -1;
      this.phase = 2;
      this.pick = -1;
      this.msg = TG('第二问：数字之后出现过 ✦ 探针吗？');
    }, 750);
  }
  private answerProbe(said: boolean): void {
    if (this.phase !== 2 || this.pick >= 0) { return; }
    this.pick = said ? 1 : 0;
    if (said === this.hasProbe) {
      this.score = this.score + 1; this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
      this.msg = TG('✅ 探针判断对了（+1）');
    } else {
      this.msg = this.hasProbe ? TG("❌ 这轮其实有 ✦") : TG("❌ 这轮没有 ✦");
    }
    this.nextTo = setTimeout(() => {
      this.nextTo = -1;
      if (this.trialNo >= this.diffTotal) {
        this.over = true;
        // ★ 2026-11-28（第七批）：每题 2 分、三档上限 6/8/10 分，而通关线恒 6 ⇒ 简单满分。按本档满分缩放。
    this.won = this.score >= Math.max(1, Math.round(this.diffTotal * 2 * 0.75));
        this.msg = (this.won ? TG('🎉 通关 ') : TG('💤 结束 ')) +TG2("共 {0}/{1} 分",Digits(String(this.score), this.langCode), String(this.diffTotal * 2));
        this.clearAll();
        this.finish(this.won);
        return;
      }
      this.trialNo = this.trialNo + 1;
      this.newTrial();
    }, 800);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = {
      gameId: 'attentional_blink_probe', solved: solved, score: this.score * 150,
      durationMs: Date.now() - this.startAt, levelReached: this.trialNo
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
        Text((TG('轮次'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint); Text((this.trialNo + '/' + this.diffTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs)
        // ★ 得分跳动
        .scale({ x: this.scorePulse, y: this.scorePulse })
        .animation({ duration: Motion.fast, curve: Motion.spring() }).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis }); Text((this.score + '/' + this.diffTotal * 2)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('阶段'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint); Text((this.phase === 0 ? TG('闪现中') : (this.phase === 1 ? TG('答数字') : TG('答探针')))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Stack() {
        Text(this.showing && this.idx >= 0 ? this.seq[this.idx] : '·')
          .fontSize(FontSize.hero).fontWeight(FontWeight.Bold)
          .fontColor(this.idx >= 0 && this.idx < this.seq.length && this.seq[this.idx] === '✦' ? Palette.sky : Palette.violet)
      }.width('100%').height(120).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
      Text(this.msg).fontSize(FontSize.sm)
        .fontColor(this.phase === 0 ? this.theme.inkFaint : this.theme.inkSoft).width('100%').textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      if (this.phase === 2) {
        Row({ space: Space.sm }) {
          Button(TG('有 ✦'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(Accent.inkOn(this.pick === 1 ? Palette.primaryDeep : Palette.sky))
            .backgroundColor(this.pick === 1 ? Palette.primaryDeep : Palette.sky)
            .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(56)).focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L357'; })
            .onBlur(() => { if (this.tvFocus === 'L357') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L357')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answerProbe(true); }); }).onClick(() => { Haptics.tap(); this.answerProbe(true); })
          Button(TG('没有'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor('#FFFFFF')
            .backgroundColor(this.pick === 0 ? Palette.primaryDeep : Palette.inkFaint)
            .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(56)).focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L361'; })
            .onBlur(() => { if (this.tvFocus === 'L361') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L361')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answerProbe(false); }); }).onClick(() => { Haptics.tap(); this.answerProbe(false); })
        }.width('100%')
      } else {
        Row({ space: Space.sm }) { Text(this.opts[(0)]).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (0) ? '#FFFFFF' : (this.phase === 1 ? this.theme.ink : this.theme.inkFaint))
        .textAlign(TextAlign.Center).layoutWeight(1).height(Cell.of(64))
        .backgroundColor(this.pick === (0) ? Palette.primaryDeep : this.theme.surfaceAlt)
        .borderRadius(Radius.md).opacity(this.phase === 1 ? 1 : 0.4).shadow(Shadow.card)
        .scale({ x: this.pick === (0) ? Motion.pressScale : 1, y: this.pick === (0) ? Motion.pressScale : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L372'; })
        .onBlur(() => { if (this.tvFocus === 'L372') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L372'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answerDigit((0)); }); })
        .onClick(() => { Haptics.tick(); this.answerDigit((0)); }); Text(this.opts[(1)]).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (1) ? '#FFFFFF' : (this.phase === 1 ? this.theme.ink : this.theme.inkFaint))
        .textAlign(TextAlign.Center).layoutWeight(1).height(Cell.of(64))
        .backgroundColor(this.pick === (1) ? Palette.primaryDeep : this.theme.surfaceAlt)
        .borderRadius(Radius.md).opacity(this.phase === 1 ? 1 : 0.4).shadow(Shadow.card)
        .scale({ x: this.pick === (1) ? Motion.pressScale : 1, y: this.pick === (1) ? Motion.pressScale : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L382'; })
        .onBlur(() => { if (this.tvFocus === 'L382') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L382'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answerDigit((1)); }); })
        .onClick(() => { Haptics.tick(); this.answerDigit((1)); }) }.width('100%')
        Row({ space: Space.sm }) { Text(this.opts[(2)]).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (2) ? '#FFFFFF' : (this.phase === 1 ? this.theme.ink : this.theme.inkFaint))
        .textAlign(TextAlign.Center).layoutWeight(1).height(Cell.of(64))
        .backgroundColor(this.pick === (2) ? Palette.primaryDeep : this.theme.surfaceAlt)
        .borderRadius(Radius.md).opacity(this.phase === 1 ? 1 : 0.4).shadow(Shadow.card)
        .scale({ x: this.pick === (2) ? Motion.pressScale : 1, y: this.pick === (2) ? Motion.pressScale : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L393'; })
        .onBlur(() => { if (this.tvFocus === 'L393') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L393'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answerDigit((2)); }); })
        .onClick(() => { Haptics.tick(); this.answerDigit((2)); }); Text(this.opts[(3)]).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (3) ? '#FFFFFF' : (this.phase === 1 ? this.theme.ink : this.theme.inkFaint))
        .textAlign(TextAlign.Center).layoutWeight(1).height(Cell.of(64))
        .backgroundColor(this.pick === (3) ? Palette.primaryDeep : this.theme.surfaceAlt)
        .borderRadius(Radius.md).opacity(this.phase === 1 ? 1 : 0.4).shadow(Shadow.card)
        .scale({ x: this.pick === (3) ? Motion.pressScale : 1, y: this.pick === (3) ? Motion.pressScale : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L403'; })
        .onBlur(() => { if (this.tvFocus === 'L403') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L403'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answerDigit((3)); }); })
        .onClick(() => { Haptics.tick(); this.answerDigit((3)); }) }.width('100%')
      }
      Button(this.over ? TG('再来一局') : TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.sky))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.sky)
        .borderRadius(Radius.md).width('100%').height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L410'; })
        .onBlur(() => { if (this.tvFocus === 'L410') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L410')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      Text(TG('提示：探针只会出现在数字之后，出现与否各半')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


}