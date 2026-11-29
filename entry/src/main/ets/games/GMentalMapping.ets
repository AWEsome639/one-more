/**
 * 心理地图 —— 构建空间地图
 *
 * 玩法：屏幕先亮出几个地点（emoji）的位置，记住后它们隐去；
 * 然后按提示「从 A 走到 B 要往哪个方向」，凭记忆在九宫格上点出方向。
 * 答对越多分越高，答错 3 次结束。
 *
 * 原创实现（拾海 2026-10-10）。
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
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

const N = 3;              // 3×3 地图
const CELLS = N * N;
const SPOTS = 4;          // 记住 4 个地点（难度会覆盖它）
const DIRS = ['↖', '↑', '↗', '←', '', '→', '↙', '↓', '↘'];
const EMOJIS = ['🏠', '🌳', '⛲', '🏫', '🏪', '🚏', '🏥', '🏦', '🎪'];

@Component
export struct GMentalMapping {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：要记住几个地点（简单 3 / 普通 4 / 困难 6）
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
  @State private spotCount: number = GameDiff.pick(3, 4, 6);
  onFinish: (r: GameResult) => void = () => {};

  @State private spots: string[] = [];     // 每格放什么（'' = 空）
  @State private px: number = 0;
  @State private py: number = 0;
  @State private tx: number = 0;
  @State private ty: number = 0;
  @State private showMap: boolean = true;
  /**
   * ★★★ 2026-11-08 代打「不抄答案」：
   *   原来 `answerDir()` 直接用 `tx/ty`（**地图藏起来后玩家看不到的目标坐标**）。
   *   ⇒ 改成 AI 只记「地图亮着那 3 秒里看见的摆法」（`aiSpots`），
   *     作答时先看**屏幕题面**问的是哪个 emoji（`spots[ty*N+tx]` 那一格的内容），
   *     再从**自己的记忆**里找回它的格子坐标，算方向。
   */
  private aiSpots: string[] = [];
  @State private asked: number = 0;
  @State private right: number = 0;
  @State private wrong: number = 0;
  /** ★ 错误抖动 */
  @State private shakeX: number = 0;
  @State private over: boolean = false;
  @State private lastOk: number = 0;       // 0 无 1 对 2 错
  private startAt: number = 0;
  private timerId: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GMentalMapping')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.spotCount = GameDiff.pick(3, 4, 6);
    this.reset();
  }

  aboutToDisappear(): void {
    if (this.timerId >= 0) {
      clearTimeout(this.timerId);
      this.timerId = -1;
    }
  }

  private reset(): void {
    const s: string[] = new Array<string>(CELLS).fill('');
    const pool: string[] = EMOJIS.slice();
    for (let i = 0; i < this.spotCount; i++) {
      const p: number = Math.floor(Math.random() * pool.length);
      const e: string = pool[p];
      pool.splice(p, 1);
      let c: number = Math.floor(Math.random() * CELLS);
      while (s[c] !== '') {
        c = Math.floor(Math.random() * CELLS);
      }
      s[c] = e;
    }
    this.spots = s;
    this.px = 0;
    this.py = 0;
    this.asked = 0;
    this.right = 0;
    this.wrong = 0;
    this.over = false;
    this.lastOk = 0;
    this.startAt = Date.now();
    this.showMap = true;
    this.pickTarget();

    if (this.timerId >= 0) {
      clearTimeout(this.timerId);
    }
    // 3 秒后把地图藏起来
    this.timerId = setTimeout(() => {
      this.aiSpots = this.spots.slice();   // ★ 地图消失的一瞬：AI 把"刚看到的"记下来
      this.showMap = false;
      this.timerId = -1;
    }, 3000);
  }

  /** 随机挑一个目的地（不等于当前位置） */
  private pickTarget(): void {
    let c: number = Math.floor(Math.random() * CELLS);
    let guard: number = 0;
    while ((Math.floor(c / N) === this.py && c % N === this.px) && guard < 40) {
      c = Math.floor(Math.random() * CELLS);
      guard++;
    }
    this.tx = c % N;
    this.ty = Math.floor(c / N);
  }

  /** 当前位置指向目的地的大致方向（八方向） */
  private answerDir(): number {
    const dx: number = this.tx - this.px;
    const dy: number = this.ty - this.py;
    const sx: number = dx === 0 ? 0 : (dx > 0 ? 1 : -1);
    const sy: number = dy === 0 ? 0 : (dy > 0 ? 1 : -1);
    return (sy + 1) * 3 + (sx + 1);
  }

  /** 提示：直接报答案（心象映射，下标） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const k: number = this.answerDir();
    return Hint.make([k],
      TG2('答案是第 {0} 个', String(k + 1)),
      TG2('The answer is option {0}', String(k + 1)), t0);
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 答案：this.answerDir()   ｜ 守卫取自它自己的 if (...) { return; }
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

  /** 用「记忆里的地图」找目标 emoji 的位置，再算方向（八方向下标） */
  private aiDir(): number {
    const want: string = this.spots.length > this.ty * N + this.tx
      ? this.spots[this.ty * N + this.tx] : '';
    if (want.length === 0) {
      return -1;
    }
    let at: number = -1;
    for (let i = 0; i < this.aiSpots.length; i++) {
      if (this.aiSpots[i] === want) {
        at = i;
        break;
      }
    }
    if (at < 0) {
      return -1;
    }
    const dx: number = (at % N) - this.px;
    const dy: number = Math.floor(at / N) - this.py;
    const sx: number = dx === 0 ? 0 : (dx > 0 ? 1 : -1);
    const sy: number = dy === 0 ? 0 : (dy > 0 ? 1 : -1);
    return (sy + 1) * 3 + (sx + 1);
  }

  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    if (this.over || this.showMap) {
      return true;
    }
    const d: number = this.aiDir();
    if (d < 0) {
      return false;              // 没记住 ⇒ 停手（不读 tx/ty）
    }
    this.answer(d);
    return !this.over;
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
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

  private answer(idx: number): void {
    if (this.over || this.showMap) {
      return;
    }
    this.asked = this.asked + 1;
    if (idx === this.answerDir()) {
      this.right = this.right + 1;
      this.lastOk = 1;
      this.px = this.tx;
      this.py = this.ty;
      this.pickTarget();
      if (this.right >= 8) {
        this.finish(true);
      }
    } else {
      this.wrong = this.wrong + 1; this.shakeX = 8; setTimeout(() => { this.shakeX = -8; }, 60); setTimeout(() => { this.shakeX = 0; }, 120);
      this.lastOk = 2;
      if (this.wrong >= 3) {
        this.finish(false);
      }
    }
  }

  private finish(solved: boolean): void {
    this.over = true;
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish({
      gameId: 'mental_mapping', solved: solved,
      score: this.right * 60 - this.wrong * 20,
      durationMs: Date.now() - this.startAt
    });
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
      Row({ space: Space.lg }) {
        Column({ space: 2 }) {
        Text(Digits(String(this.right), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        }
        .layoutWeight(1)
        Column({ space: 2 }) {
        Text((String(this.wrong) + '/3')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        // ★ 错误抖动
        .translate({ x: this.shakeX })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        Text((TG('答错'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        }
        .layoutWeight(1)
        Column({ space: 2 }) {
        Text(Digits(String(this.asked), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.primary))
        Text((TG('题数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        }
        .layoutWeight(1)
      }
      .width('100%')

      Text(this.showMap
        ? TG('👀 记住这几个地点的位置…')
        : (this.over
          ? (this.right >= 8 ? TG('🎉 地图全记住了！') : TG('结束啦，再来一次？'))
          : TG2('从当前位置 🧍 到 {0} 该往哪走？', this.spots[this.ty * N + this.tx])))
        .fontSize(FontSize.sm)
        .fontColor(this.showMap ? Palette.amber : this.theme.inkSoft)
        .fontWeight(this.showMap ? FontWeight.Bold : FontWeight.Normal)

      // 地图
      Column({ space: 6 }) {
        ForEach([0, 1, 2], (r: number) => {
          Row({ space: 6 }) {
            ForEach([0, 1, 2], (c: number) => {
              Stack() {
              Text(this.shown((c), (r))).fontSize(FontSize.xxl)  // ★ 2026-10-14 改用常量（原来硬编码 ⇒ 大字模式下不变）
              }
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.theme.surface)
              .borderRadius(Radius.sm)
              .shadow(Shadow.card)
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              // ★ 2026-10-15 补动画：ForEach 重建的元素加 transition（否则是硬切）
              .transition(TransitionEffect.OPACITY.animation({ duration: Motion.fast, curve: Motion.snap() })
                .combine(TransitionEffect.scale({ x: 0.85, y: 0.85 })))
            }, (c: number) => 'c' + c)
          }
          .width('100%')
        }, (r: number) => 'r' + r)
      }
      .width('100%')
      .aspectRatio(1)
      // ★ 2026-10-30 平板横屏：正方形场地被宽度锁死（1280vp 宽 ⇒ 1280vp 高），
      //   超出 533vp 的屏高 ⇒ 场地被裁。限高让 aspectRatio 反推能装下的最大正方形。
      .constraintSize({ maxHeight: Bp.isShort() ? 120 : '50%' })
      // ★ 2026-11-16（判据 2820/2822）：原来大屏给 '70%'，竖屏折叠屏上
      //   网格 70%×608=426vp + 头部 85 + 统计/hint 60 + 方向键 150 = 721vp > 内容区 608vp
      //   ⇒ 方向键第二行被切（实测 blk=10/6992px、lowest=8px）。
      //   改 50%（304vp）后总计 ≈ 599vp。
      .padding(Space.sm)
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.md)

      // 方向键盘
      Column({ space: Space.xxs }) {
        Row({ space: Space.xs }) {
          Text(DIRS[(0)])
          .fontSize(FontSize.lg)
          .fontColor(false ? this.theme.inkFaint : this.theme.ink)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(Bp.isShort() ? Cell.of(34) : Cell.tap(38))
          .backgroundColor(false ? this.theme.surfaceAlt : this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .onClick(() => {
          Haptics.tick();
          this.answer((0));
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L408'; })
          .onBlur(() => { if (this.tvFocus === 'L408') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L408', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((0)); }); })
          Text(DIRS[(1)])
          .fontSize(FontSize.lg)
          .fontColor(false ? this.theme.inkFaint : this.theme.ink)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(Bp.isShort() ? Cell.of(34) : Cell.tap(38))
          .backgroundColor(false ? this.theme.surfaceAlt : this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .onClick(() => {
          Haptics.tick();
          this.answer((1));
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L424'; })
          .onBlur(() => { if (this.tvFocus === 'L424') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L424', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((1)); }); })
          Text(DIRS[(2)])
          .fontSize(FontSize.lg)
          .fontColor(false ? this.theme.inkFaint : this.theme.ink)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(Bp.isShort() ? Cell.of(34) : Cell.tap(38))
          .backgroundColor(false ? this.theme.surfaceAlt : this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .onClick(() => {
          Haptics.tick();
          this.answer((2));
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L440'; })
          .onBlur(() => { if (this.tvFocus === 'L440') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L440', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((2)); }); })
        }
        Row({ space: Space.xs }) {
          Text(DIRS[(3)])
          .fontSize(FontSize.lg)
          .fontColor(false ? this.theme.inkFaint : this.theme.ink)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(Bp.isShort() ? Cell.of(34) : Cell.tap(38))
          .backgroundColor(false ? this.theme.surfaceAlt : this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .onClick(() => {
          Haptics.tick();
          this.answer((3));
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L458'; })
          .onBlur(() => { if (this.tvFocus === 'L458') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L458', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((3)); }); })
          Text(DIRS[(4)])
          .fontSize(FontSize.lg)
          .fontColor(true ? this.theme.inkFaint : this.theme.ink)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(Bp.isShort() ? Cell.of(34) : Cell.tap(38))
          .backgroundColor(true ? this.theme.surfaceAlt : this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .onClick(() => {
          Haptics.tick();
          this.answer((4));
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L474'; })
          .onBlur(() => { if (this.tvFocus === 'L474') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L474', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((4)); }); })
          Text(DIRS[(5)])
          .fontSize(FontSize.lg)
          .fontColor(false ? this.theme.inkFaint : this.theme.ink)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(Bp.isShort() ? Cell.of(34) : Cell.tap(38))
          .backgroundColor(false ? this.theme.surfaceAlt : this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .onClick(() => {
          Haptics.tick();
          this.answer((5));
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L490'; })
          .onBlur(() => { if (this.tvFocus === 'L490') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L490', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((5)); }); })
        }
        Row({ space: Space.xs }) {
          Text(DIRS[(6)])
          .fontSize(FontSize.lg)
          .fontColor(false ? this.theme.inkFaint : this.theme.ink)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(Bp.isShort() ? Cell.of(34) : Cell.tap(38))
          .backgroundColor(false ? this.theme.surfaceAlt : this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .onClick(() => {
          Haptics.tick();
          this.answer((6));
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L508'; })
          .onBlur(() => { if (this.tvFocus === 'L508') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L508', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((6)); }); })
          Text(DIRS[(7)])
          .fontSize(FontSize.lg)
          .fontColor(false ? this.theme.inkFaint : this.theme.ink)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(Bp.isShort() ? Cell.of(34) : Cell.tap(38))
          .backgroundColor(false ? this.theme.surfaceAlt : this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .onClick(() => {
          Haptics.tick();
          this.answer((7));
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L524'; })
          .onBlur(() => { if (this.tvFocus === 'L524') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L524', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((7)); }); })
          Text(DIRS[(8)])
          .fontSize(FontSize.lg)
          .fontColor(false ? this.theme.inkFaint : this.theme.ink)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(Bp.isShort() ? Cell.of(34) : Cell.tap(38))
          .backgroundColor(false ? this.theme.surfaceAlt : this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .onClick(() => {
          Haptics.tick();
          this.answer((8));
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L540'; })
          .onBlur(() => { if (this.tvFocus === 'L540') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L540', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((8)); }); })
        }
      }
      .width('100%')

      if (this.lastOk !== 0) {
        Text(this.lastOk === 1 ? TG('✅ 对了') : TG('❌ 错了，它在另一边'))
          .fontSize(FontSize.sm)
          .fontColor(this.lastOk === 1 ? Palette.emerald : Palette.rose)
      }


      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Palette.primaryInk)
        .backgroundColor(Palette.primary).borderRadius(Radius.md)
        .width('100%').height(Cell.of(Bp.height < 600 ? 36 : 44))
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L563'; })
        .onBlur(() => { if (this.tvFocus === 'L563') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L563'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width(Math.min(Bp.width - 2 * Space.lg, Math.max(140, Bp.height - 360)))
    .height('100%')
    .padding(Space.md)
  }





  private shown(c: number, r: number): string {
    if (this.px === c && this.py === r) {
      return '🧍';
    }
    if (this.showMap) {
      return this.spots[r * N + c];
    }
    if (this.over) {
      return this.spots[r * N + c];
    }
    return '';
  }


}
