/** 激光连线 —— 旋转镜子导光，把两束激光折进各自的探头　胜负：14 步内点亮全部探头 ⇒ 通关｜进度：已亮/总数 + 剩余步数
 *  造局：随机镜位 → 随机「解态」朝向 → 光束射出棋盘的那格即探头 ⇒ **每局必定可解**；
 *  开局给随机朝向且保证还没点亮 ⇒ 必须先转镜子。／ 右→上、上→右；＼ 右→下、下→右。 */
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
const GS: number = 7;
const NB: number = 2; const NF: number = 3; const NX: number = 1; const MAX: number = 14;
const RG: number[] = [0, 1, 2, 3, 4, 5, 6];

/** 走一遍光束：返回途经格子，出口坐标写进 out */
// ★ 2026-11-27（规则审计第二批）：原来 walk() 固定按 GS=7 的坐标走，但棋盘边长是
//   diffTotal（简单 5 / 普通 7 / 困难 9）⇒ 两套坐标。改成把边长传进来。
function walk(g: number[], e: number[], out: number[], n: number): number[] {
  let r: number = e[0]; let c: number = e[1]; let d: number = e[2];
  const p: number[] = [];
  for (let s = 0; s < 160; s++) {
    r = r + (d === 0 ? -1 : (d === 2 ? 1 : 0));
    c = c + (d === 1 ? 1 : (d === 3 ? -1 : 0));
    if (r < 0 || r >= n || c < 0 || c >= n) { out[0] = r; out[1] = c; break; }
    const i: number = r * n + c; p.push(i); const t: number = g[i];
    if (t === 1) { d = d === 1 ? 0 : (d === 0 ? 1 : (d === 3 ? 2 : 3)); }
    else if (t === 2) { d = d === 2 ? 1 : (d === 1 ? 2 : (d === 0 ? 3 : 0)); }
  }
  return p;
}
function glyph(t: number): string { return t === 1 ? '／' : (t === 2 ? '＼' : ''); }

@Component
export struct GLaserLink {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：棋盘边长（原 GS=7）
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
  @State private diffTotal: number = GameDiff.sizeNow(7);
  @State private pulse: number = 1;   // ★ 2026-10-16 得分跳动

