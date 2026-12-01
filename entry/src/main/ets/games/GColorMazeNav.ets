/**
 * 色彩迷宫 🌀
 * 规则：6×6 彩砖盘，只能走进「与脚下同色」的四邻砖（每走一步就换一次颜色基准），起点随机。
 * 胜负：踩到终点 🏁 = 通关；步数超过上限 = 失败。
 */
import { A11y } from '../core/A11y';
import { FontSize, Space, Radius, Palette, Motion, Theme, Cell } from '../core/Design';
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

const N: number = 6; const CELLS: number = N * N;
// ★★ 2026-10-13 修复（奥森："电脑水平太低" 挖出的尺寸越界）：
//   GameDiff.sizeScale 困难档 = ×1.3 ⇒ 棋盘会变成 8×8
//   而数组原来按 CELLS = 36 开 ⇒ 【困难档必越界】✗
//   ⇒ 按【困难档最大尺寸】开数组（多占几百个 int，可忽略）
const MAX_N: number = 8;
const MAX_CELLS: number = MAX_N * MAX_N; const CMAX: number = 4; const DMAX: number = 26;
const HUE: string[] = ['#EF4444', '#10B981', '#0EA5E9', '#8B5CF6'];
interface ColorMap {
 color: number[]; start: number; goal: number;
}
/** 先随机走一条整条同色的通路，再给其余砖上色并封住终点 ⇒ 必定可解、且不能一步到 */
// ★★ 2026-10-13 修复（困难档 ×1.3 ⇒ 棋盘 8×8，原来只生成前 36 格 ⇒ 后 28 格是死格子）
function genMap(n: number): ColorMap {
 const color: number[] = new Array<number>(MAX_CELLS).fill(-1);
 let cur: number = Math.floor(Math.random() * n * n); const start: number = cur;
 color[cur] = 0; const len: number = 10 + Math.floor(Math.random() * 6);
 for (let s = 0; s < len; s++) {
 const r: number = Math.floor(cur / n); const c: number = cur - r * n; const opts: number[] = [];
 if (r > 0 && color[cur - n] < 0) { opts.push(cur - n); }
 if (r < n - 1 && color[cur + n] < 0) { opts.push(cur + n); }
 if (c > 0 && color[cur - 1] < 0) { opts.push(cur - 1); }
 if (c < n - 1 && color[cur + 1] < 0) { opts.push(cur + 1); }
 if (opts.length === 0) { break; }
 const nx: number = opts[Math.floor(Math.random() * opts.length)]; color[nx] = 0; cur = nx;
 }
 const goal: number = cur;
 for (let i = 0; i < n * n; i++) {
 if (color[i] >= 0) { continue; }
 const r: number = Math.floor(i / n); const c: number = i - r * n; const bad: number[] = [];
 if (r > 0) { bad.push(color[i - n]); }
 if (r < n - 1) { bad.push(color[i + n]); }
 if (c > 0) { bad.push(color[i - 1]); }
 if (c < n - 1) { bad.push(color[i + 1]); }
 let v: number = 1 + Math.floor(Math.random() * (CMAX - 1));
 for (let t = 0; t < 8 && bad.indexOf(v) >= 0; t++) {
 v = 1 + Math.floor(Math.random() * (CMAX - 1));
 }
 color[i] = v;
 }
 // 终点保持与通路同色：通路本身就是"这条路"，改写终点颜色会让它变成走不到的孤岛
 return { color: color, start: start, goal: goal };
}
/**
 * 同色最短路长度（BFS：只能踩与起点同色的砖）—— 结算时当「本局的下限」用。
 * 返回 -1 = 走不到（生成器保证有解，这里只是兜底）。
 * 成本：≤ MAX_CELLS(64) 格，一次结算只调一次，不进帧循环。
 */
function bestPath(color: number[], n: number, from: number, to: number): number {
 if (from === to) { return 0; }
 const dist: number[] = new Array<number>(n * n).fill(-1);
 const q: number[] = [from];
 dist[from] = 0;
 let head: number = 0;
 while (head < q.length) {
 const cur: number = q[head];
 head = head + 1;
 const r: number = Math.floor(cur / n);
 const c: number = cur % n;
 const nb: number[] = [];
 if (r > 0) { nb.push(cur - n); }
 if (r < n - 1) { nb.push(cur + n); }
 if (c > 0) { nb.push(cur - 1); }
 if (c < n - 1) { nb.push(cur + 1); }
 for (let k = 0; k < nb.length; k++) {
 const t: number = nb[k];
 if (dist[t] >= 0 || color[t] !== color[from]) { continue; }
 dist[t] = dist[cur] + 1;
 if (t === to) { return dist[t]; }
 q.push(t);
 }
 }
 return dist[to];
}
  @Component
