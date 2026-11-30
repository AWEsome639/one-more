/** 速算 —— 60 秒限时心算抢答｜拿到 100 分过关 */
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
import { Digits, Sec } from '../core/I18n';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const LIMIT: number = 60;
const PASS: number = 100;

interface QA { q: string; ans: number; opts: number[] }

function makeQA(): QA {
  const kind: number = Math.floor(Math.random() * 3);
  let a: number = 0;
  let b: number = 0;
  let ans: number = 0;
  let q: string = '';
  if (kind === 0) {
    a = 11 + Math.floor(Math.random() * 89);
    b = 11 + Math.floor(Math.random() * 89);
    ans = a + b;
    q = String(a) + ' + ' + String(b);
  } else if (kind === 1) {
    a = 31 + Math.floor(Math.random() * 69);
    b = 11 + Math.floor(Math.random() * (a - 20));
    ans = a - b;
    q = String(a) + ' − ' + String(b);
  } else {
    a = 3 + Math.floor(Math.random() * 17);
    b = 3 + Math.floor(Math.random() * 10);
    ans = a * b;
    q = String(a) + ' × ' + String(b);
  }
  const cands: number[] = [ans + 1, ans - 1, ans + 2, ans - 2, ans + 10, ans - 10, ans + 3];
  const opts: number[] = [ans];
  for (let i = 0; i < cands.length && opts.length < 4; i++) {
    const v: number = cands[i];
    if (v > 0 && opts.indexOf(v) < 0) { opts.push(v); }
  }
  for (let i = opts.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: number = opts[i];
    opts[i] = opts[j];
    opts[j] = t;
  }
  return { q: q, ans: ans, opts: opts };
}

