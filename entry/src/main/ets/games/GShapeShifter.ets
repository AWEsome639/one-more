/**
 * 变形者 📐（id: shape_shifter）
 * 看 4 个方格图，找出变换规律（每步转 90° / 右移一格 / 多长一格），挑出第 5 个。
 * 胜负：6 题答对 ≥4 ⇒ 通关；进度：题号 / 答对 / 规律。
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
import { Tv } from '../core/Tv';

const M: number = 4; const CELLS: number = M * M;
// ★★ 2026-10-13 修复尺寸越界（困难档 ×1.3 ⇒ 6×6 = 36 格，
//   而数组原来按 CELLS = 16 开 ⇒【困难档必越界】✗）
const MAX_N: number = 6;
const MAX_CELLS: number = MAX_N * MAX_N; const ROUNDS: number = 6; const NEED: number = 4;
// ROWS 由本档边长决定（见组件内 rowsArr()）
// ★ 2026-11-27（规则审计第二批）：原来 PATH 是固定 4×4 的 16 格次序，但棋盘是
//   diffTotal×diffTotal（简单 3 / 普通 4 / 困难 5）⇒ 简单档会点到 9 以后的格子（不显示）。
//   改为按边长生成「中心向外」的次序，保证每个 n 的前缀都在盘面内。
function growPath(size: number): number[] {
  const a: number[] = [];
  for (let r = 0; r < size; r++) { for (let c = 0; c < size; c++) { a.push(r * size + c); } }
  const mid: number = (size - 1) / 2;
  a.sort((x: number, y: number): number => {
    const dx: number = (Math.floor(x / size) - mid) * (Math.floor(x / size) - mid) + (x % size - mid) * (x % size - mid);
    const dy: number = (Math.floor(y / size) - mid) * (Math.floor(y / size) - mid) + (y % size - mid) * (y % size - mid);
    return dx === dy ? x - y : dx - dy;
  });
  return a;
}
/** ★ 2026-11-26（i18n 审计）：模块级 TG 常量只在加载时求值一次，切语言后不更新。
 *  改为函数：渲染到哪取到哪（本文件引用已改成 RULE_NAMES()）。 */
function RULE_NAMES(): string[] {
  return [TG('每步顺时针转 90°'), TG('每步整块右移一格'), TG('每步多长出一格')];
}
/** 手挑的 6 个小块（4×4，各 5 格），都是「转 4 次才回原位」的非对称形 */
const BLOBS: number[][] = [
  [0, 1, 1, 0, 0, 1, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0], [1, 1, 1, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0],
  [1, 0, 0, 0, 1, 0, 0, 0, 1, 1, 1, 0, 0, 0, 0, 0], [0, 1, 1, 0, 1, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0],
  [1, 0, 0, 0, 1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0], [0, 0, 1, 0, 0, 0, 1, 0, 1, 1, 1, 0, 0, 0, 0, 0]
];

/** 顺时针 90°：(r,c) → (c, M-1-r) */
function rot(a: number[], n: number): number[] {
  const out: number[] = new Array<number>(MAX_CELLS).fill(0);
  for (let i = 0; i < n * n; i++) { if (a[i] === 1) { out[(i % n) * n + (n - 1 - Math.floor(i / n))] = 1; } }
  return out;
}
/** 整块右移一格（出界绕回） */
function shiftR(a: number[], n: number): number[] {
  const out: number[] = new Array<number>(MAX_CELLS).fill(0);
  for (let i = 0; i < n * n; i++) { out[Math.floor(i / n) * n + (i % n + 1) % n] = a[i]; }
  return out;
}
/** 左右镜像 —— 当干扰项，也是「规律说不说得通」的判据 */
function mirrorH(a: number[], n: number): number[] {
  const out: number[] = new Array<number>(MAX_CELLS).fill(0);
  for (let i = 0; i < n * n; i++) { out[i] = a[Math.floor(i / n) * n + (n - 1 - i % n)]; }
  return out;
}
/** 按「中心向外」次序点亮 n 格（size = 本档棋盘边长） */
function grow(n: number, size: number): number[] {
  const out: number[] = new Array<number>(MAX_CELLS).fill(0);
  const path: number[] = growPath(size);
  for (let i = 0; i < n && i < path.length; i++) { out[path[i]] = 1; }
  return out;
}
function sig(a: number[]): string { return a.join(''); }

