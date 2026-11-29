/**
 * 复合连线 —— 从左上角连到右下角，但要同时满足两个条件：数字和 = 目标、步数 ≤ 上限
 *
 * 玩法：点相邻格把线接长（只能上下左右接在当前末端）；点末端那格可回退一步；
 *       接到右下角时自动判定：和与步数都对 ⇒ 通关，否则算一次失败（最多 5 次）
 * 关卡：每局随机生成 6×6 数字盘 + 障碍格，目标与步数上限由一条真实存在的通路反推 ⇒ 一定有解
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

const N: number = 6;
const START: number = 0;
const GOAL: number = N * N - 1;
const MAX_FAIL: number = 5;

function range(n: number): number[] {
  const a: number[] = [];
  for (let i = 0; i < n; i++) {
    a.push(i);
  }
  return a;
}

@Component
export struct GCompoundConnect {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（lives）：MAX_FAIL 按难度换算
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
  @State private diffTotal: number = GameDiff.livesNow(MAX_FAIL);
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];
  @State private path: number[] = [];
  /** ★ AI 代打/提示：出题时那条真实通路的格子序列（reset 里存下来） */
  private sol: number[] = [];
  /** ★ 2026-11-08 代打自己搜出来的路径（不读 sol） */
  private aiSol: number[] = [];
  @State private target: number = 0;
  @State private maxSteps: number = 0;
  @State private fails: number = 0;
  @State private msg: string = TG('从左上角出发，接到右下角');
  @State private over: boolean = false;
  @State private won: boolean = false;

  private startAt: number = 0;
  private finished: boolean = false;
  private rows: number[] = range(N);

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GCompoundConnect')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.livesNow(MAX_FAIL);
    this.reset();
  }

  private idx(r: number, c: number): number {
    return r * N + c;
  }

  private reset(): void {
    const b: number[] = new Array<number>(N * N).fill(0);
    for (let i = 0; i < b.length; i++) {
      b[i] = 1 + Math.floor(Math.random() * 5);
    }
    let blocked: number = 0;
    for (let i = 0; i < b.length; i++) {
      if (i !== START && i !== GOAL && Math.random() < 0.12) {
        b[i] = 0;
        blocked++;
      }
    }
    let path: number[] = this.walk(b, START, GOAL);
    if (path.length < 7 || blocked < 3) {
      // 生成失败（极少见）：退化成一条单调通路，保证一定有解
      const p: number[] = [START];
      let r: number = 0;
      let c: number = 0;
      while (r < N - 1 || c < N - 1) {
        if (r >= N - 1) {
          c++;
        } else if (c >= N - 1) {
          r++;
        } else if (Math.random() < 0.5) {
          r++;
        } else {
          c++;
        }
        p.push(this.idx(r, c));
      }
      path = p;
      for (let i = 0; i < path.length; i++) {
        b[path[i]] = 1 + Math.floor(Math.random() * 5);
      }
    }
    let sum: number = 0;
    for (let i = 0; i < path.length; i++) {
      sum += b[path[i]];
    }
    this.sol = path;
    this.aiSol = [];   // ★ 新题：代打路径作废
    this.board = b;
    this.target = sum;
    this.maxSteps = path.length;
    this.path = [];
    this.fails = 0;
    this.over = false;
    this.won = false;
    this.finished = false;
    this.msg = TG('从左上角出发，接到右下角');
    this.startAt = Date.now();
  }

  /** 随机 DFS 找一条从 start 到 goal 的通路（绕开障碍） */
  /** ★ 2026-11-08 代打现场搜索：DFS + 和的上界剪枝，找一条和为 target 的通路 */
  private aiPath(): number[] {
    if (this.board.length < N * N) {
      return [];
    }
    const visited: boolean[] = new Array<boolean>(N * N).fill(false);
    const path: number[] = [];
    return this.aiDfs(visited, path, START, 0) ? path : [];
  }

  private aiDfs(visited: boolean[], path: number[], cur: number, sum: number): boolean {
    const v: number = this.board[cur];
    if (v <= 0) {
      return false;
    }
    const total: number = sum + v;
    if (total > this.target) {
      return false;
    }
    visited[cur] = true;
    path.push(cur);
    if (cur === GOAL) {
      if (total === this.target && path.length <= this.maxSteps) {
        return true;
      }
      visited[cur] = false;
      path.pop();
      return false;
    }
    const r: number = Math.floor(cur / N);
    const c: number = cur % N;
    const nb: number[] = [];
    if (r > 0) {
      nb.push(cur - N);
    }
    if (r < N - 1) {
      nb.push(cur + N);
    }
    if (c > 0) {
      nb.push(cur - 1);
    }
    if (c < N - 1) {
      nb.push(cur + 1);
    }
    for (let i = 0; i < nb.length; i++) {
      const nx: number = nb[i];
      if (!visited[nx] && this.aiDfs(visited, path, nx, total)) {
        return true;
      }
    }
    visited[cur] = false;
    path.pop();
    return false;
  }

  private walk(b: number[], start: number, goal: number): number[] {
    const visited: boolean[] = new Array<boolean>(N * N).fill(false);
    const path: number[] = [];
    const ok: boolean = this.dfs(b, visited, path, start, goal);
    return ok ? path : [];
  }

  private dfs(b: number[], visited: boolean[], path: number[], cur: number, goal: number): boolean {
    visited[cur] = true;
    path.push(cur);
    if (cur === goal) {
      if (path.length >= 7) {
        return true;
      }
      visited[cur] = false;
      path.pop();
      return false;
    }
    if (path.length >= 16) {
      visited[cur] = false;
      path.pop();
      return false;
    }
    const nb: number[] = this.neighbors(b, cur, visited);
    for (let i = 0; i < nb.length; i++) {
      if (this.dfs(b, visited, path, nb[i], goal)) {
        return true;
      }
    }
    visited[cur] = false;
    path.pop();
    return false;
  }

  /** 可走的邻格（在界内、非障碍、没走过），顺序打乱 */
  private neighbors(b: number[], i: number, visited: boolean[]): number[] {
    const r: number = Math.floor(i / N);
    const c: number = i % N;
    const out: number[] = [];
    if (r > 0) {
      out.push(this.idx(r - 1, c));
    }
    if (r < N - 1) {
      out.push(this.idx(r + 1, c));
    }
    if (c > 0) {
      out.push(this.idx(r, c - 1));
    }
    if (c < N - 1) {
      out.push(this.idx(r, c + 1));
    }
    const keep: number[] = [];
    for (let k = 0; k < out.length; k++) {
      const n: number = out[k];
      if (b[n] > 0 && !visited[n]) {
        keep.push(n);
      }
    }
    for (let k = keep.length - 1; k > 0; k--) {
      const j: number = Math.floor(Math.random() * (k + 1));
      const t: number = keep[k];
      keep[k] = keep[j];
      keep[j] = t;
    }
    return keep;
  }

  private pathSum(): number {
    let s: number = 0;
    for (let i = 0; i < this.path.length; i++) {
      s += this.board[this.path[i]];
    }
    return s;
  }

  private adjacent(a: number, b: number): boolean {
    const ar: number = Math.floor(a / N);
    const ac: number = a % N;
    const br: number = Math.floor(b / N);
    const bc: number = b % N;
    return Math.abs(ar - br) + Math.abs(ac - bc) === 1;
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
    // ★ 2026-11-08（ai-fixer-a）**不再读 this.sol（答案路径）**：
    //   屏幕上有棋盘（0=障碍，1..5=分数）和目标「和」⇒ 自己 DFS 找一条从左上到右下、
    //   和恰好等于 target 且步数不超限的路径。
    if (this.aiSol.length === 0) {
      this.aiSol = this.aiPath();
    }
    if (this.aiSol.length === 0) {
      return true;
    }
    if (this.path.length >= this.aiSol.length) {
      return true;
    }
    this.tap(this.aiSol[this.path.length]);
    return !this.over;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.sol.length === 0) {
      return Hint.none('none');
    }
    if (this.path.length >= this.sol.length) {
      return Hint.none('none');
    }
    const at: number = this.sol[this.path.length];
    const r: number = Math.floor(at / N) + 1;
    const c: number = at % N + 1;
    return Hint.make([at],
      TG2('下一步点第 {0} 行第 {1} 列（数字 {2}）', r, c, this.board[at]),
      TG2('Next: row {0}, column {1} (value {2})', r, c, this.board[at]), t0);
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
    if (this.over) {
      return;
    }
    if (this.path.length === 0) {
      if (i !== START) {
        this.msg = TG('要从左上角那一格起步');
        return;
      }
      this.path = [START];
      this.msg = TG2('接着点相邻的格子，和要刚好等于 {0}', this.target);
      return;
    }
    const last: number = this.path[this.path.length - 1];
    if (i === last) {
      const p: number[] = this.path.slice();
      p.pop();
      this.path = p;
      this.msg = TG('退回一步');
      return;
    }
    if (this.path.indexOf(i) >= 0) {
      this.msg = TG('这条线不能重复走同一格');
      return;
    }
    if (this.board[i] === 0) {
      this.msg = TG('障碍格不能走');
      return;
    }
    if (!this.adjacent(last, i)) {
      this.msg = TG('只能接在当前末端旁边');
      return;
    }
    const p: number[] = this.path.concat([i]);
    this.path = p;
    if (i === GOAL) {
      const s: number = this.pathSum();
      if (s === this.target && p.length <= this.maxSteps) {
        this.over = true;
        this.won = true;
        this.msg = TG('🎉 和与步数都刚好！');
        this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
      } else {
        this.fails++;
        if (this.fails >= this.diffTotal) {
          this.over = true;
          this.won = false;
          this.msg = TG('失败次数用完了');
          this.finish(false);
        } else {
          this.msg = (s === this.target ? TG('步数超了') : TG2('和是 {0}，不是 {1}', String(s), String(this.target)))
            + TG2('（点末端那格可回退）失败 {0}/{1}', this.fails, this.diffTotal);
        }
      }
    } else {
      this.msg = TG2("和 {0} · 已走 {1} 格", this.pathSum(), p.length);
    }
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    const steps: number = this.path.length;
    const r: GameResult = {
      gameId: 'compound_connect',
      solved: solved,
      score: solved ? 300 + Math.max(0, this.maxSteps - steps) * 30 : 0,
      durationMs: Date.now() - this.startAt,
      levelReached: steps
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  /** 棋盘边长（vp）：按「可用宽 / 可用高」取小值
   *  ★★★ 2026-10-30：百分比（70% / 45%）在横竖屏下不可能同时最优
   *    ⇒ 按真实可用空间算。模式已在 GBejeweled / GReversi 真机验过：
   *      横屏 293vp（装得下、按钮可见）/ 竖屏 704vp（尽量大、无空白）。
   */
    private boardPx(): number {
    // ★★★ 2026-10-31 · 第四版（前三版都错，完整记录）：
    //   ① `Bp.height * 0.55`          ⇒ 横屏 293vp，把「重开」挤出屏幕
    //   ② `(Bp.height - 260) * 0.85`  ⇒ 横屏 232vp，**仍然超 27vp**
    //      （实测：棋盘 232vp 时「重开」y=1562px，安全上限 1480px）
    //   ③ 错误原因：**固定部分是绝对值**（顶栏/HintBar/三信息卡/状态/按钮），
    //      不是比例；且我两次都把固定部分估小了。
    //   ④ 用实测数据反推：需要棋盘 ≤ 205vp ⇒ 比例取 **0.70**。
    //      横屏 (533-260)*0.70 = 191vp ⇒ 「重开」约 480vp（安全）
    //      竖屏 (1280-260)*0.70 = 714vp（受宽度限，仍比旧 704 大）
    // ★ 2026-11-09：200 → 260。真机 dump 实测：棋盘 233vp 时「回退一步」底 1600px（屏底、被裁），
    //   而注释里第 ④ 版预算的「≤205vp ⇒ 重开 480vp」早已随「提示/AI 两按钮」变高而失效。
    //   260 ⇒ 棋盘 (533-260)*0.70 = 191vp，按实测每 1vp 棋盘 = 3px 底边推算，底边回落到约 1474px。
    const FIXED: number = 260;   // ★ 第 1020 轮：与 GBejeweled 同步（算式逐字相同 ⇒ 可套同值）   // ★ 第五版：实测黑白棋固定部分更大，取 300 覆盖所有款
    const w: number = Math.max(160, Bp.width - 40);
    const h: number = Math.max(120, (Bp.height - FIXED) * 0.70);
    return Math.min(w, h);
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
        Row({ space: Space.xs }) {
        Text((TG('数字和'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((this.pathSum() + ' / ' + this.target)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((this.pathSum() === this.target ? Palette.emerald : Palette.primary)).animation({ duration: Motion.fast, curve: Motion.snap() })
        }
        .layoutWeight(1)
        .padding(Space.xs)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        .justifyContent(FlexAlign.SpaceBetween)
        Row({ space: Space.xs }) {
        Text((TG('步数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.path.length + ' / ' + this.maxSteps)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((this.path.length <= this.maxSteps ? Palette.sky : Palette.rose))
        }
        .layoutWeight(1)
        .padding(Space.xs)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        .justifyContent(FlexAlign.SpaceBetween)
        Row({ space: Space.xs }) {
        Text((TG('失败'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.fails + ' / ' + this.diffTotal)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }
        .layoutWeight(1)
        .padding(Space.xs)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        .justifyContent(FlexAlign.SpaceBetween)
      }
      .width('100%')

      Column({ space: 2 }) {
        ForEach(this.rows, (r: number) => {
          Row({ space: 2 }) {
            ForEach(this.rows, (c: number) => {
              Stack() {
              if (this.board.length > (this.idx(r, c))) {
              Text(this.board[(this.idx(r, c))] === 0 ? '🧱' : String(this.board[(this.idx(r, c))]))
              .fontSize(this.board[(this.idx(r, c))] === 0 ? FontSize.md : FontSize.lg)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.path.indexOf((this.idx(r, c))) >= 0 ? '#FFFFFF' : this.theme.ink)
              }
              }
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.path.indexOf((this.idx(r, c))) >= 0
              ? Palette.primary
              : (this.board.length > (this.idx(r, c)) && this.board[(this.idx(r, c))] === 0 ? this.theme.line : this.theme.surface))
              .borderRadius(Radius.sm)
              .border({
              width: (this.idx(r, c)) === GOAL ? 2 : 0,
              color: Palette.emerald
              })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L525'; })
              .onBlur(() => { if (this.tvFocus === 'L525') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L525', Radius.sm))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((this.idx(r, c))); }); })
              .onClick(() => {
              Haptics.tick();
              this.tap((this.idx(r, c)));
              })
            }, (c: number) => 'c' + c)
          }
          .width('100%')
          .layoutWeight(1)
        }, (r: number) => 'r' + r)
      }
      // ★★★ 2026-10-30 · 用「算出来的边长」，不用百分比（见 boardPx 注释）
      .width(this.boardPx())
      .height(this.boardPx())
      .padding(Space.xs)
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.lg)
      .shadow(Shadow.card)

      Text(this.msg)
        .fontSize(FontSize.sm)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() })
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Row({ space: Space.md }) {
        Button(TG('回退一步'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.sm)
          .fontColor(this.theme.inkSoft)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(46))
          .enabled(!this.over && this.path.length > 0)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L563'; })
          .onBlur(() => { if (this.tvFocus === 'L563') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L563'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); const p: number[] = this.path.slice(); p.pop(); this.path = p; this.msg = TG('退回一步'); }); })
          .onClick(() => {
            Haptics.tap();
            const p: number[] = this.path.slice();
            p.pop();
            this.path = p;
            this.msg = TG('退回一步');
          })
        Button(TG('清空'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.sm)
          .fontColor(this.theme.inkSoft)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(46))
          .enabled(!this.over)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L582'; })
          .onBlur(() => { if (this.tvFocus === 'L582') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L582'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.path = []; this.msg = TG('从左上角重新起步'); }); })
          .onClick(() => {
            Haptics.tap();
            this.path = [];
            this.msg = TG('从左上角重新起步');
          })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.sm)
          .fontColor(Palette.primaryInk)
          .backgroundColor(Palette.primary)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(46))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L598'; })
          .onBlur(() => { if (this.tvFocus === 'L598') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L598'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
          .onClick(() => {
            Haptics.tap();
            this.reset();
          })
      }
      .width('100%')

      // ★ 2026-11-09：矮屏（横屏 533vp）里这行「两条硬条件」底边会被屏底裁掉 ——
      //   与其「露半行」，不如「矮屏不显示」（目标值在「数字和 x/57」里已经可见）。
      if (!Bp.isShort()) {
        Text(TG2('两条硬条件：路径数字和 = {0}，且步数 ≤ {1}（0 是障碍）',Digits(String(this.target), this.langCode),Digits(String(this.maxSteps), this.langCode)))
          .fontSize(FontSize.xxs)
          .fontColor(this.theme.inkFaint)
          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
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
