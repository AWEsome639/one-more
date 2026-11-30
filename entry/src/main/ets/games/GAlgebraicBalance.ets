/** 代数天平（Algebraic Balance）—— 解一元一次方程求 x
 *  玩法：从 4 个候选值里点出 x。过关判据：10 题答对 ≥ 7 题
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2, TG4 } from '../core/GameI18n';
// ★ 2026-10-23 第二期：通用提示层
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';

const TOTAL: number = 10;
const PASS: number = 7;

interface Eq { text: string; answer: number; choices: number[] }

function pick(dist: number[], x0: number): number[] {
  const pool: number[] = [x0 + 1, x0 - 1, -x0, x0 + 2, x0 - 2, 0];
  const out: number[] = [];
  for (let k = 0; k < pool.length && out.length < 3; k++) {
    let dup: boolean = false;
    for (let j = 0; j < out.length; j++) {
      if (out[j] === pool[k]) { dup = true; }
    }
    if (!dup && pool[k] !== x0) { out.push(pool[k]); }
  }
  for (let k = 0; k < out.length; k++) { dist.push(out[k]); }
  return dist;
}

function makeEq(): Eq {
  const a: number = 2 + Math.floor(Math.random() * 4);
  const x0: number = -6 + Math.floor(Math.random() * 13);
  const b: number = 1 + Math.floor(Math.random() * 9);
  const form: number = Math.floor(Math.random() * 3);
  let text: string = '';
  let rhs: number = 0;
  if (form === 0) {
    rhs = a * x0 + b;
    text = String(a) + 'x + ' + String(b) + ' = ' + String(rhs);
  } else if (form === 1) {
    rhs = a * x0 - b;
    text = String(a) + 'x - ' + String(b) + ' = ' + String(rhs);
  } else {
    rhs = a * (x0 + b);
    text = String(a) + '(x + ' + String(b) + ') = ' + String(rhs);
  }
  const bag: number[] = [x0];
  pick(bag, x0);
  for (let i = bag.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: number = bag[i];
    bag[i] = bag[j];
    bag[j] = t;
  }
  return { text: text, answer: x0, choices: bag };
}

@Component
export struct GAlgebraicBalance {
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

  @State private eq: Eq = { text: '', answer: 0, choices: [] };
  @State private idx: number = 0;
  @State private right: number = 0;
  @State private score: number = 0;
  @State private over: boolean = false;
  @State private tip: string = TG('点一个候选值');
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
    if (Hint.demoOnce('GAlgebraicBalance')) {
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
    this.tip = TG('点一个候选值');
    this.eq = makeEq();
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 判定式直取：answer(v) 里比 v === this.eq.answer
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
    if (this.lockTap) {
      return true;
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 eq.answer（答案）**：
    //   屏幕上是方程原文 ⇒ 自己解析并解出 x（+b / -b / a(x+b) 三种形态）。
    const got: number = this.aiSolveX();
    if (got !== got) {
      return false;
    }
    this.answer(got);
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
  /** ★ 2026-11-08 解析屏幕上的方程并解 x（不读 eq.answer） */
  private aiSolveX(): number {
    const parts: string[] = this.eq.text.split(' = ');
    if (parts.length !== 2) {
      return Number.NaN;
    }
    const lhs: string = parts[0];
    const rhs: number = Number(parts[1]);
    if (rhs !== rhs) {
      return Number.NaN;
    }
    const lp: number = lhs.indexOf('(');
    if (lp >= 0) {
      const a: number = Number(lhs.substring(0, lp));
      const inner: string = lhs.substring(lp + 1, lhs.indexOf(')'));
      const sign: number = inner.indexOf('x - ') >= 0 ? -1 : 1;
      const b: number = Number(inner.replace('x + ', '').replace('x - ', ''));
      if (a !== a || b !== b) {
        return Number.NaN;
      }
      return rhs / a - sign * b;
    }
    const xi: number = lhs.indexOf('x');
    if (xi < 0) {
      return Number.NaN;
    }
    const a: number = Number(lhs.substring(0, xi));
    const rest: string = lhs.substring(xi + 1).trim();
    const op: string = rest.charAt(0);
    const b: number = Number(rest.substring(1));
    if (a !== a || b !== b) {
      return Number.NaN;
    }
    return op === '+' ? (rhs - b) / a : (rhs + b) / a;
  }

  private answer(v: number): void {
    if (this.over || this.lockTap) { return; }
    const good: boolean = v === this.eq.answer;
    this.lastRight = good;                      // ★ 颜色只读它（不再看 tip 首字符）
    if (good) {
      this.right++;
      this.score += 10;
      // ★★★ 2026-11-07 **真 bug**（verifier-dev 渲染路径扫描 A1）：原来这行是裸 `TG2(...)`
      //   —— 返回值**没赋给 `this.tip`** ⇒ 348 行的 `this.tip.startsWith('✓')` **永远为假**
      //   ⇒ 答对/答错**都没有任何反馈文字**，颜色永远是中性灰。100% 每次答题都走这条路。
      this.tip = TG2('✓ 平衡了，x = {0}', String(this.eq.answer));
    } else {
      this.tip = TG2('✗ 正确答案 x = {0}', String(this.eq.answer));
    }
    this.lockTap = true;
    this.wait = setTimeout(() => {
      this.wait = -1;
      this.idx++;
      if (this.idx >= this.diffTotal) {
        this.over = true;
        this.tip = TG2("共答对 {0}/{1} 题", String(this.right), String(this.diffTotal));
        // ★ 2026-11-28（第七批）：简单 7 题要 7 对（100%）⇒ 按题数缩放。
    this.finish(this.right >= Math.max(1, Math.round(PASS * this.diffTotal / TOTAL)));
        return;
      }
      this.eq = makeEq();
      this.lockTap = false;
      this.lastRight = false;
      this.tip = TG('点一个候选值');
    }, 650);
  }


  /**
   * ★ 2026-10-23 第二期：代数天平提示
   *
   * 三种题型（见 makeEq）：
   *   ax + b = rhs ｜ ax - b = rhs ｜ a(x + b) = rhs
   * ⇒ 提示只给**解方程的步骤**，不给 x 的值：
   *   「先两边减 b，再除以 a」
   */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    const txt: string = this.eq.text;
    if (txt.length === 0) {
      return Hint.none('none');
    }
    // 从文本里抓系数 a 与常数 b
    let a: number = 1;
    let b: number = 0;
    const paren: boolean = txt.indexOf('(') >= 0;
    const m1: RegExpMatchArray | null = txt.match(/^(\d+)/);
    if (m1 !== null) {
      a = Number(m1[1]);
    }
    const m2: RegExpMatchArray | null = txt.match(/([+-])\s*(\d+)/);
    if (m2 !== null) {
      b = Number(m2[2]);
    }
    const isMinus: boolean = m2 !== null && m2[1] === '-';
    if (paren) {
      return Hint.make([],
        TG4('先把两边都除以 {0}，再把 {1} 移到右边（{2}）', String(a), String(b), isMinus ? '加回来' : '减过去'),
        TG4('Divide both sides by {0}, then move {1} to the right', String(a), String(b)), t0);
    }
    if (isMinus) {
      return Hint.make([],
        TG4('先把两边都加上 {0}，再除以 {1}', String(b), String(a)),
        TG4('Add {0} to both sides first, then divide by {1}', String(b), String(a)), t0);
    }
    return Hint.make([],
      TG4('先把两边都减去 {0}，再除以 {1}', String(b), String(a)),
      TG4('Subtract {0} from both sides first, then divide by {1}', String(b), String(a)), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一步算不出来'));
  }

  private finish(solved: boolean): void {
    const res: GameResult = {
      gameId: 'algebraic_balance', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.right
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(res);
  }

  build() {
    Column({ space: Space.xs }) {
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
        this.stat(TG('进度'), 0)
        this.stat(TG('答对'), 1)
        this.stat(TG('得分'), 2)
      }.width('100%')

      Column({ space: Space.sm }) {
        Text('⚖️').accessibilityLevel('no').fontSize(FontSize.hero)
        Text(this.eq.text).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
      }.width('100%').padding(Space.lg).backgroundColor(this.theme.surface).borderRadius(Radius.lg)
      .shadow(Shadow.card).animation({ duration: Motion.base, curve: Motion.snap() })

      Text(this.tip).fontSize(FontSize.sm).fontColor(this.lastRight ? Palette.emerald : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Column({ space: Space.sm }) {
        Row({ space: Space.sm }) {
          this.choice(0)
          this.choice(1)
        }.width('100%')
        Row({ space: Space.sm }) {
          this.choice(2)
          this.choice(3)
        }.width('100%')
      }.width('100%')

      Row({ space: Space.sm }) {
        Button(TG('提示'))
      // ★ 2026-11-09：矮屏不渲染页内「提示」（`HintBar` 已有同名入口，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
          .fontSize(FontSize.sm)
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(36))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L367'; })
          .onBlur(() => { if (this.tvFocus === 'L367') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L367'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
          .onClick(() => {
            this.askHint();
          })
        Button(TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859）——`Visibility.None` 不占布局
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.violet))
          .backgroundColor(Palette.violet).borderRadius(Radius.md).width(120).height(Cell.tap(44)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L374'; })
          .onBlur(() => { if (this.tvFocus === 'L374') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L374')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
        Text(TG('点候选值 → 立刻判分')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      }.width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

  /**
   * 状态格
   * ★ 收「种类」而不是「算好的字符串」—— `@Builder` 的参数**不会建立观察**，
   *   传算好的串时，`diffTotal` 从 10 变 13 了但 Builder 还用旧参数（实测踩过）。
   *   改成在**内部**读 `this.diffTotal`（`@State`）⇒ ArkUI 才追踪得到。
   */
  @Builder
  stat(label: string, kind: number) {
    Column({ space: 2 }) {
      Text(label).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      Text(kind === 0 ? (String(this.idx + 1) + '/' + String(this.diffTotal))
        : (kind === 1 ? String(this.right) : String(this.score)))
        .fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
    }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
  }

  @Builder
  choice(k: number) {
    Button('x = ' + String(this.eq.choices[k] ?? 0))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xl).fontColor(this.theme.ink)
      .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Cell.of(46))
      .enabled(!this.lockTap && !this.over).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L405'; })
      .onBlur(() => { if (this.tvFocus === 'L405') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L405')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(this.eq.choices[k] ?? 0); }); }).onClick(() => { Haptics.tap(); this.answer(this.eq.choices[k] ?? 0); })
  }
}
