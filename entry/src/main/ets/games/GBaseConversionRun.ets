/**
 * 进制转换 —— 限时进制换算
 *
 * 玩法：十进制 ⇄ 2/8/16 进制互转，四选一；答对连击加分，答错扣 3 秒。
 * 胜负：60 秒内答对 10 题 ⇒ 通关；时间归零还没达标 ⇒ 失败。
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
// ★ 2026-10-23 第二期：通用提示层
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits, Sec } from '../core/I18n';
import { AppClock } from '../core/AppClock';
import { Tv } from '../core/Tv';

const TIME_LIMIT: number = 60;   // 总秒数
const GOAL: number = 10;         // 通关需答对题数
const PICK: number = 4;          // 选项数
const NEXT_MS: number = 560;     // 答完到下一题
const PENALTY: number = 3;       // 答错扣秒
const TICK_MS: number = 1000;
const BASES: number[] = [2, 8, 16];
const SUBS: string[] = ['₂', '₈', '₁₆'];
const LETTERS: string[] = ['A', 'B', 'C', 'D'];
const DIGITS: string = '0123456789ABCDEF';

/** 自己写进制转换，不依赖 Number.toString(radix) */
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

@Component
export struct GBaseConversionRun {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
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
  @State private opts: string[] = [];
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  @State private ans: number = -1;
  @State private picked: number = -1;
  @State private quiz: string = '';
  /** ★ 提示用：当前题的目标进制 / 数值 / 方向（true = 十进制转过去） */
  @State private curBase: number = 2;
  @State private curN: number = 0;
  @State private curToBase: boolean = true;
  @State private right: number = 0;
  @State private wrong: number = 0;
  /** ★ 错误抖动 */
  @State private shakeX: number = 0;
  @State private combo: number = 0;
  @State private score: number = 0;
  // ★ 难度作用到玩法：本局时限 = 基础 × 难度倍率（简单 1.5× / 普通 1× / 困难 0.7×）
  private total: number = GameDiff.timeNow(TIME_LIMIT);
  @State private left: number = 0;
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private msg: string = '';

  private startAt: number = 0;
  private timer: number = -1;
  private nextTo: number = -1;
  private finished: boolean = false;
  private optsIdx: number[] = [0, 1, 2, 3];

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GBaseConversionRun')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  /** 宿主点了「换一局」 */
  onRestart(): void {
    this.total = GameDiff.timeNow(TIME_LIMIT);   // 难度可能刚变过，必须重算
        this.reset();
  }

  aboutToDisappear(): void {
    this.clearAll();
  }

  private clearAll(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
    if (this.nextTo >= 0) {
      clearTimeout(this.nextTo);
      this.nextTo = -1;
    }
  }