export struct GColorMazeNav {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：棋盘边长（原 N=6；简单 ×0.7 / 普通 ×1 / 困难 ×1.3）
  //   ⚠️ 光改常量没用 —— 渲染原本用的是写死的 [0, 1, 2, 3, 4, 5]，上面已一并改成按尺寸生成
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
  @State private diffTotal: number = Bp.isShort() ? Math.min(GameDiff.sizeNow(6), 6) : GameDiff.sizeNow(6);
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

  @State private color: number[] = []; @State private pos: number = 0;
  @State private goal: number = 0; @State private steps: number = 0;
  @State private over: boolean = false; @State private won: boolean = false;
  @State private note: string = '';

 private startAt: number = 0;
 /** 本局起点（结算算 par 用；不参与渲染，不用 @State） */
 private startPos: number = 0;

 aboutToAppear(): void {
   LanRace.noteStart(); this.reset();
   // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
   if (Hint.demoOnce('GColorMazeNav')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
 }
 onRestart(): void {
    this.diffTotal = Bp.isShort() ? Math.min(GameDiff.sizeNow(6), 6) : GameDiff.sizeNow(6);
     this.reset(); }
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
    this.aiGo(0);
    return !this.over;
  }

  /** 提示：下一步往哪走 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const t: number = this.aiNext();
    if (t < 0) { return Hint.none('none'); }
    const dr: number = Math.floor(t / this.diffTotal) - Math.floor(this.pos / this.diffTotal);
    const dc: number = t % this.diffTotal - this.pos % this.diffTotal;
    const dir: string = dr < 0 ? TG('上') : (dr > 0 ? TG('下') : (dc < 0 ? TG('左') : TG('右')));
    return Hint.make([t], TG2('往「{0}」走一步（只能走同色砖）', dir),
      TG2('Step {0} — only tiles of the same colour', dir), t0);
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
 const m: ColorMap = genMap(this.diffTotal); this.color = m.color; this.pos = m.start; this.goal = m.goal; this.startPos = m.start;
 this.steps = 0; this.over = false; this.won = false; this.note = TG('只能走同色砖，踩到 🏁 通关');
 this.startAt = Date.now();
 }
 private go(dr: number, dc: number): void {
 if (this.over) { return; }
 const r: number = Math.floor(this.pos / this.diffTotal) + dr; const c: number = this.pos % this.diffTotal + dc;
 if (r < 0 || r >= this.diffTotal || c < 0 || c >= this.diffTotal) {
 this.note = TG('越界了，回头 🧱'); return;
 }
 const t: number = r * this.diffTotal + c;
 if (this.color[t] !== this.color[this.pos]) {
 this.note = TG('那块颜色不同，走不过去 🚫'); return;
 }
 this.pos = t; this.steps++;
 if (t === this.goal) {
 this.note = TG('踩到终点，通关 🎉'); this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true); return;
 }
 if (this.steps >= DMAX) {
 this.note = TG('步数用尽，没摸到终点 😵'); this.finish(false); return;
 }
 this.note = TG2("已走 {0} 步，还剩 {1} 步",Digits(String(this.steps), this.langCode), (DMAX - this.steps));
 }
 private finish(solved: boolean): void {
 this.over = true; this.won = solved;
 LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
 // ★★★ 2026-11-08（game-balancer）修「越难分越少 + 慢赢不如快输」：
 //   ① 原式 `70 + (DMAX - steps) * 3` 拿写死的 DMAX=26 当分母，与棋盘大小无关
 //      ⇒ 三档打得再漂亮也是同一档分数（难度给不了任何奖励）；
 //   ② 输局 `steps*3` 上限 78 > 慢赢（走满 26 步）的 70 ⇒ **耗光步数比通关分还高**。
 //   ⇒ 效率按「本局真实最短同色路 par」归一（0~1，与棋盘无关），乘档位权重 0.7+0.1n
 //      （4→1.1 / 6→1.3 / 8→1.5）⇒ 难度越高分越高；输局封顶 30×权重 < 赢局下限 70×权重。
 const parRaw: number = bestPath(this.color, this.diffTotal, this.startPos, this.goal);
 const par: number = parRaw > 0 ? parRaw : 1;
 const span: number = DMAX - par > 4 ? DMAX - par : 4;
 let eff: number = (DMAX - this.steps) / span;
 if (eff < 0) { eff = 0; }
 if (eff > 1) { eff = 1; }
 const mul: number = 0.7 + 0.1 * this.diffTotal;
 let prog: number = this.steps / par;
 if (prog > 1) { prog = 1; }
 this.onFinish({
 gameId: 'color_maze_nav', solved: solved,
 score: solved ? Math.round((70 + 70 * eff) * mul) : Math.round(30 * mul * prog),
 durationMs: Date.now() - this.startAt, levelReached: solved ? 2 : 1
 });
 }
  /** AI 用：只走同色砖，BFS 找一条到终点的路，返回要走的下一格（-1 = 走不到） */
  private aiNext(): number {
    const n: number = this.diffTotal;
    const total: number = n * n;
    if (this.pos === this.goal) { return -1; }
    const prev: number[] = new Array<number>(total).fill(-2);
    const q: number[] = [this.pos];
    prev[this.pos] = -1;
    let head: number = 0;
    let found: boolean = false;
    while (head < q.length) {
      const cur: number = q[head];
      head = head + 1;
      if (cur === this.goal) { found = true; break; }
      const r: number = Math.floor(cur / n);
      const c: number = cur % n;
      const nb: number[] = [];
      if (r > 0) { nb.push(cur - n); }
      if (r < n - 1) { nb.push(cur + n); }
      if (c > 0) { nb.push(cur - 1); }
      if (c < n - 1) { nb.push(cur + 1); }
      for (let k = 0; k < nb.length; k++) {
        const t: number = nb[k];
        if (prev[t] !== -2 || this.color[t] !== this.color[cur]) { continue; }
        prev[t] = cur;
        q.push(t);
      }
    }
    if (!found) { return -1; }
    let c2: number = this.goal;
    while (prev[c2] >= 0 && prev[c2] !== this.pos) { c2 = prev[c2]; }
    return prev[c2] === this.pos ? c2 : -1;
  }

