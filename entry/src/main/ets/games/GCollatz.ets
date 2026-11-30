/**
 * 考拉兹 —— 3n+1 推到 1
 *
 * 玩法：从随机起点出发，每一步从 4 个候选里选出正确的下一项
 *       （偶数除以 2，奇数乘 3 加 1），一路推到 1。
 * 胜负：推到 1 ⇒ 通关；错满 3 次 ⇒ 失败。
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
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const MISS: number = 3;          // 失误上限
const NEXT_MS: number = 460;     // 选完到下一步
const LETTERS: string[] = ['A', 'B', 'C', 'D'];

@Component
export struct GCollatz {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（lives）：MISS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.livesNow(MISS);
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  onFinish: (r: GameResult) => void = () => {};

  @State private n: number = 0;          // 当前值
  @State private start: number = 0;      // 起点
  @State private opts: number[] = [];
  @State private ans: number = -1;
  @State private picked: number = -1;
  @State private steps: number = 0;
  @State private bad: number = 0;
  @State private score: number = 0;
  @State private path: string = '';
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
    if (Hint.demoOnce('GCollatz')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  /** 宿主点了「换一局」 */
  onRestart(): void {
    this.diffTotal = GameDiff.livesNow(MISS);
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
    this.start = 10 + Math.floor(Math.random() * 90);      // 起点 10~99
    this.n = this.start;
    this.steps = 0;
    this.bad = 0;
    this.score = 0;
    this.over = false;
    this.won = false;
    this.finished = false;
    this.startAt = Date.now();
    this.path = String(this.start);
    this.ask();
    this.msg = TG('偶数 ÷2 · 奇数 ×3＋1，推到 1');
  }

  private evenNext(v: number): number {
    return v % 2 === 0 ? Math.floor(v / 2) : v * 3 + 1;
  }


  /**
   * ★ 2026-10-23 第二期：考拉兹提示
   *
   * 规则只有两条：偶数 ÷ 2，奇数 × 3 + 1。
   * ⇒ 提示**只说明当前这个数该走哪条规则**，不直接给答案：
   *    「{n} 是奇数 ⇒ 用 3n+1」
   *    玩家自己算 3×7+1 = 22 —— 这才算帮他想。
   */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    const v: number = this.n;
    if (!(v > 0)) {
      return Hint.none('none');
    }
    if (v % 2 === 0) {
      return Hint.make([],
        TG2('{0} 是偶数 ⇒ 用「除以 2」这条规则', String(v)),
        TG2('{0} is even ⇒ use the "divide by 2" rule', String(v)), t0);
    }
    return Hint.make([],
      TG2('{0} 是奇数 ⇒ 用「乘 3 加 1」这条规则', String(v)),
      TG2('{0} is odd ⇒ use the "×3 + 1" rule', String(v)), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一步算不出来'));
  }

  private ask(): void {
    const correct: number = this.evenNext(this.n);
    const pool: number[] = this.n % 2 === 0
      ? [this.n * 3 + 1, this.n - 1, Math.floor(this.n / 2) + 1, this.n + 2]
      : [Math.floor(this.n / 2), this.n * 2 + 1, this.n + 1, this.n * 3 - 1];
    const opts: number[] = [correct];
    for (let i = 0; i < pool.length && opts.length < 4; i++) {
      if (pool[i] > 0 && pool[i] !== this.n && opts.indexOf(pool[i]) < 0) {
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

  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    if (this.picked >= 0) {
      return true;              // 这题答过了，等 setTimeout 进下一题
    }
    // ★ 2026-11-08 代打「不抄答案」：屏幕上是**当前值 n**，规则是考拉兹
    //   ⇒ 偶数 → n/2、奇数 → 3n+1（`evenNext` 就是这个规则，不是答案字段）
    const want: number = this.evenNext(this.n);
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
      this.score += 60;
      this.msg = this.n % 2 === 0
        ? TG2('✅ {0} 是偶数 → ÷2', this.n)
        : TG2('✅ {0} 是奇数 → ×3＋1', String(this.n));
    } else {
      this.bad = this.bad + 1;
      this.score = Math.max(0, this.score - 30);
      this.msg = TG2('❌ 错了（失误 {0}/{1}），正确答案已标绿', String(this.bad), String(this.diffTotal));
    }
    if (this.nextTo >= 0) {
      clearTimeout(this.nextTo);
    }
    this.nextTo = setTimeout(() => {
      this.nextTo = -1;
      this.step();
    }, NEXT_MS);
  }

  /** 无论是答对还是答错，都按正确的下一步往前走（答错只记失误） */
  private step(): void {
    if (this.over) {
      return;
    }
    const nxt: number = this.evenNext(this.n);
    this.n = nxt;
    this.steps = this.steps + 1;
    this.path = this.path + ' → ' + String(nxt);
    if (this.path.length > 60) {
      this.path = '… ' + this.path.substring(this.path.length - 58);
    }
    if (this.bad >= this.diffTotal) {
      this.over = true;
      this.won = false;
      this.msg = TG2('💥 错满 {0} 次，停在 {1}',Digits(String(this.diffTotal), this.langCode), String(nxt));
      this.finish(false);
      return;
    }
    if (nxt === 1) {
      this.over = true;
      this.won = true;
      this.msg = TG2('🎉 从 {0} 推到 1，共 {1} 步！',Digits(String(this.start), this.langCode),Digits(String(this.steps), this.langCode));
      this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
      return;
    }
    this.ask();
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    const r: GameResult = {
      gameId: 'collatz',
      solved: solved,
      score: solved ? Math.max(100, 800 - this.bad * 150 - this.steps * 4) : this.score,
      durationMs: Date.now() - this.startAt,
      levelReached: this.steps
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
    Column({ space: Space.xs }) {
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

      Column({ space: Space.xs }) {
        Text(Digits(String(this.n), this.langCode))
          // 2026-11-13 真机截图：选项 `D 76` 底部被切 + 提示行几乎不见
          //   按判据 1886：动上方（题卡中央的大号数字），不动底部选项
          .fontSize(Bp.isShort() ? FontSize.xxl : FontSize.hero)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.n % 2 === 0 ? Palette.teal : Palette.orange)
        Text(this.n % 2 === 0 ? TG('偶数 → 下一步是 ÷2') : TG('奇数 → 下一步是 ×3＋1'))
          .fontSize(FontSize.sm)
          .fontColor(this.theme.inkSoft)
      }
      .width('100%')
      .padding(Space.lg)
      .backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg)
      .shadow(Shadow.card)

      // ★ 2026-11-15（判据 2723/2724/2725）：与前两款同模板 ⇒ 2×2
      Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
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
          .width('48%')   // ★ 2×2：每项半宽
          .height(Cell.of(Bp.isShort() ? 34 : 52))
          .margin({ bottom: Space.sm })   // ★ Flex 没有 space 参数
          .padding({ left: Space.md, right: Space.md })
          .backgroundColor(this.optBg(i))
          .borderRadius(Radius.md)
          .shadow(Shadow.card)
          .animation({ duration: Motion.fast, curve: Motion.snap() })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L424'; })
          .onBlur(() => { if (this.tvFocus === 'L424') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L424'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick(i); }); })
          .onClick(() => {
            Haptics.tick();
            this.pick(i);
          })
        }, (i: number) => 'cz' + i)
      }
      .width('100%')

      Text(this.path)
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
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
        // ★ 2026-10-24 修：这两个按钮是 Column 的**直接子元素**，
        //   不是 Row 里的兄弟。Column 里 layoutWeight 分配的是**高度**，
        //   配上 height(44) 直接被压成 0 ⇒ 按钮渲染不出来（真机实测：dump 里根本没有它）。
        //   ⇒ 改成 width('100%') + height，与「换个数」保持一致。
        .width('100%')
        .height(Cell.of(Bp.isShort() ? 24 : 46))   // ★ 2026-11-19（判据 3059）：矮屏 `34 → 24`（分两步 `34→28→24`）—— 两个按钮共省约 `54px`，
        //   盖住那 `16px` 的越线。⚠️ `margin` 在这个 `Stack` 里被忽略（试过、坐标一字未变）⇒ 只能改自身尺寸。
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L459'; })
        .onBlur(() => { if (this.tvFocus === 'L459') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L459'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
        .onClick(() => {
          this.askHint();
        })
      Button(this.over ? (this.won ? TG('已通关 🎉') : TG('再来一局')) : TG('换个数'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md)
        .fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.teal))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.teal).animation({ duration: Motion.fast, curve: Motion.snap() })
        .borderRadius(Radius.md)
        .width('100%')
        .height(Cell.of(Bp.isShort() ? 24 : 46))   // ★ 同上（另一个按钮，同一个改动）

        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L473'; })
        .onBlur(() => { if (this.tvFocus === 'L473') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L473'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })

      Text(TG('提示：考拉兹猜想 —— 任何正整数这样算下去最终都会落到 1'))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
        .width('100%')
        // ★ 2026-11-22（判据 3123）：**横屏**这行提示被屏底切掉（截图确认真缺陷）。
        //   横屏只有 533vp，这行属于「次要说明」⇒ 按仓库既有做法在矮屏隐藏；
        //   竖屏（798.7vp）空间充足，逐字不变。
        .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }

  /** kind: 0=起点 1=步数 2=失误 */
  @Builder
  stat(kind: number) {
    Column({ space: 2 }) {
      Text(kind === 0 ? TG('起点') : (kind === 1 ? TG('步数') : TG('失误')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
      Text(kind === 0 ? String(this.start)
        : (kind === 1 ? String(this.steps) : this.bad + '/' + this.diffTotal))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(kind === 2 && this.bad > 0 ? Palette.rose : this.theme.ink)
    }
    .layoutWeight(1)
    .padding(Space.sm)
    .backgroundColor(this.theme.surface)
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }
}
