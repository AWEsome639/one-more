/**
 * 词格连线 —— 4×4 词格里点两个意思相近的词，把它们连成一对
 * 胜负：连完 8 对通关｜连错 5 次失败｜进度：已连 / 失误 / 得分
 */
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';
const N: number = 4; const MAX_MISS: number = 5; const PAIR_N: number = 8;
interface WordPair { a: string; b: string }
const PAIRS: WordPair[] = [
  { a: 'BIG', b: 'LARGE' }, { a: 'FAST', b: 'QUICK' }, { a: 'HAPPY', b: 'GLAD' }, { a: 'SMALL', b: 'TINY' },
  { a: 'ANGRY', b: 'MAD' }, { a: 'BEGIN', b: 'START' }, { a: 'HARD', b: 'TOUGH' }, { a: 'SMART', b: 'CLEVER' }
];
function mixWords(src: string[]): string[] {
  const out: string[] = src.slice();
  for (let i = out.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: string = out[i]; out[i] = out[j]; out[j] = t;
  }
  return out;
}
@Component
export struct GWordGridConnection {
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
  // ★ 2026-11-27（第三批）：词表恒 16 个，简单档 3×3=9 格放不下 ⇒ 永远连不完。
  @State private diffTotal: number = Math.max(4, GameDiff.sizeNow(4));
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;

  /** 0..diffTotal-1（读 @State 建依赖，ArkUI 才追踪得到） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};
  @State cells: string[] = []; @State done: boolean[] = []; @State sel: number[] = [];
  @State score: number = 0; @State miss: number = 0; @State msg: string = '';
  @State over: boolean = false; @State won: boolean = false;
  private startAt: number = 0; private settled: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GWordGridConnection')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = Math.max(4, GameDiff.sizeNow(4));
     this.reset(); }
  private reset(): void {
    const pool: string[] = [];
    for (let i = 0; i < PAIRS.length; i++) { pool.push(PAIRS[i].a); pool.push(PAIRS[i].b); }
    this.cells = mixWords(pool); this.done = new Array<boolean>(this.diffTotal * this.diffTotal).fill(false);
    this.sel = []; this.score = 0; this.miss = 0; this.over = false; this.won = false;
    this.settled = false; this.startAt = Date.now();
    this.msg = TG('点两个意思相近的词，把它们连起来');
  }
  private related(w1: string, w2: string): boolean {
    for (let i = 0; i < PAIRS.length; i++) {
      const p: WordPair = PAIRS[i];
      if ((p.a === w1 && p.b === w2) || (p.a === w2 && p.b === w1)) { return true; }
    }
    return false;
  }
  private linked(): number {
    let n: number = 0;
    for (let i = 0; i < this.done.length; i++) { if (this.done[i]) { n++; } }
    return n / 2;
  }
  /** 代打/提示共用：格子 a 的另一半（没有就 -1） */
  private mateOf(a: number): number {
    let lim: number = this.done.length;
    if (this.cells.length < lim) {
      lim = this.cells.length;
    }
    if (a < 0 || a >= lim) {
      return -1;
    }
    const w: string = this.cells[a];
    for (let j = 0; j < lim; j++) {
      if (j !== a && !this.done[j] && this.related(w, this.cells[j])) {
        return j;
      }
    }
    return -1;
  }