  /** AI 用：沿同色通路走一步 */
  private aiGo(_d: number): void {
    const t: number = this.aiNext();
    if (t < 0) { return; }
    const dr: number = Math.floor(t / this.diffTotal) - Math.floor(this.pos / this.diffTotal);
    const dc: number = t % this.diffTotal - this.pos % this.diffTotal;
    this.go(dr, dc);
  }

 build() {
 Column({ space: Space.xs }) {
   // ★ 演示条（共用组件；未演示时高度为 0，不占位）
   DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
   HintBar({
     showHint: true,
     onHintTap: () => { this.askHint(); },
     onAutoTap: () => { this.askAuto(); },
     autoOn: this.autoId >= 0,
     demoOn: false,
     disabled: this.demoId >= 0,
   })
 Text(TG2("步数 {0}/{1}　脚下 {2}",Digits(String(this.steps), this.langCode), DMAX, (this.color[this.pos] + 1))
 + TG2(' 号色　终点 {0} 号色', (this.color[this.goal] + 1))).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%')
 Column({ space: Space.xs }) {
 ForEach(this.rowIdx(), (r: number) => {
 Row({ space: Space.xs }) {
 ForEach(this.rowIdx(), (c: number) => {
 Stack() {
 // ★ 色盲辅助（项目 D ③）：每格叠一个颜色字母 ——「同色才能走」是这个迷宫唯一的判据
 //   · 格子尺寸：困难档 8×8 ⇒ 单格实测约 36×44，字形取 9 号
 //     （不用 A11y.glyphSize(44)：它会给 15 号，在 36px 宽的格子里会和 🔵 / 🏁 打架）
 //   · 不挡内容：字母与 🔵/🏁 并排居中（合计约 27px / 36px），不重叠、不遮挡
 Row({ space: 2 }) {
 Text(A11y.glyph(this.color[r * this.diffTotal + c]))
   .fontSize(9).fontWeight(FontWeight.Bold)
   .fontColor(A11y.glyphInk(this.color[r * this.diffTotal + c]))
   .textShadow(A11y.glyphShadow())
 Text(this.pos === r * this.diffTotal + c ? '🔵' : (r * this.diffTotal + c === this.goal ? '🏁' : '')).fontSize(FontSize.md)
 }
 }.layoutWeight(1).height(Bp.isShort() ? Cell.of(30) : Cell.tap(32)).backgroundColor(HUE[this.color[r * this.diffTotal + c]]).borderRadius(Radius.sm).borderWidth(this.pos === r * this.diffTotal + c ? 3 : 0).borderColor('#FFFFFF').animation({ duration: Motion.fast, curve: Motion.snap() }).focusable(Tv.on())
 .onFocus(() => { this.tvFocus = 'L351'; })
 .onBlur(() => { if (this.tvFocus === 'L351') { this.tvFocus = ''; } })
 .outline(Tv.focusOutline(this.tvFocus === 'L351', Radius.sm)).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.note = TG('滑动或按方向键走同色砖 🌀'); }); }).onClick(() => { Haptics.tick(); this.note = TG('滑动或按方向键走同色砖 🌀'); })
 }, (c: number) => 'c' + c) }.width('100%')
 // ★★★ 2026-12-01 阿语真机：RTL 会镜像迷宫格子行 ⇒ 逻辑列 0 显示在最右，
 //   左右方向与起点/出口都会与逻辑相反。棋盘是空间内容，钉 LTR。
 .direction(Direction.Ltr)
 }, (r: number) => 'r' + r)
 }.width('100%').gesture(
 SwipeGesture({ fingers: 1, direction: SwipeDirection.All, speed: 20 }).onAction((e: GestureEvent) => {
 const a: number = e.angle;
 if (a >= -45 && a < 45) { this.go(0, 1); }
 else if (a >= 45 && a < 135) { this.go(1, 0); }
 else if (a >= -135 && a < -45) { this.go(-1, 0); }
 else { this.go(0, -1); }
 })
)
 Text(this.note).fontSize(FontSize.sm)
        .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() }).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center)
 Row({ space: Space.xs }) {
 Button('↑')
      // ★ 2026-11-03（第 1119 轮）无障碍：方向键要念出方向词，
      //   读屏把箭头符号念成「上箭头」—— 用户不知道这是移动还是上一项。
      .accessibilityText(TG('向上移动'))
      .accessibilityLevel('yes')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).layoutWeight(1).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32)).fontSize(FontSize.lg).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.sm).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L373'; })
      .onBlur(() => { if (this.tvFocus === 'L373') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L373', Radius.sm)).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.go(-1, 0); }); }).onClick(() => { Haptics.tap(); this.go(-1, 0); })
 Button('↓')
      // ★ 2026-11-03（第 1119 轮）无障碍：方向键要念出方向词，
      //   读屏把箭头符号念成「上箭头」—— 用户不知道这是移动还是上一项。
      .accessibilityText(TG('向下移动'))
      .accessibilityLevel('yes')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).layoutWeight(1).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32)).fontSize(FontSize.lg).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.sm).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L379'; })
      .onBlur(() => { if (this.tvFocus === 'L379') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L379', Radius.sm)).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.go(1, 0); }); }).onClick(() => { Haptics.tap(); this.go(1, 0); })
 Button('←')
      // ★ 2026-11-03（第 1119 轮）无障碍：方向键要念出方向词，
      //   读屏把箭头符号念成「上箭头」—— 用户不知道这是移动还是上一项。
      .accessibilityText(TG('向左移动'))
      .accessibilityLevel('yes')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).layoutWeight(1).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32)).fontSize(FontSize.lg).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.sm).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L385'; })
      .onBlur(() => { if (this.tvFocus === 'L385') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L385', Radius.sm)).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.go(0, -1); }); }).onClick(() => { Haptics.tap(); this.go(0, -1); })
 Button('→')
      // ★ 2026-11-03（第 1119 轮）无障碍：方向键要念出方向词，
      //   读屏把箭头符号念成「上箭头」—— 用户不知道这是移动还是上一项。
      .accessibilityText(TG('向右移动'))
      .accessibilityLevel('yes')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).layoutWeight(1).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32)).fontSize(FontSize.lg).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.sm).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L391'; })
      .onBlur(() => { if (this.tvFocus === 'L391') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L391', Radius.sm)).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.go(0, 1); }); }).onClick(() => { Haptics.tap(); this.go(0, 1); })
 Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).layoutWeight(1).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32)).fontSize(FontSize.sm).fontColor(Palette.primaryInk).backgroundColor(Palette.primary).borderRadius(Radius.sm).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L393'; })
      .onBlur(() => { if (this.tvFocus === 'L393') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L393', Radius.sm)).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
 }
    // ★★★ 2026-12-01 阿语真机：RTL 把方向键顺序镜像成「重开 → ← ↓ ↑」，
    //   但每个键的方向含义没变 ⇒ 空间控件必须钉 LTR（与 G2048/GBreakout 同判据）。
    .direction(Direction.Ltr)
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%') }.width('100%').height('100%').justifyContent(FlexAlign.Start)
 }
}