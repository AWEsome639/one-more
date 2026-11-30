/**
 * 分形探索 —— 曼德博集合 🌀
 *
 * 每一题随机给一个放大后的局部图，中心点用 ＋ 标出（其实就是画面正中）。
 * 玩法：判断中心那个点属不属于曼德博集合（迭代不逃逸 = 属于）。
 * 胜负：8 题答对 ≥ 5 题 = 通关
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const GW: number = 16;      // 横向格子
const GH: number = 12;      // 纵向格子
const MAXIT: number = 120;
const ROUNDS: number = 8;
const PASS: number = 5;
const VIEW_H: number = 0.5; // 视野高度（复平面单位）

const RAMP: string[] = [
  '#FDE68A', '#FCD34D', '#FBBF24', '#FB923C', '#F97316', '#EF4444',
  '#EC4899', '#A855F7', '#6366F1', '#0EA5E9', '#0D9488'
];

/** 逃逸迭代次数；等于 MAXIT 表示没逃逸（视为在集合内） */
function escapeIter(cx: number, cy: number): number {
  let zx: number = 0;
  let zy: number = 0;
  let i: number = 0;
  while (i < MAXIT && zx * zx + zy * zy <= 4) {
    const t: number = zx * zx - zy * zy + cx;
    zy = 2 * zx * zy + cy;
    zx = t;
    i++;
  }
  return i;
}

function fracColor(it: number): string {
  if (it >= MAXIT) {
    return '#0B0B14';
  }
  let k: number = Math.floor(it / 6);
  if (k >= RAMP.length) {
    k = RAMP.length - 1;
  }
  return RAMP[k];
}

@Component
export struct GMandelbrot {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：ROUNDS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(ROUNDS);
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: string[] = [];
  @State private round: number = 0;
  @State private correct: number = 0;
  @State private phase: number = 0;      // 0 = 等作答，1 = 已作答
  @State private inside: boolean = false;
  @State private iter: number = 0;
  @State private lastRight: boolean = false;
  @State private over: boolean = false;
  /** ★ 2026-11-08 重入闩锁（结算函数可能被多路径调用；over 由调用方先置，不能用它做守卫） */
  private settled: boolean = false;
  @State private won: boolean = false;