@Component
export struct GShapeShifter {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：原 M=4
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
  onFinish: (r: GameResult) => void = () => {};
  @State seq: number[][] = []; @State opts: number[][] = []; @State answerAt: number = 0;
  @State ruleName: string = ''; @State asked: number = 0; @State hits: number = 0;
  @State picked: number = -1; @State over: boolean = false; @State won: boolean = false;
  @State note: string = '';
  private startAt: number = 0; private done: boolean = false; private nextTimer: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GShapeShifter')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(4);
     this.reset(); }
  aboutToDisappear(): void { this.stopTimer(); }
  private stopTimer(): void { if (this.nextTimer >= 0) { clearTimeout(this.nextTimer); this.nextTimer = -1; } }
  /** 本档棋盘的 0..diffTotal-1 */
  private rowsArr(): number[] {
    const a: number[] = [];
    for (let i = 0; i < this.diffTotal; i++) { a.push(i); }
    return a;
  }

  private reset(): void {
    this.stopTimer(); this.asked = 0; this.hits = 0; this.picked = -1;
    this.over = false; this.won = false; this.done = false; this.startAt = Date.now();
    this.seq = [grow(3, this.diffTotal), grow(4, this.diffTotal), grow(5, this.diffTotal), grow(6, this.diffTotal)];
    this.opts = [grow(7, this.diffTotal), rot(grow(6, this.diffTotal), this.diffTotal), shiftR(grow(6, this.diffTotal), this.diffTotal), mirrorH(grow(6, this.diffTotal), this.diffTotal)];
    this.ruleName = RULE_NAMES()[2]; this.answerAt = 0;
    this.note = TG(TG(TG('看这 4 个图，第 5 个该是哪个？')));
    this.newRound();
  }
  private newRound(): void {
    for (let attempt = 0; attempt < 90; attempt++) {
      const rule: number = Math.floor(Math.random() * 3);
      const seq: number[][] = []; let ans: number[] = [];
      if (rule === 2) {
        const n0: number = 3 + Math.floor(Math.random() * 2);
        for (let i = 0; i < 4; i++) { seq.push(grow(n0 + i, this.diffTotal)); }
        ans = grow(n0 + 4, this.diffTotal);
      } else {
        let cur: number[] = BLOBS[Math.floor(Math.random() * BLOBS.length)];
        for (let i = 0; i < 4; i++) { seq.push(cur); cur = rule === 0 ? rot(cur, this.diffTotal) : shiftR(cur, this.diffTotal); }
        ans = cur;
      }
      const s0: string = sig(seq[0]); const s1: string = sig(seq[1]);
      const s2: string = sig(seq[2]); const s3: string = sig(seq[3]); const sa: string = sig(ans);
      if (s0 === s1 || s1 === s2 || s2 === s3 || sa === s3) { continue; }   // 规律得看得出来
      if (rule === 0 && (sig(shiftR(seq[3], this.diffTotal)) === sa || sig(mirrorH(seq[3], this.diffTotal)) === sa)) { continue; }
      if (rule === 1 && (sig(rot(seq[3], this.diffTotal)) === sa || sig(mirrorH(seq[3], this.diffTotal)) === sa)) { continue; }
      // 一正三误：正确答案 + 把它按错规律变一遍（四张必须互不相同，否则换题）
      const list: number[][] = [ans, rot(ans, this.diffTotal), shiftR(ans, this.diffTotal), mirrorH(ans, this.diffTotal)];
      const d1: string = sig(list[1]); const d2: string = sig(list[2]); const d3: string = sig(list[3]);
      if (d1 === sa || d2 === sa || d3 === sa || d1 === d2 || d2 === d3 || d1 === d3) { continue; }
      const shift: number = Math.floor(Math.random() * 4);
      const opts: number[][] = [list[shift], list[(shift + 1) % 4], list[(shift + 2) % 4], list[(shift + 3) % 4]];
      let ansAt: number = 0;
      for (let i = 0; i < 4; i++) { if (opts[i] === ans) { ansAt = i; } }
      this.seq = seq; this.opts = opts; this.answerAt = ansAt; this.ruleName = RULE_NAMES()[rule];
      this.picked = -1; this.note = TG(TG(TG('看这 4 个图，第 5 个该是哪个？')));
      return;
    }
  }
  /** 提示：直接报答案（代打用的就是这个字段） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    return Hint.make([this.answerAt],
      TG2('答案是第 {0} 个', String(this.answerAt + 1)),
      TG2('The answer is option {0}', String(this.answerAt + 1)), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 答案就在状态里 ⇒ 每一拍"选正确答案"；答过就等下一题（picked 守卫）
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
    this.pick(this.answerAt);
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
    this.picked = i; this.asked++;
    this.hits = i === this.answerAt ? this.hits + 1 : this.hits;
    this.note = i === this.answerAt ? TG2("✅ 对！规律是「{0}」", this.ruleName) : TG2("❌ 规律是「{0}」，绿框才对", this.ruleName);
    this.stopTimer();
    this.nextTimer = setTimeout(() => {
      this.nextTimer = -1;
      if (this.asked >= ROUNDS) { this.finish(this.hits >= NEED); return; }
      this.newRound();
    }, 1000);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true; this.over = true; this.won = solved; this.stopTimer();
    const res: GameResult = { gameId: 'shape_shifter', solved: solved, score: this.hits * 15, durationMs: Date.now() - this.startAt, levelReached: this.hits };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(res);
  }
  /** mode < 0 ⇒ 题面（青柠）；mode ≥ 0 ⇒ 第 mode 个选项 */
  private cellColor(cells: number[], mode: number, i: number): string {
    if (cells.length <= i || cells[i] !== 1) { return this.theme.surfaceAlt; }
    if (mode < 0) { return Palette.lime; }
    return this.picked >= 0 && mode === this.answerAt ? Palette.emerald : Palette.primary;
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
      Text(TG2("题号 {0}/{1}", Math.min(this.asked + 1, ROUNDS), ROUNDS))
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%').maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.xs }) {
        ForEach([0, 1, 2, 3], (i: number) => {
          Column({ space: 2 }) {
            Column() { Column({ space: 2 }) {
            ForEach(this.rowsArr(), (r: number) => {
            Row({ space: 2 }) {
            ForEach(this.rowsArr(), (c: number) => {
            Stack().layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
            .backgroundColor(this.cellColor((this.seq[i]), (-1), r * this.diffTotal + c))
            }, (c: number) => 'gc' + c)
            }.width('100%')
            }, (r: number) => 'gr' + r)
            }.width('100%') }.width(Bp.isShort() ? '66%' : '78%')
            Text(String(i + 1)).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        }, (i: number) => 'sq' + i)
      }.width('100%')
      Text(this.note).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Column() { Column({ space: 2 }) {
        ForEach(this.rowsArr(), (r: number) => {
        Row({ space: 2 }) {
        ForEach(this.rowsArr(), (c: number) => {
        Stack().layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
        .backgroundColor(this.cellColor((this.opts[(0)]), ((0)), r * this.diffTotal + c))
        }, (c: number) => 'gc' + c)
        }.width('100%')
        }, (r: number) => 'gr' + r)
        }.width('100%') }.width('70%')
        }.layoutWeight(1).alignItems(HorizontalAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .borderWidth(this.picked >= 0 || this.over ? 3 : 1)
        .borderColor(this.picked >= 0 || this.over
        ? ((0) === this.answerAt ? Palette.emerald : Palette.rose) : this.theme.line)
        .shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((0)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L345'; })
        .onBlur(() => { if (this.tvFocus === 'L345') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L345'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((0)); }); })
        Column({ space: 2 }) {
        Column() { Column({ space: 2 }) {
        ForEach(this.rowsArr(), (r: number) => {
        Row({ space: 2 }) {
        ForEach(this.rowsArr(), (c: number) => {
        Stack().layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
        .backgroundColor(this.cellColor((this.opts[(1)]), ((1)), r * this.diffTotal + c))
        }, (c: number) => 'gc' + c)
        }.width('100%')
        }, (r: number) => 'gr' + r)
        }.width('100%') }.width('70%')
        }.layoutWeight(1).alignItems(HorizontalAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .borderWidth(this.picked >= 0 || this.over ? 3 : 1)
        .borderColor(this.picked >= 0 || this.over
        ? ((1) === this.answerAt ? Palette.emerald : Palette.rose) : this.theme.line)
        .shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((1)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L366'; })
        .onBlur(() => { if (this.tvFocus === 'L366') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L366'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((1)); }); })
      // ★ 2026-11-15 结构修（判据 2759/2763）：原「2张一行 × 2 行」在 533vp 屏上第二行在 y≈2152 屏外
      //   ⇒ opts[2]/opts[3] **根本点不到**（约一半的题无解）。并为**一行四张**：卡宽 1205→587 ⇒ 卡高 858→426。
        Column({ space: 2 }) {
        Column() { Column({ space: 2 }) {
        ForEach(this.rowsArr(), (r: number) => {
        Row({ space: 2 }) {
        ForEach(this.rowsArr(), (c: number) => {
        Stack().layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
        .backgroundColor(this.cellColor((this.opts[(2)]), ((2)), r * this.diffTotal + c))
        }, (c: number) => 'gc' + c)
        }.width('100%')
        }, (r: number) => 'gr' + r)
        }.width('100%') }.width('70%')
        }.layoutWeight(1).alignItems(HorizontalAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .borderWidth(this.picked >= 0 || this.over ? 3 : 1)
        .borderColor(this.picked >= 0 || this.over
        ? ((2) === this.answerAt ? Palette.emerald : Palette.rose) : this.theme.line)
        .shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((2)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L389'; })
        .onBlur(() => { if (this.tvFocus === 'L389') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L389'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((2)); }); })
        Column({ space: 2 }) {
        Column() { Column({ space: 2 }) {
        ForEach(this.rowsArr(), (r: number) => {
        Row({ space: 2 }) {
        ForEach(this.rowsArr(), (c: number) => {
        Stack().layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
        .backgroundColor(this.cellColor((this.opts[(3)]), ((3)), r * this.diffTotal + c))
        }, (c: number) => 'gc' + c)
        }.width('100%')
        }, (r: number) => 'gr' + r)
        }.width('100%') }.width('70%')
        }.layoutWeight(1).alignItems(HorizontalAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .borderWidth(this.picked >= 0 || this.over ? 3 : 1)
        .borderColor(this.picked >= 0 || this.over
        ? ((3) === this.answerAt ? Palette.emerald : Palette.rose) : this.theme.line)
        .shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((3)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L410'; })
        .onBlur(() => { if (this.tvFocus === 'L410') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L410'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((3)); }); })
      }.width('100%')
      Button(this.over ? (this.won ? TG('再来一局 🎉') : TG('再试一次')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.won ? Palette.emerald : Palette.primary)).backgroundColor(this.won ? Palette.emerald : Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L418'; })
        .onBlur(() => { if (this.tvFocus === 'L418') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L418'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }



}
