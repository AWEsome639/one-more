/** 算术链（Arithmetic Chain）—— 连续运算达目标
 *  玩法：从起始数出发依次点运算符，≤ 4 步落到目标数。过关判据：5 关过 4 关
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { DemoBar } from '../components/DemoBar';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { Bp } from '../core/Bp';
import { ProgressStore } from '../core/ProgressStore';
import { TG, TG2 } from '../core/GameI18n';
// ★ 2026-10-23 第二期：通用提示层
import { Hint, HintResult } from '../ai/Hint';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const LEVELS: number = 5;
const PASS: number = 4;
const MAXSTEP: number = 4;

interface Op { kind: number; value: number; label: string }
interface Stage { start: number; target: number; palette: Op[] }

function opPool(): Op[] {
  const base: Op[] = [
    { kind: 0, value: 1, label: '+1' }, { kind: 0, value: 2, label: '+2' },
    { kind: 0, value: 3, label: '+3' }, { kind: 0, value: 4, label: '+4' },
    { kind: 1, value: 1, label: '-1' }, { kind: 1, value: 2, label: '-2' },
    { kind: 1, value: 3, label: '-3' }, { kind: 2, value: 2, label: '×2' },
    { kind: 2, value: 3, label: '×3' }
  ];
  for (let i = base.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: Op = base[i];
    base[i] = base[j];
    base[j] = t;
  }
  return [base[0], base[1], base[2], base[3]];
}

function apply(v: number, o: Op): number {
  if (o.kind === 0) { return v + o.value; }
  if (o.kind === 1) { return v - o.value; }
  return v * o.value;
}

function makeStage(): Stage {
  const pal: Op[] = opPool();
  const start: number = 2 + Math.floor(Math.random() * 9);
  for (let attempt = 0; attempt < 40; attempt++) {
    let v: number = start;
    let bad: boolean = false;
    for (let s = 0; s < 3; s++) {
      v = apply(v, pal[Math.floor(Math.random() * pal.length)]);
      if (v < 1 || v > 400) { bad = true; break; }
    }
    if (!bad && v !== start) { return { start: start, target: v, palette: pal }; }
  }
  return { start: 3, target: 24, palette: pal };
}

@Component
export struct GArithmeticChain {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：LEVELS 按难度换算（简单/普通/困难）
  /** 代打计时器（-1 = 未运行）。必须 @State，按钮文字才会变 */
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
  @State private diffTotal: number = GameDiff.sizeNow(LEVELS);
  onFinish: (r: GameResult) => void = () => {};

  @State private stage: Stage = { start: 3, target: 24, palette: [] };
  @State private value: number = 3;
  @State private steps: number = 0;
  @State private level: number = 0;
  @State private clears: number = 0;
  @State private score: number = 0;
  @State private over: boolean = false;
  /** ★ 2026-11-08 重入闩锁（结算函数可能被多路径调用；over 由调用方先置，不能用它做守卫） */
  private settled: boolean = false;
  @State private tip: string = TG(TG(TG('点运算符，凑到目标数')));
  @State private chain: string[] = [];

  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★★★ 2026-11-08（退出恢复最小版）：从上次玩到的那一关接着玩
    //   ★ 本款 level 是 **0 基**，记录里存 1 基 ⇒ 恢复时 -1。只在本局首次进入时恢复。
    // ★ 每进程只恢复一次：`再来一局` 会重建组件、`aboutToAppear` 会再跑 —— 不设闸门就会破坏「再来一局 = 从头」
    const lastLv: number = ProgressStore.shouldRestoreNow('arithmetic_chain') ? ProgressStore.lastLevel('arithmetic_chain') : 0;
    if (lastLv >= 1 && lastLv <= this.diffTotal) {
      this.level = lastLv - 1;
      this.load(this.level);
    }
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GArithmeticChain')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(LEVELS);
     this.reset(); }


  /**
   * ★ 2026-10-23 第二期：算术链提示（真求解器）
   *
   * 4 个运算、最多 4 步 ⇒ 状态空间最多 4⁴ = 256 条路径，
   * 直接 DFS 找一条从当前值走到目标值的路径。
   * ⇒ 提示给出**完整的一串运算**，玩家照着点就能到。
   *
   * 上限：depth ≤ MAXSTEP - this.steps，节点数 ≤ 256，远远低于 500ms 预算。
   */
  private solvePath(v: number, depth: number, acc: Op[]): Op[] | null {
    if (v === this.stage.target) {
      return acc.slice();
    }
    if (depth <= 0) {
      return null;
    }
    for (let i = 0; i < this.stage.palette.length; i++) {
      const o: Op = this.stage.palette[i];
      const nv: number = apply(v, o);
      if (nv < 0 || nv > 999) {
        continue;                   // 越界不探索，避免无意义路径
      }
      acc.push(o);
      const r: Op[] | null = this.solvePath(nv, depth - 1, acc);
      acc.pop();
      if (r !== null) {
        return r;
      }
    }
    return null;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    const left: number = MAXSTEP - this.steps;
    if (left <= 0) {
      return Hint.none('none');
    }
    const path: Op[] | null = this.solvePath(this.value, left, []);
    if (path === null || path.length === 0) {
      return Hint.none('none');
    }
    let zh: string = '';
    let en: string = '';
    for (let i = 0; i < path.length; i++) {
      if (i > 0) {
        zh += TG('，然后 ');
        en += ', then ';
      }
      zh += path[i].label;
      en += path[i].label;
    }
    return Hint.make([],
      TG2('{0} 步就能到：{1}', String(path.length), zh),
      TG2('{0} step(s) to the goal: {1}', String(path.length), en), t0);
  }

  private askHint(): void {
    // ★★★ 2026-11-01 真机排查抓到（批量改造的残留）：
    //   这 16 款用的是**自绘按钮行**（不是 HintBar），所以 HintBar 那套 `disabled` 保护没轮到它们。
    //   后果：演示期间按「提示」会在正在变化的棋盘上算 computeHint（结果不可靠）；
    //         按「AI 代打」会**再起一个计时器**，和演示计时器同时改棋盘 ⇒ 局面乱套。
    //   ⇒ 这里让「先停演示，再执行」—— 比禁用更符合直觉（用户想操作就给他操作）。
    if (this.demoId >= 0) { this.demoStop(); }
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一步算不出来'));
  }

  private reset(): void {
    this.startAt = Date.now();
    this.level = 0;
    this.clears = 0;
    this.score = 0;
    this.over = false;
    this.settled = false;
    this.tip = TG(TG(TG('点运算符，凑到目标数')));
    this.load(0);
  }

  private load(lv: number): void {
    this.stage = makeStage();
    this.value = this.stage.start;
    this.steps = 0;
    this.chain = [];
  }

  /**
   * ★★ 2026-10-24 第二期：AI 代打（一次走一步）
   */
  // ═══════════ 演示动画（项目 C）═══════════
  // ★ 两条退出路径：
  //   ① 演完 6 步（demoFinish）⇒ **必须 reset()**：成绩/记录回到干净开局
  //   ② 玩家碰了（demoStop）  ⇒ **不 reset**：他们那一下就是要开始玩
  // ═══════════ 演示动画 · 三拍（2026-11-01）
  // ★ 旧版 `demoStep()` 一个 tick 直接 `autoStep()`，匀速连发 ⇒ 玩家看不出在演什么。
  // ★ 新版三拍：引导(720) → 执行(280) → 结果(1150)，3 轮 ≈ 6.5 秒。
  // ★ 引导拍的文案用**本游戏自己的 computeHint()** —— 它本来就知道该指哪里。
  // ★ 演示期间按钮置灰（本页 demoId 直传），结束后 reset 回干净开局。
  private demoBeat(): number {
    if (this.demoId < 0) { return -1; }

    if (this.demoPhase === 0) {
      if (this.demoRound >= 3) { this.demoFinish(); return -1; }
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
    this.reset();
  }

  private demoStop(): void {
    this.demoFinish();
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
    const left: number = MAXSTEP - this.steps;
    if (left <= 0) {
      return false;
    }
    const path: Op[] | null = this.solvePath(this.value, left, []);
    if (path === null || path.length === 0) {
      return false;
    }
    // 找到第一步在 palette 里的下标
    const first: Op = path[0];
    let k: number = -1;
    for (let i = 0; i < this.stage.palette.length; i++) {
      const o: Op = this.stage.palette[i];
      if (o.kind === first.kind && o.value === first.value) {
        k = i;
        break;
      }
    }
    if (k < 0) {
      return false;
    }
    this.tap(k);
    return !this.over;
  }

  private askAuto(): void {
    if (LanRace.isRacing()) { return; }   // 联机禁用（奥森硬约束）
    // ★★★ 2026-11-01 真机排查抓到（批量改造的残留）：
    //   这 16 款用的是**自绘按钮行**（不是 HintBar），所以 HintBar 那套 `disabled` 保护没轮到它们。
    //   后果：演示期间按「提示」会在正在变化的棋盘上算 computeHint（结果不可靠）；
    //         按「AI 代打」会**再起一个计时器**，和演示计时器同时改棋盘 ⇒ 局面乱套。
    //   ⇒ 这里让「先停演示，再执行」—— 比禁用更符合直觉（用户想操作就给他操作）。
    if (this.demoId >= 0) { this.demoStop(); }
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

  private tap(k: number): void {
    if (this.over || k >= this.stage.palette.length) { return; }
    const o: Op = this.stage.palette[k];
    const v: number = apply(this.value, o);
    if (v < -999 || v > 999) {
      this.tip = TG(TG(TG('数值太大，换一步试试')));
      return;
    }
    this.value = v;
    this.steps++;
    const step: string[] = this.chain.slice();
    step.push(o.label);
    this.chain = step;
    if (v === this.stage.target) {
      this.clears++;
      this.score += 10;
      this.next(TG2('✓ 第 {0} 关达成', String(this.level + 1)));
      return;
    }
    if (this.steps >= MAXSTEP) {
      this.next(TG2('✗ 第 {0} 关步数用尽', String(this.level + 1)));
      return;
    }
    if (v > this.stage.target) {
      this.tip = TG2('现在 {0}，比目标大了', String(v));
    } else {
      this.tip = TG2('现在 {0}，还差 {1}', String(v), String(this.stage.target - v));
    }
  }

  private next(msg: string): void {
    this.level++;
    // ★ 2026-11-08（退出恢复最小版）：记下当前关卡（1 基；打完最后一关就清零，下次从头）
    ProgressStore.saveLastWhere('arithmetic_chain', this.level < this.diffTotal ? this.level + 1 : 0,
      String(GameDiff.of('arithmetic_chain')));
    if (this.level >= this.diffTotal) {
      this.over = true;
      this.tip = TG2('{0}｜共过 {1}/{2} 关', msg, String(this.clears), String(this.diffTotal));
      // ★ 第八批：简单 4 关要 4 清（满分），按关数缩放。
    this.finish(this.clears >= Math.max(1, Math.round(PASS * this.diffTotal / LEVELS)));
      return;
    }
    this.load(this.level);
    this.tip = TG2('{0}，继续第 {1} 关', msg, String(this.level + 1));
  }

  private finish(solved: boolean): void {
    if (this.settled) {
      return;
    }
    const res: GameResult = {
      gameId: 'arithmetic_chain', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.clears
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.settled = true;
    this.onFinish(res);
  }

  build() {
    Column({ space: Bp.height < 600 ? Space.sm : Space.md }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('关卡'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(Math.min(this.level + 1, this.diffTotal)) + '/' + String(this.diffTotal))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG(TG('已过')))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.clears), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')

      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG(TG('起点')))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.stage.start))).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor((this.theme.surface))
        }.layoutWeight(1).padding(Space.md).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        Column({ space: 2 }) {
        Text((TG(TG('现在')))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.value), this.langCode)).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }.layoutWeight(1).padding(Space.md).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        Column({ space: 2 }) {
        Text((TG('目标'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.stage.target))).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }.layoutWeight(1).padding(Space.md).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        .animation({ duration: Motion.fast, curve: Motion.snap() })
      }.width('100%')

      Text(this.chain.length > 0 ? this.chain.join('  →  ') : TG('还没有任何运算'))
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center)

      Text(this.tip).fontSize(FontSize.sm).fontColor(this.theme.inkFaint).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Column({ space: Space.sm }) {
        Row({ space: Space.sm }) {
          Button((0) < this.stage.palette.length ? this.stage.palette[(0)].label : '—')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xl)
          .fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
          .layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56)).enabled(!this.over && (0) < this.stage.palette.length).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L424'; })
          .onBlur(() => { if (this.tvFocus === 'L424') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L424')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.tap((0)); }); }).onClick(() => { Haptics.tap(); this.tap((0)); })
          Button((1) < this.stage.palette.length ? this.stage.palette[(1)].label : '—')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xl)
          .fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
          .layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56)).enabled(!this.over && (1) < this.stage.palette.length).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L428'; })
          .onBlur(() => { if (this.tvFocus === 'L428') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L428')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.tap((1)); }); }).onClick(() => { Haptics.tap(); this.tap((1)); })
        }.width('100%')
        Row({ space: Space.sm }) {
          Button((2) < this.stage.palette.length ? this.stage.palette[(2)].label : '—')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xl)
          .fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
          .layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56)).enabled(!this.over && (2) < this.stage.palette.length).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L434'; })
          .onBlur(() => { if (this.tvFocus === 'L434') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L434')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.tap((2)); }); }).onClick(() => { Haptics.tap(); this.tap((2)); })
          Button((3) < this.stage.palette.length ? this.stage.palette[(3)].label : '—')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xl)
          .fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
          .layoutWeight(1).height(Cell.of(Bp.height < 600 ? 48 : 56)).enabled(!this.over && (3) < this.stage.palette.length).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L438'; })
          .onBlur(() => { if (this.tvFocus === 'L438') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L438')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.tap((3)); }); }).onClick(() => { Haptics.tap(); this.tap((3)); })
        }.width('100%')
      }.width('100%')

      Row({ space: Space.sm }) {
        Button(TG('提示'))
          .fontSize(FontSize.sm)
          .fontColor(Accent.inkOn(Palette.cyan))
          .backgroundColor(Palette.cyan)
          .borderRadius(Radius.md)
          // ★ 2026-11-21（判据 3109）：竖屏横向溢出 —— 这一行是「提示 + AI 代打(96) + 重开(120)」，
          //   而「提示」原来是 '.width('''100%''')' ⇒ 100% + 96 + 120 必然撑出屏右
          //   （截图确认：屏右缘露出一条紫色边，是重开被挤出去）。
          //   横屏时重开被 isShort() 隐藏 ⇒ 从不溢出 ⇒ 纯竖屏 bug。
          //   改成 layoutWeight(1)：吃掉剩余宽度 ⇒ 三个按钮都在屏内。
          .layoutWeight(1)
          .height(Cell.of(42))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L451'; })
          .onBlur(() => { if (this.tvFocus === 'L451') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L451'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
          .onClick(() => {
            this.askHint();
          })
        Button(LanRace.isRacing() ? TG('联机禁用')
          : (this.demoId >= 0 ? TG('演示中…') : (this.autoId >= 0 ? TG('停代打') : TG('AI 代打'))))
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md)
          .fontColor(Accent.inkOn(Palette.cyan))
          .backgroundColor(Palette.cyan)
          .borderRadius(Radius.md)
          .width(96)
          .height(Cell.of(Bp.height < 600 ? 36 : 44))
                    // ★★★ 2026-11-01 奥森硬约束：**AI 代打在联机对战中不能启用**
          //   这 16 款是自绘按钮行，HintBar 那套保护没走到它们身上
          .enabled(!LanRace.isRacing())
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L469'; })
          .onBlur(() => { if (this.tvFocus === 'L469') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L469'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askAuto(); }); })
          .onClick(() => {
            this.askAuto();
          })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.rose))
          .backgroundColor(Palette.rose).borderRadius(Radius.md).width(120).height(Cell.of(Bp.height < 600 ? 36 : 44)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L476'; })
          .onBlur(() => { if (this.tvFocus === 'L476') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L476')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
        Text(TG2("步数 {0}/{1}",Digits(String(this.steps), this.langCode),Digits(String(MAXSTEP), this.langCode))).fontSize(FontSize.xs).fontColor(this.theme.inkFaint)
      }.width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }






}