@Component
export struct GQuickMath {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};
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
  @State private q: string = '';
  @State private ans: number = 0;
  @State private opts: number[] = [];
  // ★ 难度作用到玩法：本局时限 = 基础 × 难度倍率（简单 1.5× / 普通 1× / 困难 0.7×）
  private total: number = GameDiff.timeNow(LIMIT);
  @State private left: number = 0;
  @State private score: number = 0;
  /** ★ 2026-10-15 得分跳动 */
  @State private scorePulse: number = 1;
  @State private right: number = 0;
  @State private wrong: number = 0;
  @State private combo: number = 0;
  @State private best: number = 0;
  @State private flash: string = TG2('{0} 秒，能答多少答多少', String(Math.round(GameDiff.timeNow(LIMIT))));
  @State private over: boolean = false;
  private startAt: number = 0;
  private tick: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    this.tick = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      this.beat();
    }, 1000);
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GQuickMath')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.total = GameDiff.timeNow(LIMIT);   // 难度可能刚变过，必须重算
     this.reset(); }
  aboutToDisappear(): void { if (this.tick >= 0) { clearInterval(this.tick); this.tick = -1; } }

  private reset(): void {
    this.startAt = Date.now();
    this.left = this.total;
    this.score = 0;
    this.right = 0;
    this.wrong = 0;
    this.combo = 0;
    this.best = 0;
    this.over = false;
    // ★ 用 timeNow(LIMIT) 现算：this.total 在首帧可能还没初始化（真机曾显示 0 秒）。
    this.flash = TG2('{0} 秒，能答多少答多少', String(Math.round(GameDiff.timeNow(LIMIT))));
    this.next();
  }

  private next(): void {
    const item: QA = makeQA();
    this.q = item.q;
    this.ans = item.ans;
    this.opts = item.opts;
  }

  private beat(): void {
    if (this.over) { return; }
    this.left = this.left - 1;
    if (this.left <= 0) {
      this.left = 0;
      this.finish();
    }
  }

  /** 提示：直接报答案（代打用的就是这个字段） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    // ★★★ 2026-11-04（第 1224 轮）**真 bug：这里把「答案数值」当「选项下标」用了**
    //   现象（440×744 真机 + dump 抓到）：
    //     题目 `43 − 11 = ?`（答案 32，选项 34/33/31/32）
    //     演示条显示 **「演示中 ｜ 看这里：答案是第 101 个（演示不计分）」**
    //     ⇒ 答案 100 的一题会显示「第 101 个」，而**选项只有 4 个**
    //   根因：
    //     · `HintResult.cells` 的定义是「提示指向的**格子下标**」
    //       （`ai/Hint.ets` L39-40：`/** 提示指向的格子下标 … */ cells: number[]`）
    //     · 而 `this.ans` 是**答案的数值**（`choose()` 里 `v === this.ans` 是按值比）
    //     · 本游戏 4 个选项的「第几个」= `this.opts.indexOf(this.ans) + 1`（1..4）
    //   ⇒ 对照同模板的正确写法（`GUnitConverterPro` L221-223）：
    //     它传的是 `this.ansIdx`（索引）⇒ 文案正确、`cells` 也正确
    //   修法：把「数值」换成「该数值在 opts 里的下标」
    //     ⚠️ `indexOf` 返回 -1 时（不该发生，但防御）文案会变成「第 0 个」，
    //        所以先夹到 0..3 再 +1。
    const idxRaw: number = this.opts.indexOf(this.ans);
    const idx: number = idxRaw < 0 ? 0 : idxRaw;
    return Hint.make([idx],
      TG2('答案是第 {0} 个', String(idx + 1)),
      TG2('The answer is option {0}', String(idx + 1)), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 判定式：v === this.ans  ｜ 守卫取自它自己的 if (...) { return; }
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

  /**
   * ★★★ 2026-11-08 代打「不抄答案」（解题/计算族）：
   *   原来 `this.choose(this.ans)` —— 直接读答案值。
   *   ⇒ 改成**读屏幕题面自己算**（`this.q` 形如 "45 + 67" / "45 − 23" / "6 × 7"）。
   *   算不出来（格式异常）就返回 -1，绝不回退去读 `ans`。
   */
  private aiCalc(): number {
    const parts: string[] = this.q.split(' ');
    if (parts.length < 3) {
      return -1;
    }
    const a: number = Number.parseInt(parts[0], 10);
    const b: number = Number.parseInt(parts[2], 10);
    if (isNaN(a) || isNaN(b)) {
      return -1;
    }
    const op: string = parts[1];
    if (op === '+') {
      return a + b;
    }
    if (op === '−' || op === '-') {
      return a - b;
    }
    if (op === '×' || op === '*') {
      return a * b;
    }
    return -1;
  }

  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    const v: number = this.aiCalc();
    if (v < 0) {
      return false;              // 题面解析不出来 ⇒ 停手（不读 ans）
    }
    this.choose(v);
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

  private choose(v: number): void {
    if (this.over) { return; }
    if (v === this.ans) {
      this.combo++;
      if (this.combo > this.best) { this.best = this.combo; }
      const gain: number = 10 + this.combo;
      this.score += gain; this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
      this.right++;
      this.flash = TG2('✓ +{0}，连击 {1}', String(gain), String(this.combo));
    } else {
      this.wrong++;
      this.combo = 0;
      this.left = this.left - 3;
      this.flash = TG2('✗ {0} = {1}，扣 3 秒', this.q,Digits(String(this.ans), this.langCode));
      if (this.left <= 0) {
        this.left = 0;
        this.finish();
        return;
      }
    }
    this.next();
  }

  private finish(): void {
    if (this.over) { return; }
    this.over = true;
    this.flash = TG2('时间到｜答对 {0}、答错 {1}', String(this.right), String(this.wrong));
    const res: GameResult = {
      gameId: 'quick_math', solved: this.score >= PASS,
      score: this.score, durationMs: Date.now() - this.startAt, levelReached: this.right
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(res);
  }

  build() {
    Column({ space: Bp.height < 600 ? Space.sm : Space.md }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
                onHintTap: () => { this.askHint(); },
  onAutoTap: () => { this.askAuto(); },
        showHint: true,
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('剩余'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.left) + Sec())).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.sm).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.md)
        // ★ 得分跳动
        .scale({ x: this.scorePulse, y: this.scorePulse })
        .animation({ duration: Motion.fast, curve: Motion.spring() }).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.sm).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('最高连击'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.best), this.langCode)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.sm).shadow(Shadow.card)
      }.width('100%')
      Column({ space: Space.xs }) {
        Text(this.q + ' = ?').fontSize(FontSize.hero).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        Text(this.over ? TG('本局已结束，点重开再来') : TG('抢答，答错扣 3 秒')).fontSize(FontSize.xs).fontColor(this.theme.inkFaint).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%').padding(Space.lg).backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
      Text(this.flash).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
      Row({ space: Space.sm }) {
        ForEach([0, 1], (i: number) => { Button(this.opts.length > (i) ? String(this.opts[(i)]) : '—')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xl).fontColor(this.theme.ink)
        .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56))
        .enabled(!this.over && this.opts.length > (i)).onClick(() => { Haptics.tap(); this.choose(this.opts[(i)]); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L343'; })
        .onBlur(() => { if (this.tvFocus === 'L343') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L343'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.choose(this.opts[(i)]); }); }); }, (i: number) => 'a' + i)
      }.width('100%')
      Row({ space: Space.sm }) {
        ForEach([2, 3], (i: number) => { Button(this.opts.length > (i) ? String(this.opts[(i)]) : '—')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xl).fontColor(this.theme.ink)
        .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56))
        .enabled(!this.over && this.opts.length > (i)).onClick(() => { Haptics.tap(); this.choose(this.opts[(i)]); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L352'; })
        .onBlur(() => { if (this.tvFocus === 'L352') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L352'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.choose(this.opts[(i)]); }); }); }, (i: number) => 'b' + i)
      }.width('100%')
      Row({ space: Space.md }) {
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.emerald)).backgroundColor(Palette.emerald)
          .borderRadius(Radius.md).width(120).height(Cell.of(Bp.height < 600 ? 36 : 44)).onClick(() => { Haptics.tap(); this.reset(); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L360'; })
          .onBlur(() => { if (this.tvFocus === 'L360') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L360'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        Text(TG('连击越高分越多')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      }.width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }




}
