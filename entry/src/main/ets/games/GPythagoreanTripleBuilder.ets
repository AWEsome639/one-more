/** 勾股数 —— 构造勾股三元组｜关数（简单 4/普通 6/困难 8）里解出 ≥ 通关线（3/5/7）关过关 */
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { Bp } from '../core/Bp';
import { ProgressStore } from '../core/ProgressStore';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const LEVELS: number = 6;
const PASS: number = 5;

interface Tri { a: number; b: number; c: number }

const TRIPLES: Tri[] = [
  { a: 3, b: 4, c: 5 }, { a: 5, b: 12, c: 13 }, { a: 6, b: 8, c: 10 },
  { a: 7, b: 24, c: 25 }, { a: 8, b: 15, c: 17 }, { a: 9, b: 12, c: 15 },
  { a: 9, b: 40, c: 41 }, { a: 12, b: 16, c: 20 }, { a: 15, b: 20, c: 25 },
  { a: 20, b: 21, c: 29 }, { a: 10, b: 24, c: 26 }, { a: 18, b: 24, c: 30 }
];

@Component
export struct GPythagoreanTripleBuilder {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：LEVELS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(LEVELS);
  onFinish: (r: GameResult) => void = () => {};
  @State private ask: string = '';
  @State private ans: number = 5;
  @State private typed: string = '';
  @State private level: number = 0;
  @State private clears: number = 0;
  @State private miss: number = 0;
  @State private score: number = 0;
  @State private over: boolean = false;
  @State private tip: string = '';
  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★★★ 2026-11-08（退出恢复最小版）：从上次答到的那一题接着做（level 是 **0 基**）
    // ★ 每进程只恢复一次：`再来一局` 会重建组件、`aboutToAppear` 会再跑 —— 不设闸门就会破坏「再来一局 = 从头」
    const lastLv: number = ProgressStore.shouldRestoreNow('pythagorean_triple_builder') ? ProgressStore.lastLevel('pythagorean_triple_builder') : 0;
    if (lastLv >= 1 && lastLv <= this.diffTotal) {
      this.level = lastLv - 1;
      this.load();
    }
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GPythagoreanTripleBuilder')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(LEVELS);
     this.reset(); }

  private reset(): void {
    this.startAt = Date.now();
    this.level = 0;
    this.clears = 0;
    this.score = 0;
    this.over = false;
    this.load();
  }

  private load(): void {
    const t: Tri = TRIPLES[Math.floor(Math.random() * TRIPLES.length)];
    const flip: boolean = Math.random() < 0.5;
    const ax: number = flip ? t.b : t.a;
    const bx: number = flip ? t.a : t.b;
    if (Math.random() < 0.5) {
      this.ask = TG2("两条直角边 {0} 与 {1}，斜边 = ?", String(ax), String(bx));
      this.ans = t.c;
    } else {
      this.ask = TG2("斜边 {0}，一条直角边 {1}，另一边 = ?", String(t.c), String(ax));
      this.ans = bx;
    }
    this.typed = '';
    this.miss = 0;
    this.tip = TG('a² + b² = c²，输入整数后点确认');
  }

  private typedValue(): number {
    let v: number = 0;
    for (let i = 0; i < this.typed.length; i++) { v = v * 10 + (this.typed.charCodeAt(i) - 48); }
    return v;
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
    const want: string = String(this.ans);
    if (this.typed.length < want.length) {
      this.pickKey(want.charAt(this.typed.length));   // 一位一位敲进去
      return true;
    }
    if (this.typed === want) {
      this.submit();
      return !this.over;
    }
    this.typed = '';                // 玩家留下的残数，先清掉
    return true;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    return Hint.make([],
      TG2('填 {0}（a² + b² = c²，取整数）', String(this.ans)),
      TG2('The answer is {0}', String(this.ans)), t0);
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

  private pickKey(s: string): void {
    if (this.over) { return; }
    if (s === '⌫') {
      this.typed = this.typed.length > 0 ? this.typed.substring(0, this.typed.length - 1) : '';
      return;
    }
    if (s === TG('确认')) { this.submit(); return; }
    if (this.typed.length < 3) { this.typed = this.typed + s; }
  }

  private submit(): void {
    // ★★ 2026-11-07（死亡判定巡检 ③）：**收尾防重入**
    //   这款没有独立的 finish()，收尾是内联在 next() 里直接 onFinish 的，
    //   而 next() 只在 level >= diffTotal 时结算 ⇒ 结算后 submit 再进一次
    //   就会再调一次 next() ⇒ onFinish 被调两次。守卫加在这条入口上。
    if (this.over) { return; }
    if (this.typed.length === 0) { this.tip = TG('先输入一个数'); return; }
    const v: number = this.typedValue();
    if (v === this.ans) {
      this.clears++;
      this.score += 14;
      this.next(TG2('✓ 正是 {0}', String(this.ans)));
      return;
    }
    this.miss++;
    this.score -= 3;
    if (this.miss >= 2) { this.next(TG2('✗ 正确答案是 {0}', String(this.ans))); return; }
    this.tip = TG2("{0} 不对，再算一次（a² + b² = c²）", String(v));
    this.typed = '';
  }

  /**
   * ★ 2026-10-28 修正：通关线不能是常量 —— 关数按难度变（简单 4 / 普通 6 / 困难 8），
   *   原来固定 PASS=5，简单档只有 4 关 ⇒ 最多解出 4 关，数学上不可能赢。
   *   公式 = min(关数, PASS + (关数 - LEVELS))：简单 4→3、普通 6→5、困难 8→7。
   *   每题答案都能输入（最多两位数），所以「实际能拿到的最大值 = 关数」。
   */
  private passNeed(): number {
    const v: number = PASS + (this.diffTotal - LEVELS);
    return Math.max(1, Math.min(this.diffTotal, v));
  }

  private next(msg: string): void {
    this.level++;
    // ★ 2026-11-08（退出恢复最小版）：记下当前题号（1 基；做完最后一题就清零）
    ProgressStore.saveLastWhere('pythagorean_triple_builder', this.level < this.diffTotal ? this.level + 1 : 0,
      String(GameDiff.of('pythagorean_triple_builder')));
    if (this.level >= this.diffTotal) {
      this.over = true;
      this.tip = TG2("{0}｜共解出 {1}/{2} 关", msg,Digits(String(this.clears), this.langCode),Digits(String(this.diffTotal), this.langCode));
      const res: GameResult = {
        gameId: 'pythagorean_triple_builder', solved: this.clears >= this.passNeed(),
        score: this.score, durationMs: Date.now() - this.startAt, levelReached: this.clears
      };
      LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
      this.onFinish(res);
      return;
    }
    this.load();
    this.tip = TG2("{0}，第 {1} 关", msg, String(this.level + 1));
  }

  build() {
    // ★ 2026-11-08 横屏（853×533）：cap 343vp + 键帽×0.85 之后，7/8/9 刚好贴到 533
    //   「0」与「确认」还在屏外 ⇒ 横屏再收一档：间距 md→sm（省 30）、键帽 48→46（省 7）。
    Column({ space: Bp.height < 600 ? Space.xs : Space.md }) {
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
        Text((TG('关卡'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(Math.min(this.level + 1, this.diffTotal)) + '/' + String(this.diffTotal))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.sm).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('已解出'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.clears), this.langCode)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.sm).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答错'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.miss), this.langCode)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.sm).shadow(Shadow.card)
      }.width('100%')
      Column({ space: Space.sm }) {
        Text(this.ask).fontSize(FontSize.lg).fontColor(this.theme.ink).textAlign(TextAlign.Center).width('100%')
        Text(this.typed.length > 0 ? this.typed : '?')
          // 2026-11-13 真机截图：数字键盘**最下排（⌫ / 0 / 确认）被切掉** ⇒ 点不到「确认」
          //   按判据 1886：**动上方题卡**（`hero` 36 → 矮屏 `xxl` 24），不动底部键盘
          .fontSize(Bp.isShort() ? FontSize.xxl : FontSize.hero).fontWeight(FontWeight.Bold).fontColor(Palette.berry)
      }.width('100%').padding(Space.md).backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
      // ★ 2026-11-12（判据 1950）：键盘 `7/8/9` 那行**只露出上半截**（点不到）⇒
      //   键帽 `Cell.tap(44)` 有触控下限不能缩（判据 1899）⇒ 砍纯说明行（~50px）。
      Text(this.tip).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(2)
        .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Column({ space: Space.xs }) {
        Row({ space: Space.xs }) {
        Button((('1')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize((('1')) === TG('确认') ? FontSize.md : FontSize.xl)
        .fontColor((('1')) === TG('确认') ? Accent.inkOn((('1')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor((('1')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 46 : 48)).enabled(!this.over)
        .onClick(() => { Haptics.tap(); this.pickKey((('1'))); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L332'; })
        .onBlur(() => { if (this.tvFocus === 'L332') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L332'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickKey((('1'))); }); })
        Button((('2')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize((('2')) === TG('确认') ? FontSize.md : FontSize.xl)
        .fontColor((('2')) === TG('确认') ? Accent.inkOn((('2')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor((('2')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 46 : 48)).enabled(!this.over)
        .onClick(() => { Haptics.tap(); this.pickKey((('2'))); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L341'; })
        .onBlur(() => { if (this.tvFocus === 'L341') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L341'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickKey((('2'))); }); })
        Button((('3')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize((('3')) === TG('确认') ? FontSize.md : FontSize.xl)
        .fontColor((('3')) === TG('确认') ? Accent.inkOn((('3')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor((('3')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 46 : 48)).enabled(!this.over)
        .onClick(() => { Haptics.tap(); this.pickKey((('3'))); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L350'; })
        .onBlur(() => { if (this.tvFocus === 'L350') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L350'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickKey((('3'))); }); })
        }.width('100%')
        Row({ space: Space.xs }) {
        Button((('4')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize((('4')) === TG('确认') ? FontSize.md : FontSize.xl)
        .fontColor((('4')) === TG('确认') ? Accent.inkOn((('4')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor((('4')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 46 : 48)).enabled(!this.over)
        .onClick(() => { Haptics.tap(); this.pickKey((('4'))); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L361'; })
        .onBlur(() => { if (this.tvFocus === 'L361') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L361'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickKey((('4'))); }); })
        Button((('5')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize((('5')) === TG('确认') ? FontSize.md : FontSize.xl)
        .fontColor((('5')) === TG('确认') ? Accent.inkOn((('5')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor((('5')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 46 : 48)).enabled(!this.over)
        .onClick(() => { Haptics.tap(); this.pickKey((('5'))); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L370'; })
        .onBlur(() => { if (this.tvFocus === 'L370') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L370'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickKey((('5'))); }); })
        Button((('6')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize((('6')) === TG('确认') ? FontSize.md : FontSize.xl)
        .fontColor((('6')) === TG('确认') ? Accent.inkOn((('6')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor((('6')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 46 : 48)).enabled(!this.over)
        .onClick(() => { Haptics.tap(); this.pickKey((('6'))); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L379'; })
        .onBlur(() => { if (this.tvFocus === 'L379') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L379'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickKey((('6'))); }); })
        }.width('100%')
        Row({ space: Space.xs }) {
        Button((('7')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize((('7')) === TG('确认') ? FontSize.md : FontSize.xl)
        .fontColor((('7')) === TG('确认') ? Accent.inkOn((('7')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor((('7')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 46 : 48)).enabled(!this.over)
        .onClick(() => { Haptics.tap(); this.pickKey((('7'))); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L390'; })
        .onBlur(() => { if (this.tvFocus === 'L390') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L390'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickKey((('7'))); }); })
        Button((('8')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize((('8')) === TG('确认') ? FontSize.md : FontSize.xl)
        .fontColor((('8')) === TG('确认') ? Accent.inkOn((('8')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor((('8')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 46 : 48)).enabled(!this.over)
        .onClick(() => { Haptics.tap(); this.pickKey((('8'))); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L399'; })
        .onBlur(() => { if (this.tvFocus === 'L399') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L399'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickKey((('8'))); }); })
        Button((('9')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize((('9')) === TG('确认') ? FontSize.md : FontSize.xl)
        .fontColor((('9')) === TG('确认') ? Accent.inkOn((('9')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor((('9')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 46 : 48)).enabled(!this.over)
        .onClick(() => { Haptics.tap(); this.pickKey((('9'))); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L408'; })
        .onBlur(() => { if (this.tvFocus === 'L408') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L408'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickKey((('9'))); }); })
        }.width('100%')
        Row({ space: Space.xs }) {
        Button((('⌫')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize((('⌫')) === TG('确认') ? FontSize.md : FontSize.xl)
        .fontColor((('⌫')) === TG('确认') ? Accent.inkOn((('⌫')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor((('⌫')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 46 : 48)).enabled(!this.over)
        .onClick(() => { Haptics.tap(); this.pickKey((('⌫'))); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L419'; })
        .onBlur(() => { if (this.tvFocus === 'L419') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L419'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickKey((('⌫'))); }); })
        Button((('0')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize((('0')) === TG('确认') ? FontSize.md : FontSize.xl)
        .fontColor((('0')) === TG('确认') ? Accent.inkOn((('0')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor((('0')) === TG('确认') ? Palette.berry : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 46 : 48)).enabled(!this.over)
        .onClick(() => { Haptics.tap(); this.pickKey((('0'))); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L428'; })
        .onBlur(() => { if (this.tvFocus === 'L428') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L428'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickKey((('0'))); }); })
        Button(((TG('确认'))))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(((TG('确认'))) === TG('确认') ? FontSize.md : FontSize.xl)
        .fontColor(((TG('确认'))) === TG('确认') ? Accent.inkOn(((TG('确认'))) === TG('确认') ? Palette.berry : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor(((TG('确认'))) === TG('确认') ? Palette.berry : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 46 : 48)).enabled(!this.over)
        .onClick(() => { Haptics.tap(); this.pickKey(((TG('确认')))); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L437'; })
        .onBlur(() => { if (this.tvFocus === 'L437') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L437'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickKey(((TG('确认')))); }); })
        }.width('100%')
      }.width('100%')
      Row({ space: Space.md }) {
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.berry)).backgroundColor(Palette.berry)
          .borderRadius(Radius.md).width(120).height(Cell.tap(44)).onClick(() => { Haptics.tap(); this.reset(); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L446'; })
          .onBlur(() => { if (this.tvFocus === 'L446') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L446'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        if (!Bp.isShort()) {   // 判据 2651：矮屏不创建这行提示（超出 24px）
          Text(TG('背熟的勾股数：3-4-5、5-12-13、8-15-17')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        }
      }.width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }






}
