/**
 * 延迟匹配 —— 看一眼样例，隔一会儿再从 4 个里挑出它
 * 胜负：8 题答对 ≥ 6 通关，错满 3 题判负　｜　进度：题号 / 答对 / 错误
 */

import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const POOL: string[] = ['🍎', '🌙', '⚽', '🎈', '🐟', '🔔', '🍀', '🚀'];
const TRIALS: number = 8;
const PASS: number = 6;
const MAX_WRONG: number = 3;
const SHOW_MS: number = 1400;
const DELAY_MS: number = 1800;
const PER_HIT: number = 100;

@Component
export struct GDelayedMatchSample {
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

  @State phase: number = 0;        // 0=样例 1=延迟 2=作答 3=结束
  @State sample: string = '🍎';
  @State options: string[] = [];
  @State trial: number = 1;
  @State correct: number = 0;
  @State wrong: number = 0;
  @State msg: string = '';
  @State over: boolean = false;
  @State won: boolean = false;
  private startAt: number = 0;
  private finished: boolean = false;
  private t1: number = -1;
  private t2: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GDelayedMatchSample')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(TRIALS);
     this.reset(); }
  aboutToDisappear(): void { this.clearTimers(); }

  private clearTimers(): void {
    if (this.t1 >= 0) { clearTimeout(this.t1); this.t1 = -1; }
    if (this.t2 >= 0) { clearTimeout(this.t2); this.t2 = -1; }
  }

  private reset(): void {
    this.clearTimers();
    this.trial = 1; this.correct = 0; this.wrong = 0; this.aiSample = '';
    this.over = false; this.won = false; this.finished = false;
    this.startAt = Date.now();
    this.nextTrial();
  }

  private nextTrial(): void {
    const s: string = POOL[Math.floor(Math.random() * POOL.length)];
    this.sample = s;
    const others: string[] = [];
    for (let i = 0; i < POOL.length; i++) {
      if (POOL[i] !== s) { others.push(POOL[i]); }
    }
    const opts: string[] = [s];
    while (opts.length < 4 && others.length > 0) {
      const j: number = Math.floor(Math.random() * others.length);
      opts.push(others[j]);
      others.splice(j, 1);
    }
    for (let k = opts.length - 1; k > 0; k--) {
      const j: number = Math.floor(Math.random() * (k + 1));
      const tmp: string = opts[k];
      opts[k] = opts[j];
      opts[j] = tmp;
    }
    this.options = opts;
    this.phase = 0;
    this.msg = TG('记住它');
    this.t1 = setTimeout(() => {
      this.aiSample = this.sample;          // ★ 遮住的一瞬：AI 把"刚看到的那个"记下来
      this.phase = 1;
      this.msg = TG('遮住了…… 保持住');
      this.t2 = setTimeout(() => {
        this.phase = 2;
        this.msg = TG('选出刚才那个');
      }, DELAY_MS);
    }, SHOW_MS);
  }

  /**
   * ★★★ 2026-11-08 代打「不抄答案」：
   *   原来 `this.answer(this.sample)` —— 直接读**本局样例**（答案）。
   *   ⇒ 改成 AI 在**样例被遮住那一刻**记下自己看到的东西（`aiSample`），
   *     作答时在**屏幕上的 4 个选项**里找它（玩家就是这么做的）。
   */
  private aiSample: string = '';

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
    if (this.phase !== 2) {
      return true;
    }
    let at: number = -1;
    for (let i = 0; i < this.options.length; i++) {
      if (this.options[i] === this.aiSample) {
        at = i;
        break;
      }
    }
    if (at < 0) {
      return false;                       // 没记住/对不上 ⇒ 停手（不猜答案字段）
    }
    this.answer(this.options[at]);
    return !this.over;
  }

  /** 提示：直接报答案 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.phase !== 2) {
      return Hint.none('none');
    }
    const a: string = this.sample;
    if (a.length === 0) {
      return Hint.none('none');
    }
    return Hint.make([], TG2('刚才的是「{0}」', a),
      TG2('It was {0}', a), t0);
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

  private answer(pick: string): void {
    if (this.over || this.phase !== 2) { return; }
    const truth: string = this.sample;
    if (pick === truth) {
      this.correct++;
      this.msg = TG2("✅ 答对 {0} 题", this.correct);
    } else {
      this.wrong++;
      this.msg = TG2('❌ 刚才是 {0}', truth);
    }
    if (this.wrong >= MAX_WRONG) { this.end(false); return; }
    // ★ 2026-11-28（第七批）：简单 6 题要 6 对（100%）⇒ 按题数缩放。
    if (this.trial >= this.diffTotal) { this.end(this.correct >= Math.max(1, Math.round(PASS * this.diffTotal / TRIALS))); return; }
    this.trial++;
    this.nextTrial();
  }

  private end(solved: boolean): void {
    this.clearTimers();
    this.over = true;
    this.won = solved;
    this.phase = 3;
    this.msg = solved ? TG("🎉 通关：答对 ") + this.correct + ' / ' + this.diffTotal
      : TG2('答对 {0} 题，再来一局', String(this.correct));
    if (this.finished) { return; }
    this.finished = true;
    const r: GameResult = {
      gameId: 'delayed_match_sample', solved: solved, score: this.correct * PER_HIT,
      durationMs: Date.now() - this.startAt, levelReached: this.correct
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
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
        Column({ space: 2 }) {
        Text((TG('题号'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((Math.min(this.trial, this.diffTotal) + ' / ' + this.diffTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.violet))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.correct), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('错误'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.wrong + ' / ' + MAX_WRONG)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')

      Stack() {
        if (this.phase === 0) {
          Text(this.sample).fontSize(FontSize.hero)
        } else if (this.phase === 1) {
          Text('🌫️').fontSize(FontSize.hero).opacity(0.6)
            .accessibilityLevel('no')
        } else {
          Text(this.over ? (this.won ? '🎉' : '🏁') : '❓').fontSize(FontSize.hero)
        }
      }.width('100%').layoutWeight(1).backgroundColor(this.theme.surface)
        .borderRadius(Radius.lg).shadow(Shadow.card)
        .animation({ duration: Motion.fast, curve: Motion.snap() })

      Row({ space: Space.sm }) {
        Text((this.options.length > 0 ? this.options[0] : '')).fontSize(FontSize.xxl).textAlign(TextAlign.Center).layoutWeight(1).constraintSize({ minHeight: Cell.of(64) }).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L333'; })
        .onBlur(() => { if (this.tvFocus === 'L333') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L333'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((this.options.length > 0 ? this.options[0] : '')); }); })
        .onClick(() => { Haptics.tick(); this.answer((this.options.length > 0 ? this.options[0] : '')); })
        Text((this.options.length > 1 ? this.options[1] : '')).fontSize(FontSize.xxl).textAlign(TextAlign.Center).layoutWeight(1).constraintSize({ minHeight: Cell.of(64) }).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L340'; })
        .onBlur(() => { if (this.tvFocus === 'L340') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L340'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((this.options.length > 1 ? this.options[1] : '')); }); })
        .onClick(() => { Haptics.tick(); this.answer((this.options.length > 1 ? this.options[1] : '')); })
      }.width('100%')

      Row({ space: Space.sm }) {
        Text((this.options.length > 2 ? this.options[2] : '')).fontSize(FontSize.xxl).textAlign(TextAlign.Center).layoutWeight(1).constraintSize({ minHeight: Cell.of(64) }).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L350'; })
        .onBlur(() => { if (this.tvFocus === 'L350') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L350'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((this.options.length > 2 ? this.options[2] : '')); }); })
        .onClick(() => { Haptics.tick(); this.answer((this.options.length > 2 ? this.options[2] : '')); })
        Text((this.options.length > 3 ? this.options[3] : '')).fontSize(FontSize.xxl).textAlign(TextAlign.Center).layoutWeight(1).constraintSize({ minHeight: Cell.of(64) }).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L357'; })
        .onBlur(() => { if (this.tvFocus === 'L357') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L357'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((this.options.length > 3 ? this.options[3] : '')); }); })
        .onClick(() => { Haptics.tick(); this.answer((this.options.length > 3 ? this.options[3] : '')); })
      }.width('100%')

      Text(this.msg).fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Button(TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L367'; })
        .onBlur(() => { if (this.tvFocus === 'L367') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L367')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })

      Text(TG2("样例亮 1.4 秒 ⇒ 遮挡 1.8 秒 ⇒ 作答；答对 {0} / {1} 通关",Digits(String(Math.max(1, Math.round(PASS * this.diffTotal / TRIALS))), this.langCode),Digits(String(this.diffTotal), this.langCode)))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }




}
