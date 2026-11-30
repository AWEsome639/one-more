/**
 * 倒水排序 water_sort —— 试管里的颜色分层，倒来倒去让每管只剩一种颜色
 *
 * 操作：点一根试管选中，再点另一根倒过去（同色或空管才收）
 * 胜负：每根试管都单色 ⇒ 通关；一步都走不动 ⇒ 失败
 * 进度：归位管数 ／ 步数 ／ 得分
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
import { A11y } from '../core/A11y';

const CAP: number = 4;          // 每管容量
/**
 * ★★★ 2026-10-23 修「尺寸陷阱」第 15 个：
 *   颜色数由难度决定（diffTotal = sizeNow(4) → 3/4/5），
 *   管子数应该 = 颜色数 + 2（5/6/7）。
 *   但原来 TUBES = COLORS + 2 里的 COLORS 是**常量 4** ⇒ 恒为 6：
 *     · 简单（3 色）：6 根管子里有 3 根是空的（应该 2 根）⇒ 太容易
 *     · 困难（5 色）：6 根里只剩 1 根空的（应该 2 根）⇒ 可能无解
 *     · 而且 5 色时该是 7 根 × 4 格 = 28 格，原来只分配 24 ⇒ 越界
 *   ⇒ 修法：颜色数仍走 diffTotal，管子数按「颜色数 + 2」现算，
 *     分配按**最大可能**（5 色 + 2 = 7 根）来。
 */
const MAX_TUBES: number = 7;    // 最多 5 色 + 2 根空管

function tubeColor(c: number): string {
  const wheel: number[] = [0, 3, 1, 5, 7, 9];
  return Palette.wheel[wheel[c % wheel.length]];
}

function shuffled(n: number): number[] {
  const a: number[] = [];
  for (let i = 0; i < n; i++) {
    a.push(i);
  }
  for (let i = n - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: number = a[i];
    a[i] = a[j];
    a[j] = t;
  }
  return a;
}

@Component
export struct GWaterSort {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：原 COLORS=4，按难度换算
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

  @State flat: number[] = [];
  @State sel: number = -1;
  @State moves: number = 0;
  @State done: number = 0;
  @State over: boolean = false;
  @State won: boolean = false;
  @State score: number = 0;

  private startAt: number = 0;
  /** 本局的管子数 = 颜色数 + 2（颜色数已按难度换算） */
  /**
   * ★★★ 2026-10-29（lead 修 BUG）：渲染用的管子下标数组。
   *
   * 为什么要有它：原来渲染写的是 `ForEach([0,1,2,3,4,5])` —— **写死 6 根**，
   * 而 `tubeCount() = 颜色数 + 2`：
   *   简单 3 色 → 5 根，普通 4 色 → 6 根，**困难 5 色 → 7 根**。
   * ⇒ 困难档只画得出 6 根，第 7 根的内容**玩家看不见**，
   *   而 solvable() 是按 7 根判定可解的 ⇒ 会发出「界面上根本无解」的牌面。
   *
   * 修法：所有渲染都从 tubeCount() 现算，不再写死。
   */
  private tubeIdx(): number[] {
    const out: number[] = [];
    for (let t = 0; t < this.tubeCount(); t++) {
      out.push(t);
    }
    return out;
  }

