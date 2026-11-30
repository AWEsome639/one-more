/**
 * 图案锁 —— 一笔连出图案 🎮
 *
 * 规则：3×3 九个点，系统先闪一遍图案，再按同样顺序点出来。
 * 胜负：连对 5 关（图案从 3 个点加到 7 个点）= 通关；点错一个 = 失败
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

const DOTS: number = 9;
const MAXLVL: number = 5;
const PREVIEW_MS: number = 450;

@Component
export struct GLockPattern {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：DOTS 按难度换算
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
  @State private diffTotal: number = GameDiff.sizeNow(DOTS);
  onFinish: (r: GameResult) => void = () => {};

  @State private target: number[] = [];
  @State private input: number[] = [];
  @State private lit: number = -1;      // 预览时点亮的点
  @State private phase: number = 0;     // 0=预览 1=作答 2=结束
  @State private lvl: number = 1;
  @State private peeks: number = 0;
  @State private won: boolean = false;
  /** ★ 结束标记（AI 代打的 autoStep 要认这个；本款原来只有 phase === 2） */
  @State private over: boolean = false;

  private timer: number = -1;
  private delay: number = -1;
  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.newGame();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GLockPattern')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  aboutToDisappear(): void {
    this.stopAll();
  }

  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(DOTS);
    this.newGame();
  }

  private stopAll(): void {
    if (this.timer !== -1) {
      clearInterval(this.timer);
      this.timer = -1;
    }
    if (this.delay !== -1) {
      clearTimeout(this.delay);
      this.delay = -1;
    }
  }

  private newGame(): void {
    this.stopAll();
    this.lvl = 1;
    this.peeks = 0;
    this.won = false;
    this.over = false;
    this.startAt = Date.now();
    this.startLevel();
  }

  private startLevel(): void {
    this.stopAll();
    const pool: number[] = [];
    // ★ 2026-11-27（第三批）：棋盘固定 3×3=9 点，原来按 diffTotal（困难 12）抽目标
    //   ⇒ 抽到 9/10/11 时该点不存在，一点即判负。上限收到点数。
    const dotN: number = Math.min(this.diffTotal, DOTS);
    for (let i = 0; i < dotN; i++) {
      pool.push(i);
    }
    for (let i = pool.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = pool[i];
      pool[i] = pool[j];
      pool[j] = t;
    }
    this.target = pool.slice(0, 2 + this.lvl);
    this.input = [];
    this.preview();
  }

  /** 依次闪一遍图案，然后进入作答 */
  private preview(): void {
    this.stopAll();
    this.phase = 0;
    this.lit = -1;
    let k: number = 0;
    this.timer = setInterval(() => {
      if (k < this.target.length) {
        this.lit = this.target[k];
        k++;
      } else {
        this.stopAll();
        this.lit = -1;
        this.input = [];
        this.phase = 1;
      }
    }, PREVIEW_MS);
  }

  private peek(): void {
    if (this.phase !== 1) {
      return;
    }
    this.peeks++;
    this.preview();
  }

  /** 代打：下一个该点的点（preview 出来的顺序就存在 this.target 里） */
  private autoCell(): number {
    if (this.phase !== 1 || this.input.length >= this.target.length) {
      return -1;
    }
    return this.target[this.input.length];
  }

  /** 点号 → 「第 r 行第 c 列」（提示用） */
  private dotText(i: number): string {
    // ★★★ 2026-11-01 i18n 断点：硬拼行列 ⇒ 改字典模板
    return TG2('第 {0} 行第 {1} 列', Math.floor(i / 3) + 1, i % 3 + 1);
  }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // ═══════════ 演示动画（项目 C）═══════════
  // 沙盒规则：跑 Hint.DEMO_STEPS 步或一旦 over 就立刻停，然后 reset()
  //   ⇒ 演完就是干净开局，成绩/记录不可能被污染
  private demoStep(): boolean {
    if (this.demoId < 0) { return false; }
    if (this.demoLeft <= 0) { this.demoStop(); return false; }
    this.demoLeft = this.demoLeft - 1;
    this.autoStep();
    return true;
  }

  // ═══════════ 演示动画 · 三拍（2026-11-01 手工接）
  // ★ 旧版一个 tick 直接 autoStep()，匀速连发 ⇒ 看不出在演什么。
  // ★ 新版：引导(720) → 执行(280) → 结果(1150)，3 轮，结束后 this.newGame()。
  private demoBeat(): number {
    if (this.demoId < 0) { return -1; }

    if (this.demoPhase === 0) {
      if (this.demoRound >= 3) { this.demoFinish(); return -1; }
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
    this.newGame();
  }

  private demoStop(): void {
    this.demoFinish();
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
    if (this.over || this.autoCell() < 0) {
      return true;
    }
    this.tapDot(this.autoCell());
    return !this.over;
  }

  // 真值就在 this.target（tapDot 比的就是 target[k] !== i）
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.phase !== 1) {
      return Hint.none('none');
    }
    const cells: number[] = [];
    const parts: string[] = [];
    for (let k = this.input.length; k < this.target.length; k++) {
      cells.push(this.target[k]);
      parts.push(this.dotText(this.target[k]));
    }
    if (cells.length === 0) {
      return Hint.none('none');
    }
    return Hint.make(cells, TG2('按顺序点：{0}', parts.join(' → ')), TG2('Tap in order: {0}', parts.join(' -> ')), t0);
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

  private tapDot(i: number): void {
    if (this.phase !== 1) {
      return;
    }
    const k: number = this.input.length;
    if (this.target[k] !== i) {
      this.phase = 2;
      this.stopAll();
      this.finish(false);
      return;
    }
    const ni: number[] = this.input.slice();
    ni.push(i);
    this.input = ni;
    if (ni.length === this.target.length) {
      if (this.lvl >= MAXLVL) {
        this.phase = 2;
        this.won = true;
        this.finish(true);
      } else {
        this.phase = 0;
        this.delay = setTimeout(() => {
          this.delay = -1;
          this.lvl = this.lvl + 1;
          this.startLevel();
        }, 600);
      }
    }
  }

  private finish(solved: boolean): void {
    if (this.over) {
      return;
    }
    this.over = true;
    const r: GameResult = {
      gameId: 'lock_pattern',
      solved: solved,
      score: solved ? Math.max(200, 1000 - this.peeks * 50) : (this.lvl - 1) * 150,
      durationMs: Date.now() - this.startAt,
      levelReached: this.lvl
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  private dotColor(i: number): string {
    if (this.lit === i) {
      return Palette.sky;
    }
    if (this.input.indexOf(i) >= 0) {
      return Palette.emerald;
    }
    return this.theme.surfaceAlt;
  }

  build() {
    Column({ space: Bp.isShort() ? Space.md : Space.lg }) {
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
        showHint: true,
        onHintTap: () => { this.askHint(); },
        onAutoTap: () => { this.askAuto(); },
        autoOn: this.autoId >= 0,
        demoOn: false,
        disabled: this.demoId >= 0,
      })

          Row({ space: Space.md }) {
        Column({ space: 2 }) {
        Text((TG('关卡'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.lvl) + '/' + String(MAXLVL))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('图案'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.target.length) + TG(' 点'))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('已连'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.input.length) + '/' + String(this.target.length))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }
      .width('100%')

      // 2026-11-13 队友抓出：这行是**九宫格容器**不是根 ⇒ 缩了会导致行距 10 / 列距 16 不对称
      Column({ space: Space.md }) {
        ForEach([0, 1, 2], (r: number) => {
          Row({ space: Space.md }) {
            ForEach([0, 1, 2], (c: number) => {
              Row()
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.dotColor((r * 3 + c)))
              .borderRadius(Radius.full)
              .border({
              width: 2,
              color: this.lit === (r * 3 + c) ? Palette.sky : (this.input.indexOf((r * 3 + c)) >= 0 ? Palette.emerald : this.theme.line)
              })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L388'; })
              .onBlur(() => { if (this.tvFocus === 'L388') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L388', Radius.full))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tapDot((r * 3 + c)); }); })
              .onClick(() => {
              Haptics.tick();
              this.tapDot((r * 3 + c));
              })
            }, (c: number) => 'd' + r + '-' + c)
          }
          .width('100%')
        }, (r: number) => 'pr' + r)
      }
      .width('100%')
      .aspectRatio(1)
      // ★ 2026-10-30 平板横屏：正方形场地被宽度锁死（1280vp 宽 ⇒ 1280vp 高），
      //   超出 533vp 的屏高 ⇒ 场地被裁。限高让 aspectRatio 反推能装下的最大正方形。
      // ★ 2026-11-14 真机：maxHeight 173vp 时底部「再看一次」按钮被切 48px（2/48px）
      //   ⇒ 再收 16vp（=48px）：maxHeight → Bp.height - 376（3×3 九点仍远大于触控下限）。
      .constraintSize({ maxHeight: Math.max(140, Bp.height - (Bp.isShort() ? 376 : 406)) })
      .padding(Space.lg)
      .backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg)
      .shadow(Shadow.card)

      Text(this.phase === 0 ? TG('👀 记住顺序…') :
        (this.phase === 1 ? TG2('按顺序点出来（已连 {0} 个）', this.input.length)
          : (this.won ? TG('🎉 五关全过！') : TG('❌ 点错了，重开一局'))))
        .fontSize(FontSize.md)
        .fontColor(this.phase === 2 ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft)

      Row({ space: Space.md }) {
        Button(TG('再看一次'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
          .layoutWeight(1).height(Cell.tap(44))
          .enabled(this.phase === 1)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L423'; })
          .onBlur(() => { if (this.tvFocus === 'L423') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L423'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.peek(); }); })
          .onClick(() => {
            Haptics.tap();
            this.peek();
          })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.sky))
          .backgroundColor(Palette.sky).borderRadius(Radius.md)
          .layoutWeight(1).height(Cell.tap(44))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L435'; })
          .onBlur(() => { if (this.tvFocus === 'L435') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L435'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.newGame(); }); })
          .onClick(() => {
            Haptics.tap();
            this.newGame();
          })
      }
      .width('100%')

      Text(TG2('偷看 {0} 次（每次扣 50 分）',Digits(String(this.peeks), this.langCode)))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }




}
