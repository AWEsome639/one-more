/**
 * 视觉搜索 —— 满屏干扰项里，一眼认出与众不同的那一个
 * 胜负：8 局找出 ≥6 个 ⇒ 通关｜进度：局数 / 已找出 / 得分（每局 8 秒，点错罚 1.2 秒）
 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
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
import { AppClock } from '../core/AppClock';

const N: number = 6; const CELLS: number = N * N; const IDX: number[] = [0, 1, 2, 3, 4, 5];
const ROUNDS: number = 8; const PASS: number = 6;
const LIMIT_MS: number = 8000; const TICK_MS: number = 100;
const PENALTY_MS: number = 1200; const GAP_MS: number = 900;
/** 形近 emoji 对：[目标, 干扰] */
const PAIRS: string[][] = [
  ['🍎', '🍒'], ['🐶', '🐺'], ['⭐', '🌟'], ['🔵', '🟣'],
  ['🍋', '🍐'], ['🦋', '🐝'], ['🐸', '🐢'], ['🍄', '🌰']
];

@Component
export struct GVisualSearch {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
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

  @State cells: string[] = []; @State target: string = ''; @State targetIdx: number = -1;
  @State round: number = 1; @State found: number = 0; @State score: number = 0;
  @State leftMs: number = LIMIT_MS; @State msg: string = ''; @State badIdx: number = -1;
  @State over: boolean = false; @State won: boolean = false;
  private startAt: number = 0; private roundAt: number = 0;
  private timer: number = -1; private feed: number = -1; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = AppClock.netNow(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GVisualSearch')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  aboutToDisappear(): void { this.stop(); }
  private stop(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    if (this.feed >= 0) { clearTimeout(this.feed); this.feed = -1; }
  }
  private reset(): void {
    this.stop();
    this.round = 1; this.found = 0; this.score = 0; this.over = false; this.won = false;
    this.done = false; this.startAt = AppClock.netNow(); this.newRound();
  }
  private newRound(): void {
    const pair: string[] = PAIRS[Math.floor(Math.random() * PAIRS.length)];
    const arr: string[] = new Array<string>(CELLS).fill(pair[1]);
    const at: number = Math.floor(Math.random() * CELLS);
    arr[at] = pair[0];
    this.cells = arr; this.target = pair[0]; this.targetIdx = at; this.badIdx = -1;
    this.leftMs = LIMIT_MS; this.roundAt = AppClock.netNow();
    this.msg = TG2("第 {0} 局：找出 {1}",Digits(String(this.round), this.langCode), this.target);
    this.timer = setInterval(() => { this.tick(); }, TICK_MS);
  }
  private tick(): void {
    if (AppClock.isPaused()) { return; }
    const gap: number = AppClock.netNow() - this.roundAt;
    this.leftMs = gap >= LIMIT_MS ? 0 : LIMIT_MS - gap;
    if (gap >= LIMIT_MS) { this.endRound(false); }
  }
  // ═══════════ 提示 + AI 代打（2026-10-24 第三期）═══════════
  // 这款的答案就在 this.targetIdx 里 ⇒ 提示报位置，代打直接点它。
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.targetIdx < 0) {
      return Hint.none('none');
    }
    const r: number = Math.floor(this.targetIdx / N) + 1;
    const c: number = (this.targetIdx % N) + 1;
    return Hint.make([this.targetIdx],
      TG2('第 {0} 行第 {1} 列', String(r), String(c)),
      TG2('Row {0}, column {1}', String(r), String(c)), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一局看不出在哪'));
  }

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
    if (this.feed >= 0 || this.targetIdx < 0) {
      return true;          // 正处在两局之间的间隙，等下一题
    }
    this.pick(this.targetIdx);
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

  private pick(i: number): void {
    if (this.over || this.feed >= 0) { return; }
    if (i === this.targetIdx) {
      const gain: number = 30 + Math.floor(this.leftMs / 100);
      this.found = this.found + 1; this.score = this.score + gain;
      this.msg = TG2('✅ 找到了！+{0}', gain); this.endRound(true);
      return;
    }
    this.badIdx = i; this.roundAt = this.roundAt - PENALTY_MS; this.msg = TG('❌ 不是它，罚 1.2 秒');
  }
  private endRound(ok: boolean): void {
    this.stop();
    if (!ok) { this.msg = TG('⌛ 超时了'); }
    if (this.round >= this.diffTotal) {
      // ★ 第八批：简单 6 轮要 6 对（满分），按轮数缩放。
    this.over = true; this.won = this.found >= Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS));
      this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("找出 {0} / {1}", this.found, this.diffTotal);
      this.finish(this.won);
      return;
    }
    this.round = this.round + 1;
    this.feed = setTimeout(() => { this.feed = -1; this.newRound(); }, GAP_MS);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'visual_search', solved: solved, score: this.score,
      durationMs: AppClock.netNow() - this.startAt, levelReached: this.round };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  build() {
    Column({ space: Space.xxs }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
        onHintTap: () => { this.askHint(); },
        onAutoTap: () => { this.askAuto(); },
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
      Row({ space: Space.sm }) {
        Column({ space: Space.xs }) {
        Text((TG('局'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.round + '/' + this.diffTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('找出'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.found), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.sky))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Row({ space: Space.sm }) {
        Text(this.target).fontSize(FontSize.xxl)
        Text(TG2('在下面 {0} 个里找出它', CELLS)).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
      }.width(Math.min(Bp.width - 2 * Space.lg, Math.max(140, Bp.height - 360))).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      Row() {
        Row().height(Space.xs).width(String(Math.round((this.leftMs / LIMIT_MS) * 100)) + '%')
          .backgroundColor(this.leftMs > 2500 ? Palette.emerald : Palette.rose)
          .borderRadius(Radius.full).animation({ duration: Motion.fast, curve: Motion.snap() })
      }.width('100%').height(Space.xs).backgroundColor(this.theme.line).borderRadius(Radius.full)
      Column({ space: Space.xs }) {
        ForEach(IDX, (r: number) => {
          Row({ space: Space.xs }) {
            ForEach(IDX, (c: number) => {
              Text(this.cells[(r * N + c)])
              .fontSize(FontSize.lg).textAlign(TextAlign.Center).layoutWeight(1).aspectRatio(1)
              .backgroundColor(this.badIdx === (r * N + c) ? Palette.rose : this.theme.surface)
              .borderRadius(Radius.xs).animation({ duration: Motion.fast, curve: Motion.snap() })
              .onClick(() => { Haptics.tick(); this.pick((r * N + c)); })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L298'; })
              .onBlur(() => { if (this.tvFocus === 'L298') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L298', Radius.xs))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((r * N + c)); }); })
            }, (c: number) => 'c' + c)
          }.width('100%')
        }, (r: number) => 'r' + r)
      }.width(Math.min(Bp.width - 2 * Space.lg, Math.max(120, Bp.height - 400))).padding(Space.sm).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.lg)
      Text(this.msg).fontSize(FontSize.md).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Bp.isShort() ? Cell.of(32) : Cell.tap(32)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L310'; })
        .onBlur(() => { if (this.tvFocus === 'L310') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L310'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }



}
