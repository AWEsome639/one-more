/** 解不等式（Algebraic Inequality Solver）—— 求一元一次不等式的解集
 *  玩法：从 4 个解集里点出正确的一个。过关判据：10 题答对 ≥ 7 题
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { Bp } from '../core/Bp';
import { TG, TG2 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const TOTAL: number = 10;
const PASS: number = 7;

interface QIneq { text: string; answer: string; choices: string[] }

function flip(sign: string): string {
  if (sign === '>') { return '<'; }
  if (sign === '<') { return '>'; }
  if (sign === '≥') { return '≤'; }
  return '≥';
}

function makeIneq(): QIneq {
  const a: number = 2 + Math.floor(Math.random() * 4);
  const x0: number = -5 + Math.floor(Math.random() * 12);
  const b: number = 1 + Math.floor(Math.random() * 9);
  const kinds: string[] = ['>', '<', '≥', '≤'];
  const sign: string = kinds[Math.floor(Math.random() * kinds.length)];
  const form: number = Math.floor(Math.random() * 2);
  let text: string = '';
  if (form === 0) {
    text = String(a) + 'x + ' + String(b) + ' ' + sign + ' ' + String(a * x0 + b);
  } else {
    text = String(a) + 'x - ' + String(b) + ' ' + sign + ' ' + String(a * x0 - b);
  }
  const want: string = 'x ' + sign + ' ' + String(x0);
  const raw: string[] = [want, 'x ' + flip(sign) + ' ' + String(x0),
    'x ' + sign + ' ' + String(x0 + 1), 'x ' + sign + ' ' + String(x0 - 1)];
  const bag: string[] = [];
  for (let k = 0; k < raw.length; k++) {
    let dup: boolean = false;
    for (let j = 0; j < bag.length; j++) {
      if (bag[j] === raw[k]) { dup = true; }
    }
    if (!dup) { bag.push(raw[k]); }
  }
  while (bag.length < 4) { bag.push('x = ' + String(x0)); }
  for (let i = bag.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: string = bag[i];
    bag[i] = bag[j];
    bag[j] = t;
  }
  return { text: text, answer: want, choices: bag };
}

@Component
export struct GAlgebraicInequalitySolver {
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

  @State private quiz: QIneq = { text: '', answer: '', choices: [] };
  @State private idx: number = 0;
  @State private right: number = 0;
  @State private score: number = 0;
  /** ★ 2026-10-15 得分跳动 */
  @State private scorePulse: number = 1;
  @State private over: boolean = false;
  @State private tip: string = TG('点出正确的解集');
  /**
   * ★★★ 2026-11-07（判据 1782 家族 · 渲染路径）：对错状态用**状态字段**，不用译文首字符。
   *   原来颜色判断是 `this.tip.startsWith('✓')` —— 赌「✓ 一定在译文里」：
   *   zh 原词带 ✓、英文入参带 ✓，但 10 语言字典任一处删了 emoji（或加空格）就静默失效。
   *   ⇒ 显式记住「最后一次答得对不对」，颜色只读它，与语言彻底解耦。
   */
  @State private lastRight: boolean = false;
  @State private lockTap: boolean = false;

  private startAt: number = 0;
  private wait: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GAlgebraicInequalitySolver')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(TOTAL);
     this.reset(); }

  aboutToDisappear(): void {
    if (this.wait >= 0) { clearTimeout(this.wait); this.wait = -1; }
  }

  private reset(): void {
    this.startAt = Date.now();
    this.idx = 0;
    this.right = 0;
    this.score = 0;
    this.over = false;
    this.lockTap = false;
    this.lastRight = false;
    this.tip = TG('点出正确的解集');
    this.quiz = makeIneq();
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 判定式直取：s === this.quiz.answer（字符串答案）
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
    if (this.over || this.lockTap) {
      return true;
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 quiz.answer（答案）**：
    //   屏幕上是 ax ± b sign RHS ⇒ 自己移项除系数解出 x，再去选项里找这条。
    const want: string = this.aiSolveIneq();
    if (want.length === 0) {
      return false;
    }
    this.answer(want);
    return !this.over;
  }

  /** 提示：直接报解集 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.quiz.answer.length === 0) {
      return Hint.none('none');
    }
    return Hint.make([],
      TG2('解集是 {0}', this.quiz.answer),
      TG2('The solution set is {0}', this.quiz.answer), t0);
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

  /** ★ 2026-11-08 解析屏幕上的不等式并解出 x（形如「3x + 5 > 20」/「3x - 5 ≥ 20」） */
  private aiSolveIneq(): string {
    const parts: string[] = this.quiz.text.split(' ');
    if (parts.length < 5) {
      return '';
    }
    const a: number = Number(parts[0].replace('x', ''));
    const op: string = parts[1];
    const b: number = Number(parts[2]);
    const sign: string = parts[3];
    const rhs: number = Number(parts[4]);
    if (a !== a || b !== b || rhs !== rhs || a === 0) {
      return '';
    }
    const v: number = op === '+' ? (rhs - b) / a : (rhs + b) / a;
    const sg: string = a > 0 ? sign : flip(sign);   // 除以负数要变号
    return 'x ' + sg + ' ' + String(v);
  }

  private answer(s: string): void {
    if (this.over || this.lockTap) { return; }
    const good: boolean = s === this.quiz.answer;
    this.lastRight = good;                      // ★ 颜色只读它（不再看 tip 首字符）
    if (good) {
      this.right++;
      this.score += 10; this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
      this.tip = TG2('✓ 解集就是 {0}', this.quiz.answer);
    } else {
      this.tip = TG2('✗ 正解：{0}', this.quiz.answer);
    }
    this.lockTap = true;
    this.wait = setTimeout(() => {
      this.wait = -1;
      this.idx++;
      if (this.idx >= this.diffTotal) {
        this.over = true;
        this.tip = TG2("共答对 {0}/{1} 题", String(this.right), String(this.diffTotal));
        // ★ 第九批：简单 7 题要 7 对（100%），按题数缩放。
    this.finish(this.right >= Math.max(1, Math.round(PASS * this.diffTotal / TOTAL)));
        return;
      }
      this.quiz = makeIneq();
      this.lockTap = false;
      this.lastRight = false;
      this.tip = TG('点出正确的解集');
    }, 650);
  }

  private finish(solved: boolean): void {
    const res: GameResult = {
      gameId: 'algebraic_inequality_solver', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.right
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(res);
  }

  build() {
    Column({ space: Bp.height < 600 ? Space.sm : Space.md }) {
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
        Row({ space: Space.xs }) {
        Text((TG('进度'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.idx + 1) + '/' + String(this.diffTotal))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        .justifyContent(FlexAlign.SpaceBetween)
        Row({ space: Space.xs }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.right), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        .justifyContent(FlexAlign.SpaceBetween)
        Row({ space: Space.xs }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg)
        // ★ 得分跳动
        .scale({ x: this.scorePulse, y: this.scorePulse })
        .animation({ duration: Motion.fast, curve: Motion.spring() }).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        .justifyContent(FlexAlign.SpaceBetween)
      }.width('100%')

      Column({ space: Space.sm }) {
        Text('🔢').fontSize(FontSize.hero)
          .accessibilityLevel('no')
        Text(this.quiz.text).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        Text(TG('求 x 的解集')).fontSize(FontSize.xs).fontColor(this.theme.inkFaint)
      }.width('100%').padding(Space.lg).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
        .justifyContent(FlexAlign.SpaceBetween)
      .animation({ duration: Motion.base, curve: Motion.snap() })

      Text(this.tip).fontSize(FontSize.sm).fontColor(this.lastRight ? Palette.emerald : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Column({ space: Space.sm }) {
        Row({ space: Space.sm }) {
          Button(this.quiz.choices[(0)] ?? '?')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56))
          .enabled(!this.lockTap && !this.over).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L340'; })
          .onBlur(() => { if (this.tvFocus === 'L340') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L340')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(this.quiz.choices[(0)] ?? '?'); }); }).onClick(() => { Haptics.tap(); this.answer(this.quiz.choices[(0)] ?? '?'); })
          Button(this.quiz.choices[(1)] ?? '?')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56))
          .enabled(!this.lockTap && !this.over).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L344'; })
          .onBlur(() => { if (this.tvFocus === 'L344') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L344')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(this.quiz.choices[(1)] ?? '?'); }); }).onClick(() => { Haptics.tap(); this.answer(this.quiz.choices[(1)] ?? '?'); })
        }.width('100%')
        Row({ space: Space.sm }) {
          Button(this.quiz.choices[(2)] ?? '?')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56))
          .enabled(!this.lockTap && !this.over).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L350'; })
          .onBlur(() => { if (this.tvFocus === 'L350') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L350')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(this.quiz.choices[(2)] ?? '?'); }); }).onClick(() => { Haptics.tap(); this.answer(this.quiz.choices[(2)] ?? '?'); })
          Button(this.quiz.choices[(3)] ?? '?')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56))
          .enabled(!this.lockTap && !this.over).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L354'; })
          .onBlur(() => { if (this.tvFocus === 'L354') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L354')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(this.quiz.choices[(3)] ?? '?'); }); }).onClick(() => { Haptics.tap(); this.answer(this.quiz.choices[(3)] ?? '?'); })
        }.width('100%')
      }.width('100%')

      Row({ space: Space.sm }) {
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.sky)).backgroundColor(Palette.sky).borderRadius(Radius.md)
          .width(120).height(Cell.of(Bp.height < 600 ? 36 : 44)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L361'; })
          .onBlur(() => { if (this.tvFocus === 'L361') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L361')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
        Text(TG('严格/非严格要看清楚')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      }.width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }




}
