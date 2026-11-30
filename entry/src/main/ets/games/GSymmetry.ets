/**
 * 对称 —— 看 4×4 图案，判断它关于哪条轴对称（每题正确答案只有一条）
 * 胜负：8 题答对 ≥ 6 ⇒ 通关　｜　进度：题号 / 答对 / 得分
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

const N: number = 4; const ROUNDS: number = 8; const PASS: number = 6; const FEED_MS: number = 900;
/** ★ 2026-11-26（i18n 审计）：模块级 TG 常量只在加载时求值一次，切语言后不更新。
 *  改为函数：渲染到哪取到哪（本文件引用已改成 AXES()）。 */
function AXES(): string[] {
  return [TG('左右对称'), TG('上下对称'), TG('主对角'), TG('副对角')];
}

function at(r: number, c: number, n: number): number { return r * n + c; }

/** 按指定轴生成对称图案 */
/**
 * ★★★ 2026-10-23 修：原来这里全部用模块常量 N（=4），
 *   但难度会改棋盘边长（简单 ×0.7→3 / 普通 4 / 困难 ×1.3→5），
 *   而**渲染用的是 diffTotal** ⇒ 生成 4×4、画 3×3 或 5×5 ⇒ 图案与判定全错。
 *   ⇒ 把边长当参数传进来。
 */
function buildSym(axis: number, n: number): number[] {
  const g: number[] = new Array<number>(n * n).fill(0);
  for (let r = 0; r < n; r++) {
    for (let c = 0; c < n; c++) {
      const v: number = Math.random() < 0.45 ? 1 : 0;
      g[at(r, c, n)] = v;
      if (axis === 0) { g[at(r, n - 1 - c, n)] = v; } else if (axis === 1) { g[at(n - 1 - r, c, n)] = v; } else if (axis === 2) { g[at(c, r, n)] = v; } else { g[at(N - 1 - c, N - 1 - r, n)] = v; }
    }
  }
  return g;
}
/** 该图案共有几条对称轴（==1 才算题目清晰） */
function axisCount(g: number[], size: number): number {
  let cnt: number = 0;
  for (let a = 0; a < 4; a++) {
    let ok: boolean = true;
    for (let r = 0; r < size; r++) {
      for (let c = 0; c < size; c++) {
        let m: number = at(r, size - 1 - c, size);
        if (a === 1) {
          m = at(size - 1 - r, c, size);
        } else if (a === 2) {
          m = at(c, r, size);
        } else if (a === 3) {
          m = at(size - 1 - c, size - 1 - r, size);
        }
        if (g[m] !== g[at(r, c, size)]) {
          ok = false;
        }
      }
    }
    if (ok) {
      cnt = cnt + 1;
    }
  }
  return cnt;
}
@Component
export struct GSymmetry {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：棋盘边长（原 N=4；简单 ×0.7 / 普通 ×1 / 困难 ×1.3）
  //   ⚠️ 光改常量没用 —— 渲染原本用的是写死的 [0, 1, 2, 3]，上面已一并改成按尺寸生成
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
  @State private diffTotal: number = GameDiff.sizeNow(4);

  /** 0..diffTotal-1（读 @State 建依赖，ArkUI 才追踪得到） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};
  @State grid: number[] = []; @State axis: number = 0; @State pick: number = -1; @State revealed: boolean = false;
  @State round: number = 1; @State hits: number = 0; @State score: number = 0;
  @State over: boolean = false; @State won: boolean = false; @State msg: string = '';
  private startAt: number = 0; private timer: number = -1; private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GSymmetry')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(4);
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }
  private clearAll(): void { if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; } }
  private reset(): void {
    this.clearAll(); this.round = 1; this.hits = 0; this.score = 0;
    this.over = false; this.won = false; this.done = false; this.startAt = Date.now();
    this.makeRound();
  }
  /** ★ 2026-11-08 自己验 4 条对称轴（与 axisCount 同一套映射，但不读 axis） */
  private aiAxis(): number {
    const n: number = this.diffTotal;
    for (let a = 0; a < 4; a++) {
      let ok: boolean = true;
      for (let r = 0; r < n && ok; r++) {
        for (let c = 0; c < n && ok; c++) {
          let m: number = r * n + (n - 1 - c);
          if (a === 1) {
            m = (n - 1 - r) * n + c;
          } else if (a === 2) {
            m = c * n + r;
          } else if (a === 3) {
            m = (n - 1 - c) * n + (n - 1 - r);
          }
          if (this.grid[m] !== this.grid[r * n + c]) {
            ok = false;
          }
        }
      }
      if (ok) {
        return a;
      }
    }
    return -1;
  }

