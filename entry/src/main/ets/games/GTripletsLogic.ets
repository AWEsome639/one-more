/** 三元逻辑 🧠（id: triplets_logic）
 * 三句「谁比谁高」里挑出唯一说得通的「从高到低」排序；6 题答对 ≥4 ⇒ 通关，否则失败。 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Cell, Accent } from '../core/Design';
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
import { Tv } from '../core/Tv';
const NAMES: string[] = ['🦊', '🐼', '🐸'];
const PERMS: number[][] = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]];
const SLOTS: number[] = [0, 1, 2, 3];
const ROUNDS: number = 6;
const NEED: number = 4;
const PAUSE: number = 800;
@Component
export struct GTripletsLogic {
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
  @State stmts: string[] = [];
  @State opts: number[][] = [];
  @State ans: number = 0;
  @State asked: number = 0;
  @State hits: number = 0;
  @State picked: number = -1;
  @State over: boolean = false;
  @State won: boolean = false;
  @State note: string = '';
  private startAt: number = 0;
  private done: boolean = false;
  private timer: number = -1;
  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GTripletsLogic')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  aboutToDisappear(): void { this.clearTimer(); }
  private clearTimer(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; }
  }
  private reset(): void {
    this.clearTimer();
    this.asked = 0; this.hits = 0; this.over = false; this.won = false; this.done = false;
    this.startAt = Date.now();
    this.gen();
  }
  private shuf(n: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < n; i++) { out.push(i); }
    for (let i = n - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = out[i];
      out[i] = out[j]; out[j] = t;
    }
    return out;
  }
  private gen(): void {
    const ord: number[] = this.shuf(3);
    const finger: string = ord.join('');
    const s: string[] = [NAMES[ord[0]] + TG2(' 比 {0} 高', NAMES[ord[1]]),
      NAMES[ord[1]] + TG2(' 比 {0} 高', NAMES[ord[2]])];
    if (Math.random() < 0.5) { s.push(NAMES[ord[0]] + TG2(' 比 {0} 高', NAMES[ord[2]])); }
    const rest: number[][] = [];
    for (let i = 0; i < PERMS.length; i++) { if (PERMS[i].join('') !== finger) { rest.push(PERMS[i]); } }
    const ri: number[] = this.shuf(rest.length);
    const others: number[][] = [rest[ri[0]], rest[ri[1]], rest[ri[2]]];
    const at: number = Math.floor(Math.random() * 4);
    const out: number[][] = [];
    let k: number = 0;
    for (let i = 0; i < 4; i++) {
      if (i === at) { out.push(ord); } else { out.push(others[k]); k++; }
    }
    this.stmts = s; this.opts = out; this.ans = at; this.picked = -1;
    this.note = TG('三句线索合起来只有一种排法');
  }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 答案就在状态里（this.ans）+ 有"已答"守卫
  /** 提示：直接报正确的那个选项 */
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
    this.pick(this.ans);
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

  private pick(i: number): void {
    if (this.over || this.picked >= 0) { return; }
    this.picked = i;
    this.asked++;
    if (i === this.ans) { this.hits++; this.note = TG('✅ 推对了'); } else { this.note = TG('❌ 绿框那条才对'); }
    this.clearTimer();
    this.timer = setTimeout(() => {
      this.timer = -1;
      // ★ 第九批：简单 4 题要 4 对（100%），按题数缩放。
    if (this.asked >= this.diffTotal) { this.finish(this.hits >= Math.max(1, Math.round(NEED * this.diffTotal / ROUNDS))); return; }
      this.gen();
    }, PAUSE);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true; this.over = true; this.won = solved;
    this.clearTimer();
    const r: GameResult = {
      gameId: 'triplets_logic', solved: solved, score: this.hits * 18,
      durationMs: Date.now() - this.startAt, levelReached: this.hits
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  private label(o: number[]): string {
    return o.length < 3 ? '' : NAMES[o[0]] + ' › ' + NAMES[o[1]] + ' › ' + NAMES[o[2]];
  }
  build() {
    Column({ space: Bp.isShort() ? Space.xs : Space.sm }) {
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
      Text(TG4('第 {0}/{1} 题 · 答对 {2}/{3}', Math.min(this.asked + 1, this.diffTotal), this.diffTotal, this.hits, Math.max(1, Math.round(NEED * this.diffTotal / ROUNDS))))
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%')
        .padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md)
      Column({ space: Space.xs }) {
        ForEach(this.stmts, (line: string) => {
          Text('• ' + line).fontSize(FontSize.md).fontColor(this.theme.ink).width('100%')
        }, (line: string, i: number) => 'st' + i)
      }
      .width('100%').padding(Space.md).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
      Text(TG('从高到低排，谁在前？')).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
      ForEach(SLOTS, (i: number) => {
        this.option(i)
      }, (i: number) => 'op' + i)
      Text(this.note).fontSize(FontSize.sm).fontColor(this.theme.inkSoft) .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
        .textAlign(TextAlign.Center).width('100%')
      Button(this.over ? (this.won ? TG('再来一局 🎉') : TG('再试一次')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md)
        .fontColor(Accent.inkOn(this.won ? Palette.emerald : Palette.primary)).borderRadius(Radius.md).width('100%').height(Cell.of(46))
        .backgroundColor(this.won ? Palette.emerald : Palette.primary)
        .onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L290'; })
        .onBlur(() => { if (this.tvFocus === 'L290') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L290'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }
  @Builder
  option(i: number) {
    Text(this.opts.length > i ? this.label(this.opts[i]) : '')
      .fontSize(FontSize.xl).fontColor(this.theme.ink).textAlign(TextAlign.Center)
      .width('100%')// ★ 2026-11-16（判据 2782/2785）：dump：三个选项各 150px、间隔 30px ⇒ 第三个被切 13px。
      //   Cell.of(52)=150px ⇒ Cell.of(50)=144px（仍 ≥ 132 触控下限）、三项省 18px。
      .height(Cell.of(Bp.isShort() ? 34 : 50)).backgroundColor(this.theme.surface).borderRadius(Radius.md)
      .borderWidth(2)
      .borderColor(this.picked < 0 ? this.theme.line :
        (i === this.ans ? Palette.emerald : (i === this.picked ? Palette.rose : this.theme.line)))
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .onClick(() => { Haptics.tick(); this.pick(i); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L310'; })
      .onBlur(() => { if (this.tvFocus === 'L310') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L310'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick(i); }); })
  }
}