  private reset(): void {
    this.clearAll();
    this.right = 0;
    this.wrong = 0;
    this.combo = 0;
    this.score = 0;
    this.left = this.total;
    this.over = false;
    this.won = false;
    this.finished = false;
    this.startAt = Date.now();
    this.ask();
    this.msg = TG2("把进制换算对，答错扣 {0} 秒",Digits(String(PENALTY), this.langCode));
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      this.tick();
    }, TICK_MS);
  }

  private tick(): void {
    if (this.over) {
      return;
    }
    this.left = this.left - 1;
    if (this.left <= 0) {
      this.left = 0;
      this.lose(TG2('⏰ 时间到，答对 {0} 题，没到 {1} 题', String(this.right), String(GOAL)));
    }
  }

  /** 出题：十进制 → b 进制 或 b 进制 → 十进制 */

  /**
   * ★ 2026-10-23 第二期：进制转换提示
   *
   * 提示**只给方法**，不给答案：
   *   十进制 → b 进制：「不断除以 {b}，把余数从下往上写」
   *   b 进制 → 十进制：「从右往左，每位乘 {b} 的幂再加起来」
   */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    const b: number = this.curBase;
    if (!(b >= 2)) {
      return Hint.none('none');
    }
    if (this.curToBase) {
      return Hint.make([],
        TG2('十进制转 {0} 进制：把 {1} 不断除以 {0}，记下每次的余数，最后从下往上读',
          String(b), String(this.curN)),
        TG2('Decimal to base {0}: divide {1} by {0} repeatedly, keep the remainders, read them bottom-up',
          String(b), String(this.curN)), t0);
    }
    return Hint.make([],
      TG2('{0} 进制转十进制：从右往左，每一位乘 {0} 的幂再相加（最右是 {0}⁰）', String(b)),
      TG2('Base {0} to decimal: from the right, multiply each digit by {0} to the power of its position',
        String(b)), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一步算不出来'));
  }

  private ask(): void {
    const bi: number = Math.floor(Math.random() * BASES.length);
    const b: number = BASES[bi];
    const hi: number = b === 2 ? 127 : 255;
    const n: number = 5 + Math.floor(Math.random() * (hi - 4));
    const toBaseQ: boolean = Math.random() < 0.5;
    this.curBase = b; this.curN = n; this.curToBase = toBaseQ;
    const pool: string[] = [];
    let correct: string = '';
    if (toBaseQ) {
      correct = toBase(n, b);
      pool.push(toBase(n - 1, b));
      pool.push(toBase(n + 1, b));
      pool.push(toBase(n + 2, b));
      pool.push(toBase(n + b, b));
      this.quiz = String(n) + '₁₀ = ? ' + SUBS[bi];
    } else {
      correct = String(n);
      pool.push(String(n - 1));
      pool.push(String(n + 1));
      pool.push(String(n + 2));
      pool.push(String(n * b));
      this.quiz = toBase(n, b) + SUBS[bi] + ' = ? ₁₀';
    }
    const opts: string[] = [correct];
    for (let i = 0; i < pool.length && opts.length < PICK; i++) {
      if (opts.indexOf(pool[i]) < 0) {
        opts.push(pool[i]);
      }
    }
    for (let i = opts.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: string = opts[i];
      opts[i] = opts[j];
      opts[j] = t;
    }
    this.opts = opts;
    this.ans = opts.indexOf(correct);
    this.picked = -1;
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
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

  /**
   * ★★★ 2026-11-08 代打「不抄答案」（解题/计算族）：
   *   原来 `this.pick(this.ans)` —— `ans` 是"正确选项的下标"，等于直接抄答案。
   *   ⇒ 改成**读屏幕题面自己换算**（`this.quiz` 只有两种形如：
   *     · "42₁₀ = ? ₂"（十进制 → 目标进制，目标进制看 `?` 后面那个下标）
   *     · "101010₂ = ? ₁₀"（目标进制 → 十进制，进制看等号左边那个下标）
   *   ⇒ 算出来再在 `opts`（字符串数组）里找相同的那一项。
   */
  /** 按进制 b 解析数字串（自己写，不依赖 parseInt(radix)） */
  private aiFromBase(s: string, b: number): number {
    let v: number = 0;
    for (let i = 0; i < s.length; i++) {
      const d: number = DIGITS.indexOf(s.charAt(i).toUpperCase());
      if (d < 0 || d >= b) {
        return -1;
      }
      v = v * b + d;
    }
    return v;
  }
  /** 下标字符 → 进制（₂=2 / ₈=8 / ₁₆=16 / 其它=-1） */
  private aiBaseOf(sub: string): number {
    if (sub.indexOf('₁₆') >= 0) {
      return 16;
    }
    if (sub.indexOf('₈') >= 0) {
      return 8;
    }
    if (sub.indexOf('₂') >= 0) {
      return 2;
    }
    return -1;
  }
  /** 从题面算出正确答案（字符串） */
  private aiCalc(): string {
    const q: string = this.quiz;
    const eq: number = q.indexOf('=');
    if (eq <= 0) {
      return '';
    }
    const left: string = q.substring(0, eq).trim();
    const right: string = q.substring(eq + 1).trim();
    // 右边以 ₁₀ 结尾 ⇒ 十进制作答（左边是某进制的数）
    if (right.indexOf('₁₀') >= 0) {
      const b: number = this.aiBaseOf(left);
      if (b < 0) {
        return '';
      }
      const digits: string = left.replace('₁₆', '').replace('₁₀', '').replace('₂', '').replace('₈', '').trim();
      const v: number = this.aiFromBase(digits, b);
      return v < 0 ? '' : String(v);
    }
    // 否则右边是目标进制（₂ / ₈ / ₁₆），左边是十进制数
    const b2: number = this.aiBaseOf(right);
    if (b2 < 0) {
      return '';
    }
    const nStr: string = left.replace('₁₀', '').replace('₁₆', '').trim();
    const n: number = Number.parseInt(nStr, 10);
    if (isNaN(n)) {
      return '';
    }
    return toBase(n, b2);
  }

  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    if (this.picked >= 0) {
      return true;              // 这题答过了，等 setTimeout 进下一题
    }
    const want: string = this.aiCalc();
    if (want.length === 0) {
      return false;             // 换算不出来 ⇒ 停手（不读 ans 下标）
    }
    for (let i = 0; i < this.opts.length; i++) {
      if (this.opts[i] === want) {
        this.pick(i);
        return !this.over;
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
      this.combo = this.combo + 1;
      this.score += 100 + this.combo * 10;
      this.msg = TG2('✅ 答对！连击 ×{0}', String(this.combo));
    } else {
      this.wrong = this.wrong + 1; this.shakeX = 8; setTimeout(() => { this.shakeX = -8; }, 60); setTimeout(() => { this.shakeX = 0; }, 120);
      this.combo = 0;
      this.score = Math.max(0, this.score - 20);
      this.left = Math.max(0, this.left - PENALTY);
      this.msg = TG2("❌ 错了，扣 {0} 秒（正确答案已标绿）",Digits(String(PENALTY), this.langCode));
    }
    if (this.nextTo >= 0) {
      clearTimeout(this.nextTo);
    }
    this.nextTo = setTimeout(() => {
      this.nextTo = -1;
      this.advance();
    }, NEXT_MS);
  }

  private advance(): void {
    if (this.over) {
      return;
    }
    if (this.right >= GOAL) {
      this.over = true;
      this.won = true;
      this.msg = TG2("🎉 答对 {0} 题，通关！剩 {1} 秒",Digits(String(GOAL), this.langCode),Digits(String(this.left), this.langCode));
      this.clearAll();
      this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
      return;
    }
    if (this.left <= 0) {
      this.lose(TG2('⏰ 时间到，答对 {0} 题', String(this.right)) + TG(' 题'));
      return;
    }
    this.ask();
  }

  private lose(why: string): void {
    if (this.finished) {
      return;
    }
    this.over = true;
    this.won = false;
    this.msg = why;
    this.clearAll();
    this.finish(false);
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    const r: GameResult = {
      gameId: 'base_conversion_run',
      solved: solved,
      score: this.score,
      durationMs: Date.now() - this.startAt,
      levelReached: this.right
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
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
    // ★ 2026-11-16（判据 2782/2785）：dump 实测图例只剩 23px（需 42-49）⇒ 缺口约 26px。
    //   ⇒ 矮屏间距 sm→xs（约 5 个间隙共省 60px）。
    Column({ space: Bp.isShort() ? Space.xs : Space.md }) {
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
        this.stat(0)
        this.stat(1)
        this.stat(2)
      }
      .width('100%')

      // 时间条
      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height('100%')
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.full)
        Row()
          .width(this.left * 100 / this.total + '%')
          .height('100%')
          .backgroundColor(this.left <= 15 ? Palette.rose : Palette.orange)
          .borderRadius(Radius.full)
          .animation({ duration: Motion.base, curve: Motion.snap() })
      }
      .width('100%')
      .height(8)

      // 题目卡
      Column({ space: Space.xs }) {
        Text(this.quiz)
          // ★★ 2026-11-13（判据 1886）：**要动的是**选项上方**的这张题卡，不是底部选项** ——
          //   缩底部选项只会让整块往下移，`max_bottom` 不动（实测两次）。
          //   矮屏把算式从 `xxxl(28)` 降到 `xl(20)`，卡高约省 `12vp ≈ 36px`。
          .fontSize(Bp.isShort() ? FontSize.xl : FontSize.xxxl)
          .fontWeight(FontWeight.Bold)
          .fontColor(Accent.textOn(this.theme.isDark, Palette.orange))
        Text(TG2("第 {0} 题 · 目标答对 {1} 题", String(this.right + this.wrong + 1), String(GOAL)))
          .fontSize(FontSize.xxs)
          // ★ 错误抖动
          .translate({ x: this.shakeX })
          .animation({ duration: Motion.fast, curve: Motion.snap() })
          .fontColor(this.theme.inkFaint)
      }
      .width('100%')
      .padding(Space.lg)
      .backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg)
      .shadow(Shadow.card)

      // 选项
      // ★ 2026-11-15（判据 2723/2724）：原来 4 行选项占 384px、总内容超父预算 159px ⇒ 反馈文字只剩 6px。
      //   改成 Flex 换行 + 每项 48% 宽 ⇒ 自动 2×2：省 192px+间隙，且每项变高（32vp→37vp 触控更舒服）。
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
        ForEach(this.optsIdx, (i: number) => {
          Row({ space: Space.sm }) {
            Text(LETTERS[i])
              .fontSize(FontSize.sm)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.theme.inkFaint)
            Text(this.opts[i])
              .fontSize(FontSize.lg)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.optInk(i))
              .layoutWeight(1)
          }
          .width('48%')   // ★ 2×2：每项半宽，配合外层 Flex wrap
          .height(Cell.of(Bp.isShort() ? 34 : 52))
          .margin({ bottom: Space.sm })   // ★ Flex 没有 space 参数，纵向间距用 margin
          .padding({ left: Space.md, right: Space.md })
          .backgroundColor(this.optBg(i))
          .borderRadius(Radius.md)
          .shadow(Shadow.card)
          .animation({ duration: Motion.fast, curve: Motion.snap() })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L513'; })
          .onBlur(() => { if (this.tvFocus === 'L513') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L513'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick(i); }); })
          .onClick(() => {
            Haptics.tick();
            this.pick(i);
          })
        }, (i: number) => 'bq' + i)
      }
      .width('100%')

      Text(this.msg)
        .fontSize(FontSize.sm)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() })
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft)
        .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Button(TG('提示'))
        .fontSize(FontSize.sm)
        .fontColor(this.theme.ink)
        .backgroundColor(this.theme.surfaceAlt)
        .borderRadius(Radius.md)
        .width('100%')
        .height(Cell.of(Bp.isShort() ? 34 : 42))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L539'; })
        .onBlur(() => { if (this.tvFocus === 'L539') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L539'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
        .onClick(() => {
          this.askHint();
        })
      Button(this.over ? (this.won ? TG('已通关 🎉') : TG('再来一局')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md)
        .fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.orange))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.orange)
        .borderRadius(Radius.md)
        .width('100%')
        .height(Cell.of(Bp.isShort() ? 34 : 46))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L553'; })
        .onBlur(() => { if (this.tvFocus === 'L553') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L553'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })

      Text(TG('提示：₂ 二进制 · ₈ 八进制 · ₁₆ 十六进制（A~F 表示 10~15）'))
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

  /** kind: 0=剩余秒数 1=答对 2=得分 */
  @Builder
  stat(kind: number) {
    Column({ space: 2 }) {
      Text(kind === 0 ? TG('剩余') : (kind === 1 ? TG('答对') : TG('得分')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
      Text(kind === 0 ? this.left + Sec()
        : (kind === 1 ? this.right + '/' + GOAL : String(this.score)))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(kind === 0 && this.left <= 15 ? Palette.rose : this.theme.ink)
    }
    .layoutWeight(1)
    .padding(Space.sm)
    .backgroundColor(this.theme.surface)
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }
}
