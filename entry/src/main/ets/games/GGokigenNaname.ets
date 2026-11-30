/**
 * 斜线数回（Gokigen Naname）➰
 *
 * 规则：每个方格里画一条斜线（╲ 或 ╱），使每个圆点上的数字等于"交汇在该点的斜线条数"，
 *       并且所有斜线不能围成任何闭合回路。
 * 胜负：16 格全部画线且数字全对、无回路 = 通关；步数用尽 = 失败。
 */

import { Bp } from '../core/Bp';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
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

const M: number = 4;          // 4×4 个方格
const D: number = M + 1;      // 5×5 个圆点
const MAX_MOVES: number = 100;

interface GokiGen {
  ori: number[];
  num: number[];
}

function shuffleArr(a: number[]): void {
  for (let i = a.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: number = a[i];
    a[i] = a[j];
    a[j] = t;
  }
}

function dsuFind(p: number[], x: number): number {
  let r: number = x;
  while (p[r] !== r) {
    r = p[r];
  }
  let k: number = x;
  while (p[k] !== r) {
    const nx: number = p[k];
    p[k] = r;
    k = nx;
  }
  return r;
}

function dsuUnion(p: number[], a: number, b: number): boolean {
  const ra: number = dsuFind(p, a);
  const rb: number = dsuFind(p, b);
  if (ra === rb) {
    return false;
  }
  p[ra] = rb;
  return true;
}

/** 先铺满 ╲（必然无回路），再随机翻成 ╱ —— 只在不成环时接受 */
function gokiGen(): GokiGen {
  const p: number[] = [];
  for (let i = 0; i < D * D; i++) {
    p.push(i);
  }
  const ori: number[] = new Array<number>(M * M).fill(1);
  for (let r = 0; r < M; r++) {
    for (let c = 0; c < M; c++) {
      dsuUnion(p, r * D + c, (r + 1) * D + (c + 1));
    }
  }
  const cells: number[] = [];
  for (let i = 0; i < M * M; i++) {
    cells.push(i);
  }
  shuffleArr(cells);
  for (let k = 0; k < cells.length; k++) {
    if (Math.random() < 0.5) {
      continue;
    }
    const i: number = cells[k];
    const r: number = Math.floor(i / M);
    const c: number = i - r * M;
    const p2: number[] = p.slice();
    if (dsuUnion(p2, r * D + (c + 1), (r + 1) * D + c)) {
      for (let t = 0; t < p2.length; t++) {
        p[t] = p2[t];
      }
      ori[i] = 2;
    }
  }
  const num: number[] = new Array<number>(D * D).fill(0);
  for (let r = 0; r < M; r++) {
    for (let c = 0; c < M; c++) {
      if (ori[r * M + c] === 1) {
        num[r * D + c]++;
        num[(r + 1) * D + (c + 1)]++;
      } else {
        num[r * D + (c + 1)]++;
        num[(r + 1) * D + c]++;
      }
    }
  }
  return { ori: ori, num: num };
}

@Component
export struct GGokigenNaname {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（lives）：MAX_MOVES 按难度换算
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
  @State private diffTotal: number = GameDiff.livesNow(MAX_MOVES);
  onFinish: (r: GameResult) => void = () => {};