  private cx: number = -0.5;
  private cy: number = 0;
  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GMandelbrot')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
    this.reset();
  }

  private reset(): void {
    this.round = 0;
    this.correct = 0;
    this.over = false;
    this.settled = false;
    this.won = false;
    this.startAt = Date.now();
    this.newRound();
  }

  private newRound(): void {
    this.round = this.round + 1;
    const wantInside: boolean = Math.random() < 0.5;
    let sx: number = wantInside ? -0.5 : 1.0;
    let sy: number = wantInside ? 0 : 1.0;
    for (let k = 0; k < 400; k++) {
      const x: number = -1.6 + Math.random() * 2.2;
      const y: number = -1.1 + Math.random() * 2.2;
      const it: number = escapeIter(x, y);
      if (wantInside && it >= MAXIT) {
        sx = x;
        sy = y;
        break;
      }
      if (!wantInside && it >= 6 && it < 70) {
        sx = x;
        sy = y;
        break;
      }
    }
    this.cx = sx;
    this.cy = sy;
    this.iter = escapeIter(sx, sy);
    this.inside = this.iter >= MAXIT;
    this.buildImage();
    this.phase = 0;
  }

  private buildImage(): void {
    const viewW: number = VIEW_H * GW / GH;
    const dx: number = viewW / GW;
    const dy: number = VIEW_H / GH;
    const out: string[] = [];
    for (let r = 0; r < GH; r++) {
      const y: number = this.cy - VIEW_H / 2 + (r + 0.5) * dy;
      for (let c = 0; c < GW; c++) {
        const x: number = this.cx - viewW / 2 + (c + 0.5) * dx;
        out.push(fracColor(escapeIter(x, y)));
      }
    }
    this.cells = out;
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 布尔直取：曼德博集合，答案就在 this.inside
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
    if (this.phase === 1) {
      this.next();               // 已作答 ⇒ 替玩家按「下一题」
      return !this.over;
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 this.inside（答案）**：
    //   屏幕上给的是复平面点 (cx, cy) ⇒ 自己跑 Mandelbrot 迭代，看它会不会逃逸。
    const it: number = escapeIter(this.cx, this.cy);
    this.answer(it >= MAXIT);
    return !this.over;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.inside) {
      return Hint.make([],
        TG2('中心点在集合内 —— 迭代 {0} 次仍未逃逸', String(this.iter)),
        TG2('The centre is INSIDE the set — still bounded after {0} iterations', String(this.iter)), t0);
    }
    return Hint.make([],
      TG2('中心点在集合外 —— 第 {0} 次迭代就逃逸了', String(this.iter)),
      TG2('The centre is OUTSIDE the set — it escaped at iteration {0}', String(this.iter)), t0);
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

  private answer(sayInside: boolean): void {
    if (this.over || this.phase !== 0) {
      return;
    }
    this.phase = 1;
    this.lastRight = sayInside === this.inside;
    if (this.lastRight) {
      this.correct = this.correct + 1;
    }
  }

  private next(): void {
    if (this.phase !== 1) {
      return;
    }
    if (this.round >= this.diffTotal) {
      this.over = true;
      this.won = this.correct >= PASS;
      this.finish(this.won);
      return;
    }
    this.newRound();
  }

  private msg(): string {
    if (this.phase === 0) {
      return TG('画面正中的那个点，在集合内还是集合外？');
    }
    const head: string = this.lastRight ? TG('✅ 答对了！') : TG('❌ 答错了。');
    if (this.inside) {
      return head + TG2('中心点在集合内（迭代 {0} 次仍未逃逸）', String(this.iter));
    }
    return head + TG2('中心点在集合外（第 {0} 次迭代后逃逸）', String(this.iter));
  }

  private finish(solved: boolean): void {
    if (this.settled) {
      return;
    }
    const r: GameResult = {
      gameId: 'mandelbrot',
      solved: solved,
      score: this.correct * 120 + (solved ? 100 : 0),
      durationMs: Date.now() - this.startAt,
      levelReached: this.correct
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.settled = true;
    this.onFinish(r);
  }

  build() {
    Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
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
      Row({ space: Space.md }) {
        Column({ space: 2 }) {
        Text((TG('第几题'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.round) + '/' + String(this.diffTotal))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.correct), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('过关线'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((String(PASS) + TG(' 题'))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }
      .width('100%')

      Column({ space: 1 }) {
        ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], (r: number) => {
          Row({ space: 1 }) {
            ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15], (c: number) => {
              Row()
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.cells.length > (r * GW + c) ? this.cells[(r * GW + c)] : '#0B0B14').animation({ duration: Motion.fast, curve: Motion.snap() })
            }, (c: number) => 'x' + r + '-' + c)
          }
          .width('100%')
        }, (r: number) => 'y' + r)
      }
      // ★ 2026-11-15（判据 2759/2762）：12行×16列的方格网格，容器 `.width('100%')` 无上限
      //   ⇒ 每格 ~156px、近 12 行需 ~1872px ≫ 屏高 ⇒ **分形下部 4 行被切掉**（截图实证）。
      //   ⇒ 限宽到 1260px：每格 ~78px、近 12 行约 969px，装得下。
      // ★ 2026-11-23（Windows 复测）：420vp 上限只算了「12 行方格」本身（315vp），
      //   漏了上方 3 个统计卡 + 按钮行的 ~250vp ⇒ 棋盘底边 1600 被切（blk=2/48px，截图确认）。
      //   short 屏按剩余高度反推：约 330vp（12 行 ≈ 247vp，加头部 252vp ≈ 499vp < 533）。高屏不变。
      .width(Math.min(Bp.width - 2 * Space.lg, Bp.isShort() ? 330 : 420))
      .padding(Space.xs)
      .backgroundColor('#0B0B14')
      .borderRadius(Radius.md)
      .shadow(Shadow.card)

      Text(this.msg())
        .fontSize(FontSize.sm)
        .fontColor(this.phase === 1 ? (this.lastRight ? Palette.emerald : Palette.rose) : this.theme.inkSoft)
        .textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      if (this.phase === 0) {
        Row({ space: Space.md }) {
          Button(TG('在集合内'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
            .fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.violet))
            .backgroundColor(Palette.violet).borderRadius(Radius.md)
            .layoutWeight(1).height(Cell.tap(44))
            .enabled(!this.over)
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L408'; })
            .onBlur(() => { if (this.tvFocus === 'L408') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L408'))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(true); }); })
            .onClick(() => {
              Haptics.tap();
              this.answer(true);
            })
          Button(TG('在集合外'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
            .fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.orange))
            .backgroundColor(Palette.orange).borderRadius(Radius.md)
            .layoutWeight(1).height(Cell.tap(44))
            .enabled(!this.over)
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L421'; })
            .onBlur(() => { if (this.tvFocus === 'L421') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L421'))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(false); }); })
            .onClick(() => {
              Haptics.tap();
              this.answer(false);
            })
        }
        .width('100%')
        // ★ 2026-10-14 动效：作答后按钮淡出（原来是硬切）
        .transition(TransitionEffect.OPACITY
          .combine(TransitionEffect.scale({ x: 0.94, y: 0.94 }))
          .animation({ duration: Motion.fast, curve: Motion.spring() }))
      } else {
        Button(this.round >= this.diffTotal ? TG('看结果') : TG('下一题'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md).fontColor(Palette.primaryInk)
          .backgroundColor(Palette.primary).borderRadius(Radius.md)
          .width('100%').height(Cell.tap(44))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L440'; })
          .onBlur(() => { if (this.tvFocus === 'L440') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L440'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.next(); }); })
          .onClick(() => {
            Haptics.tap();
            this.next();
          })
      }

      
      
      
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(this.theme.ink)
        .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
        .width('100%').height(Cell.tap(44))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L457'; })
        .onBlur(() => { if (this.tvFocus === 'L457') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L457'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
  }




}
