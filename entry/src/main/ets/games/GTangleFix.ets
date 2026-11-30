/**
 * 解缠 tangle_fix —— 六个节点排成一行，连线之间的交叉数必须降到 0
 *
 * 交叉判据（纯组合，不需要画线）：两条边 (a,b)、(c,d) 在序列上「互相穿插」即交叉
 * 操作：点两个节点交换位置；步数用完仍交叉 ⇒ 失败
 * 进度：交叉数 ／ 剩余交换 ／ 得分
 */

import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const NODES: number = 6;
const LIMIT: number = 26;
const LABELS: string[] = ['A', 'B', 'C', 'D', 'E', 'F'];

/** 三套边表（每条 6 条边，扁平存放：a0,b0,a1,b1...） */
const EDGE_LIB: number[][] = [
  [0, 4, 1, 5, 2, 3, 0, 2, 1, 4, 3, 5],
  [0, 3, 1, 4, 2, 5, 0, 5, 1, 3, 2, 4],
  [0, 2, 1, 5, 2, 4, 0, 4, 1, 3, 3, 5]
];

function tint(hex: string, isDark: boolean): string {
  return (isDark ? '#3A' : '#26') + hex.substring(1);
}

@Component
export struct GTangleFix {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（time）：LIMIT 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.timeNow(LIMIT);
  onFinish: (r: GameResult) => void = () => {};

