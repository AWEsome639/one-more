/** 数列侦探 —— 看前五项推第六项｜8 题答对 6 题过关 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { Bp } from '../core/Bp';
import { TG, TG2 } from '../core/GameI18n';
// ★ 2026-10-23 第二期：通用提示层
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const TOTAL: number = 8;
const PASS: number = 6;

interface SeqQ { terms: number[]; ans: number; opts: number[]; why: string }

function makeQ(): SeqQ {
  const kind: number = Math.floor(Math.random() * 4);
  const terms: number[] = [];
  let ans: number = 0;
  let diff: number = 0;
  let why: string = '';
  if (kind === 0) {
    const a: number = 1 + Math.floor(Math.random() * 20);
    diff = 2 + Math.floor(Math.random() * 8);
    for (let i = 0; i < 5; i++) { terms.push(a + i * diff); }
    ans = a + 5 * diff;
    why = TG2('等差数列，公差 {0}', String(diff));
  } else if (kind === 1) {
    const a: number = 1 + Math.floor(Math.random() * 4);
    const r: number = 2 + Math.floor(Math.random() * 2);
    let v: number = a;
    for (let i = 0; i < 5; i++) {
      terms.push(v);
      v = v * r;
    }
    ans = v;
    why = TG2('等比数列，公比 {0}', String(r));
  } else if (kind === 2) {
    let x: number = 1 + Math.floor(Math.random() * 5);
    let y: number = 1 + Math.floor(Math.random() * 5);
    terms.push(x);
    terms.push(y);
    for (let i = 2; i < 5; i++) {
      const t: number = x + y;
      terms.push(t);
      x = y;
      y = t;
    }
    ans = x + y;
    why = TG('每项 = 前两项之和');
  } else {
    const s: number = 2 + Math.floor(Math.random() * 6);
    for (let i = 0; i < 5; i++) { terms.push((s + i) * (s + i)); }
    ans = (s + 5) * (s + 5);
    why = TG('连续平方数');
  }
  const cands: number[] = [ans + 1, ans - 1, ans + 2, ans - 2, ans + 3, ans - 3];
  if (diff > 0) { cands.push(ans + diff); cands.push(ans - diff); }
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
  return { terms: terms, ans: ans, opts: opts, why: why };
}

@Component
export struct GSequenceSleuth {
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
  @State private terms: number[] = [];
  @State private ans: number = 0;
  @State private opts: number[] = [];
  @State private why: string = '';
  @State private picked: number = -1;
  @State private idx: number = 0;
  @State private right: number = 0;
  @State private wrong: number = 0;
  @State private score: number = 0;
  @State private over: boolean = false;
  @State private tip: string = TG('找出规律，填第六项');
  private startAt: number = 0;
  private wait: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GSequenceSleuth')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(TOTAL);
     this.reset(); }
  aboutToDisappear(): void { if (this.wait >= 0) { clearTimeout(this.wait); this.wait = -1; } }


  /**
   * ★ 2026-10-23 第二期：数列侦探提示
   *
   * 这款每一项的 `why` 字段本身就是「规律说明」：
   *   等差数列，公差 N ｜ 等比数列，公比 N ｜ 每项 = 前两项之和 ｜ 连续平方数
   * ⇒ 直接把它当提示 —— **说明规律，但不给答案**。
   *   玩家知道规律之后自己就能算出第六项。
   */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.why.length === 0) {
      return Hint.none('none');
    }
    return Hint.make([],
      TG2('规律是：{0}（照着它算第六项）', this.why),
      TG2('The rule is: {0} (work out the sixth term from it)', this.why), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一步算不出来'));
  }

  private reset(): void {
    this.startAt = Date.now();
    this.idx = 0;
    this.right = 0;
    this.wrong = 0;
    this.score = 0;
    this.over = false;
    if (this.wait >= 0) { clearTimeout(this.wait); this.wait = -1; }
    this.ask();
  }

  private ask(): void {
    const item: SeqQ = makeQ();
    this.terms = item.terms;
    this.ans = item.ans;
    this.opts = item.opts;
    this.why = item.why;
    this.picked = -1;
    this.tip = TG('看前五项，规律是什么？');
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  /**
   * ★★★ 2026-11-08 代打「不抄答案」：原来 `choose(this.ans)`（读答案）。
   *   ⇒ 只看屏幕上已给的 5 项（`this.terms`），按四种常见规律各试一遍，推出第 6 项：
   *     ① 等差（相邻差恒定）② 等比（相邻比恒定）③ 斐波那契型（每项=前两项之和）④ 连续平方数
   *   都不成立才退回「按最后一段差继续」。
   */
  private aiAns(): number {
    const s: number[] = this.terms;
    const n: number = s.length;
    if (n < 2) {
      return n === 1 ? s[0] : 0;
    }
    const last: number = s[n - 1];
    // ① 等差
    const d: number = s[1] - s[0];
    let arith: boolean = true;
    for (let i = 2; i < n; i++) {
      if (s[i] - s[i - 1] !== d) {
        arith = false;
        break;
      }
    }
    if (arith) {
      return last + d;
    }
    // ② 等比
    if (s[0] !== 0 && s[1] % s[0] === 0) {
      const r: number = s[1] / s[0];
      let geo: boolean = r > 1;
      for (let i = 2; i < n; i++) {
        if (s[i - 1] === 0 || s[i] !== s[i - 1] * r) {
          geo = false;
          break;
        }
      }
      if (geo) {
        return last * r;
      }
    }
    // ③ 斐波那契型
    let fib: boolean = n >= 3;
    for (let i = 2; i < n; i++) {
      if (s[i] !== s[i - 1] + s[i - 2]) {
        fib = false;
        break;
      }
    }
    if (fib) {
      return s[n - 1] + s[n - 2];
    }
    // ④ 连续平方数
    const roots: number[] = [];
    let square: boolean = true;
    for (let i = 0; i < n; i++) {
      const r0: number = Math.round(Math.sqrt(s[i]));
      if (r0 * r0 !== s[i]) {
        square = false;
        break;
      }
      roots.push(r0);
    }
    if (square) {
      let cons: boolean = true;
      for (let i = 1; i < roots.length; i++) {
        if (roots[i] - roots[i - 1] !== 1) {
          cons = false;
          break;
        }
      }
      if (cons) {
        const nr: number = roots[roots.length - 1] + 1;
        return nr * nr;
      }
    }
    // 兜底：沿用最后一段差
    return last + (s[n - 1] - s[n - 2]);
  }

  // 答案就在状态里（this.ans）+ 有"已答"守卫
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
    if (this.picked >= 0) {
      return true;              // 这题答过了，等 setTimeout 进下一题
    }
    this.choose(this.aiAns());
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
    if (this.picked >= 0 || this.over) { return; }
    this.picked = v;
    if (v === this.ans) {
      this.right++;
      this.score += 12;
      this.tip = TG2('✓ {0}，第六项 {1}', this.why, String(this.ans));
    } else {
      this.wrong++;
      this.score -= 2;
      this.tip = TG2('✗ {0}，第六项 {1}', this.why, String(this.ans));
    }
    this.wait = setTimeout(() => { this.next(); }, 900);
  }

  private next(): void {
    if (this.over) {
      return;
    }
    this.wait = -1;
    this.idx++;
    if (this.idx >= this.diffTotal) {
      this.over = true;
      this.tip = TG2("答对 {0}/{1} 题", String(this.right), String(this.diffTotal));
      const res: GameResult = {
        // ★ 第九批：简单 6 题要 6 对（100%），按题数缩放。
    gameId: 'sequence_sleuth', solved: this.right >= Math.max(1, Math.round(PASS * this.diffTotal / TOTAL)),
        score: this.score, durationMs: Date.now() - this.startAt, levelReached: this.right
      };
      LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
      this.onFinish(res);
      return;
    }
    this.ask();
  }

  build() {
    Column({ space: Bp.height < 600 ? Space.sm : Space.md }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
        showHint: false,
        onAutoTap: () => { this.askAuto(); },
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('题号'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).textOverflow({ overflow: TextOverflow.Ellipsis }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.idx + 1) + '/' + String(this.diffTotal))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.sm).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.right), this.langCode)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.sm).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答错'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.wrong), this.langCode)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.sm).shadow(Shadow.card)
      }.width('100%')
      Column({ space: Space.xs }) {
        Text(this.terms.join(' , ') + ' , ?').fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).textAlign(TextAlign.Center).width('100%')
        Text(TG('第六项是哪一个？')).fontSize(FontSize.sm).fontColor(this.theme.inkFaint).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%').padding(Space.md).backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
      Text(this.tip).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.sm }) {
        ForEach([0, 1], (i: number) => { Button(String(this.opts[(i)]))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xl).fontColor(this.optInk((i))).backgroundColor(this.optTone((i)))
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56)).enabled(this.picked < 0 && !this.over)
        .onClick(() => { Haptics.tap(); this.choose(this.opts[(i)]); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L356'; })
        .onBlur(() => { if (this.tvFocus === 'L356') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L356'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.choose(this.opts[(i)]); }); }); }, (i: number) => 'a' + i)
      }.width('100%')
      Row({ space: Space.sm }) {
        ForEach([2, 3], (i: number) => { Button(String(this.opts[(i)]))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xl).fontColor(this.optInk((i))).backgroundColor(this.optTone((i)))
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56)).enabled(this.picked < 0 && !this.over)
        .onClick(() => { Haptics.tap(); this.choose(this.opts[(i)]); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L365'; })
        .onBlur(() => { if (this.tvFocus === 'L365') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L365'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.choose(this.opts[(i)]); }); }); }, (i: number) => 'b' + i)
      }.width('100%')
      Row({ space: Space.md }) {
        Button(TG('提示'))
          .fontSize(FontSize.sm)
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(44)
          .onClick(() => {
            this.askHint();
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L380'; })
          .onBlur(() => { if (this.tvFocus === 'L380') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L380'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.violet)).backgroundColor(Palette.violet)
          .borderRadius(Radius.md).width(120).height(Cell.of(Bp.height < 600 ? 36 : 44)).onClick(() => { Haptics.tap(); this.reset(); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L386'; })
          .onBlur(() => { if (this.tvFocus === 'L386') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L386'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        Text(TG('先看差，再看比，其次看前两项')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      }.width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }





  private optTone(i: number): string {
    const v: number = this.opts[i];
    if (this.picked < 0) { return Palette.violet; }
    if (v === this.ans) { return Palette.emerald; }
    if (v === this.picked) { return Palette.danger; }
    return this.theme.surfaceAlt;
  }

  private optInk(i: number): string {
    const v: number = this.opts[i];
    if (this.picked < 0 || v === this.ans || v === this.picked) { return '#FFFFFF'; }
    return this.theme.ink;
  }
}
