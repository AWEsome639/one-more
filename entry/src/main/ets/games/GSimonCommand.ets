/**
 * 西蒙指令 📐（id: simon_command）
 * 只有「西蒙说」开头的指令才照做；没这句话就必须按「不做动作 ✋」。每题限时 2.2 秒。
 * 胜负：答对 10 题 ⇒ 通关；失误 3 次 ⇒ 失败。进度：答对 / 失误 / 剩余时间。
 */
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { Bp } from '../core/Bp';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const PADS: number[] = [0, 1, 2, 3];
const PAD_COLORS: string[] = [Palette.rose, Palette.sky, Palette.emerald, Palette.amber];
const PAD_NAMES: string[] = [TG('红'), TG('蓝'), TG('绿'), TG('黄')];
const PAD_ICONS: string[] = ['🔴', '🔵', '🟢', '🟡'];
const WIN: number = 10; const MAX_ERR: number = 3; const LIMIT_MS: number = 2200;
const TICK: number = 100; const WAIT_MS: number = 700;

@Component
export struct GSimonCommand {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（lives）：原 WIN=10，按难度换算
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
  // ★ 2026-11-27（规则审计第二批）：通关题数原来用 livesNow(10)（简单 15 / 困难 6，方向反了），
  //   应使用「数量」换算：简单 7 / 普通 10 / 困难 13。
  @State private diffTotal: number = GameDiff.sizeNow(10);
  onFinish: (r: GameResult) => void = () => {};
  @State hasWord: boolean = false; @State color: number = 0; @State correct: number = 0;
  @State errors: number = 0; @State left: number = LIMIT_MS; @State phase: string = 'play';
  @State over: boolean = false; @State won: boolean = false; @State note: string = '';
  private startAt: number = 0; private done: boolean = false;
  private tickTimer: number = -1; private nextTimer: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GSimonCommand')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(10);
     this.reset(); }
  aboutToDisappear(): void { this.stopAll(); }
  private stopAll(): void {
    if (this.tickTimer >= 0) { clearInterval(this.tickTimer); this.tickTimer = -1; }
    if (this.nextTimer >= 0) { clearTimeout(this.nextTimer); this.nextTimer = -1; }
  }
  private reset(): void {
    this.stopAll(); this.correct = 0; this.errors = 0; this.over = false; this.won = false;
    this.done = false; this.startAt = Date.now();
    this.note = TG(TG('「西蒙说」才照做，否则按「不做动作」'));
    this.newRound();
  }
  private newRound(): void {
    this.hasWord = Math.random() < 0.55;
    this.color = Math.floor(Math.random() * PADS.length);
    this.left = LIMIT_MS; this.phase = 'play';
    if (this.tickTimer >= 0) { clearInterval(this.tickTimer); }
    this.tickTimer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      this.tick();
    }, TICK);
  }
  private tick(): void {
    if (this.phase !== 'play' || this.over) { return; }
    this.left = this.left - TICK;
    if (this.left <= 0) { this.left = 0; this.judge(-1); }   // 超时 = 没做动作
  }
  /** act: 0~3 点了色块，-1 表示「不做动作」 */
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
    if (this.phase !== 'play') {
      return true;
    }
    this.judge(this.hasWord ? this.color : -1);
    return !this.over;
  }

  /** 提示：该照做还是该忍住 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.phase !== 'play' || this.over) {
      return Hint.none('none');
    }
    if (!this.hasWord) {
      return Hint.make([], TG('这回没有「西蒙说」⇒ 别动'),
        TG('No "Simon says" — do nothing'), t0);
    }
    const c: number = this.color;
    return Hint.make([c], TG2('听话，点第 {0} 个', String(c + 1)),
      TG2('Do it: press {0}', String(c + 1)), t0);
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

  private judge(act: number): void {
    if (this.phase !== 'play' || this.over) { return; }
    if (this.tickTimer >= 0) { clearInterval(this.tickTimer); this.tickTimer = -1; }
    const want: number = this.hasWord ? this.color : -1;
    if (act === want) {
      this.correct++;
      this.note = this.hasWord ? TG("✅ 听话，做对了") : TG("✅ 忍住没动，正确");
    } else {
      this.errors++;
      this.note = this.hasWord ? TG("❌ 这句要照做的") : TG("❌ 没有「西蒙说」，不该动");
    }
    this.phase = 'pause';
    if (this.nextTimer >= 0) { clearTimeout(this.nextTimer); }
    this.nextTimer = setTimeout(() => {
      this.nextTimer = -1;
      if (this.correct >= this.diffTotal) { this.finish(true); return; }
      if (this.errors >= MAX_ERR) { this.finish(false); return; }
      this.newRound();
    }, WAIT_MS);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true; this.over = true; this.won = solved; this.phase = 'over'; this.stopAll();
    const raw: number = this.correct * 12 - this.errors * 8;
    const res: GameResult = { gameId: 'simon_command', solved: solved, score: raw > 0 ? raw : 0, durationMs: Date.now() - this.startAt, levelReached: this.correct };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(res);
  }
  private bar(): string {
    const ms: number = this.left > 0 ? this.left : 0;
    return Math.round(ms * 100 / LIMIT_MS) + '%';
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
      // ★ 2026-11-07（剩余提示缺口 A 类）：每轮只有 LIMIT_MS=2.2s，超时直接判失误 ——
      //   原来时间**完全不可见**（玩家只看到进度条，不知道还剩多久）。
      //   复用字典里已有的 `剩 {0}s`（10 语言齐），红字提醒最后 0.6s。
      Text(TG2('剩 {0}s', (Math.max(0, this.left) / 1000).toFixed(1))).fontSize(FontSize.sm)
        .fontColor(this.left <= 600 ? Palette.rose : this.theme.inkSoft).width('100%')
        .visibility(Bp.tinyScreen() || Bp.isWatch() ? Visibility.None : Visibility.Visible)
      Text(TG2("答对 {0}/{1}", this.correct, this.diffTotal))
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%')
      Stack({ alignContent: Alignment.Start }) {
        Row().width('100%').height(8).backgroundColor(this.theme.line).borderRadius(Radius.full)
        Row().width(this.bar()).height(8).borderRadius(Radius.full)
          .backgroundColor(this.hasWord ? Palette.emerald : Palette.amber)
      }.width('100%')
      Column({ space: Space.xs }) {
        Row({ space: Space.xs }) {
          if (this.hasWord) {
            Text(TG('西蒙说')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.emerald))
          }
          Text(TG2('点「{0}」', PAD_NAMES[this.color])).fontSize(FontSize.lg)
            .fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
      }.width('100%').padding(Space.md).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
      // ★ 2026-11-19（判据 3048/3049）：**限容器宽度，不限格子**。
      //   `pad()` 是 `.layoutWeight(1).aspectRatio(1.4)` ⇒ 宽由 Row 分配、高 = 宽/1.4。
      //   实测（`3017`）：横屏每块 ~420vp ⇒ 高 300vp ⇒ 两行 600vp，而游戏区只有 377vp
      //   ⇒ **第二行整行屏外**（`4` 块只够得着 `2` 块，功能性损坏）。
      //   作者在 `GCrossword.ets:334-341` 给了配方：按可用高度限宽、`aspectRatio` 让高跟着降。
      //   横屏 `1.4 × (533−156) = 528vp` ⇒ 每块 259vp ⇒ 高 185vp ⇒ 两行 370vp ≤ 377vp 装下。
      //   竖屏 `1.4 × (832−200) = 885vp`，被 `Bp.width(741)` 兜住 ⇒ **竖屏原样不动**。
      Row({ space: Space.sm }) {
        this.pad(0)
        this.pad(1)
      }.width(Bp.isShort()
        // ★ 2026-11-19（判据 3037/3047）：**第一次算式按 `377vp` 估，实际只有 `214vp`** ——
        //   版面树实测（`SHOT_SAVE_DUMP`，横屏 1600px/533vp）：pads 从 `y=956`(319vp) 才开始、
        //   第一行 `h=555px`(185vp) 正常、第二行只剩 `59px` 被切。
        //   ⇒ 可用 = `533 − 319 = 214vp`；两行 + 间距 ⇒ 每行 `(214−10)/2 = 102vp`；
        //     每块宽 = `1.4 × 102 = 143vp` ⇒ 行宽 = `2×143 + 10 = 296vp`。
        //   竖屏**原样用 `Bp.width`**（它本来只压 `4.0%`，不冒进）。
        // ★ 2026-11-22（判据 3126）：**横屏**底部「✅ 忍住没动，正确」被切在屏沿（实测最低点底 1600）。
        //   真凶是**下限**：`max(200, 1.4×(533−400)+10 = 196)` ⇒ 取 `200` ⇒ 两行 `410vp`，
        //   而上面注释自己算过「每块应 `143vp`（行宽 `296`）」—— **下限把算出来的值顶掉了**。
        //   ⇒ 横屏下限 `200 → 140`（`196` 得以生效 ⇒ 每块 `93`、两行 `206 ≈ 可用 214`）。
        // ★ 2026-11-22（判据 3126 第二版）：改下限后棋盘不切了，但**底部那行反馈文字**
        //   「✅ 忍住没动，正确」仍被切在屏沿（实测最低点底 1600、自身只露 16px）。
        //   横向再收一档：系数 `1.4 → 1.15`（`1.15×133 = 153`，每块 `76.5`、两行 `163vp`，
        //   比原来省约 `43vp`）⇒ 给反馈文字留出空间。
        ? Math.min(Bp.width, Math.max(120, 1.15 * (Bp.height - 400) + 10))
        // ★ 2026-11-20（判据 3089）：竖屏原来是 `'100%'`（= `741vp`），每块 `261vp` 高、
        //   两行 `522vp` ⇒ 底部「绿/黄」两块被切掉一半（实测 `blk=3/72px`、截图确认）。
        //   原注释「竖屏原样不动」的依据是「`1.4×(832−200)=885` 被 `741` 兜住」——
        //   但那个算式算的是**宽度**是否被兜住，没算两行**高度**加起来会不会超屏。
        //   ⇒ 竖屏也走同一套高度反推。
        : Math.min(Bp.width, Math.max(200, 1.4 * (Bp.height - 476) + 10)))
      Row({ space: Space.sm }) {
        this.pad(2)
        this.pad(3)
      }.width(Bp.isShort()
        // ★ 2026-11-19（判据 3037/3047）：**第一次算式按 `377vp` 估，实际只有 `214vp`** ——
        //   版面树实测（`SHOT_SAVE_DUMP`，横屏 1600px/533vp）：pads 从 `y=956`(319vp) 才开始、
        //   第一行 `h=555px`(185vp) 正常、第二行只剩 `59px` 被切。
        //   ⇒ 可用 = `533 − 319 = 214vp`；两行 + 间距 ⇒ 每行 `(214−10)/2 = 102vp`；
        //     每块宽 = `1.4 × 102 = 143vp` ⇒ 行宽 = `2×143 + 10 = 296vp`。
        //   竖屏**原样用 `Bp.width`**（它本来只压 `4.0%`，不冒进）。
        // ★ 2026-11-22（判据 3126）：**横屏**底部「✅ 忍住没动，正确」被切在屏沿（实测最低点底 1600）。
        //   真凶是**下限**：`max(200, 1.4×(533−400)+10 = 196)` ⇒ 取 `200` ⇒ 两行 `410vp`，
        //   而上面注释自己算过「每块应 `143vp`（行宽 `296`）」—— **下限把算出来的值顶掉了**。
        //   ⇒ 横屏下限 `200 → 140`（`196` 得以生效 ⇒ 每块 `93`、两行 `206 ≈ 可用 214`）。
        // ★ 2026-11-22（判据 3126 第二版）：改下限后棋盘不切了，但**底部那行反馈文字**
        //   「✅ 忍住没动，正确」仍被切在屏沿（实测最低点底 1600、自身只露 16px）。
        //   横向再收一档：系数 `1.4 → 1.15`（`1.15×133 = 153`，每块 `76.5`、两行 `163vp`，
        //   比原来省约 `43vp`）⇒ 给反馈文字留出空间。
        ? Math.min(Bp.width, Math.max(120, 1.15 * (Bp.height - 400) + 10))
        // ★ 2026-11-20（判据 3089）：竖屏原来是 `'100%'`（= `741vp`），每块 `261vp` 高、
        //   两行 `522vp` ⇒ 底部「绿/黄」两块被切掉一半（实测 `blk=3/72px`、截图确认）。
        //   原注释「竖屏原样不动」的依据是「`1.4×(832−200)=885` 被 `741` 兜住」——
        //   但那个算式算的是**宽度**是否被兜住，没算两行**高度**加起来会不会超屏。
        //   ⇒ 竖屏也走同一套高度反推。
        : Math.min(Bp.width, Math.max(200, 1.4 * (Bp.height - 476) + 10)))
      Button(TG('不做动作 ✋'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(this.theme.ink)
        .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).width('100%').height(Cell.of(48))
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tap(); this.judge(-1); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L293'; })
        .onBlur(() => { if (this.tvFocus === 'L293') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L293'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.judge(-1); }); })
      Text(this.note).fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft)
      Button(this.over ? (this.won ? TG('再来一局 🎉') : TG('再试一次')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.won ? Palette.emerald : Palette.primary)).backgroundColor(this.won ? Palette.emerald : Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L302'; })
        .onBlur(() => { if (this.tvFocus === 'L302') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L302'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

  @Builder
  pad(i: number) {
    Column({ space: 2 }) {
      Text(PAD_ICONS[i]).fontSize(FontSize.xxl)
      Text(PAD_NAMES[i]).fontSize(FontSize.xs).fontColor('#FFFFFF')
    }.layoutWeight(1).aspectRatio(1.4).justifyContent(FlexAlign.Center).backgroundColor(PAD_COLORS[i])
      .borderRadius(Radius.md).shadow(Shadow.card)
      .scale({ x: this.phase === 'play' ? 1 : Motion.pressScale, y: this.phase === 'play' ? 1 : Motion.pressScale })
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .onClick(() => { Haptics.tick(); this.judge(i); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L322'; })
      .onBlur(() => { if (this.tvFocus === 'L322') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L322'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.judge(i); }); })
  }
}
