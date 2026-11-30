/** 罗马数字算术 —— 罗马数字的加减｜8 题答对 6 题过关 */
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

const TOTAL: number = 8;
const PASS: number = 6;
const VALS: number[] = [100, 90, 50, 40, 10, 9, 5, 4, 1];
const SYMS: string[] = ['C', 'XC', 'L', 'XL', 'X', 'IX', 'V', 'IV', 'I'];

interface RomQ { q: string; ans: string; opts: string[] }

function toRoman(n: number): string {
  let out: string = '';
  let v: number = n;
  for (let i = 0; i < VALS.length; i++) {
    while (v >= VALS[i]) {
      out = out + SYMS[i];
      v = v - VALS[i];
    }
  }
  return out;
}

function makeQ(): RomQ {
  const a: number = 4 + Math.floor(Math.random() * 44);
  const plus: boolean = Math.random() < 0.6;
  let b: number = 2 + Math.floor(Math.random() * 25);
  if (!plus && b >= a) { b = a - 1; }
  const val: number = plus ? a + b : a - b;
  const q: string = toRoman(a) + (plus ? '  +  ' : '  −  ') + toRoman(b);
  const ans: string = toRoman(val);
  const cands: number[] = [val + 1, val - 1, val + 2, val - 2, val + 10, val - 10, val + 5];
  const opts: string[] = [ans];
  for (let i = 0; i < cands.length && opts.length < 4; i++) {
    const c: number = cands[i];
    if (c >= 1 && c <= 99) {
      const t: string = toRoman(c);
      if (opts.indexOf(t) < 0) { opts.push(t); }
    }
  }
  for (let i = opts.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: string = opts[i];
    opts[i] = opts[j];
    opts[j] = t;
  }
  return { q: q, ans: ans, opts: opts };
}

