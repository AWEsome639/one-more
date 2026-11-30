/**
 * 二项式配对 —— 把展开项和它的系数配起来
 *
 * 玩法：给定 (a+b)ⁿ，左列是 4 个展开项（aᵏb^(n−k)），右列是打乱的 4 个系数；
 *       各点一个配对，配对成功就锁定，配错记一次失误。
 * 胜负：4 组全配对 ⇒ 通关；错满 3 次 ⇒ 失败。
 * 判据：aᵏb^(n−k) 的系数 = C(n, k)；四个 k 的系数互不相同，保证配对唯一。
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const PAIRS: number = 4;        // 每局配对数
const MISS: number = 3;         // 失误上限
const COEF_BASE: number = 200;  // 每配对得分
const SUP: string[] = ['⁰', '¹', '²', '³', '⁴', '⁵', '⁶', '⁷', '⁸'];

/** 一个展开项 */
interface Term {
  k: number;      // b 的次数（a 的次数 = n − k）
  coef: number;   // 系数 C(n, k)
  text: string;   // a²b¹ 这样的文本
}

function binom(n: number, k: number): number {
  let r: number = 1;
  for (let i = 0; i < k; i++) {
    r = r * (n - i) / (i + 1);
  }
  return Math.round(r);
}

function termText(n: number, k: number): string {
  const a: number = n - k;
  if (a === 0) {
    return 'b' + SUP[k];
  }
  if (k === 0) {
    return 'a' + SUP[a];
  }
  return 'a' + SUP[a] + 'b' + SUP[k];
}

@Component
export struct GBinomialMatch {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：PAIRS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(PAIRS);
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  onFinish: (r: GameResult) => void = () => {};

  @State private n: number = 0;
  @State private left: Term[] = [];         // 左列（4 项）
  @State private right: number[] = [];      // 右列（4 个系数，打乱）
  @State private doneL: boolean[] = [];
  @State private doneR: boolean[] = [];
  @State private selL: number = -1;
  @State private selR: number = -1;
  @State private matched: number = 0;
  @State private bad: number = 0;
  @State private score: number = 0;
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private msg: string = '';

