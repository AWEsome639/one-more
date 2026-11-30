/**
 * 进制移位 —— 不同进制切换
 *
 * 玩法：b 进制下把一个数「左移 k 位」（末尾添 k 个 0），选出它的十进制值；四选一。
 * 胜负：10 题里答对 ≥7 ⇒ 通关；答错 3 次 ⇒ 失败。
 * 算理：末尾添一个 0 = 乘一次 b；添 k 个 = 乘 b^k。
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const TOTAL: number = 10;      // 每局题数
const PASS: number = 7;        // 通关需答对
const LIVES: number = 3;       // 答错上限
const PICK: number = 4;
const NEXT_MS: number = 700;
const BASES: number[] = [2, 8, 16];
const SUBS: string[] = ['₂', '₈', '₁₆'];
const LETTERS: string[] = ['A', 'B', 'C', 'D'];
const DIGITS: string = '0123456789ABCDEF';

function toBase(n: number, b: number): string {
  if (n <= 0) {
    return '0';
  }
  let v: number = n;
  let out: string = '';
  while (v > 0) {
    out = DIGITS.charAt(v % b) + out;
    v = Math.floor(v / b);
  }
  return out;
}

function pown(b: number, e: number): number {
  let r: number = 1;
  for (let i = 0; i < e; i++) {
    r = r * b;
  }
  return r;
}

@Component
export struct GBaseShift {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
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

  @State private opts: number[] = [];
  @State private ans: number = -1;
  @State private picked: number = -1;
  @State private quiz: string = '';
  @State private detail: string = '';
  @State private round: number = 1;
  @State private right: number = 0;
  @State private bad: number = 0;
  @State private score: number = 0;
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private msg: string = '';

  private startAt: number = 0;
  private nextTo: number = -1;
  private finished: boolean = false;
  private optsIdx: number[] = [0, 1, 2, 3];

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GBaseShift')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  /** 宿主点了「换一局」 */
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(TOTAL);
    this.reset();
  }

  aboutToDisappear(): void {
    if (this.nextTo >= 0) {
      clearTimeout(this.nextTo);
      this.nextTo = -1;
    }
  }

  private reset(): void {
    if (this.nextTo >= 0) {
      clearTimeout(this.nextTo);
      this.nextTo = -1;
    }
    this.round = 1;
    this.right = 0;
    this.bad = 0;
    this.score = 0;
    this.over = false;
    this.won = false;
    this.finished = false;
    this.startAt = Date.now();
    this.ask();
    this.msg = TG('选出移位后的十进制值');
  }

  private ask(): void {
    const bi: number = Math.floor(Math.random() * BASES.length);
    const b: number = BASES[bi];
    const vMax: number = b === 2 ? 63 : 255;
    const v: number = 1 + Math.floor(Math.random() * vMax);
    const k: number = 1 + Math.floor(Math.random() * 3);        // 移 1~3 位
    const correct: number = v * pown(b, k);
    const pool: number[] = [];
    pool.push(v * pown(b, k - 1));
    pool.push(v * pown(b, k + 1));
    pool.push(correct + v);
    pool.push(correct - v);
    const opts: number[] = [correct];
    for (let i = 0; i < pool.length && opts.length < PICK; i++) {
      if (pool[i] > 0 && opts.indexOf(pool[i]) < 0) {
        opts.push(pool[i]);
      }
    }
    for (let i = opts.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = opts[i];
      opts[i] = opts[j];
      opts[j] = t;
    }
    this.opts = opts;
    this.ans = opts.indexOf(correct);
    this.picked = -1;
    this.quiz = TG2("{0} 里 {1} 末尾添 {2} 个 0 = ?", SUBS[bi], toBase(v, b), String(k));
    this.detail = TG4('（{0} 进制下每添 1 个 0 就是 ×{0}，添 {1} 个 = ×{2}）', b, k, pown(b, k), '');
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 答案就在状态里（this.ans）+ 有"已答"守卫
  /** 提示：直接报正确的那个选项（这款的答案就存在 this.ans 里） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const n: number = this.ans;
    return Hint.make([n],
      TG2('答案是 {0}', String(this.opts[n])),
      TG2('The answer is {0}', String(this.opts[n])), t0);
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

  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    if (this.picked >= 0) {
      return true;              // 这题答过了，等 setTimeout 进下一题
    }
    // ★ 2026-11-08 代打「不抄答案」（判据 1824：先读题面生成）：
    //   题面 = `"{0} 里 {1} 末尾添 {2} 个 0 = ?"`，{0}=SUBS[bi]（₂/₈/₁₆）、{1}=toBase(v,b)、{2}=k
    //   ⇒ 解析出「进制 + 数字串 + 添 0 个数」，自己算 `v × b^k`（在 b 进制下末尾添 k 个 0 就是这个意思）
    const toks: string[] = this.quiz.split(' ');
    let base: number = -1;
    let numeral: string = '';
    let k: number = -1;
    if (toks.length > 2) {
      const label: string = toks[0];
      base = label.indexOf('₁₆') >= 0 ? 16 : (label.indexOf('₈') >= 0 ? 8 : (label.indexOf('₂') >= 0 ? 2 : -1));
      // ⚠️ 不能写死下标：题面是 "{0} 里 {1} 末尾添 {2} 个 0 = ?" ⇒ toks[1] 是「里」不是数字串
      //   ⇒ 从 toks[1] 起扫「该进制下的合法数字串」当 num，再取它之后的第一个 1~9 单个数字当 k
      let numIdx: number = -1;
      for (let i = 1; i < toks.length && base > 0; i++) {
        const tk: string = toks[i];
        if (tk.length === 0) {
          continue;
        }
        let ok: boolean = true;
        for (let j = 0; j < tk.length; j++) {
          const dv: number = DIGITS.indexOf(tk.charAt(j).toUpperCase());
          if (dv < 0 || dv >= base) {
            ok = false;
            break;
          }
        }
        if (ok) {
          numeral = tk;
          numIdx = i;
          break;
        }
      }
      for (let i = numIdx + 1; i < toks.length && numIdx >= 0; i++) {
        const tk: string = toks[i];
        if (tk.length === 1 && tk >= '1' && tk <= '9') {
          k = Number.parseInt(tk, 10);
          break;
        }
      }
    }
    if (base > 0 && numeral.length > 0 && k > 0) {
      const v: number = Number.parseInt(numeral, base);
      if (!isNaN(v)) {
        const want: number = v * Math.pow(base, k);
        for (let i = 0; i < this.opts.length; i++) {
          if (this.opts[i] === want) {
            this.pick(i);
            return !this.over;
          }
        }
      }
    }
    return false;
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
    if (this.picked >= 0 || this.over) {
      return;
    }
    this.picked = i;
    if (i === this.ans) {
      this.right = this.right + 1;
      this.score += 120;
      this.msg = TG2('✅ 对！{0}', this.detail);
    } else {
      this.bad = this.bad + 1;
      this.score = Math.max(0, this.score - 20);
      this.msg = TG('❌ 错，正确答案已标绿');
    }
    if (this.nextTo >= 0) {
      clearTimeout(this.nextTo);
    }
    this.nextTo = setTimeout(() => {
      this.nextTo = -1;
      this.next();
    }, NEXT_MS);
  }

  private next(): void {
    if (this.over) {
      return;
    }
    if (this.bad >= LIVES) {
      this.over = true;
      this.won = false;
      this.msg = TG2("💔 错满 {0} 次，答对 {1} 题",Digits(String(LIVES), this.langCode),Digits(String(this.right), this.langCode));
      this.finish(false);
      return;
    }
    if (this.round >= this.diffTotal) {
      this.over = true;
      // ★ 2026-11-28（复核）：简单档 7 题要 7 对（100%）⇒ 按题数缩放。
    this.won = this.right >= Math.max(1, Math.round(PASS * this.diffTotal / TOTAL));
      this.msg = this.won
        ? TG2('🎉 答对 {0}/{1}，通关！', String(this.right), String(this.diffTotal))
        : TG2('😵 只答对 {0}/{1}，差 {2} 题', String(this.right), String(this.diffTotal), String(Math.max(1, Math.round(PASS * this.diffTotal / TOTAL)) - this.right));
      this.finish(this.won);
      return;
    }
    this.round = this.round + 1;
    this.ask();
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    const r: GameResult = {
      gameId: 'base_shift',
      solved: solved,
      score: this.score,
      durationMs: Date.now() - this.startAt,
      levelReached: this.right
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  private hearts(): string {
    let s: string = '';
    for (let i = 0; i < LIVES; i++) {
      s = s + (i < LIVES - this.bad ? '❤' : '🤍');
    }
    return s;
  }

  private optBg(i: number): string {
    if (this.picked < 0) {
      return this.theme.surface;
    }
    if (i === this.ans) {
      return Palette.emerald;
    }
    return i === this.picked ? Palette.rose : this.theme.surface;
  }

  private optInk(i: number): string {
    if (this.picked < 0) {
      return this.theme.ink;
    }
    if (i === this.ans) {
      return '#FFFFFF';
    }
    return i === this.picked ? '#FFFFFF' : this.theme.inkFaint;
  }

  build() {
    Column({ space: Bp.isShort() ? Space.xs : Space.md }) {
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
        Text(this.quiz)
          .fontSize(FontSize.xl)
          .fontWeight(FontWeight.Bold)
          .fontColor(Accent.textOn(this.theme.isDark, Palette.cyan))
          .textAlign(TextAlign.Center)
        Text(TG2("第 {0}/{1} 题 · 生命 {2}",Digits(String(this.round), this.langCode),Digits(String(this.diffTotal), this.langCode), this.hearts()))
          .fontSize(FontSize.xxs)
          .fontColor(this.theme.inkFaint)
      }
      .width('100%')
      .padding(Space.lg)
      .backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg)
      .shadow(Shadow.card)

      Column({ space: Space.sm }) {
        ForEach(this.optsIdx, (i: number) => {
          Row({ space: Space.sm }) {
            Text(LETTERS[i])
              .fontSize(FontSize.sm)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.theme.inkFaint)
            Text(String(this.opts[i]))
              .fontSize(FontSize.xl)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.optInk(i))
              .layoutWeight(1)
          }
          .width('100%')
          // ★ 2026-11-12（判据 1957 功能优先 + 1939 算式）：
          //   截图：`C` 只露顶边、`D` 完全在屏外 ⇒ 只有 2 个选项可选，**游戏玩不了**。
          //   probe 实测：选项行 `132px`（= `Cell.of(52)` = 44vp）；4 行 `528px` > 可用 `492px` ⇒ 超 `120px`。
          //   `Cell.of` **可以缩**（判据 1899 只限制 `Cell.tap`）⇒ 矮屏压到 `34`：每行省 `46px`，4 行省 `184px`。
          .height(Bp.isShort() ? Cell.of(34) : Cell.of(52))
          .padding({ left: Space.md, right: Space.md })
          .backgroundColor(this.optBg(i))
          .borderRadius(Radius.md)
          .shadow(Shadow.card)
          .animation({ duration: Motion.fast, curve: Motion.snap() })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L433'; })
          .onBlur(() => { if (this.tvFocus === 'L433') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L433'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick(i); }); })
          .onClick(() => {
            Haptics.tick();
            this.pick(i);
          })
        }, (i: number) => 'bs' + i)
      }
      .width('100%')

      Text(this.msg)
        .fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft)
        .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      // ★ 演示条（共用组件；未演示时高度为 0，不占位）

      Button(this.over ? (this.won ? TG('已通关 🎉') : TG('再来一局')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md)
        .fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.cyan))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.cyan).animation({ duration: Motion.fast, curve: Motion.snap() })
        .borderRadius(Radius.md)
        .width('100%')
        .height(Cell.of(46))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L473'; })
        .onBlur(() => { if (this.tvFocus === 'L473') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L473'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })

      Text(TG2('规则：末尾添 0 就是左移一位；添 {0} 个 0 就是 ×{1}（以二进制为例）', String(2), String(4)))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
        .width('100%').visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }

  /** kind: 0=题号 1=答对 2=得分 */
  @Builder
  stat(kind: number) {
    Column({ space: 2 }) {
      Text(kind === 0 ? TG('题号') : (kind === 1 ? TG('答对') : TG('得分')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
      Text(kind === 0 ? this.round + '/' + this.diffTotal
        : (kind === 1 ? this.right + '/' + Math.max(1, Math.round(PASS * this.diffTotal / TOTAL)) : String(this.score)))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
    }
    .layoutWeight(1)
    .padding(Space.sm)
    .backgroundColor(this.theme.surface)
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }
}