  @State private ori: number[] = [];
  @State private num: number[] = [];
  @State private moves: number = 0;
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private pressed: number = -2;

  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GGokigenNaname')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.livesNow(MAX_MOVES);
    this.reset();
  }

  private reset(): void {
    const g: GokiGen = gokiGen();
    this.num = g.num;
    this.ori = new Array<number>(M * M).fill(0);
    this.moves = 0;
    this.over = false;
    this.won = false;
    this.pressed = -2;
    this.startAt = Date.now();
  }

  private filledCount(): number {
    let n: number = 0;
    for (let i = 0; i < this.ori.length; i++) {
      if (this.ori[i] > 0) {
        n++;
      }
    }
    return n;
  }

  /** 当前每条线在两点上的计数与题目数字的吻合点数 */
  private numOk(): number {
    const cnt: number[] = new Array<number>(D * D).fill(0);
    for (let i = 0; i < M * M; i++) {
      const o: number = this.ori[i];
      if (o === 0) {
        continue;
      }
      const r: number = Math.floor(i / M);
      const c: number = i - r * M;
      if (o === 1) {
        cnt[r * D + c]++;
        cnt[(r + 1) * D + (c + 1)]++;
      } else {
        cnt[r * D + (c + 1)]++;
        cnt[(r + 1) * D + c]++;
      }
    }
    let n: number = 0;
    for (let i = 0; i < D * D; i++) {
      if (cnt[i] === this.num[i]) {
        n++;
      }
    }
    return n;
  }

  /** 无闭合回路 */
  private loopFree(): boolean {
    const p: number[] = [];
    for (let i = 0; i < D * D; i++) {
      p.push(i);
    }
    for (let i = 0; i < M * M; i++) {
      const o: number = this.ori[i];
      if (o === 0) {
        continue;
      }
      const r: number = Math.floor(i / M);
      const c: number = i - r * M;
      if (o === 1) {
        if (!dsuUnion(p, r * D + c, (r + 1) * D + (c + 1))) {
          return false;
        }
      } else {
        if (!dsuUnion(p, r * D + (c + 1), (r + 1) * D + c)) {
          return false;
        }
      }
    }
    return true;
  }

  /**
   * ★ 2026-10-23 第二期：斜线数回提示（排斥法）
   *
   * 每个圆点的数字 = 该点周围要画几条斜线。
   * 规则：某格若画成某方向，会让它碰到的圆点**超出**该点的数字
   *       ⇒ 这一格只能画**另一个方向**。
   *
   * 方向约定（见 numOk）：ori=1 是 ╲（碰 (r,c) 与 (r+1,c+1)），
   *                        ori=2 是 ╱（碰 (r,c+1) 与 (r+1,c)）。
   */
  private cntArr(): number[] {
    const cnt: number[] = new Array<number>(D * D).fill(0);
    for (let i = 0; i < M * M; i++) {
      const o: number = this.ori[i];
      if (o === 0) {
        continue;
      }
      const r: number = Math.floor(i / M);
      const c: number = i - r * M;
      if (o === 1) {
        cnt[r * D + c]++;
        cnt[(r + 1) * D + (c + 1)]++;
      } else {
        cnt[r * D + (c + 1)]++;
        cnt[(r + 1) * D + c]++;
      }
    }
    return cnt;
  }

  private overflows(cnt: number[], r: number, c: number, ori2: number): boolean {
    const a: number = ori2 === 1 ? (r * D + c) : (r * D + (c + 1));
    const b: number = ori2 === 1 ? ((r + 1) * D + (c + 1)) : ((r + 1) * D + c);
    return (cnt[a] + 1 > this.num[a]) || (cnt[b] + 1 > this.num[b]);
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    const cnt: number[] = this.cntArr();
    for (let i = 0; i < M * M; i++) {
      if (this.ori[i] !== 0) {
        continue;
      }
      const r: number = Math.floor(i / M);
      const c: number = i - r * M;
      const ok1: boolean = !this.overflows(cnt, r, c, 1);
      const ok2: boolean = !this.overflows(cnt, r, c, 2);
      if (ok1 === ok2) {
        continue;                      // 两种都行 或 都不行 ⇒ 推不出
      }
      const must: number = ok1 ? 1 : 2;
      const ch: string = must === 1 ? '╲' : '╱';
      return Hint.make([i],
        TG2('第 {0} 行第 {1} 列这一格只能画 {2}（另一个方向会让数字超限）',
          String(r + 1), String(c + 1), ch),
        TG2('Cell row {0}, column {1} must be {2} (the other way would overflow a clue)',
          String(r + 1), String(c + 1), ch), t0);
    }
    return Hint.none('none');
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一步看不出哪格只能画一个方向'));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 这款是"有唯一合法盘"的填充题 ⇒ 直接解出来（DFS + 两点计数剪枝 + DSU 剪掉闭环），
  // 再按解一格一格点。约束与生成器 gokiGen() 完全一致，所以解出来必然能过。
  /** 解出一盘合法摆法（长度 = M*M；空数组 = 没解出来，理论上不会） */
  private solveOri(): number[] {
    const sol: number[] = [];
    const ori2: number[] = new Array<number>(M * M).fill(0);
    const cnt: number[] = new Array<number>(D * D).fill(0);
    const par: number[] = [];
    for (let i = 0; i < D * D; i++) {
      par.push(i);
    }
    const rec = (k: number, p: number[]): boolean => {
      if (k === M * M) {
        for (let i = 0; i < M * M; i++) {
          sol.push(ori2[i]);
        }
        return true;
      }
      const r: number = Math.floor(k / M);
      const c: number = k - r * M;
      for (let v = 1; v <= 2; v++) {
        const a: number = v === 1 ? (r * D + c) : (r * D + (c + 1));
        const b: number = v === 1 ? ((r + 1) * D + (c + 1)) : ((r + 1) * D + c);
        if (cnt[a] + 1 > this.num[a] || cnt[b] + 1 > this.num[b]) {
          continue;                    // 这两个圆点的数字会被撑爆
        }
        const p2: number[] = p.slice();
        if (!dsuUnion(p2, a, b)) {
          continue;                    // 会围成闭合回路
        }
        cnt[a] = cnt[a] + 1;
        cnt[b] = cnt[b] + 1;
        ori2[k] = v;
        if (rec(k + 1, p2)) {
          return true;
        }
        cnt[a] = cnt[a] - 1;
        cnt[b] = cnt[b] - 1;
        ori2[k] = 0;
      }
      return false;
    };
    if (!rec(0, par)) {
      return [];
    }
    return sol;
  }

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
    const sol: number[] = this.solveOri();
    if (sol.length !== M * M) {
      return false;
    }
    for (let i = 0; i < M * M; i++) {
      if (this.ori[i] === sol[i]) {
        continue;
      }
      const r: number = Math.floor(i / M);
      const c: number = i - r * M;
      this.tapCell(r * 2 + 1, c * 2 + 1);      // tapCell 收的是"显示行/列"，方格都在奇数位
      return !this.over;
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

  private tapCell(r: number, c: number): void {
    if (this.over) {
      return;
    }
    if (r % 2 !== 1 || c % 2 !== 1) {
      return;
    }
    const i: number = Math.floor((r - 1) / 2) * M + Math.floor((c - 1) / 2);
    const o: number[] = this.ori.slice();
    const cur: number = o[i];
    o[i] = cur === 0 ? 1 : (cur === 1 ? 2 : 0);
    this.ori = o;
    this.moves++;
    if (this.filledCount() === M * M && this.numOk() === D * D && this.loopFree()) {
      this.over = true;
      this.won = true;
      this.finish(true);
      return;
    }
    if (this.moves >= this.diffTotal) {
      this.over = true; this.won = false;
      this.finish(false);
    }
  }

  private finish(solved: boolean): void {
    const r: GameResult = {
      gameId: 'gokigen_naname',
      solved: solved,
      score: solved ? Math.max(200, 1400 - this.moves * 10) : this.numOk() * 40,
      durationMs: Date.now() - this.startAt,
      levelReached: this.filledCount()
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  private cellIdx(r: number, c: number): number {
    return Math.floor((r - 1) / 2) * M + Math.floor((c - 1) / 2);
  }

  private dotVal(r: number, c: number): number {
    return this.num[Math.floor(r / 2) * D + Math.floor(c / 2)];
  }

  private cellChar(r: number, c: number): string {
    const o: number = this.ori[this.cellIdx(r, c)];
    return o === 1 ? '╲' : (o === 2 ? '╱' : '');
  }

  private slotBg(r: number, c: number): string {
    if (r % 2 === 0 && c % 2 === 0) {
      return this.theme.surfaceAlt;
    }
    if (r % 2 === 1 && c % 2 === 1) {
      const o: number = this.ori[this.cellIdx(r, c)];
      if (o === 0) {
        return this.theme.surface;
      }
      return this.theme.isDark ? '#123A4D' : '#BAE6FD';
    }
    return '#00000000';
  }

  build() {
    Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
        showHint: false,
        onAutoTap: () => { this.askAuto(); },
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
      Row({ space: Space.md }) {
        Column({ space: 2 }) {
        Text((TG('已画'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.filledCount()) + '/16'))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('数字吻合'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((String(this.numOk()) + '/25'))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('步数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(TG2('步数 {0}/{1}', Digits(String(this.moves), this.langCode), Digits(String(this.diffTotal), this.langCode)))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
      }
      .width('100%')

      Column({ space: 1 }) {
        ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8], (r: number) => {
          Row({ space: 1 }) {
            ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8], (c: number) => {
              Stack() {
              if ((r) % 2 === 0 && (c) % 2 === 0) {
              Text(String(this.dotVal((r), (c))))
              .fontSize(FontSize.sm)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.theme.inkSoft)
              } else if ((r) % 2 === 1 && (c) % 2 === 1) {
              Text(this.cellChar((r), (c)))
              .fontSize(FontSize.xl)
              .fontColor(Accent.textOn(this.theme.isDark, Palette.sky))
              }
              }
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.slotBg((r), (c)))
              .borderRadius(Radius.xs)
              .scale({
              x: this.pressed === (r) * 9 + (c) ? Motion.pressScale : 1,
              y: this.pressed === (r) * 9 + (c) ? Motion.pressScale : 1
              })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              .onTouch((e: TouchEvent) => {
              if (e.type === TouchType.Down) {
              this.pressed = (r) * 9 + (c);
              } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
              this.pressed = -2;
              }
              })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L614'; })
              .onBlur(() => { if (this.tvFocus === 'L614') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L614', Radius.xs))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tapCell((r), (c)); }); })
              .onClick(() => {
              Haptics.tick();
              this.tapCell((r), (c));
              })
            }, (c: number) => 'gk' + r + '-' + c)
          }
          .width(Math.min(Bp.width - 2 * Space.lg, Math.max(210, Bp.height - 360)))
        }, (r: number) => 'gkr' + r)
      }
      .width('100%')
      .padding(Space.xs)
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.md)

      Row({ space: Space.md }) {
        Button(this.over ? (this.won ? TG('🎉 已通关') : TG('已结束')) : (Bp.tinyScreen() || Bp.isWatch() ? TG('点方块循环') : TG('点方块：空 → ╲ → ╱ → 空')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.sm)
          .fontColor(this.theme.inkSoft)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(44))
          .enabled(false)
        Button(TG('提示'))
          .fontSize(FontSize.sm)
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          // ★ 2026-10-24 修：这两个按钮在 **Row** 里（和左边那条 layoutWeight(1) 的说明按钮同一行）
          //   Row 里用 width('100%') 会抢占整行宽度 ⇒ 把「重开」挤到屏幕外（真机实测：dump 里没有它）
          //   ⇒ Row 里应该用 layoutWeight 按比例分，和左边那个保持一致
          .layoutWeight(1)
          .height(Cell.tap(44))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L651'; })
          .onBlur(() => { if (this.tvFocus === 'L651') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L651'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
          .onClick(() => {
            this.askHint();
          })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md)
          .fontColor(Palette.primaryInk)
          .backgroundColor(Palette.primary)
          .borderRadius(Radius.md)
          .width(96)
          .height(Cell.tap(44))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L665'; })
          .onBlur(() => { if (this.tvFocus === 'L665') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L665'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
          .onClick(() => {
            Haptics.tap();
            this.reset();
          })
      }
      .width('100%')

      Text(TG('圆点数字 = 交汇在此的斜线条数；斜线不能连成圈'))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }




}