  /** 代打：这一步该点哪一格（已选一个就点它的另一半，否则点一对里的第一个） */
  private autoCell(): number {
    let lim: number = this.done.length;
    if (this.cells.length < lim) {
      lim = this.cells.length;
    }
    if (this.sel.length > 0) {
      const m: number = this.mateOf(this.sel[0]);
      return m >= 0 ? m : this.sel[0];
    }
    for (let i = 0; i < lim; i++) {
      if (!this.done[i] && this.mateOf(i) >= 0) {
        return i;
      }
    }
    return -1;
  }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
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
    if (this.over || this.autoCell() < 0) {
      return true;
    }
    this.tap(this.autoCell());
    return !this.over;
  }

  // 真值 = PAIRS 里成对的词（tap 靠 related(w1,w2) 判）
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    let lim: number = this.done.length;
    if (this.cells.length < lim) {
      lim = this.cells.length;
    }
    let a: number = -1;
    let b: number = -1;
    if (this.sel.length > 0) {
      a = this.sel[0];
      b = this.mateOf(a);
    } else {
      for (let i = 0; i < lim && a < 0; i++) {
        if (this.done[i]) {
          continue;
        }
        const m: number = this.mateOf(i);
        if (m >= 0) {
          a = i;
          b = m;
        }
      }
    }
    if (a < 0 || b < 0) {
      return Hint.none('none');
    }
    return Hint.make([a, b],
      TG2('把「{0}」与「{1}」连起来', this.cells[a], this.cells[b]),
      'Link "' + this.cells[a] + '" with "' + this.cells[b] + '"', t0);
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

  private tap(i: number): void {
    if (this.over || (this.done.length > i && this.done[i])) { return; }
    if (this.sel.length === 0) { this.sel = [i]; this.msg = TG('再点一个意思相近的词'); return; }
    const first: number = this.sel[0];
    if (first === i) { this.sel = []; this.msg = TG('已取消选择'); return; }
    const w1: string = this.cells[first]; const w2: string = this.cells[i];
    if (this.related(w1, w2)) {
      const next: boolean[] = this.done.slice(); next[first] = true; next[i] = true;
      this.done = next; this.sel = []; this.score = this.score + 120;
      if (this.linked() >= PAIR_N) {
        this.over = true; this.won = true; this.msg = TG('🎉 8 对全部连上，通关！'); this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
      } else { this.msg = TG2('✅ {0} ↔ {1} 连上了', w1, w2); }
      return;
    }
    this.sel = []; this.miss = this.miss + 1;
    this.score = this.score > 20 ? this.score - 20 : 0;
    if (this.miss >= MAX_MISS) {
      this.over = true; this.won = false; this.msg = TG2('❌ 连错 {0} 次，本局结束', MAX_MISS); this.finish(false);
    } else { this.msg = TG2("❌ {0} 与 {1} 意思不相近", w1, w2); }
  }
  private finish(solved: boolean): void {
    if (this.settled) { return; }
    this.settled = true;
    const r: GameResult = { gameId: 'word_grid_connection', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.linked() };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  private inkOf(i: number): string {
    if (this.done.length > i && this.done[i]) { return '#FFFFFF'; }
    return this.sel.indexOf(i) >= 0 ? '#FFFFFF' : this.theme.ink;
  }
  private bgOf(i: number): string {
    if (this.done.length > i && this.done[i]) { return Palette.emerald; }
    return this.sel.indexOf(i) >= 0 ? Palette.primary : this.theme.surface;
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
        Text((TG('已连'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.linked() + ' / ' + PAIR_N)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('失误'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.miss + ' / ' + MAX_MISS)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Column({ space: Space.xs }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: Space.xs }) {
            ForEach(this.rowIdx(), (c: number) => { Text(this.cells.length > (r * this.diffTotal + c) ? this.cells[(r * this.diffTotal + c)] : '').fontSize(FontSize.sm).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center).fontColor(this.inkOf((r * this.diffTotal + c))).layoutWeight(1).aspectRatio(1).backgroundColor(this.bgOf((r * this.diffTotal + c))).borderRadius(Radius.sm).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() }).onClick(() => { Haptics.tick(); this.tap((r * this.diffTotal + c)); })
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L350'; })
            .onBlur(() => { if (this.tvFocus === 'L350') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L350', Radius.sm))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((r * this.diffTotal + c)); }); }) }, (c: number) => 'c' + c)
          }.width('100%')
        }, (r: number) => 'r' + r)
      }.width(Math.min(Bp.width - 2 * Space.lg, Math.max(140, Bp.height - 360)))
      Text(this.msg).fontSize(FontSize.sm)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() }).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center).fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).animation({ duration: Motion.fast, curve: Motion.snap() }).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary).borderRadius(Radius.md).width('100%').height(Bp.isShort() ? Cell.of(32) : Cell.tap(32)).onClick(() => { Haptics.tap(); this.reset(); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L362'; })
      .onBlur(() => { if (this.tvFocus === 'L362') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L362'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      Text(TG2('提示：8 对同义词混在 16 格里；连错扣分，错满 {0} 次结束', MAX_MISS)).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


}
