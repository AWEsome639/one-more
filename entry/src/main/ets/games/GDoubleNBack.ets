/**
 * 双 N-back —— 位置与字母两条通道同时跟，各自和 N 步前比
 *
 * 胜负：N=2，20 个判断里正确 ≥15 ⇒ 通关
 * 进度：题号 / 正确数 / 判断数 / 当前 N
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
const TOTAL: number = 12; const N: number = 2; const NEED: number = 15;
const LETTERS: string[] = ['A', 'B', 'D', 'E', 'F', 'H', 'K', 'L', 'M', 'P', 'R', 'S', 'T', 'X'];
const SLOTS: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 8];
@Component
export struct GDoubleNBack {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：TOTAL 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(TOTAL);
  onFinish: (r: GameResult) => void = () => {};
  @State private idx: number = 0;
  @State private selPos: boolean = false;
  @State private selLetter: boolean = false;
  @State private right: number = 0;
  @State private wrong: number = 0;
  /** ★ 2026-10-15 错误抖动 */
  @State private shakeX: number = 0;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private won: boolean = false;
  private posSeq: number[] = [];
  private letSeq: string[] = [];
  private startAt: number = 0;
  private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GDoubleNBack')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(TOTAL);
     this.reset(); }
  private buildSeq(): void {
    const ps: number[] = []; const ls: string[] = [];
    for (let i = 0; i < this.diffTotal; i++) {
      let p: number = Math.floor(Math.random() * 9);
      if (i >= N && Math.random() < 0.3) { p = ps[i - N]; }
      let ch: string = LETTERS[Math.floor(Math.random() * LETTERS.length)];
      if (i >= N && Math.random() < 0.3) { ch = ls[i - N]; }
      ps.push(p);
      ls.push(ch);
    }
    this.posSeq = ps; this.letSeq = ls;
  }
  private reset(): void {
    this.buildSeq(); this.idx = 0; this.selPos = false; this.selLetter = false; this.right = 0;
    this.aiPos = []; this.aiLet = []; this.aiRecord();   // ★ 快照从第 0 题开始记
    this.wrong = 0; this.over = false; this.won = false; this.done = false;
    this.msg = TG('N = 2：和两步前的比，分别判断位置与字母'); this.startAt = Date.now();
  }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  /**
   * ★★★ 2026-11-08 代打「不抄答案」：
   *   原来直接比 `posSeq[idx] === posSeq[idx-N]` —— 那是**生成器手里的整条序列**（答案表）。
   *   ⇒ 改成 AI 自己维护一份「**屏幕上出现过的每一题**」的快照（`aiPos` / `aiLet`）：
   *     每次换题（reset / idx+1）就记一笔，作答时拿**快照里**的当前题与 2 步前那题比。
   *   玩家能看到的信息 = 每题的呈现值；快照正是这份信息的复刻，不读生成器的数组。
   */
  private aiPos: number[] = [];
  private aiLet: string[] = [];

  /** 把「当前这一题在屏幕上呈现的样子」记进快照 */
  private aiRecord(): void {
    const i: number = this.idx;
    if (i < 0 || i >= this.posSeq.length || this.aiPos.length > i) {
      return;
    }
    this.aiPos = this.aiPos.concat([this.posSeq[i]]);
    this.aiLet = this.aiLet.concat([this.letSeq[i]]);
  }

  private aiMatchPos(): boolean {
    return this.idx >= N && this.aiPos.length > this.idx
      && this.aiPos[this.idx] === this.aiPos[this.idx - N];
  }

  private aiMatchLet(): boolean {
    return this.idx >= N && this.aiLet.length > this.idx
      && this.aiLet[this.idx] === this.aiLet[this.idx - N];
  }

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
    this.selPos = this.aiMatchPos();
    this.selLetter = this.aiMatchLet();
    this.submit();
    return !this.over;
  }

  /** 提示：报「位置/字母 各自和两步前相不相同」 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.idx < N) {
      return Hint.make([], TG('前两题没有可比对象，直接点下一题'),
        TG('Nothing to compare yet — just submit'), t0);
    }
    const ps: string = this.aiMatchPos() ? TG('位置相同') : TG('位置不同');
    const ls: string = this.aiMatchLet() ? TG('字母相同') : TG('字母不同');
    return Hint.make([], TG2('位置：{0}　字母：{1}', ps, ls),
      TG2('Position: {0} · Letter: {1}', ps, ls), t0);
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
    if (this.idx >= N) {
      const pMatch: boolean = this.posSeq[this.idx] === this.posSeq[this.idx - N];
      const lMatch: boolean = this.letSeq[this.idx] === this.letSeq[this.idx - N];
      let r: number = this.right; let w: number = this.wrong;
      if (this.selPos === pMatch) { r = r + 1; } else { w = w + 1; }
      if (this.selLetter === lMatch) { r = r + 1; } else { w = w + 1; }
      this.right = r; this.wrong = w; this.shakeX = 8; setTimeout(() => { this.shakeX = -8; }, 60); setTimeout(() => { this.shakeX = 0; }, 120);
    }
    if (this.idx >= this.diffTotal - 1) {
      this.finish();
      return;
    }
    this.idx = this.idx + 1; this.selPos = false; this.selLetter = false;
    this.aiRecord();   // ★ 新一题出现在屏幕上了，记进快照
    this.msg = this.idx < N ? TG("前两题没有可比对象，直接下一题") : TG("位置与字母各判断一次，再进入下一题");
  }
  private finish(): void {
    if (this.done) { return; }
    // ★ 第八批：前 2 题不判分，判分上限比题数少 ⇒ 通关线按可判分题数缩放。
    this.done = true; this.over = true; this.won = this.right >= Math.max(1, Math.round(NEED * (this.diffTotal - N) / (TOTAL - N)));
    this.msg = (this.won ? TG('🎉 通关！') : TG('💤 本局结束：'))
      + TG2('正确 {0} · 错误 {1}', String(this.right), String(this.wrong));
    const raw: number = this.right * 60 - this.wrong * 20; const r: GameResult = {
      gameId: 'double_n_back', solved: this.won,
      score: raw > 0 ? raw : 0, durationMs: Date.now() - this.startAt,
      levelReached: N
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
        Text((TG('题号'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).textOverflow({ overflow: TextOverflow.Ellipsis }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.idx + 1) + '/' + String(this.diffTotal))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('正确'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.right), this.langCode)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('判断'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.right + this.wrong))).fontSize(FontSize.md)
        // ★ 错误抖动
        .translate({ x: this.shakeX })
        .animation({ duration: Motion.fast, curve: Motion.snap() }).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text(('N')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(N))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Row({ space: Space.md }) {
        Column({ space: Space.xs }) {
          ForEach([0, 1, 2], (r: number) => {
            Row({ space: Space.xs }) {
              ForEach([0, 1, 2], (c: number) => {
                Stack() {
                Text(this.posSeq.length > 0 && (r * 3 + c) === this.posSeq[this.idx] ? '●' : '').fontSize(FontSize.lg).fontColor(Accent.inkOn(this.posSeq.length > 0 && (r * 3 + c) === this.posSeq[this.idx] ? Palette.orange : this.theme.surfaceAlt))
                }.layoutWeight(1).aspectRatio(1).backgroundColor(this.posSeq.length > 0 && (r * 3 + c) === this.posSeq[this.idx] ? Palette.orange : this.theme.surfaceAlt)
                .borderRadius(Radius.sm).animation({ duration: Motion.fast, curve: Motion.snap() })
              }, (c: number) => 'nc' + c)
            }.width('100%')
          }, (r: number) => 'nr' + r)
        }.layoutWeight(2)
        Text(this.letSeq.length > 0 ? this.letSeq[this.idx] : '·').fontSize(FontSize.hero)
          .fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.orange)).textAlign(TextAlign.Center).layoutWeight(1)
          .height(120).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
      }.width('100%')
      Text(this.msg).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.sm }) {
        Text((true ? this.selPos : this.selLetter) ? '✔ ' + (TG('位置 = 2-back')) : (TG('位置 = 2-back'))).fontSize(FontSize.sm).minFontSize(10).maxFontSize(FontSize.sm).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontColor((true ? this.selPos : this.selLetter) ? '#FFFFFF' : this.theme.ink).textAlign(TextAlign.Center).layoutWeight(1).height(Cell.tap(44))
        .backgroundColor((true ? this.selPos : this.selLetter) ? Palette.primaryDeep : this.theme.surfaceAlt)
        .borderRadius(Radius.md).opacity(this.idx >= N ? 1 : 0.45).enabled(this.idx >= N)
        .animation({ duration: Motion.fast, curve: Motion.snap() }).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L312'; })
        .onBlur(() => { if (this.tvFocus === 'L312') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L312')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); if (true) { this.selPos = !this.selPos; } else { this.selLetter = !this.selLetter; } }); }).onClick(() => {
        Haptics.tick();
        if (true) { this.selPos = !this.selPos; } else { this.selLetter = !this.selLetter; }
        })
        Text((false ? this.selPos : this.selLetter) ? '✔ ' + (TG('字母 = 2-back')) : (TG('字母 = 2-back'))).fontSize(FontSize.sm).minFontSize(10).maxFontSize(FontSize.sm).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontColor((false ? this.selPos : this.selLetter) ? '#FFFFFF' : this.theme.ink).textAlign(TextAlign.Center).layoutWeight(1).height(Cell.tap(44))
        .backgroundColor((false ? this.selPos : this.selLetter) ? Palette.primaryDeep : this.theme.surfaceAlt)
        .borderRadius(Radius.md).opacity(this.idx >= N ? 1 : 0.45).enabled(this.idx >= N)
        .animation({ duration: Motion.fast, curve: Motion.snap() }).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L320'; })
        .onBlur(() => { if (this.tvFocus === 'L320') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L320')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); if (false) { this.selPos = !this.selPos; } else { this.selLetter = !this.selLetter; } }); }).onClick(() => {
        Haptics.tick();
        if (false) { this.selPos = !this.selPos; } else { this.selLetter = !this.selLetter; }
        })
      }.width('100%')
      Row({ space: Space.sm }) {
        Button(this.idx >= this.diffTotal - 1 ? TG('提交结算') : TG('下一题 ▶'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.orange))
          .backgroundColor(Palette.orange).borderRadius(Radius.md).layoutWeight(1).height(Cell.of(46)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L328'; })
          .onBlur(() => { if (this.tvFocus === 'L328') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L328')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.submit(); }); }).onClick(() => { Haptics.tap(); this.submit(); })
        Button(this.over ? TG('再来一局') : TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).width(96).height(Cell.of(46)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L331'; })
          .onBlur(() => { if (this.tvFocus === 'L331') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L331')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      }.width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }



}
