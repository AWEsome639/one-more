/**
 * 推箱子 —— 箱子只能推、不能拉，把所有箱子推到目标点
 *
 * 关卡：4 关**手写地图**（字符串画图），难度递进，全部用 BFS 验过有解：
 *   `#`墙  `@`人  `$`箱  `.`目标  `*`箱在目标  `+`人在目标  空格=地板
 *   L1 最优 7 步 / L2 最优 9 步 / L3 最优 16 步 / L4 最优 24 步（步数含走动与推动）
 *
 * 交互：方向键（带按下反馈）+ 棋盘四向滑动；可撤销、可切上一关/下一关
 * 通关：所有箱子都在目标点上 ⇒ 本关过关，可继续下一关
 */

import { Bp } from '../core/Bp';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { TG, TG2 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';

/** 一个关卡：名字 + 一句话提示 + 地图 */
interface Level {
  name: string;
  hint: string;
  rows: string[];
}

/** 一步之前的状态快照（撤销用） */
interface Snap {
  player: number;
  boxes: boolean[];
  moves: number;
  pushes: number;
}

/** 滑动判定阈值（vp）：一次滑动至少这么多才认一个方向（P9：慢拖也要能推箱子） */
const DRAG_MIN: number = 18;

const LEVELS: Level[] = [
  {
    name: TG('第 1 关 · 一步一推'),
    hint: TG('人站到箱子对面，才能把它推过去'),
    rows: [
      '########',
      '#      #',
      '# .  $ #',
      '#  @   #',
      '########'
    ]
  },
  {
    name: TG('第 2 关 · 双子星'),
    hint: TG('两个箱子各归各位，先想好路线再推'),
    rows: [
      '#########',
      '#       #',
      '#  $ $  #',
      '#  . .  #',
      '#   @   #',
      '#########'
    ]
  },
  {
    name: TG('第 3 关 · 隔墙绕行'),
    hint: TG('中间那堵墙挡住了直线，绕开它'),
    rows: [
      '###########',
      '#         #',
      '#  $  $   #',
      '#   ##    #',
      '#  .  .   #',
      '#    @    #',
      '###########'
    ]
  },
  {
    name: TG('第 4 关 · 柱子挡路'),
    hint: TG('箱子正上方是墙 ⇒ 先横推一格，再往下推'),
    rows: [
      '##########',
      '#        #',
      '#  #  #  #',
      '#  $  $  #',
      '#  .  .  #',
      '#   @    #',
      '##########'
    ]
  }
];

const MAX_UNDO: number = 300;

@Component
export struct GSokoban {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：原 MAX_UNDO=300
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
  @State private diffTotal: number = GameDiff.sizeNow(300);
  /** ★★ 2026-10-14 滑行（奥森：部分游戏应该有动态的运动过程）：
   *  玩家与箱子【各自】从「来处」方向滑到新格子 */
  @State private slideP: number = -1;   // 玩家移到的格子
  @State private slideB: number = -1;   // 箱子移到的格子
  @State private slideDX: number = 0;
  @State private slideDY: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State level: number = 0;
  @State walls: boolean[] = [];
  @State goals: boolean[] = [];
  @State boxes: boolean[] = [];
  @State player: number = 0;
  @State w: number = 0;
  @State h: number = 0;
  @State moves: number = 0;
  @State pushes: number = 0;
  @State cleared: boolean[] = [];
  @State solvedNow: boolean = false;
  @State pressed: string = '';
  @State blocked: number = 0;      // 撞墙次数，用于提示
  @State rowList: number[] = [];
  @State colList: number[] = [];

  private history: Snap[] = [];
  private startAt: number = 0;
  /** ★ 滑动起点（vp）：每认一次方向就重置，一次滑动能连着推两格 */
  private dragX: number = 0;
  private dragY: number = 0;
  /** ★ 2026-11-08 重入闩锁（结算函数可能被多路径调用；over 由调用方先置，不能当守卫） */
  private settled: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    const c: boolean[] = [];
    for (let i = 0; i < LEVELS.length; i++) {
      c.push(false);
    }
    this.cleared = c;
    // ★★★ 2026-11-08 真机 BUG 修复（设备验收发现）：
    //   `load()` 里会 `saveLastWhere` ⇒ **必须先读记录再 load(0)**，否则"第 1 关"会把
    //   上次记录的关卡冲掉（与 GHanoi 同一个错，只是这里是 load 不是 reset）。
    const lastLv: number = ProgressStore.shouldRestoreNow('sokoban') ? ProgressStore.lastLevel('sokoban') : 0;
    this.load(0);
    // ★ 2026-11-08（退出恢复最小版）：从上次玩到的那一关接着玩
    //   只记"第几关"（不序列化棋局）—— 退出再进不用从第 1 关点起。
    //   ★ 只在本局**首次进入**时恢复：`onRestart`（重来/换一局）不走这里，语义不变。
    if (lastLv > 1 && lastLv <= LEVELS.length) {
      this.load(lastLv - 1);
    }
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GSokoban')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  /** 宿主点了「换一局」 */
  onRestart(): void {
    // ★ 2026-11-08 **重开语义 bug**（ai-fixer-b 扫描）：顶栏 ↻ 原来会
    //   `cleared` 全部清零 + `load(0)` ⇒ **8 关进度全没了**，而游戏内「重开」是 `load(this.level)`
    //   ⇒ 用户点顶栏 ↻ 以为重来本局，结果从头开始。改成只重来当前关（与游戏内按钮一致）。
    this.diffTotal = GameDiff.sizeNow(300);
    this.load(this.level);
  }

  /** 载入第 idx 关 */
  /** ★ 2026-10-29：演示动画需要「演完重来」⇒ 包一个无参 reset()
   *  这款没有"当前关卡"字段（一直是 load(0)），所以重来就是重新载入第 0 关 */
  private reset(): void {
    this.settled = false;
    this.load(0);
  }

  private load(idx: number): void {
    const lv: Level = LEVELS[idx];
    const rows: string[] = lv.rows;
    const w: number = rows[0].length;
    const h: number = rows.length;
    const walls: boolean[] = new Array<boolean>(w * h).fill(false);
    const goals: boolean[] = new Array<boolean>(w * h).fill(false);
    const boxes: boolean[] = new Array<boolean>(w * h).fill(false);
    let player: number = 0;
    for (let y = 0; y < h; y++) {
      const line: string = rows[y];
      for (let x = 0; x < w; x++) {
        const ch: string = line.charAt(x);
        const i: number = y * w + x;
        if (ch === '#') {
          walls[i] = true;
        }
        if (ch === '.' || ch === '*' || ch === '+') {
          goals[i] = true;
        }
        if (ch === '$' || ch === '*') {
          boxes[i] = true;
        }
        if (ch === '@' || ch === '+') {
          player = i;
        }
      }
    }
    this.level = idx;
    // ★ 2026-11-08（退出恢复最小版）：每次载入关卡就记一笔（1 基，0 = 没进度）
    ProgressStore.saveLastWhere('sokoban', idx + 1, String(GameDiff.of('sokoban')));
    this.w = w;
    this.h = h;
    const rs: number[] = [];
    const cs: number[] = [];
    for (let y = 0; y < h; y++) {
      rs.push(y);
    }
    for (let x = 0; x < w; x++) {
      cs.push(x);
    }
    this.rowList = rs;
    this.colList = cs;
    this.walls = walls;
    this.goals = goals;
    this.boxes = boxes;
    this.player = player;
    this.moves = 0;
    this.pushes = 0;
    this.blocked = 0;
    this.solvedNow = false;
    this.pressed = '';
    this.history = [];
    this.startAt = Date.now();
  }

  /** 推一步：dx/dy 是人的移动方向 */
  private step(dx: number, dy: number): void {
    if (this.solvedNow) {
      return;
    }
    const w: number = this.w;
    const h: number = this.h;
    const x: number = this.player % w;
    const y: number = Math.floor(this.player / w);
    const nx: number = x + dx;
    const ny: number = y + dy;
    if (nx < 0 || ny < 0 || nx >= w || ny >= h) {
      return;
    }
    const ni: number = ny * w + nx;
    if (this.walls[ni]) {
      this.blocked++;
      return;
    }

    const boxes: boolean[] = this.boxes.slice();
    let pushed: boolean = false;
    let boxTo: number = -1;   // ★ 箱子移到的格子（bi 是块级作用域，要接出来）
    if (boxes[ni]) {
      const bx: number = nx + dx;
      const by: number = ny + dy;
      if (bx < 0 || by < 0 || bx >= w || by >= h) {
        this.blocked++;
        return;
      }
      const bi: number = by * w + bx;
      boxTo = bi;
      if (this.walls[bi] || boxes[bi]) {
        this.blocked++;     // 箱子后面是墙或另一个箱子 ⇒ 推不动
        return;
      }
      boxes[ni] = false;
      boxes[bi] = true;
      pushed = true;
    }

    // 记快照（撤销用）
    const snap: Snap = {
      player: this.player,
      boxes: this.boxes.slice(),
      moves: this.moves,
      pushes: this.pushes
    };
    this.history.push(snap);
    if (this.history.length > this.diffTotal) {
      this.history.splice(0, 1);
    }

    this.boxes = boxes;
    this.player = ni;
    this.moves++;
    // ★★ 2026-10-14 滑行：玩家与箱子各自从「来处」滑到新格子
    const OFF: number = 12;
    this.slideP = ni;
    this.slideDX = -dx * OFF;
    this.slideDY = -dy * OFF;
    if (pushed) { this.slideB = boxTo; }
    setTimeout(() => { this.slideDX = 0; this.slideDY = 0; }, 16);
    if (pushed) {
      this.pushes++;
    }

    if (this.allOnGoal(boxes)) {
      this.solvedNow = true;
      const done: boolean[] = this.cleared.slice();
      done[this.level] = true;
      this.cleared = done;
      this.finish(true);
    }
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 没有"答案字段"—— BFS 搜一条把箱子推上目标的走法，然后一格一格照着走
  private aiPlan: number[] = [];
  private aiPlanKey: string = '';

  /** 局面指纹：人站哪儿 + 哪些格子有箱子（箱子互不区分，不用排序） */
  private aiKeyOf(p: number, bs: boolean[]): string {
    let s: string = String(p) + ':';
    for (let i = 0; i < bs.length; i++) {
      if (bs[i]) {
        s = s + ',' + String(i);
      }
    }
    return s;
  }

  private aiKey(): string {
    return this.aiKeyOf(this.player, this.boxes);
  }

  /** BFS 求一条走法：方向序列（0 上 1 右 2 下 3 左），空数组 = 算不出来 */
  private aiSolve(): number[] {
    const w: number = this.w;
    const h: number = this.h;
    const dxs: number[] = [0, 1, 0, -1];
    const dys: number[] = [-1, 0, 1, 0];
    const qp: number[] = [this.player];
    const qb: boolean[][] = [this.boxes.slice()];
    const par: number[] = [-1];
    const mvs: number[] = [-1];
    const seen: Map<string, number> = new Map<string, number>();
    seen.set(this.aiKey(), 0);
    let head: number = 0;
    let winAt: number = -1;
    while (head < qp.length && winAt < 0 && qp.length < 20000) {
      const p: number = qp[head];
      const bs: boolean[] = qb[head];
      if (this.allOnGoal(bs)) {
        winAt = head;
        break;
      }
      const px: number = p % w;
      const py: number = Math.floor(p / w);
      for (let d = 0; d < 4; d++) {
        const nx: number = px + dxs[d];
        const ny: number = py + dys[d];
        if (nx < 0 || ny < 0 || nx >= w || ny >= h) {
          continue;
        }
        const ni: number = ny * w + nx;
        if (this.walls[ni]) {
          continue;
        }
        const nbs: boolean[] = bs.slice();
        if (nbs[ni]) {
          const bx: number = nx + dxs[d];
          const by: number = ny + dys[d];
          if (bx < 0 || by < 0 || bx >= w || by >= h) {
            continue;
          }
          const bi: number = by * w + bx;
          if (this.walls[bi] || nbs[bi]) {
            continue;
          }
          nbs[ni] = false;
          nbs[bi] = true;
        }
        const k: string = this.aiKeyOf(ni, nbs);
        if (seen.has(k)) {
          continue;
        }
        seen.set(k, qp.length);
        qp.push(ni);
        qb.push(nbs);
        par.push(head);
        mvs.push(d);
        if (this.allOnGoal(nbs) && winAt < 0) {
          winAt = qp.length - 1;
        }
      }
      head = head + 1;
    }
    if (winAt < 0) {
      return [];
    }
    const out: number[] = [];
    let at: number = winAt;
    while (at > 0 && par[at] >= 0) {
      out.unshift(mvs[at]);
      at = par[at];
    }
    return out;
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
    if (this.solvedNow) {
      return false;
    }
    if (this.aiKey() !== this.aiPlanKey) {
      this.aiPlan = this.aiSolve();
      this.aiPlanKey = this.aiKey();
    }
    if (this.aiPlan.length === 0) {
      return false;
    }
    const dxs: number[] = [0, 1, 0, -1];
    const dys: number[] = [-1, 0, 1, 0];
    const d: number = this.aiPlan[0];
    this.aiPlan.splice(0, 1);
    this.step(dxs[d], dys[d]);
    this.aiPlanKey = this.aiKey();
    return !this.solvedNow;
  }

  /** 提示：报下一步往哪推、这条解法一共几步 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.solvedNow) {
      return Hint.none('none');
    }
    if (this.aiKey() !== this.aiPlanKey || this.aiPlan.length === 0) {
      this.aiPlan = this.aiSolve();
      this.aiPlanKey = this.aiKey();
    }
    if (this.aiPlan.length === 0) {
      return Hint.none('none');
    }
    const names: string[] = [TG('上'), TG('右'), TG('下'), TG('左')];
    const ens: string[] = ['up', 'right', 'down', 'left'];
    const d: number = this.aiPlan[0];
    return Hint.make([], TG2('往{0}推一步（这条解法还要 {1} 步）', names[d], this.aiPlan.length),
      TG2('Move {0} ({1} steps to solve)', ens[d], this.aiPlan.length), t0);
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

  private undo(): void {
    if (this.history.length === 0) {
      return;
    }
    const snap: Snap = this.history[this.history.length - 1];
    this.history.splice(this.history.length - 1, 1);
    this.boxes = snap.boxes;
    this.player = snap.player;
    this.moves = snap.moves;
    this.pushes = snap.pushes;
    this.solvedNow = false;
  }

  private allOnGoal(boxes: boolean[]): boolean {
    for (let i = 0; i < boxes.length; i++) {
      if (boxes[i] && !this.goals[i]) {
        return false;
      }
    }
    return true;
  }

  private finish(solved: boolean): void {
    if (this.settled) {
      return;
    }
    const base: number = 300 + (this.level + 1) * 80;
    const r: GameResult = {
      gameId: 'sokoban',
      solved: solved,
      score: solved ? Math.max(60, base - this.moves * 3) : 0,
      durationMs: Date.now() - this.startAt,
      levelReached: this.level + 1
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.settled = true;
    this.onFinish(r);
  }

  private go(idx: number): void {
    if (idx < 0 || idx >= LEVELS.length) {
      return;
    }
    this.load(idx);
  }

  private clearedCount(): number {
    let n: number = 0;
    for (let i = 0; i < this.cleared.length; i++) {
      if (this.cleared[i]) {
        n++;
      }
    }
    return n;
  }

  private statusText(): string {
    if (this.solvedNow) {
      return this.level < LEVELS.length - 1 ? TG('🎉 过关！点「下一关」继续') : TG('🏆 全部关卡通关！');
    }
    if (this.blocked > 0 && this.moves === 0) {
      return TG('那个方向被墙挡住了');
    }
    return LEVELS[this.level].hint;
  }

  build() {
    Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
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
      // ── 关卡名 + 进度 ──
      Row({ space: Space.md }) {
        Column({ space: 2 }) {
          Text(LEVELS[this.level].name)
            .fontSize(FontSize.md)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.theme.ink)
          Text(TG2("已过 {0} / {1} 关", this.clearedCount(), LEVELS.length))
            .fontSize(FontSize.xxs)
            .fontColor(this.theme.inkFaint)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        this.stat(0)
        this.stat(1)
      }
      .width('100%')

      // ── 关卡圆点 ──（★ 2026-11-09：矮屏不渲染 —— 纯装饰，真机里它是「底部按钮被裁」的最后一根稻草）
      if (!Bp.isShort()) {
      Row({ space: Space.xs }) {
        ForEach(LEVELS, (lv: Level, i: number) => {
          Row()
            .width(this.level === i ? Space.md : Space.sm)
            .height(Space.sm)
            .borderRadius(Radius.full)
            .backgroundColor(this.cleared[i] ? Palette.emerald
              : (this.level === i ? Palette.amber : this.theme.line))
            .animation({ duration: Motion.fast, curve: Motion.snap() })
        }, (lv: Level, i: number) => 'dot' + i)
      }
      .width('100%')
      }

      // ── 棋盘 ──
      Column({ space: 0 }) {
        ForEach(this.rowList, (y: number) => {
          Row({ space: 0 }) {
            ForEach(this.colList, (x: number) => {
              // ⚠️ 传 (y,x) 而不是 y*this.w+x：this.w 是 @State，换关会变；
              //    在调用点算下标的话，ForEach 键（'sk'+y+'-'+x）没变 ⇒ 项生成函数不再执行
              //    ⇒ 下标会停在旧 w 上（棋盘错位）。在 builder 内部算才安全。
              this.cell(y, x)
            }, (x: number) => 'sk' + y + '-' + x)
          }
          .width('100%')
          // ★★★ 2026-12-01 阿语真机：格子行被 RTL 镜像 ⇒ 逻辑列 0 显示在最右，
          //   左右移动与画面相反。棋盘是空间内容，钉 LTR。
          .direction(Direction.Ltr)
        }, (y: number) => 'skr' + y)
      }
      .width('100%')
      // ★★★ 2026-11-08 真机（853×533）：棋盘是「正方形格子 + 宽驱动」⇒ 高度被宽度锁死
      //   （853 宽 ⇒ 棋盘 813vp 高，而游戏区只有 ≈343vp ⇒ 底部四个按钮全被顶出屏幕）。
      //   `maxHeight` 压不住（子项固定），`.clip` 切了画面也不救按钮 ⇒ **限宽**：
      //   每格边长 = min(可用高 / 行数)，棋盘宽 = 列数 × 边长。手机上（≥600）不限制、零回归。
      //   ★ 数值依据（真机预算）：游戏区上限 = Bp.height − 190 = 343vp；
      //     游戏内部固定项（HUD 60 + 状态 20 + **方向键区 ~96** + 间距 ~64）≈ 240vp
      //     ⇒ 棋盘可用高 ≈ Bp.height − 480（533 → 53vp；8 行 ⇒ 每格 10vp（下限），棋盘 80×80）。
      //   ★★ 2026-11-09：方向键挪到「状态行右侧」后，竖向预算改成 − 380（533 → 153vp；8 行 ⇒ 每格 19vp）。
      //   ★★★ 2026-11-08 真机回归（verifier-eng2）**第一次算少了 50vp**：
      //     原来写 `− 390`（棋盘 136vp），实测方向键容器 `y=489~533`、`▲` 底边 = 屏高 533.3
      //     ⇒ **零余量，`↓/←/→` 三个方向键全被裁掉**（dump 里根本没有这三个节点）。
      //     对照 `G2048`（正确做法）：D-pad 收在 `y=481~519`（**余 14vp**）⇒ 4 键全在屏内。
      //     ⇒ 改成 `− 440`，棋盘 88vp ⇒ 方向键区上方多出 ~48vp 余量。
      .constraintSize({
        // ★ 2026-11-17（判据 2833/2837）：原来非矮屏分支是 `9999`（等于不约束）
        //   ⇒ 折叠屏竖屏 711x798 上棋盘撑满屏宽、方向键 ◀ ▲ ▼ ▶ 只露上半截（实测截图：
        //   方向键被切、下面一行几乎看不见；dump 里 lowest=5px 的「上一关」就是被切的那个）。
        //   这个公式（按可用高度算能装几格）**本来就对所有屏高成立** ⇒ 去掉条件，手机路径行为不变。
        maxWidth: Math.min(Bp.width - 40,
          this.w * Math.max(10, Math.floor((Bp.height - (Bp.isShort() ? 440 : 470)) / Math.max(1, this.h))))
      })
      .padding(Space.xs)
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.lg)
      .shadow(Shadow.card)
      .gesture(
        // ★ P9：滑动改口径 —— PanGesture 的 offsetX/offsetY（vp）判方向。
        //   原来用 SwipeGesture 的 e.angle：① 要"甩"够速度才触发，慢拖没反应；
        //   ② 方向判定押在 angle 的正负约定上，机型/版本一偏就会"往上滑往下走"。
        PanGesture({ fingers: 1, direction: PanDirection.All, distance: 6 })
          .onActionStart(() => {
            this.dragX = 0;
            this.dragY = 0;
          })
          .onActionUpdate((e: GestureEvent) => {
            const dx: number = e.offsetX - this.dragX;
            const dy: number = e.offsetY - this.dragY;
            if (Math.abs(dx) < DRAG_MIN && Math.abs(dy) < DRAG_MIN) {
              return;
            }
            this.dragX = e.offsetX;
            this.dragY = e.offsetY;
            if (Math.abs(dx) >= Math.abs(dy)) {
              this.step(dx > 0 ? 1 : -1, 0);
            } else {
              this.step(0, dy > 0 ? 1 : -1);
            }
          })
          .onActionEnd(() => {
            this.dragX = 0;
            this.dragY = 0;
          })
      )

      // ★ 2026-11-09：状态行与方向键并排 —— 横屏里方向键原来独占 ~96vp 竖向，
      //   逼得棋盘只能 10vp/格（真机截图：棋盘缩成 150px 一团、底部四按钮还被裁）。
      //   挪到右侧后棋盘可用高回到 ~180vp（判据 1851：先看「谁占了多少竖向」）。
      Row({ space: Space.sm }) {
        Text(this.statusText())
          .fontSize(FontSize.sm)
          .fontColor(this.solvedNow ? Palette.emerald : this.theme.inkSoft)
          .layoutWeight(1)
        // ★ 十字布局改「一排四键」：竖向 106vp → 48vp，省 58vp 给棋盘（判据 1851）
        Row({ space: Space.xs }) {
          this.padBtn('◀', 'L', -1, 0)
          this.padBtn('▲', 'U', 0, -1)
          this.padBtn('▼', 'D', 0, 1)
          this.padBtn('▶', 'R', 1, 0)
        }
        .width(Cell.of(340))
        // ★★★ 2026-12-01 阿语真机：方向键顺序同样会镜像 ⇒ 钉 LTR。
        .direction(Direction.Ltr)
      }
      .width('100%')

      // ── 关卡操作 ──
      Row({ space: Space.sm }) {
        Button(TG('上一关'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.sm)
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(42))
          .enabled(this.level > 0)
          .onClick(() => {
            Haptics.tap();
            this.go(this.level - 1);
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L727'; })
          .onBlur(() => { if (this.tvFocus === 'L727') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L727'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.go(this.level - 1); }); })
        Button(TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.sm)
          .fontColor(Palette.primaryInk)
          .backgroundColor(Palette.primary)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(42))
          .onClick(() => {
            Haptics.tap();
            this.load(this.level);
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L742'; })
          .onBlur(() => { if (this.tvFocus === 'L742') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L742'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.load(this.level); }); })
        Button(TG('撤销'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.sm)
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(42))
          .onClick(() => {
            Haptics.tap();
            this.undo();
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L757'; })
          .onBlur(() => { if (this.tvFocus === 'L757') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L757'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.undo(); }); })
        Button(TG('下一关'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.sm)
          .fontColor(Accent.inkOn(this.solvedNow ? Palette.emerald : this.theme.lineSoft))
          .backgroundColor(this.solvedNow ? Palette.emerald : this.theme.lineSoft)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(42))
          .enabled(this.level < LEVELS.length - 1)
          .onClick(() => {
            Haptics.tap();
            this.go(this.level + 1);
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L773'; })
          .onBlur(() => { if (this.tvFocus === 'L773') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L773'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.go(this.level + 1); }); })
      }
      .width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }

  /**
   * 顶部小格：kind 0=步数 1=推动次数
   * ⚠️ 收「种类」不收「值」：@Builder 按值传参不建立 ArkUI 观察 ⇒ 传值这两个数不刷新。
   */
  @Builder
  stat(kind: number) {
    Column({ space: 2 }) {
      Text(kind === 0 ? TG('步数') : TG('推动'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      Text(kind === 0 ? String(this.moves) : String(this.pushes))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
    }
    .padding(Space.sm)
    .backgroundColor(this.theme.surface)
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  @Builder
  padBtn(label: string, key: string, dx: number, dy: number) {
    Button(label)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
      .fontSize(FontSize.lg)
      .fontColor(this.pressed === key ? Accent.inkOn(this.pressed === key ? Palette.primary : this.theme.surfaceAlt) : this.theme.ink)
      .backgroundColor(this.pressed === key ? Palette.primary : this.theme.surfaceAlt)
      .borderRadius(Radius.md)
      .width(80)
      .height(Cell.of(42))
      .scale({
        x: this.pressed === key ? Motion.pressScale : 1,
        y: this.pressed === key ? Motion.pressScale : 1
      })
      .onTouch((e: TouchEvent) => {
        if (e.type === TouchType.Down) {
          this.pressed = key;
        } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) {
          this.pressed = '';
        }
      })
      .onClick(() => {
        Haptics.tap();
        this.step(dx, dy);
      })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L833'; })
      .onBlur(() => { if (this.tvFocus === 'L833') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L833'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.step(dx, dy); }); })
      .animation({ duration: Motion.fast, curve: Motion.snap() })
  }

  /**
   * 一个格子 —— 收 (y, x) 位置，格子的下标在内部用 this.w 算
   * ⚠️ 不能把 y*this.w+x 当参数传进来（见调用点注释）；
   *    所有 this.walls[…]/this.goals[…]/this.boxes[…]/this.player 的读取都在闭包内 ⇒ 才刷新。
   */
  @Builder
  cell(y: number, x: number) {
    Stack() {
      if (this.walls[y * this.w + x]) {
        Row()
          .width('100%')
          .height('100%')
          .backgroundColor(this.theme.isDark ? Palette.dLine : Palette.lineSoft)
          .borderRadius(Radius.xs)
      } else {
        if (this.goals[y * this.w + x]) {
          Row()
            .width('34%')
            .aspectRatio(1)
            .borderRadius(Radius.full)
            .backgroundColor(Palette.emerald)
            .opacity(0.55)
        }
        if (this.boxes[y * this.w + x]) {
          Stack() {
            Text('📦').accessibilityLevel('no').fontSize(FontSize.sm)
          }
          .width('78%')
          .aspectRatio(1)
          .borderRadius(Radius.xs)
          .backgroundColor(this.goals[y * this.w + x] ? Palette.emerald : Palette.amber)
          .shadow(Shadow.card)
          // ★ 滑行：只有刚移过来的箱子有位移（原来这里读的属性不变 ⇒ 动画是死的）
          .translate({
            x: (y * this.w + x) === this.slideB ? this.slideDX : 0,
            y: (y * this.w + x) === this.slideB ? this.slideDY : 0
          })
          .animation({ duration: Motion.fast, curve: Motion.snap() })
        }
        if (this.player === y * this.w + x) {
          Text('🧍').accessibilityLevel('no')
            .fontSize(FontSize.lg)
            // ★ 滑行（原来这里也是死动画）
            .translate({
              x: (y * this.w + x) === this.slideP ? this.slideDX : 0,
              y: (y * this.w + x) === this.slideP ? this.slideDY : 0
            })
            .animation({ duration: Motion.fast, curve: Motion.snap() })
        }
      }
    }
    .layoutWeight(1)
    .aspectRatio(1)
    // ★★★ 2026-11-08 修正（真机复验发现）：这里的 `.constraintSize({ maxHeight: Bp.height - 280 })`
    //   加在了**每一个格子**上（253vp ≫ 格子边长 40vp）⇒ 等于没加，棋盘照样铺满。
    //   真正要限的是**棋盘整体**（它由「正方形格子 × 宽度」驱动）⇒ 见下方棋盘 Column 的 maxWidth。
    //   ⚠️ 判据：约束要加在「被宽度锁死高度」的那个容器上，不是它的每个小子项上。
    .backgroundColor(this.theme.surface)
    .border({ width: 1, color: this.theme.line })
  }
}