  /** 0..diffTotal-1（读 @State 建依赖） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};
  @State grid: number[] = []; @State emits: number[][] = []; @State slots: number[] = [];
  @State dets: number[] = []; @State lit: number = 0; @State moves: number = 0; @State score: number = 0;
  @State msg: string = ''; @State over: boolean = false; @State won: boolean = false;
  private beam: number[] = []; private startAt: number = 0; private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GLaserLink')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(7);
     this.reset(); }

  /** 反推造局：先定解态，再按光束落点放探头 ⇒ 必定有解 */
  private setup(): void {
    for (let a = 0; a < 400; a++) {
      const rows: number[] = [];

      while (rows.length < NB) {
        const x: number = 1 + Math.floor(Math.random() * (this.diffTotal - 2));
        if (rows.indexOf(x) < 0) { rows.push(x); }
      }
      const beams: number[][] = []; const cells: number[] = [];
      for (let k = 0; k < NB; k++) { beams.push(k % 2 === 0 ? [rows[k], 0, 1] : [rows[k], this.diffTotal - 1, 3]); }
      for (let r = 1; r < this.diffTotal - 1; r++) { for (let c = 2; c < this.diffTotal - 2; c++) { cells.push(r * this.diffTotal + c); } }
      for (let i = cells.length - 1; i > 0; i--) {
        const j: number = Math.floor(Math.random() * (i + 1)); const tv: number = cells[i]; cells[i] = cells[j]; cells[j] = tv;
      }
      // ★ 2026-11-27（真机验收）：简单档 5×5 时可选镜区只有 (3 行 × 1 列)=3 格，
      //   而 NF+NX=4 且要求两两不相邻 ⇒ setup 全失败、slots 为空（已亮 0/0）。按可选区上限收缩。
      const slotCap: number = Math.max(2, Math.floor(((this.diffTotal - 2) * Math.max(1, this.diffTotal - 4)) / 2));
      // ★ 2026-11-28（复核 P7）：slotCap=2 时原来只给 1 面可转镜（一点就通关）。优先给满可转镜，固定镜让位。
      const nf: number = Math.max(1, Math.min(NF, slotCap));
      const nx: number = Math.max(0, Math.min(NX, slotCap - nf));
      const free: number[] = []; const fix: number[] = [];
      for (let i = 0; i < cells.length && (free.length < nf || fix.length < nx); i++) {
        const v: number = cells[i]; let apart: boolean = true;
        for (let j = 0; j < free.length + fix.length; j++) {
          const o: number = j < free.length ? free[j] : fix[j - free.length];
          if (Math.abs(Math.floor(v / this.diffTotal) - Math.floor(o / this.diffTotal)) + Math.abs(v % this.diffTotal - o % this.diffTotal) <= 1) { apart = false; }
        }
        if (!apart) { continue; }
        if (free.length < nf) { free.push(v); } else { fix.push(v); }
      }
      if (free.length < nf || fix.length < nx) { continue; }
      const base: number[] = new Array<number>(this.diffTotal * this.diffTotal).fill(0);
      for (let i = 0; i < fix.length; i++) { base[fix[i]] = 1 + Math.floor(Math.random() * 2); }

      for (let t = 0; t < 120; t++) {
        const target: number[] = []; const gs: number[] = base.slice();
        for (let i = 0; i < nf; i++) {
          target.push(1 + Math.floor(Math.random() * 2)); gs[free[i]] = target[i];
        }
        const dets: number[] = []; let bad: boolean = false;
        for (let k = 0; k < NB; k++) {
          const out: number[] = [-9, -9]; const p: number[] = walk(gs, beams[k], out, this.diffTotal);
          let d0: number = -1;   // 探头 = 出界前最后那个空格（必在路径上，不会被走过头）
          let j: number = p.length - 1;
          while (j >= 0) {
            if (free.indexOf(p[j]) < 0 && fix.indexOf(p[j]) < 0) { d0 = p[j]; break; }
            j--;
          }
          const em: number = beams[k][0] * this.diffTotal + beams[k][1];
          if (d0 < 0 || d0 === em || dets.indexOf(d0) >= 0) { bad = true; break; }
          dets.push(d0);
        }
        if (bad) { continue; }
        const init: number[] = []; const gi: number[] = base.slice();
        for (let i = 0; i < nf; i++) {
          init.push((target[i] % 2) + 1); gi[free[i]] = init[i];   // 与解态不同，且必为 1/2
        }
        let already: number = 0;
        for (let k = 0; k < NB; k++) {
          const o2: number[] = [-9, -9];
          if (walk(gi, beams[k], o2, this.diffTotal).indexOf(dets[k]) >= 0) { already++; }
        }
        if (already >= NB) { continue; }
        this.emits = beams; this.dets = dets; this.slots = free; this.grid = gi; return;
      }
    }
  }
  /** 重算光束与已亮数 */ private refresh(): void {
    let n: number = 0; const lit: number[] = [];
    for (let k = 0; k < this.emits.length; k++) {
      const out: number[] = [-9, -9]; const p: number[] = walk(this.grid, this.emits[k], out, this.diffTotal);
      for (let j = 0; j < p.length; j++) { lit.push(p[j]); }
      if (p.indexOf(this.dets[k]) >= 0) { n++; }
    }
    this.beam = lit; this.lit = n;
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
    if (this.over) {
      return true;
    }
    // ★ 2026-11-09（ai-fixer-a）**不再按 this.slots 的预置顺序转**：
    //   对每个可转格试一次「翻过去」，用纯函数 refresh() 读点亮数，取提升最大的那格。
    const s: number = this.aiBestSlot();
    if (s < 0) {
      return false;
    }
    this.rotateAt(s);
    return !this.over;
  }