@Component
export struct GRomanArithmetic {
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
  @State private q: string = '';
  @State private ans: string = '';
  @State private opts: string[] = [];
  @State private picked: string = '';
  @State private idx: number = 0;
  @State private right: number = 0;
  @State private wrong: number = 0;
  @State private score: number = 0;
  @State private over: boolean = false;
  @State private tip: string = TG('算出数值，再翻成罗马数字');
  private startAt: number = 0;
  private wait: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GRomanArithmetic')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(TOTAL);
     this.reset(); }
  aboutToDisappear(): void { if (this.wait >= 0) { clearTimeout(this.wait); this.wait = -1; } }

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
    const item: RomQ = makeQ();
    this.q = item.q;
    this.ans = item.ans;
    this.opts = item.opts;
    this.picked = '';
    this.tip = 'I=1 V=5 X=10 L=50 C=100';
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 答案 this.ans 是字符串，作答函数的参数也是字符串
  // ★ 守卫 this.picked 也是字符串 ⇒ 判据是 length > 0，不是 >= 0
  /** 提示：报答案（字段 this.ans） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    return Hint.make([],
      TG2('答案是 {0}', this.ans),
      TG2('The answer is {0}', this.ans), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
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

  /** 罗马数字单字符值 */
  private romanVal(ch: string): number {
    if (ch === 'I') {
      return 1;
    }
    if (ch === 'V') {
      return 5;
    }
    if (ch === 'X') {
      return 10;
    }
    if (ch === 'L') {
      return 50;
    }
    if (ch === 'C') {
      return 100;
    }
    return 0;
  }

  /** 解析罗马数字（含减法记法 IV/IX/XL/XC） */
  private fromRoman(s: string): number {
    const up: string = s.toUpperCase();
    let total: number = 0;
    for (let i = 0; i < up.length; i++) {
      const v: number = this.romanVal(up.charAt(i));
      const nx: number = i + 1 < up.length ? this.romanVal(up.charAt(i + 1)) : 0;
      total = total + (v < nx ? -v : v);
    }
    return total;
  }

  /** 从题面「ⅩⅣ  +  ⅩⅩ」算答案（字符串） */
  private aiRomanAnswer(): string {
    const q: string = this.q;
    let opIdx: number = -1;
    let plus: boolean = true;
    for (let i = 0; i < q.length; i++) {
      const ch: string = q.charAt(i);
      if (ch === '+' || ch === '＋') {
        opIdx = i;
        plus = true;
        break;
      }
      if (ch === '−' || ch === '-') {
        opIdx = i;
        plus = false;
        break;
      }
    }
    if (opIdx <= 0) {
      return '';
    }
    const lhs: string = q.substring(0, opIdx).trim();
    const rhs: string = q.substring(opIdx + 1).trim();
    const a: number = this.fromRoman(lhs);
    const b: number = this.fromRoman(rhs);
    if (a <= 0 || b <= 0) {
      return '';
    }
    const val: number = plus ? a + b : a - b;
    if (val <= 0) {
      return '';
    }
    return toRoman(val);
  }

  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    if (this.picked.length > 0) {
      return true;              // 这题答过了，等下一题
    }
    // ★ 2026-11-08 代打「不抄答案」（判据 1824：题面 = `toRoman(a) + '  +  ' + toRoman(b)`）：
    //   ⇒ 解析两个罗马数字、算出结果、再用 `toRoman` 转回去与选项比对
    const want: string = this.aiRomanAnswer();
    if (want.length === 0) {
      return false;             // 解析不出来 ⇒ 停手（不读 ans）
    }
    this.choose(want);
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

  private choose(s: string): void {
    if (this.picked.length > 0 || this.over) { return; }
    this.picked = s;
    if (s === this.ans) {
      this.right++;
      this.score += 12;
      this.tip = '✓ ' + this.q + ' = ' + this.ans;
    } else {
      this.wrong++;
      this.score -= 2;
      this.tip = '✗ ' + this.q + ' = ' + this.ans;
    }
    this.wait = setTimeout(() => { this.next(); }, 850);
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
        // ★ 2026-11-27（第三批）：简单 6 题要 6 对（100%）；按题数缩放。
      gameId: 'roman_arithmetic', solved: this.right >= Math.max(1, Math.round(PASS * this.diffTotal / TOTAL)),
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
        showHint: true,
        onHintTap: () => { this.askHint(); },
  onAutoTap: () => { this.askAuto(); },
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('题号'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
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
        Text(this.q).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        Text('= ?')          // ★ 2026-11-03（第 1119 轮）**装饰性元素从无障碍树摘掉**
          //   「= ?」是题目版式的一部分（题目本身由 q 表达），
          //   读屏念「等于问号」只是噪音 ⇒ accessibilityLevel('no')
          .accessibilityLevel('no')
          .fontSize(FontSize.md).fontColor(this.theme.inkFaint)
      }.width('100%').padding(Space.lg).backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
      Text(this.tip).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.sm }) {
        ForEach([0, 1], (i: number) => { Button(this.opts[(i)])
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(this.optInk((i))).backgroundColor(this.optTone((i)))
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56)).enabled(this.picked.length === 0 && !this.over)
        .onClick(() => { Haptics.tap(); this.choose(this.opts[(i)]); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L333'; })
        .onBlur(() => { if (this.tvFocus === 'L333') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L333'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.choose(this.opts[(i)]); }); }); }, (i: number) => 'a' + i)
      }.width('100%')
      Row({ space: Space.sm }) {
        ForEach([2, 3], (i: number) => { Button(this.opts[(i)])
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(this.optInk((i))).backgroundColor(this.optTone((i)))
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56)).enabled(this.picked.length === 0 && !this.over)
        .onClick(() => { Haptics.tap(); this.choose(this.opts[(i)]); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L342'; })
        .onBlur(() => { if (this.tvFocus === 'L342') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L342'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.choose(this.opts[(i)]); }); }); }, (i: number) => 'b' + i)
      }.width('100%')
      Row({ space: Space.md }) {
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.teal)).backgroundColor(Palette.teal)
          .borderRadius(Radius.md).width(120).height(Cell.of(Bp.height < 600 ? 36 : 44)).onClick(() => { Haptics.tap(); this.reset(); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L350'; })
          .onBlur(() => { if (this.tvFocus === 'L350') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L350'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        Text(TG('左减右加：IV=4，IX=9，XL=40')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      }.width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }





  private optTone(i: number): string {
    const s: string = this.opts[i];
    if (this.picked.length === 0) { return Palette.teal; }
    if (s === this.ans) { return Palette.emerald; }
    if (s === this.picked) { return Palette.danger; }
    return this.theme.surfaceAlt;
  }

  private optInk(i: number): string {
    const s: string = this.opts[i];
    if (this.picked.length === 0 || s === this.ans || s === this.picked) { return '#FFFFFF'; }
    return this.theme.ink;
  }
}