  private startAt: number = 0;
  private finished: boolean = false;
  private nextTo: number = -1;
  // ★★★★ 2026-10-14 崩溃修复：必须是 @State —— 否则 reset() 改了长度 ForEach 不重算
  //   （原来写死 [0,1,2,3]，与 left 的真实长度脱钩 ⇒ 越界 ⇒ TypeError 崩溃）
  @State private slots: number[] = [];

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GBinomialMatch')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  /** 宿主点了「换一局」 */
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(PAIRS);
    this.reset();
  }

  aboutToDisappear(): void {
    if (this.nextTo >= 0) {
      clearTimeout(this.nextTo);
      this.nextTo = -1;
    }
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
    if (this.over) {
      return true;
    }
    this.aiPair(0);
    return !this.over;
  }

  /** 提示：还没配的那一对的系数 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    for (let i = 0; i < this.left.length; i++) {
      if (this.doneL[i]) { continue; }
      for (let j = 0; j < this.right.length; j++) {
        if (!this.doneR[j] && this.right[j] === this.left[i].coef) {
          return Hint.make([i, j],
            TG2('「{0}」的系数是 {1}', this.left[i].text, String(this.left[i].coef)),
            TG2('The coefficient of {0} is {1}', this.left[i].text, String(this.left[i].coef)), t0);
        }
      }
    }
    return Hint.none('none');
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
    if (this.nextTo >= 0) {
      clearTimeout(this.nextTo);
      this.nextTo = -1;
    }
    this.n = 3 + Math.floor(Math.random() * 5);      // 3~7 次方
    const ks: number[] = [];
    for (let k = 0; k <= this.n; k++) {
      ks.push(k);
    }
    for (let i = ks.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = ks[i];
      ks[i] = ks[j];
      ks[j] = t;
    }
    const pick: number[] = [];
    const coefs: number[] = [];
    for (let i = 0; i < ks.length && pick.length < this.diffTotal; i++) {
      const c: number = binom(this.n, ks[i]);
      if (coefs.indexOf(c) < 0) {                    // 系数唯一 ⇒ 配对不会歧义
        coefs.push(c);
        pick.push(ks[i]);
      }
    }
    // ★ 2026-11-28（第五批）：n=3..7 时 C(n,k) 唯一值最多 4 个，而困难档要 5 对 ⇒ 100% 必败。
    //   配对数收敛到「真实能凑出的唯一系数个数」。
    this.diffTotal = pick.length;
    const terms: Term[] = [];
    for (let i = 0; i < pick.length; i++) {
      const t: Term = { k: pick[i], coef: coefs[i], text: termText(this.n, pick[i]) };
      terms.push(t);
    }
    const rt: number[] = coefs.slice();
    for (let i = rt.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = rt[i];
      rt[i] = rt[j];
      rt[j] = t;
    }
    this.left = terms;
    // ★★★ 崩溃修复：槽位必须【跟随真实数据长度】，不能写死 4 个
    //   （ArkTS 严格模式：不许 unknown / 泛型推断 ⇒ 用普通循环）
    const sl: number[] = [];
    for (let k = 0; k < terms.length; k++) {
      sl.push(k);
    }
    this.slots = sl;
    this.right = rt;
    this.doneL = new Array<boolean>(this.diffTotal).fill(false);
    this.doneR = new Array<boolean>(this.diffTotal).fill(false);
    this.selL = -1;
    this.selR = -1;
    this.matched = 0;
    this.bad = 0;
    this.score = 0;
    this.over = false;
    this.won = false;
    this.finished = false;
    this.startAt = Date.now();
    this.msg = TG('左边点项、右边点系数，配成一对');
  }

  private tapL(i: number): void {
    if (this.over || this.doneL[i]) {
      return;
    }
    this.selL = this.selL === i ? -1 : i;
    this.tryMatch();
  }

  private tapR(j: number): void {
    if (this.over || this.doneR[j]) {
      return;
    }
    this.selR = this.selR === j ? -1 : j;
    this.tryMatch();
  }

  private tryMatch(): void {
    if (this.selL < 0 || this.selR < 0) {
      return;
    }
    const li: number = this.selL;
    const rj: number = this.selR;
    this.selL = -1;
    this.selR = -1;
    if (this.left[li].coef === this.right[rj]) {
      const dl: boolean[] = this.doneL.slice();
      const dr: boolean[] = this.doneR.slice();
      dl[li] = true;
      dr[rj] = true;
      this.doneL = dl;
      this.doneR = dr;
      this.matched = this.matched + 1;
      this.score += COEF_BASE;
      this.msg = TG2('✅ {0} 的系数就是 {1}', this.left[li].text, String(this.left[li].coef)) +
        TG2('（还有 {0} 对）', String(this.diffTotal - this.matched));
      if (this.matched >= this.diffTotal) {
        this.over = true;
        this.won = true;
        this.msg = TG('🎉 四对全中，展开式配齐！');
        this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
      }
      return;
    }
    this.bad = this.bad + 1;
    this.score = Math.max(0, this.score - 40);
    this.msg = TG2('❌ 不是一对（失误 {0}/{1}）', String(this.bad), String(MISS));
    if (this.bad >= MISS) {
      this.over = true;
      this.won = false;
      this.msg = TG2('💥 错满 {0} 次，配对失败',Digits(String(MISS), this.langCode));
      this.finish(false);
    }
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    const r: GameResult = {
      gameId: 'binomial_match',
      solved: solved,
      score: this.score,
      durationMs: Date.now() - this.startAt,
      levelReached: this.matched
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  private leftBg(i: number): string {
    if (this.doneL[i]) {
      return Palette.emerald;
    }
    return this.selL === i ? Palette.primary : this.theme.surface;
  }

  private rightBg(j: number): string {
    if (this.doneR[j]) {
      return Palette.emerald;
    }
    return this.selR === j ? Palette.primary : this.theme.surface;
  }

  private leftInk(i: number): string {
    return this.doneL[i] || this.selL === i ? '#FFFFFF' : this.theme.ink;
  }

  private rightInk(j: number): string {
    return this.doneR[j] || this.selR === j ? '#FFFFFF' : this.theme.ink;
  }

  /** AI 用：左项点一下、系数相同的右列点一下，配成一对 */
  private aiPair(_d: number): void {
    if (this.selL >= 0) { this.tapL(this.selL); }
    if (this.selR >= 0) { this.tapR(this.selR); }
    let found: string = '';
    for (let i = 0; i < this.left.length; i++) {
      if (this.doneL[i]) { continue; }
      for (let j = 0; j < this.right.length; j++) {
        if (!this.doneR[j] && this.right[j] === this.left[i].coef) {
          hilog.info(0x0000, 'BinomialAI', 'pair i=' + String(i) + ' j=' + String(j) + ' coef=' + String(this.left[i].coef));
          this.tapL(i);
          this.tapR(j);
          return;
        }
      }
      found = found + '[' + String(i) + ':' + String(this.left[i].coef) + ']';
    }
    hilog.info(0x0000, 'BinomialAI', 'NO-PAIR left=' + found + ' right=' + this.right.join(',') + ' doneL=' + this.doneL.join(',') + ' doneR=' + this.doneR.join(','));
  }

  build() {
    Column({ space: Space.xxs }) {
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
        this.stat(0)
        this.stat(1)
        this.stat(2)
      }
      .width('100%')

      Column({ space: Space.xs }) {
        Text(TG2('(a + b){0} 展开式里，项的系数是多少？', SUP[this.n]))
          .fontSize(FontSize.md)
          .fontColor(this.theme.inkSoft)
        Text(TG2('系数 = C({0}, k)，即 aᵏb^(n−k) 的系数', String(this.n)))
          .fontSize(FontSize.xxs)
          .fontColor(this.theme.inkFaint)
      }
      .width('100%')
      .padding(Space.md)
      .backgroundColor(this.theme.surface)
      .borderRadius(Radius.md)
      .shadow(Shadow.card)

      Row({ space: Space.md }) {
        Column({ space: Space.sm }) {
          Text(TG('展开项')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          ForEach(this.slots, (i: number) => {
            this.termCell(i)
          }, (i: number) => 'bt' + i)
        }
        .layoutWeight(1)

        Column({ space: Space.sm }) {
          Text(TG('系数')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          ForEach(this.slots, (j: number) => {
            this.coefCell(j)
          }, (j: number) => 'bc' + j)
        }
        .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Text(this.msg)
        .fontSize(FontSize.sm) .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() })
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft)
        .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Button(this.over ? (this.won ? TG('已通关 🎉') : TG('再来一局')) : TG('换一组'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md)
        .fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.emerald))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.emerald)
        .borderRadius(Radius.md)
        .width('100%')
        .height(Bp.isShort() ? Cell.of(30) : Cell.tap(40))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L496'; })
        .onBlur(() => { if (this.tvFocus === 'L496') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L496'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })

      Text(TG('提示：C(n,k) 从杨辉三角读最快 —— 例如 C(4,2) = 6'))
        // ★ 2026-11-09：矮屏不渲染说明行（A1 可删，判据 1853/1867）
        .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
        .width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }

  /** kind: 0=已配对 1=失误 2=得分 */
  @Builder
  stat(kind: number) {
    Column({ space: 2 }) {
      Text(kind === 0 ? TG('已配对') : (kind === 1 ? TG('失误') : TG('得分')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
      Text(kind === 0 ? this.matched + '/' + this.diffTotal
        : (kind === 1 ? this.bad + '/' + MISS : String(this.score)))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(kind === 1 && this.bad > 0 ? Palette.rose : this.theme.ink)
    }
    .layoutWeight(1)
    .padding(Space.sm)
    .backgroundColor(this.theme.surface)
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  @Builder
  termCell(i: number) {
    // ★★★★ 2026-10-14 崩溃修复（真机日志 jscrash-com.andrewoscar.onemore-...174315677）：
    //   TypeError: Cannot read property text of undefined  at GBinomialMatch:611
    //   根因：ForEach 遍历的是 this.slots（写死 [0,1,2,3] = 4 个），
    //         而 this.left 的长度 = pick.length（可能不足 4）⇒ this.left[3] 是 undefined
    //         ⇒ 读 .text 直接抛 TypeError ⇒ ★ 整个 app 崩
    //   ⇒ 修法：① 读字段加保护 ② slots 跟随真实长度（见 reset()）
    Text(this.left[i] ? this.left[i].text : '')
      .fontSize(FontSize.xxl)
      .fontWeight(FontWeight.Bold)
      .textAlign(TextAlign.Center)
      .fontColor(this.leftInk(i))
      .width('100%')
      .height(Bp.isShort() ? Cell.of(32) : Cell.tap(42))
      .backgroundColor(this.leftBg(i))
      .borderRadius(Radius.md)
      .shadow(Shadow.card)
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L557'; })
      .onBlur(() => { if (this.tvFocus === 'L557') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L557'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tapL(i); }); })
      .onClick(() => {
        Haptics.tick();
        this.tapL(i);
      })
  }

  @Builder
  coefCell(j: number) {
    // ★ 同上：right 可能不足 slots 长度 ⇒ 加保护
    Text(this.right[j] === undefined ? '' : String(this.right[j]))
      .fontSize(FontSize.xxl)
      .fontWeight(FontWeight.Bold)
      .textAlign(TextAlign.Center)
      .fontColor(this.rightInk(j))
      .width('100%')
      .height(Bp.isShort() ? Cell.of(32) : Cell.tap(42))
      .backgroundColor(this.rightBg(j))
      .borderRadius(Radius.md)
      .shadow(Shadow.card)
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L580'; })
      .onBlur(() => { if (this.tvFocus === 'L580') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L580'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tapR(j); }); })
      .onClick(() => {
        Haptics.tick();
        this.tapR(j);
      })
  }
}