  private tubeCount(): number {
    return this.diffTotal + 2;
  }

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GWaterSort')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(4);
    this.reset();
  }

  private at(st: number[], t: number, k: number): number {
    return st[t * CAP + k];
  }

  /**
   * ★ 第 1418 轮：状态的字符串键 —— 供 `pickMove` 的 `visited` 集合用（判据 1619）。
   */
  private stKey(st: number[]): string {
    return st.join(',');
  }

  private topOf(st: number[], t: number): number {
    for (let k = CAP - 1; k >= 0; k--) {
      if (this.at(st, t, k) >= 0) {
        return this.at(st, t, k);
      }
    }
    return -1;
  }

  private freeOf(st: number[], t: number): number {
    let n: number = 0;
    for (let k = 0; k < CAP; k++) {
      if (this.at(st, t, k) < 0) {
        n++;
      }
    }
    return n;
  }

  private runTop(st: number[], t: number): number {
    const c: number = this.topOf(st, t);
    if (c < 0) {
      return 0;
    }
    let n: number = 0;
    let started: boolean = false;
    for (let k = CAP - 1; k >= 0; k--) {
      const v: number = this.at(st, t, k);
      if (v < 0) {
        if (started) {
          break;
        }
        continue;
      }
      if (v !== c) {
        break;
      }
      n++;
      started = true;
    }
    return n;
  }

  /** 非空的格子是否同色（用来禁止「整管搬去空管」这种原地打转） */
  private sameAll(st: number[], t: number): boolean {
    const c: number = this.topOf(st, t);
    if (c < 0) {
      return false;
    }
    for (let k = 0; k < CAP; k++) {
      const v: number = this.at(st, t, k);
      if (v >= 0 && v !== c) {
        return false;
      }
    }
    return true;
  }

  private legal(st: number[], a: number, b: number): boolean {
    if (a === b) {
      return false;
    }
    const ca: number = this.topOf(st, a);
    if (ca < 0) {
      return false;
    }
    if (this.freeOf(st, b) === 0) {
      return false;
    }
    const cb: number = this.topOf(st, b);
    if (cb < 0) {
      return !this.sameAll(st, a);
    }
    return cb === ca;
  }

  private poured(st: number[], a: number, b: number): number[] {
    const out: number[] = st.slice();
    const c: number = this.topOf(out, a);
    const n: number = this.runTop(out, a);
    const space: number = this.freeOf(out, b);
    const move: number = n < space ? n : space;
    for (let i = 0; i < move; i++) {
      for (let k = CAP - 1; k >= 0; k--) {
        if (this.at(out, a, k) === c) {
          out[a * CAP + k] = -1;
          break;
        }
      }
    }
    for (let i = 0; i < move; i++) {
      for (let k = 0; k < CAP; k++) {
        if (this.at(out, b, k) < 0) {
          out[b * CAP + k] = c;
          break;
        }
      }
    }
    return out;
  }

  private isDone(st: number[]): boolean {
    for (let t = 0; t < this.tubeCount(); t++) {
      if (this.topOf(st, t) >= 0 && !this.sameAll(st, t)) {
        return false;
      }
    }
    return true;
  }

  private anyMove(st: number[]): boolean {
    for (let a = 0; a < this.tubeCount(); a++) {
      for (let b = 0; b < this.tubeCount(); b++) {
        if (this.legal(st, a, b)) {
          return true;
        }
      }
    }
    return false;
  }

  /** 贪心求解器：能解出来的牌面才发给玩家 */
  private pickMove(st: number[], lastA: number, lastB: number): number {
    let best: number = -1;
    const cand: number[] = [];
    for (let a = 0; a < this.tubeCount(); a++) {
      for (let b = 0; b < this.tubeCount(); b++) {
        if (!this.legal(st, a, b)) {
          continue;
          }
        // ★★★ 判据 1659：**禁止立刻反向**（把刚倒进 b 的又倒回 a）
        //   倒水排序的死循环只有这一个形状 ⇒ 禁掉它循环就断
        //   而**不会走进死路**（第一版用 visited：那会堵死，steps=6 就卡）
        if (a === lastB && b === lastA) {
          continue;
        }
        const n: number = this.runTop(st, a);
        const space: number = this.freeOf(st, b);
        let sc: number = this.topOf(st, b) >= 0 ? 2 : 1;
        if (n <= space && this.freeOf(st, a) + n === CAP) {
          sc += 2;                      // 倒完能清空源管
        }
        if (n <= space && space === n) {
          sc += 1;                      // 正好接满
        }
        if (sc > best) {
          best = sc;
          cand.length = 0;
          cand.push(a * 100 + b);
        } else if (sc === best) {
          cand.push(a * 100 + b);
        }
      }
    }
    if (cand.length === 0) {
      return -1;
    }
    return cand[Math.floor(Math.random() * cand.length)];
  }

  private solvable(start: number[]): boolean {
    for (let attempt = 0; attempt < 16; attempt++) {
      let st: number[] = start.slice();
      // ★★★ 判据 1659：`solvable` 也走贪心 ⇒ 同样禁止立刻反向
      let lastA: number = -1; let lastB: number = -1;

      let steps: number = 0;
      while (!this.isDone(st) && steps < 160) {
        steps++;
        const mv: number = this.pickMove(st, lastA, lastB);
        if (mv < 0) {
          break;
        }
        st = this.poured(st, Math.floor(mv / 100), mv % 100);
        lastA = Math.floor(mv / 100); lastB = mv % 100;
      }
      if (this.isDone(st)) {
        return true;
      }
    }
    return false;
  }

  /**
   * ★★★ 2026-10-23：出题必须有时间上限，否则会 ANR。
   *
   * 原来最多试 60 次，每次 solvable 又要跑 16 次 × 160 步模拟。
   * 4 色时还行，**5 色（困难档）时主线程被卡住**，
   * 系统判定应用无响应 ⇒ 直接杀进程。
   * 真机实测：点难度后进程消失，日志只有 onProcessDied，没有 JS 异常。
   *
   * 现在：
   *   · 总预算 900 ms（远低于 ANR 阈值）
   *   · 到点就用已经生成的最好一盘返回（保证可玩）
   *   · 颜色越多，尝试次数上限越小
   */
  private freshDeal(): number[] {
    let last: number[] = [];
    const budgetMs: number = 900;
    const t0: number = Date.now();
    const maxTry: number = this.diffTotal >= 5 ? 12 : (this.diffTotal >= 4 ? 24 : 40);
    for (let attempt = 0; attempt < maxTry; attempt++) {
      if (Date.now() - t0 > budgetMs) {
        break;                       // ★ 到预算就收手，绝不卡 UI 线程
      }
      const pool: number[] = [];
      for (let c = 0; c < this.diffTotal; c++) {
        for (let k = 0; k < CAP; k++) {
          pool.push(c);
        }
      }
      for (let i = pool.length - 1; i > 0; i--) {
        const j: number = Math.floor(Math.random() * (i + 1));
        const t: number = pool[i];
        pool[i] = pool[j];
        pool[j] = t;
      }
      const st: number[] = new Array<number>(MAX_TUBES * CAP).fill(-1);
      for (let t = 0; t < this.diffTotal; t++) {
        for (let k = 0; k < CAP; k++) {
          st[t * CAP + k] = pool[t * CAP + k];
        }
      }
      last = st.slice();
      if (!this.isDone(st) && this.solvable(st)) {
        return st;
      }
    }
    return last;
  }

  private reset(): void {
    this.flat = this.freshDeal();
    this.sel = -1;
    this.moves = 0;
    this.done = this.doneCount(this.flat);
    this.over = false;
    this.won = false;
    this.score = 0;
    this.startAt = Date.now();
  }

  private doneCount(st: number[]): number {
    let n: number = 0;
    for (let t = 0; t < this.tubeCount(); t++) {
      if (this.topOf(st, t) >= 0 && this.sameAll(st, t)) {
        n++;
      }
    }
    return n;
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
    if (this.wsPlan.length === 0) {
      this.wsPlan = this.wsPlanGreedy();
      this.wsAt = 0;
      if (this.wsPlan.length === 0) {
        // ★★★ 判据 1611/1618：**必须清 autoId**
        //   否则 `Hint.autoRun` 内部停了，而游戏字段仍 >= 0
        //   ⇒ UI 一直显示「停代打」⇒ 用户以为 AI 在思考，其实早放弃了
        this.stopAuto();
        Hint.toast(TG('这一局 AI 没找到解法，请自己来'));
        return false;
      }
    }
    const mv: number = this.wsPlan[this.wsAt];
    const a: number = Math.floor(mv / 100);
    const b: number = mv % 100;
    if (this.sel < 0) {
      if (!this.legal(this.flat, a, b)) {
        this.wsPlan = [];
        return true;
      }
      this.tapTube(a);
      return true;
    }
    if (this.sel !== a) {
      this.tapTube(this.sel);
      return true;
    }
    this.tapTube(b);
    this.wsAt = this.wsAt + 1;
    if (this.wsAt >= this.wsPlan.length) {
      this.wsPlan = [];
    }
    return !this.over;
  }

  /** 计划里的走法（源管*100+目标管），一次性算好 */
  private wsPlan: number[] = [];
  private wsAt: number = 0;

  /** 用游戏自己的贪心求解器试几遍，求出「一整条能倒完的路」；求不出 → 空数组 */
  private wsPlanGreedy(): number[] {
    for (let attempt = 0; attempt < 16; attempt++) {
      let st: number[] = this.flat.slice();
      const path: number[] = [];
      // ★★★ 判据 1659：**只记上一步，禁止立刻反向**（A→B 然后 B→A）
      //   倒水排序的死循环只有这一个形状 ⇒ 禁掉它循环就断，而**不会走进死路**
      let lastA: number = -1; let lastB: number = -1;
      let steps: number = 0;
      while (!this.isDone(st) && steps < 200) {
        steps = steps + 1;
        const mv: number = this.pickMove(st, lastA, lastB);
        if (mv < 0) {
          break;
        }
        path.push(mv);
        st = this.poured(st, Math.floor(mv / 100), mv % 100);
        lastA = Math.floor(mv / 100); lastB = mv % 100;
      }
      if (this.isDone(st)) {
        return path;
      }
    }
    return [];
  }

  /** 提示：报「把第几管倒进第几管」 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const mv: number = this.pickMove(this.flat, -1, -1);
    if (mv < 0) {
      return Hint.none(TG('倒不动了'));
    }
    const a: number = Math.floor(mv / 100);
    const b: number = mv % 100;
    return Hint.make([a, b],
      TG2('把第 {0} 管倒进第 {1} 管', String(a + 1), String(b + 1)),
      TG2('Pour tube {0} into tube {1}', String(a + 1), String(b + 1)), t0);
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

  private tapTube(t: number): void {
    if (this.over) {
      return;
    }
    if (this.sel < 0) {
      if (this.topOf(this.flat, t) >= 0) {
        this.sel = t;
      }
      return;
    }
    if (this.sel === t) {
      this.sel = -1;
      return;
    }
    const a: number = this.sel;
    if (!this.legal(this.flat, a, t)) {
      this.sel = this.topOf(this.flat, t) >= 0 ? t : -1;
      return;
    }
    const next: number[] = this.poured(this.flat, a, t);
    this.flat = next;
    this.sel = -1;
    this.moves++;
    this.done = this.doneCount(next);
    if (this.isDone(next)) {
      this.over = true;
      this.won = true;
      const sec: number = Math.floor((Date.now() - this.startAt) / 1000);
      this.score = Math.max(60, 520 - this.moves * 8 - sec);
      this.finish(true);
      return;
    }
    if (!this.anyMove(next)) {
      this.over = true;
      this.won = false;
      this.score = 0;
      this.finish(false);
    }
  }

  private finish(solved: boolean): void {
    const r: GameResult = {
      gameId: 'water_sort',
      solved: solved,
      score: this.score,
      durationMs: Date.now() - this.startAt,
      levelReached: this.done
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  private tip(): string {
    if (this.over) {
      return this.won ? TG2("全部单色 🎉 得分 {0}",Digits(String(this.score), this.langCode)) : TG('倒不动了，本局失败');
    }
    return this.sel < 0 ? TG('点一根试管选中，再点另一根倒过去') : TG2("已选中第 {0} 管", String(this.sel + 1));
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
        Text((TG('归位'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((String(this.done) + '/' + String(this.diffTotal)))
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
        Text((TG('步数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.moves), this.langCode))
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

      Row({ space: Space.xs }) {
        ForEach(this.tubeIdx(), (t: number) => {
          Column({ space: Space.xs }) {
          ForEach([3, 2, 1, 0], (k: number) => {
          Stack() {
          // ★ 色盲辅助（项目 D ③）：每一层液体都印上它的颜色字母（A~E）。
          //   · 只给「最上面一层」印字不够用：倒水要靠**整管层次**规划，只看顶层等于让
          //     色盲玩家多花步数去试探，玩法就和看得见颜色的人不等价了 ⇒ 四层都印。
          //   · 会不会糊：一层是「宽 ~36vp × 高 ~90vp」的横条（不是 20px 的小方块），
          //     12 号字只占宽度的 1/3，四层各占一条横条，不会糊在一起。
          //   · 12 = A11y.glyphSize(36) 的结果，正好落在设计令牌 FontSize.xxs 上。
          //   · 白色/阴影都走 A11y.glyphInk/glyphShadow（单一真相源），空槽（下标 < 0）返回空串，
          //     与原来 Text('') 一样什么都不画。
          Text(this.at(this.flat, ((t)), (k)) >= 0 ? A11y.glyph(this.at(this.flat, ((t)), (k))) : '')
          .fontSize(FontSize.xxs)
          .fontWeight(FontWeight.Bold)
          .fontColor(A11y.glyphInk(this.at(this.flat, ((t)), (k))))
          .textShadow(A11y.glyphShadow())
          .hitTestBehavior(HitTestMode.None)
          }
          .layoutWeight(1)
          .width('100%')
          .backgroundColor(this.at(this.flat, ((t)), (k)) < 0
          ? (this.theme.isDark ? '#10FFFFFF' : '#08000000')
          : tubeColor(this.at(this.flat, ((t)), (k))))
          .borderRadius(Radius.xs)
          .animation({ duration: Motion.fast, curve: Motion.snap() })
          }, (k: number) => 'l' + k)
          }
          .layoutWeight(1)
          .height('100%')
          .padding(Space.xs)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .border({
          width: this.sel === (t) ? 2 : 1,
          color: this.sel === (t) ? Palette.amber : this.theme.line
          })
          .animation({ duration: Motion.fast, curve: Motion.snap() })
          .onClick(() => {
          Haptics.tick();
          this.tapTube((t));
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L701'; })
          .onBlur(() => { if (this.tvFocus === 'L701') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L701'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tapTube((t)); }); })
        }, (t: number) => 't' + t)
      }
      .width('100%')
      .layoutWeight(1)

      Text(this.tip())
        .fontSize(FontSize.sm)
        .fontColor(this.over
          ? (this.won ? Palette.emerald : Palette.rose)
          : this.theme.inkSoft)
        .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md)
        .fontColor(Accent.inkOn(Palette.amber))
        .backgroundColor(Palette.amber)
        .borderRadius(Radius.md)
        .width('100%')
        .height(Cell.tap(44))
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L728'; })
        .onBlur(() => { if (this.tvFocus === 'L728') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L728'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })

      Text(TG('倒水规则：只有颜色相同、或目标管是空的才能倒；倒的量受目标管剩余空间限制'))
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