  /** 提示：哪面镜子要转 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.moves < this.slots.length) {
      const i: number = this.slots[this.moves];
      const rr: string = String(Math.floor(i / this.diffTotal) + 1);
      const cc: string = String(i % this.diffTotal + 1);
      return Hint.make([i], TG2('第 {0} 行第 {1} 列的镜子转一次（每面镜子都只差一次）', rr, cc),
        TG2('Rotate the mirror at row {0}, column {1} once', rr, cc), t0);
    }
    return Hint.none('none');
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

  private reset(): void {
    this.moves = 0; this.score = 0; this.over = false; this.won = false; this.done = false;
    this.startAt = Date.now(); this.setup(); this.msg = TG(TG(TG('点 ／＼ 换朝向，把光折到 🎯'))); this.refresh();
  }
  private rotateAt(slot: number): void {
    if (this.over) { return; }
    const ng: number[] = this.grid.slice();
    ng[slot] = ng[slot] >= 2 ? 1 : ng[slot] + 1;
    this.grid = ng; this.moves = this.moves + 1; this.score = this.score + 5; this.pulse = 1.045; setTimeout(() => { this.pulse = 1; }, 110); this.refresh();
    if (this.lit >= this.dets.length) {
      this.over = true; this.won = true; this.score = this.score + (MAX - this.moves) * 20 + 200;
      this.msg = TG2('🎉 全部点亮！用了 {0} 步', String(this.moves)); this.finish(true);
      return;
    }
    if (this.moves >= MAX) {
      this.over = true; this.msg = TG2('💤 步数用尽，只亮了 {0}/{1}',Digits(String(this.lit), this.langCode), this.dets.length);
      this.finish(false); return;
    }
    this.msg = TG2('已亮 {0}/{1}，继续调镜子', this.lit, this.dets.length);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'laser_link', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.lit };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  /** 优先级：发射器 > 探头 > 镜子 > 光路 */
  private mark(i: number): string {
    if (this.emits.some((e: number[]) => e[0] * this.diffTotal + e[1] === i)) { return '🔦'; }
    if (this.dets.indexOf(i) >= 0) { return '🎯'; }
    if (this.grid[i] > 0) { return glyph(this.grid[i]); }
    return this.beam.indexOf(i) >= 0 ? '·' : '';
  }
  private bg(i: number): string {
    if (this.dets.indexOf(i) >= 0) { return this.lit > 0 ? '#A7F3D0' : this.theme.surfaceAlt; }
    if (this.beam.indexOf(i) >= 0 && this.grid[i] === 0) { return '#FDE68A'; }
    const t: number = this.grid[i];
    return t > 0 ? (t === 1 ? Palette.cyan : Palette.amber) : this.theme.surface;
  }
  /** AI 用：每面镜子都只需转一次（造局时把解态取反当开局）⇒ 按槽位顺序各转一次 */
  /** ★ 2026-11-09 一眼看穿：逐格试转，取「点亮数最多」的那格（refresh() 是纯计算） */
  private aiBestSlot(): number {
    const base: number[] = this.grid.slice();
    const baseLit: number = this.lit;
    let best: number = -1;
    let bestLit: number = baseLit;
    for (let i = 0; i < this.slots.length; i++) {
      const sl: number = this.slots[i];
      const g: number[] = base.slice();
      g[sl] = g[sl] >= 2 ? 1 : g[sl] + 1;
      this.grid = g;
      this.refresh();
      const got: number = this.lit;
      if (got > bestLit) {
        bestLit = got;
        best = sl;
      }
    }
    this.grid = base.slice();
    this.refresh();          // 恢复光束与已亮数（纯计算，无副作用）
    return best;
  }

  private aiTurn(_d: number): void {
    if (this.over || this.moves >= this.slots.length) { return; }
    this.rotateAt(this.slots[this.moves]);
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
      // ★ 2026-11-07（剩余提示缺口 C 类）：步数上限原来完全不可见 —— 玩家看不到还剩几步，突然「步数用尽」
      Text(TG2('步数 {0}/{1}', this.moves, MAX)).fontSize(FontSize.sm)
        .fontColor(this.moves >= MAX - 3 ? Palette.rose : this.theme.inkSoft)
        .visibility(Bp.tinyScreen() || Bp.isWatch() ? Visibility.None : Visibility.Visible)
      Text(TG2("已亮 {0}/{1}", this.lit, this.dets.length))
        .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.lime))
        .width('100%').textAlign(TextAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      Column({ space: 3 }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: 3 }) {
            ForEach(this.rowIdx(), (c: number) => { this.cell(r * this.diffTotal + c) }, (c: number) => 'c' + c)
          }.width('100%')
        }, (r: number) => 'r' + r)
      }.width('100%').aspectRatio(1).padding(Space.sm)
      // ★ 2026-10-31 真机（横屏 853×533）：宽驱动 aspectRatio 无上限 ⇒ 棋盘撑到 813vp 高，
      //   而游戏区可用只有 377vp（屏高 533 − 顶栏 156）⇒ 下方按钮与说明整体在窗外。限高让 aspectRatio 反推宽度。
      .constraintSize({ maxHeight: Math.max(140, Bp.height - 360) })
      .backgroundColor(this.theme.isDark ? '#0B0B0B' : '#EEF2F7').borderRadius(Radius.lg)
      Row({ space: Space.md }) {
        Text(TG2('{0}　🔦发射器 🎯探头', this.msg)).fontSize(FontSize.xs).scale({ x: this.pulse, y: this.pulse }).animation({ duration: Motion.fast, curve: Motion.snap() }).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor(this.theme.inkSoft).layoutWeight(1)
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
          .borderRadius(Radius.md).width(96).height(Cell.tap(44)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L365'; })
          .onBlur(() => { if (this.tvFocus === 'L365') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L365')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      }.width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }
  @Builder cell(i: number) {
    Stack() {
      Text(this.mark(i)).fontSize(FontSize.sm).textAlign(TextAlign.Center)
    }
    .layoutWeight(1).aspectRatio(1).backgroundColor(this.bg(i)).borderRadius(Radius.xs)
    .animation({ duration: Motion.fast, curve: Motion.snap() })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'L381'; })
    .onBlur(() => { if (this.tvFocus === 'L381') { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'L381', Radius.xs))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); if (this.slots.indexOf(i) >= 0) { this.rotateAt(i); } }); })
    .onClick(() => { Haptics.tap(); if (this.slots.indexOf(i) >= 0) { this.rotateAt(i); } })
  }
}
