/**
 * 西蒙序列 📈（id: simon_sequence）
 * 6 个数字格按顺序亮起，照着点回去；每过一关序列加长一位。
 * 胜负：长度撑到 8 ⇒ 通关；点错 ⇒ 失败。进度：序列长度 / 得分 / 已点几下。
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

const PADS: number = 6; const WIN_LEN: number = 8;
const SHOW_TICK: number = 420; const FLASH_MS: number = 170; const GAP_MS: number = 900;
const PAD_COLORS: string[] = [Palette.primary, Palette.berry, Palette.emerald, Palette.amber, Palette.sky, Palette.violet];
const PAD_NUM: string[] = ['1', '2', '3', '4', '5', '6'];
const ROW_A: number[] = [0, 1, 2]; const ROW_B: number[] = [3, 4, 5];

@Component
export struct GSimonSequence {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（time）：原 SHOW_TICK=420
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
  @State private diffTotal: number = GameDiff.timeNow(420);
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  onFinish: (r: GameResult) => void = () => {};
  @State lit: number = -1; @State len: number = 0; @State pos: number = 0; @State score: number = 0;
  @State phase: string = 'show'; @State over: boolean = false; @State won: boolean = false;
  @State msg: string = '';
  // ★ 2026-11-08 常驻结果行：反馈不再依赖显示的几秒，随时能回看上一题的对错
  @State private lastFb: string = '';
  @State private lastOk: boolean = true;
  private seq: number[] = []; private showIdx: number = -1;
  /** ★ 2026-11-08 代打的记忆副本（刺激播完后抄下，作答只读它） */
  private aiMem: number[] = [];
  private showTimer: number = -1; private flashTimer: number = -1; private gapTimer: number = -1;
  private startAt: number = 0; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GSimonSequence')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.timeNow(420);
     this.reset(); }
  aboutToDisappear(): void { this.clearTimers(); }
  private clearTimers(): void {
    if (this.showTimer >= 0) { clearInterval(this.showTimer); this.showTimer = -1; }
    if (this.flashTimer >= 0) { clearTimeout(this.flashTimer); this.flashTimer = -1; }
    if (this.gapTimer >= 0) { clearTimeout(this.gapTimer); this.gapTimer = -1; }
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
    if (this.phase !== 'input') {
      return true;
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 seq**：只读自己记下的副本
    if (this.aiMem.length === 0) {
      return false;
    }
    this.tapPad(this.aiMem[this.pos]);
    return !this.over;
  }

  /** 提示：按顺序该点哪个号 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.phase !== 'input' || this.pos >= this.seq.length) {
      return Hint.make([], TG('正在演示：先看它亮的顺序'),
        TG('Watch the sequence first'), t0);
    }
    const v: number = this.seq[this.pos];
    return Hint.make([v], TG2('按顺序第 {0} 下点「{1}」号', String(this.pos + 1), PAD_NUM[v]),
      TG2('Press pad {1} as step {0}', String(this.pos + 1), PAD_NUM[v]), t0);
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

  private reset(): void {
    this.lastFb = ''; this.lastOk = true;   // ★ 重开清常驻结果行
    this.clearTimers(); this.seq = []; this.len = 0; this.pos = 0; this.score = 0;
    this.lit = -1; this.over = false; this.won = false; this.done = false;
    this.startAt = Date.now();
    this.nextRound();
  }
  /** 序列加长一位，然后演示一遍 */
  private nextRound(): void {
    // ★ 2026-11-08 常驻结果行：在加载下一题之前，把上一题的反馈存下来（窗口再短也能回看）
      const fbV: string = this.msg;
      if (fbV.indexOf('✅') >= 0 || fbV.indexOf('🎉') >= 0) { this.lastFb = fbV; this.lastOk = true; }
      else if (fbV.indexOf('❌') >= 0 || fbV.indexOf('💤') >= 0 || fbV.indexOf('😵') >= 0 || fbV.indexOf('⏰') >= 0 || fbV.indexOf('⌛') >= 0) { this.lastFb = fbV; this.lastOk = false; }

    this.seq.push(Math.floor(Math.random() * PADS));
    this.len = this.seq.length; this.showIdx = -1; this.pos = 0; this.lit = -1;
    this.phase = 'show'; this.msg = TG2("看好了… 长度 {0}", this.len);
    if (this.showTimer >= 0) { clearInterval(this.showTimer); }
    this.showTimer = setInterval(() => { this.showStep(); }, this.diffTotal);
  }
  private showStep(): void {
    if (this.lit >= 0) { this.lit = -1; return; }
    if (this.showIdx + 1 < this.seq.length) {
      this.showIdx++; this.lit = this.seq[this.showIdx];
      return;
    }
    if (this.showTimer >= 0) { clearInterval(this.showTimer); this.showTimer = -1; }
    this.lit = -1; this.phase = 'input'; this.pos = 0;
    // ★ 2026-11-08（ai-fixer-a）代打「记住」刚演完的序列
    this.aiMem = this.seq.slice();
    this.msg = TG2("轮到你了：按顺序点 {0} 下", this.len);
  }
  private tapPad(i: number): void {
    if (this.phase !== 'input' || this.over) { return; }
    if (this.seq[this.pos] !== i) { this.fail(); return; }
    this.flash(i); this.pos++;
    if (this.pos < this.seq.length) { return; }
    this.score += this.len * 15; this.phase = 'wait'; this.msg = TG2("✅ 长度 {0} 过关",Digits(String(this.len), this.langCode));
    if (this.len >= WIN_LEN) {
      this.won = true; this.over = true; this.phase = 'over';
      this.msg = TG2("🎉 序列长度到 {0}，通关！", WIN_LEN);
      this.clearTimers(); this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
      return;
    }
    if (this.gapTimer >= 0) { clearTimeout(this.gapTimer); }
    this.gapTimer = setTimeout(() => { this.gapTimer = -1; this.nextRound(); }, GAP_MS);
  }
  private flash(i: number): void {
    this.lit = i;
    if (this.flashTimer >= 0) { clearTimeout(this.flashTimer); }
    this.flashTimer = setTimeout(() => { this.flashTimer = -1; this.lit = -1; }, FLASH_MS);
  }
  private fail(): void {
    this.over = true; this.won = false; this.phase = 'over'; this.lit = -1;
    this.msg = TG2('❌ 点错了，最长撑到 {0} 位', this.len);
    this.clearTimers(); this.finish(false);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const res: GameResult = {
      gameId: 'simon_sequence', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.len
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(res);
  }
  private phaseText(): string {
    if (this.phase === 'input') { return this.pos + '/' + this.len; }
    if (this.phase === 'show') { return TG('演示'); }
    return '—';
  }

  build() {
    // ★ 2026-11-16（判据 2782/2785）：棋盘（2×2 layoutWeight+aspectRatio）到 y=1549，把提示顶到 1579（只露 21px）。
    //   ⇒ 矮屏间距 sm→xs（约 5 个间隙共省 60px）。
    Column({ space: Bp.isShort() ? Space.xxs : Space.md }) {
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
        Text((TG('长度'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.len + '/' + WIN_LEN)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('已点'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.phaseText())).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Row({ space: Space.sm }) {
        ForEach(ROW_A, (i: number) => { Stack() {
        Text(PAD_NUM[(i)]).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(Accent.inkOn(this.lit === (i) ? Palette.amber : PAD_COLORS[(i)]))
        }.layoutWeight(1).aspectRatio(1).borderRadius(Radius.lg)
        .backgroundColor(this.lit === (i) ? Palette.amber : PAD_COLORS[(i)])
        .shadow(this.lit === (i) ? Shadow.lifted : Shadow.card)
        .scale({ x: this.lit === (i) ? 1.05 : 1, y: this.lit === (i) ? 1.05 : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.tapPad((i)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L307'; })
        .onBlur(() => { if (this.tvFocus === 'L307') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L307', Radius.lg))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tapPad((i)); }); }) }, (i: number) => 'a' + i)
      }.width('100%')
      Text(this.msg).fontSize(FontSize.md)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() }).fontWeight(FontWeight.Bold)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      // ★ 常驻结果行：答过之后固定显示上一次对错（用全角空格占位，避免布局跳动）
      Text(this.lastFb.length > 0 && this.lastFb !== this.msg ? this.lastFb : '　')
        .fontSize(FontSize.xxs).fontColor(this.lastOk ? Palette.emerald : Palette.rose)
        .width('100%').textAlign(TextAlign.Center)
      Row({ space: Space.sm }) {
        ForEach(ROW_B, (i: number) => { Stack() {
        Text(PAD_NUM[(i)]).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(Accent.inkOn(this.lit === (i) ? Palette.amber : PAD_COLORS[(i)]))
        }.layoutWeight(1).aspectRatio(1).borderRadius(Radius.lg)
        .backgroundColor(this.lit === (i) ? Palette.amber : PAD_COLORS[(i)])
        .shadow(this.lit === (i) ? Shadow.lifted : Shadow.card)
        .scale({ x: this.lit === (i) ? 1.05 : 1, y: this.lit === (i) ? 1.05 : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.tapPad((i)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L320'; })
        .onBlur(() => { if (this.tvFocus === 'L320') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L320', Radius.lg))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tapPad((i)); }); }) }, (i: number) => 'b' + i)
      }.width('100%')
      Button(this.over ? (this.won ? TG('再来一局 🎉') : TG('再试一次')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.won ? Palette.emerald : Palette.primary)).backgroundColor(this.won ? Palette.emerald : Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L333'; })
        .onBlur(() => { if (this.tvFocus === 'L333') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L333'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }



}