  @State order: number[] = [];
  @State edges: number[] = [];
  @State sel: number = -1;
  @State swaps: number = 0;
  @State ticks: number = 0;          // 每步 +1，驱动重绘
  @State over: boolean = false;
  @State won: boolean = false;
  @State score: number = 0;

  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GTangleFix')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.timeNow(LIMIT);
    this.reset();
  }

  private posOf(node: number): number {
    return this.order.indexOf(node);
  }

  private cross(a: number, b: number, c: number, d: number): boolean {
    const p1: number = this.posOf(a);
    const p2: number = this.posOf(b);
    const p3: number = this.posOf(c);
    const p4: number = this.posOf(d);
    const l1: number = Math.min(p1, p2);
    const r1: number = Math.max(p1, p2);
    const l2: number = Math.min(p3, p4);
    const r2: number = Math.max(p3, p4);
    const in12: boolean = l1 < l2 && l2 < r1 && r1 < r2;
    const in21: boolean = l2 < l1 && l1 < r2 && r2 < r1;
    return in12 || in21;
  }

  private crossCount(): number {
    let n: number = 0;
    const cnt: number = this.edges.length / 2;
    for (let i = 0; i < cnt; i++) {
      for (let j = i + 1; j < cnt; j++) {
        if (this.cross(this.edges[i * 2], this.edges[i * 2 + 1],
          this.edges[j * 2], this.edges[j * 2 + 1])) {
          n++;
        }
      }
    }
    return n;
  }

  private edgeBad(k: number): boolean {
    const cnt: number = this.edges.length / 2;
    for (let j = 0; j < cnt; j++) {
      if (j === k) {
        continue;
      }
      if (this.cross(this.edges[k * 2], this.edges[k * 2 + 1],
        this.edges[j * 2], this.edges[j * 2 + 1])) {
        return true;
      }
    }
    return false;
  }

  private edgeLo(k: number): number {
    const a: number = this.posOf(this.edges[k * 2]);
    const b: number = this.posOf(this.edges[k * 2 + 1]);
    return Math.min(a, b);
  }

  private edgeHi(k: number): number {
    const a: number = this.posOf(this.edges[k * 2]);
    const b: number = this.posOf(this.edges[k * 2 + 1]);
    return Math.max(a, b);
  }

  /** 第一处交叉的说明文字，没有交叉就返回空串 */
  private crossText(): string {
    const cnt: number = this.edges.length / 2;
    for (let i = 0; i < cnt; i++) {
      for (let j = i + 1; j < cnt; j++) {
        const c1: boolean = this.cross(this.edges[i * 2], this.edges[i * 2 + 1],
          this.edges[j * 2], this.edges[j * 2 + 1]);
        if (c1) {
          return LABELS[this.edges[i * 2]] + LABELS[this.edges[i * 2 + 1]]
            + TG(' 与 ') + LABELS[this.edges[j * 2]] + LABELS[this.edges[j * 2 + 1]] + TG(' 交叉');
        }
      }
    }
    return '';
  }

  private reset(): void {
    let bestOrd: number[] = [];
    let bestEdges: number[] = [];
    let bestCross: number = -1;
    for (let attempt = 0; attempt < 60; attempt++) {
      const ord: number[] = [];
      for (let i = 0; i < NODES; i++) {
        ord.push(i);
      }
      for (let i = NODES - 1; i > 0; i--) {
        const j: number = Math.floor(Math.random() * (i + 1));
        const t: number = ord[i];
        ord[i] = ord[j];
        ord[j] = t;
      }
      const lib: number = Math.floor(Math.random() * EDGE_LIB.length);
      this.order = ord;
      this.edges = EDGE_LIB[lib].slice();
      const c: number = this.crossCount();
      if (c > bestCross) {
        bestCross = c;
        bestOrd = ord.slice();
        bestEdges = EDGE_LIB[lib].slice();
      }
      if (c >= 5) {
        break;
      }
    }
    this.order = bestOrd;
    this.edges = bestEdges;
    this.sel = -1;
    this.swaps = 0;
    this.ticks = 0;
    this.over = false;
    this.won = false;
    this.score = 0;
    this.startAt = Date.now();
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 只有 6 个节点 ⇒ 6! = 720 种摆法全枚举一遍，找一个"交叉数 = 0"的摆法，
  // 再按位置一步步换过去。交叉数只跟摆法有关（组合判定），所以这一步是精确解，不是启发式。
  /** 按给定摆法数交叉（纯函数：用传入的 ord，不动 this.order） */
  private crossOf(ord: number[], edges: number[]): number {
    const pos: number[] = [];
    for (let i = 0; i < NODES; i++) {
      pos.push(0);
    }
    for (let i = 0; i < ord.length; i++) {
      pos[ord[i]] = i;
    }
    let n: number = 0;
    const cnt: number = edges.length / 2;
    for (let i = 0; i < cnt; i++) {
      const a: number = pos[edges[i * 2]];
      const b: number = pos[edges[i * 2 + 1]];
      const l1: number = Math.min(a, b);
      const r1: number = Math.max(a, b);
      for (let j = i + 1; j < cnt; j++) {
        const c: number = pos[edges[j * 2]];
        const d: number = pos[edges[j * 2 + 1]];
        const l2: number = Math.min(c, d);
        const r2: number = Math.max(c, d);
        if ((l1 < l2 && l2 < r1 && r1 < r2) || (l2 < l1 && l1 < r2 && r2 < r1)) {
          n++;
        }
      }
    }
    return n;
  }

  /** 枚举 720 种摆法，返回第一个交叉数为 0 的（找不到返回空数组） */
  private solveTarget(): number[] {
    const out: number[] = [];
    const cur: number[] = [];
    const used: boolean[] = [];
    for (let i = 0; i < NODES; i++) {
      used.push(false);
    }
    const rec = (): void => {
      if (out.length > 0) {
        return;
      }
      if (cur.length === NODES) {
        if (this.crossOf(cur, this.edges) === 0) {
          for (let i = 0; i < NODES; i++) {
            out.push(cur[i]);
          }
        }
        return;
      }
      for (let v = 0; v < NODES; v++) {
        if (used[v]) {
          continue;
        }
        used[v] = true;
        cur.push(v);
        rec();
        cur.pop();
        used[v] = false;
        if (out.length > 0) {
          return;
        }
      }
    };
    rec();
    return out;
  }

  /** 下一对要交换的位置（空数组 = 已经解开 / 解不了） */
  private planSwap(): number[] {
    const tgt: number[] = this.solveTarget();
    if (tgt.length !== NODES) {
      return [];
    }
    let i: number = -1;
    for (let k = 0; k < NODES; k++) {
      if (this.order[k] !== tgt[k]) {
        i = k;
        break;
      }
    }
    if (i < 0) {
      return [];
    }
    for (let k = 0; k < NODES; k++) {
      if (this.order[k] === tgt[i]) {
        return [i, k];
      }
    }
    return [];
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
    if (this.crossCount() === 0) {
      return false;
    }
    const pr: number[] = this.planSwap();
    if (pr.length !== 2) {
      return false;
    }
    if (this.sel >= 0) {
      this.tap(this.sel);             // 清掉残留的选中，免得下一次点击变成"交换"
    }
    this.tap(pr[0]);
    this.tap(pr[1]);
    return !this.over;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.crossCount() === 0) {
      return Hint.none('none');
    }
    const pr: number[] = this.planSwap();
    if (pr.length !== 2) {
      return Hint.none('none');
    }
    const a: string = LABELS[this.order[pr[0]]];
    const b: string = LABELS[this.order[pr[1]]];
    return Hint.make([pr[0], pr[1]],
      TG2('把 {0} 和 {1} 换个位置（换完交叉会少）', a, b),
      'Swap ' + a + ' and ' + b, t0);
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

  private tap(p: number): void {
    if (this.over) {
      return;
    }
    if (this.sel < 0) {
      this.sel = p;
      return;
    }
    if (this.sel === p) {
      this.sel = -1;
      return;
    }
    const ord: number[] = this.order.slice();
    const t: number = ord[this.sel];
    ord[this.sel] = ord[p];
    ord[p] = t;
    this.order = ord;
    this.sel = -1;
    this.swaps++;
    this.ticks++;
    if (this.crossCount() === 0) {
      this.over = true;
      this.won = true;
      const sec: number = Math.floor((Date.now() - this.startAt) / 1000);
      this.score = Math.max(80, 500 - this.swaps * 12 - sec * 2);
      this.finish(true);
      return;
    }
    if (this.swaps >= this.diffTotal) {
      this.over = true;
      this.won = false;
      this.score = 0;
      this.finish(false);
    }
  }

  private finish(solved: boolean): void {
    const r: GameResult = {
      gameId: 'tangle_fix',
      solved: solved,
      score: this.score,
      durationMs: Date.now() - this.startAt,
      levelReached: this.diffTotal - this.swaps
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  private tip(): string {
    if (this.over) {
      return this.won ? TG2("全部解开了 🎉 得分 {0}",Digits(String(this.score), this.langCode)) : TG('交换次数用完，还缠着');
    }
    return this.sel < 0 ? TG('点一个节点，再点另一个换位') : TG2("已选中 {0}，点谁与它换？", LABELS[this.order[this.sel]]);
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
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('交叉'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.crossCount())))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.xs)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.sm)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('剩余交换'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((String(this.diffTotal - this.swaps)))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.xs)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.sm)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.xs)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.sm)
        .shadow(Shadow.card)
      }
      .width('100%')

      // 节点行
      Row({ space: Space.xs }) {
        ForEach([0, 1, 2, 3, 4, 5], (p: number) => {
          Stack() {
          Text(LABELS[this.order[(p)]])
          .fontSize(FontSize.lg)
          .fontWeight(FontWeight.Bold)
          .fontColor(Accent.textOn(this.theme.isDark, Palette.primaryDeep))
          }
          // ★ 2026-11-09：原来 `layoutWeight(1)+aspectRatio(1)` ⇒ 每个圆直径 = 行宽/6 ≈ 139vp
          //   （判据 1822 的乘法形态）⇒ 把下方「彩色横条」面板整行挤出屏。改成固定 56vp。
          .width(Cell.of(56))
          .height(Cell.of(56))
          .backgroundColor(tint(Palette.wheel[this.order[(p)] % Palette.wheel.length], this.theme.isDark))
          .borderRadius(Radius.full)
          .border({
          width: this.sel === (p) ? 3 : 1,
          color: this.sel === (p) ? Palette.amber : this.theme.line
          })
          .scale({ x: this.sel === (p) ? Motion.pressScale : 1, y: this.sel === (p) ? Motion.pressScale : 1 })
          .animation({ duration: Motion.fast, curve: Motion.snap() })
          .onClick(() => {
          Haptics.tick();
          this.tap((p));
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L566'; })
          .onBlur(() => { if (this.tvFocus === 'L566') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L566', Radius.full))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((p)); }); })
        }, (p: number) => 'p' + p)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceAround)

      // 每条线一行「公交图」，重叠 = 交叉
      Column({ space: Space.xs }) {
        ForEach([0, 1, 2, 3, 4, 5], (k: number) => {
          Row({ space: Space.xs }) {
          ForEach([0, 1, 2, 3, 4, 5], (p: number) => {
          Text(this.edgeMark(((k)), (p)))
          .fontSize(FontSize.xxs)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.edgeBad(((k))) ? Palette.rose : Palette.primaryDeep)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .backgroundColor(this.edgeFill(((k)), (p)))
          .borderRadius(Radius.xs)
          .animation({ duration: Motion.fast, curve: Motion.snap() })
          }, (p: number) => 't' + p)
          }
          .width('100%')
          .height(FontSize.lg)
        }, (k: number) => 'e' + k)
      }
      .width('100%')
      .padding(Space.sm)
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.md)

      Text(this.tip())
        .fontSize(FontSize.sm)
        .fontColor(this.over
          ? (this.won ? Palette.emerald : Palette.rose)
          : this.theme.inkSoft)
        .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Text(this.over || this.crossCount() === 0 ? '' : '🔴 ' + this.crossText())
        .fontSize(FontSize.xs)
        .fontColor(Palette.rose)
        .width('100%')

      Row({ space: Space.md }) {
        Button(TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md)
          .fontColor(Palette.primaryInk)
          .backgroundColor(Palette.primaryDeep)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.tap(44))
          .onClick(() => {
            Haptics.tap();
            this.reset();
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L623'; })
          .onBlur(() => { if (this.tvFocus === 'L623') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L623'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      }
      .width('100%')

      Text(TG('两条线端点在序列里互相穿插，就是交叉；把交叉降到 0 即通关'))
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









  /** 该位置在这条线上画什么 */
  private edgeMark(k: number, p: number): string {
    const lo: number = this.edgeLo(k);
    const hi: number = this.edgeHi(k);
    if (p === lo) {
      return LABELS[this.edges[k * 2]];
    }
    if (p === hi) {
      return LABELS[this.edges[k * 2 + 1]];
    }
    return (p > lo && p < hi) ? '━━' : '';
  }

  private edgeFill(k: number, p: number): string {
    const lo: number = this.edgeLo(k);
    const hi: number = this.edgeHi(k);
    if (p < lo || p > hi) {
      return this.theme.surface;
    }
    return this.edgeBad(k) ? tint(Palette.rose, this.theme.isDark) : tint(Palette.primary, this.theme.isDark);
  }
}