  private makeRound(): void {
    let axis: number = Math.floor(Math.random() * 4);
    let g: number[] = buildSym(axis, this.diffTotal);
    let guard: number = 0;
    while (guard < 60 && axisCount(g, this.diffTotal) !== 1) {
      axis = Math.floor(Math.random() * 4); g = buildSym(axis, this.diffTotal); guard = guard + 1;
    }
    this.grid = g; this.axis = axis; this.pick = -1; this.revealed = false;
    this.msg = TG2("第 {0} / {1} 题：它关于哪条轴对称？",Digits(String(this.round), this.langCode), ROUNDS);
  }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 判定式：choice === this.axis   ｜ 守卫条件取自它自己的 if (...) { return; }
  /** 提示：报答案（字段 this.axis） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const name: string = this.axis === 0 ? TG('左右对称')
      : (this.axis === 1 ? TG('上下对称') : (this.axis === 2 ? TG('主对角对称') : TG('副对角对称')));
    return Hint.make([],
      TG2('答案是{0}', name),
      TG2('The answer is {0}', name), t0);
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
    if (this.over || this.revealed) {
      return true;              // 还没到能作答的时刻 / 已经答过，等推进
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 this.axis（答案）**：
    //   屏幕上就是那张 4×4 图 ⇒ 自己对 4 条轴逐一验对称，取成立的那条。
    const axis: number = this.aiAxis();
    if (axis < 0) {
      return false;
    }
    this.answer(axis);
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

  private answer(choice: number): void {
    if (this.over || this.revealed) { return; }
    this.revealed = true; this.pick = choice;
    if (choice === this.axis) {
      this.hits = this.hits + 1; this.score = this.score + 12; this.msg = TG2('✅ 正是{0}', AXES()[this.axis]);
    } else {
      this.msg = TG2('❌ 正确答案是 {0}', AXES()[this.axis]);
    }
    this.timer = setTimeout(() => { this.timer = -1; this.next(); }, FEED_MS);
  }
  private next(): void {
    if (this.round >= ROUNDS) {
      this.over = true; this.won = this.hits >= PASS;
      this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("答对 {0} / {1}", this.hits, ROUNDS);
      this.finish(this.won); return;
    }
    this.round = this.round + 1; this.makeRound();
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'symmetry', solved: solved, score: this.score, durationMs: Date.now() - this.startAt, levelReached: this.round };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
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
        Column({ space: Space.xs }) {
        Text((TG('题号'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((this.round + ' / ' + ROUNDS)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.primaryDeep))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.hits + ' / ' + PASS)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Column({ space: Space.xs }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: Space.xs }) {
            ForEach(this.rowIdx(), (c: number) => {
              Stack() {
              Text(this.grid[(r * this.diffTotal + c)] === 1 ? '▪' : '').fontSize(FontSize.md).fontColor(Accent.inkOn(this.grid[(r * this.diffTotal + c)] === 1 ? (this.revealed && this.pick !== this.axis ? Palette.rose : Palette.teal) : this.theme.surfaceAlt))
              }.layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
              .backgroundColor(this.grid[(r * this.diffTotal + c)] === 1 ? (this.revealed && this.pick !== this.axis ? Palette.rose : Palette.teal) : this.theme.surfaceAlt)
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              // ★ 2026-10-15 补动画：ForEach 重建的元素加 transition（否则是硬切）
              .transition(TransitionEffect.OPACITY.animation({ duration: Motion.fast, curve: Motion.snap() })
                .combine(TransitionEffect.scale({ x: 0.85, y: 0.85 })))
            }, (c: number) => 'c' + r + '_' + c)
          }.width('100%').layoutWeight(1)
        }, (r: number) => 'r' + r)
      }.width('100%').aspectRatio(1).padding(Space.sm).backgroundColor(this.theme.surface)
      // ★ 2026-10-31 真机（横屏 853×533）：宽驱动 aspectRatio 无上限 ⇒ 棋盘撑到 813vp 高，
      //   而游戏区可用只有 377vp（屏高 533 − 顶栏 156）⇒ 下方按钮与说明整体在窗外。限高让 aspectRatio 反推宽度。
      .constraintSize({ maxHeight: Math.max(140, Bp.height - 360) })
        .borderRadius(Radius.lg).shadow(Shadow.card)
      Row({ space: Space.xs }) {
        Button(AXES()[(0)])
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xs).fontColor(Accent.inkOn(this.revealed && (0) === this.axis ? Palette.emerald : (this.revealed && (0) === this.pick ? Palette.rose : Palette.violet)))
        .backgroundColor(this.revealed && (0) === this.axis ? Palette.emerald : (this.revealed && (0) === this.pick ? Palette.rose : Palette.violet))
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(48)).enabled(!this.revealed && !this.over)
        .onClick(() => { Haptics.tap(); this.answer((0)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L340'; })
        .onBlur(() => { if (this.tvFocus === 'L340') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L340'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer((0)); }); })
        Button(AXES()[(1)])
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xs).fontColor(Accent.inkOn(this.revealed && (1) === this.axis ? Palette.emerald : (this.revealed && (1) === this.pick ? Palette.rose : Palette.violet)))
        .backgroundColor(this.revealed && (1) === this.axis ? Palette.emerald : (this.revealed && (1) === this.pick ? Palette.rose : Palette.violet))
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(48)).enabled(!this.revealed && !this.over)
        .onClick(() => { Haptics.tap(); this.answer((1)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L348'; })
        .onBlur(() => { if (this.tvFocus === 'L348') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L348'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer((1)); }); })
        Button(AXES()[(2)])
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xs).fontColor(Accent.inkOn(this.revealed && (2) === this.axis ? Palette.emerald : (this.revealed && (2) === this.pick ? Palette.rose : Palette.violet)))
        .backgroundColor(this.revealed && (2) === this.axis ? Palette.emerald : (this.revealed && (2) === this.pick ? Palette.rose : Palette.violet))
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(48)).enabled(!this.revealed && !this.over)
        .onClick(() => { Haptics.tap(); this.answer((2)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L356'; })
        .onBlur(() => { if (this.tvFocus === 'L356') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L356'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer((2)); }); })
        Button(AXES()[(3)])
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.xs).fontColor(Accent.inkOn(this.revealed && (3) === this.axis ? Palette.emerald : (this.revealed && (3) === this.pick ? Palette.rose : Palette.violet)))
        .backgroundColor(this.revealed && (3) === this.axis ? Palette.emerald : (this.revealed && (3) === this.pick ? Palette.rose : Palette.violet))
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(48)).enabled(!this.revealed && !this.over)
        .onClick(() => { Haptics.tap(); this.answer((3)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L364'; })
        .onBlur(() => { if (this.tvFocus === 'L364') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L364'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer((3)); }); })
      }.width('100%')
      Text(this.msg).fontSize(FontSize.sm).width('100%').textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L373'; })
        .onBlur(() => { if (this.tvFocus === 'L373') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L373'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }



}
