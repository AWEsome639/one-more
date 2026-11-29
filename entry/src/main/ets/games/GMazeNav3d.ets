/**
 * 3D 迷宫 —— 立体迷宫导航
 *
 * 玩法：一个 5×5×3 的立体迷宫，用方向键在水平面移动、用 ↑↓ 按钮换层。
 * 从起点走到终点即通关；步数越少得分越高。
 *
 * 原创实现（拾海 2026-10-10）。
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

const W = 5;          // 宽
const H = 5;          // 深
const L = 3;          // 层
const CELLS = W * H * L;

@Component
export struct GMazeNav3d {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：迷宫层数（简单 2 / 普通 3 / 困难 4）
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
  @State private diffTotal: number = GameDiff.pick(2, 3, 4);
  onFinish: (r: GameResult) => void = () => {};

  @State private walls: number[] = [];     // 1 = 墙
  @State private px: number = 0;
  @State private py: number = 0;
  @State private pz: number = 0;
  @State private steps: number = 0;
  @State private done: boolean = false;
  @State private best: number = 0;
  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GMazeNav3d')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.pick(2, 3, 4);
    this.reset();
  }

  private idx(x: number, y: number, z: number): number {
    return z * W * H + y * W + x;
  }

  /**
   * ★★★ 2026-11-08（game-balancer 4000 局蒙特卡洛）**生成器不保证可解**：
   *   原注释写「保证连通」，但层间通道开在「该层随机游走的终点 `(cx,cy)`」，
   *   而下一层的游走又从 (0,0) 开始 ⇒ 从下层入口到出口不一定有路。
   *   实测不可达率：简单 **36.8%** / 普通 **22.9%** / 困难 **12.8%**
   *   （这也是"3D 迷宫 AI 代打 FAIL"的真因 —— 不是 AI 弱，是地图无解）。
   *   ⇒ 生成后跑一次 6 连通 BFS 校验（5×5×3 = 125 格，<1ms），不可达就重生成。
   */
  private reset(): void {
    this.px = 0;
    this.py = 0;
    this.pz = 0;
    this.steps = 0;
    this.done = false;
    this.startAt = Date.now();

    let w: number[] = this.genWalls3d();
    let tries: number = 0;
    while (!this.reachable(w) && tries < 40) {
      w = this.genWalls3d();
      tries++;
    }
    this.walls = w;
  }

  /** 生成一份候选地图（层内随机游走 + 终点必通 + 层间通道） */
  private genWalls3d(): number[] {
    // ★ 2026-11-28（第六批·中）：数组按常量 3 层分配（75），而难度层数可到 4（索引 75..99）⇒ 越界写入/读不到。
    //   按最大层数分配。
    const w = new Array<number>(W * H * 4).fill(1);
    for (let z = 0; z < this.diffTotal; z++) {
      let cx = 0;
      let cy = 0;
      w[this.idx(cx, cy, z)] = 0;
      for (let n = 0; n < 22; n++) {
        const d: number = Math.floor(Math.random() * 4);
        if (d === 0 && cx + 1 < W) {
          cx++;
        } else if (d === 1 && cx > 0) {
          cx--;
        } else if (d === 2 && cy + 1 < H) {
          cy++;
        } else if (d === 3 && cy > 0) {
          cy--;
        }
        w[this.idx(cx, cy, z)] = 0;
      }
      // 保证终点通
      w[this.idx(W - 1, H - 1, z)] = 0;
      w[this.idx(W - 2, H - 1, z)] = 0;
      w[this.idx(W - 1, H - 2, z)] = 0;
      // 层间通道
      if (z + 1 < this.diffTotal) {
        w[this.idx(cx, cy, z)] = 0;
        w[this.idx(cx, cy, z + 1)] = 0;
      }
    }
    return w;
  }

  /**
   * 6 连通 BFS：起点 (0,0,0) 能否走到出口 (W-1, H-1, diffTotal-1)。
   * ★ 只做连通性判断（不存路径），125 格量级，<1ms。
   */
  private reachable(w: number[]): boolean {
    const l: number = this.diffTotal;
    const total: number = W * H * l;
    if (total <= 0 || w.length < total) {
      return false;
    }
    const seen: boolean[] = new Array<boolean>(total).fill(false);
    const goal: number = (l - 1) * W * H + (H - 1) * W + (W - 1);
    const q: number[] = [0];
    seen[0] = true;
    let head: number = 0;
    while (head < q.length) {
      const cur: number = q[head];
      head++;
      if (cur === goal) {
        return true;
      }
      const x: number = cur % W;
      const y: number = Math.floor(cur / W) % H;
      const z: number = Math.floor(cur / (W * H));
      const dx: number[] = [1, -1, 0, 0, 0, 0];
      const dy: number[] = [0, 0, 1, -1, 0, 0];
      const dz: number[] = [0, 0, 0, 0, 1, -1];
      for (let k = 0; k < 6; k++) {
        const nx: number = x + dx[k];
        const ny: number = y + dy[k];
        const nz: number = z + dz[k];
        if (nx < 0 || nx >= W || ny < 0 || ny >= H || nz < 0 || nz >= l) {
          continue;
        }
        const i: number = nz * W * H + ny * W + nx;
        if (seen[i] || w[i] === 1) {
          continue;
        }
        seen[i] = true;
        q.push(i);
      }
    }
    return false;
  }

  private at(x: number, y: number, z: number): number {
    if (x < 0 || x >= W || y < 0 || y >= H || z < 0 || z >= this.diffTotal) {
      return 1;
    }
    return this.walls[this.idx(x, y, z)];
  }

  /** ★ 代打/提示共用：格子是不是墙（越界 / 数组越界都算墙 —— 困难档层数会超过常量 L） */
  private isWallCell(x: number, y: number, z: number): boolean {
    if (x < 0 || x >= W || y < 0 || y >= H || z < 0 || z >= this.diffTotal) {
      return true;
    }
    const i: number = z * W * H + y * W + x;
    if (i < 0 || i >= this.walls.length) {
      return true;
    }
    return this.walls[i] === 1;
  }

  /** 从当前位置到终点的一条最短路，返回首步 [dx, dy, dz]；走不通返回空 */
  private bfsStep(): number[] {
    const w: number = W;
    const h: number = H;
    const l: number = this.diffTotal;
    const total: number = w * h * l;
    if (total <= 0) {
      return [];
    }
    const st: number = this.pz * w * h + this.py * w + this.px;
    const goal: number = (l - 1) * w * h + (h - 1) * w + (w - 1);
    if (st === goal) {
      return [];
    }
    const prev: number[] = new Array<number>(total).fill(-2);
    const q: number[] = [];
    prev[st] = -1;
    q.push(st);
    let head: number = 0;
    while (head < q.length) {
      const cur: number = q[head];
      head = head + 1;
      if (cur === goal) {
        break;
      }
      const cz: number = Math.floor(cur / (w * h));
      const cy: number = Math.floor((cur - cz * w * h) / w);
      const cx: number = cur - cz * w * h - cy * w;
      const nx: number[] = [cx + 1, cx - 1, cx, cx, cx, cx];
      const ny: number[] = [cy, cy, cy + 1, cy - 1, cy, cy];
      const nz: number[] = [cz, cz, cz, cz, cz + 1, cz - 1];
      for (let k = 0; k < 6; k++) {
        if (this.isWallCell(nx[k], ny[k], nz[k])) {
          continue;
        }
        const ni: number = nz[k] * w * h + ny[k] * w + nx[k];
        if (prev[ni] !== -2) {
          continue;
        }
        prev[ni] = cur;
        q.push(ni);
      }
    }
    if (prev[goal] === -2) {
      return [];
    }
    let node: number = goal;
    let guard: number = 0;
    while (prev[node] !== -1 && prev[node] !== st && guard < total + 4) {
      guard = guard + 1;
      node = prev[node];
    }
    if (node === st) {
      return [];
    }
    const nz2: number = Math.floor(node / (w * h));
    const ny2: number = Math.floor((node - nz2 * w * h) / w);
    const nx2: number = node - nz2 * w * h - ny2 * w;
    return [nx2 - this.px, ny2 - this.py, nz2 - this.pz];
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
    if (this.done) {
      return false;
    }
    const mv: number[] = this.bfsStep();
    if (mv.length < 3) {
      return false;
    }
    this.tryMove(mv[0], mv[1], mv[2]);
    return !this.done;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.done) {
      return Hint.none('none');
    }
    const mv: number[] = this.bfsStep();
    if (mv.length < 3) {
      return Hint.none('none');
    }
    let dir: string = TG('上');
    if (mv[2] === 1) {
      dir = TG('上一层');
    } else if (mv[2] === -1) {
      dir = TG('下一层');
    } else if (mv[0] === 1) {
      dir = TG('右');
    } else if (mv[0] === -1) {
      dir = TG('左');
    } else if (mv[1] === 1) {
      dir = TG('下');
    }
    return Hint.make([],
      TG2('往{0}走一步 —— 终点在最深那层的右上角（共 {1} 层）', dir, this.diffTotal),
      TG2('Move {0} — the exit is on the deepest layer (of {1})', dir, this.diffTotal), t0);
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

  private tryMove(dx: number, dy: number, dz: number): void {
    if (this.done) {
      return;
    }
    const nx: number = this.px + dx;
    const ny: number = this.py + dy;
    const nz: number = this.pz + dz;
    if (this.at(nx, ny, nz) === 1) {
      return;
    }
    this.px = nx;
    this.py = ny;
    this.pz = nz;
    this.steps = this.steps + 1;
    if (nx === W - 1 && ny === H - 1 && nz === this.diffTotal - 1) {
      this.done = true;
      if (this.best === 0 || this.steps < this.best) {
        this.best = this.steps;
      }
      LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
      this.onFinish({
        gameId: 'maze_nav_3d', solved: true,
        score: Math.max(10, 400 - this.steps * 8),
        durationMs: Date.now() - this.startAt
      });
    }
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
      // 状态
      Row({ space: Space.lg }) {
        Column({ space: 2 }) {
        Text(Digits(String(this.steps), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.primary))
        Text((TG('步数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        }
        .layoutWeight(1)
        Column({ space: 2 }) {
        Text(((this.pz + 1) + '/' + this.diffTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.violet))
        Text((TG('层'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        }
        .layoutWeight(1)
        Column({ space: 2 }) {
        Text((this.best === 0 ? '—' : String(this.best))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        Text((TG('最好'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        }
        .layoutWeight(1)
      }
      .width('100%')

      Text(this.done ? TG('🎉 走通了！') : TG('走到右下角的 🏁 就算通关'))
        .fontSize(FontSize.sm)
        .fontColor(this.done ? Palette.emerald : this.theme.inkSoft)

      // 当前层的平面图
      Column({ space: 6 }) {
        ForEach([0, 1, 2, 3, 4], (r: number) => {
          Row({ space: 6 }) {
            ForEach([0, 1, 2, 3, 4], (c: number) => {
              Stack() {
              Text(this.px === (c) && this.py === (r)
              ? '🧍'
              : ((c) === W - 1 && (r) === H - 1
              ? '🏁'
              : (this.at((c), (r), this.pz) === 1 ? '🧱' : '')))
              .fontSize(FontSize.lg)   // ★ 2026-10-14 改用常量（原来硬编码 ⇒ 大字模式下不变）
              }
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.at((c), (r), this.pz) === 1 ? this.theme.surface : this.theme.surfaceAlt)
              .borderRadius(Radius.xs)
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              // ★ 2026-10-15 补动画：ForEach 重建的元素加 transition（否则是硬切）
              .transition(TransitionEffect.OPACITY.animation({ duration: Motion.fast, curve: Motion.snap() })
                .combine(TransitionEffect.scale({ x: 0.85, y: 0.85 })))
            }, (c: number) => 'c' + c)
          }
          .width('100%')
        }, (r: number) => 'r' + r)
      }
      .width('100%')
      .aspectRatio(1)
      // ★ 2026-10-30 平板横屏：正方形场地被宽度锁死（1280vp 宽 ⇒ 1280vp 高），
      //   超出 533vp 的屏高 ⇒ 场地被裁。限高让 aspectRatio 反推能装下的最大正方形。
      // ★ 2026-11-22（判据 3120）：竖屏「重开」被切（blkh=71px 而完整应 137px ⇒ 缺 66px ≈ 21vp）
      //   本处 `maxHeight: '70%'` 对 `aspectRatio(1)` 宽度驱动的场地**只裁不缩**（判据 3114），
      //   所以收百分比只是让裁剪线更早 —— 但那正好能把下方让出来。
      //   竖屏 70% → 66%（798.7 × 66% = 527，省 32vp > 缺的 21vp）；横屏保持 70% 逐字不变。
      .constraintSize({ maxHeight: Bp.isShort() ? '70%' : '62%' })
      .padding(Space.sm)
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.md)

      // 层切换
      Row({ space: Space.md }) {
        Button(TG('▼ 下层'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.sm).layoutWeight(1).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32))
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink)
          .borderRadius(Radius.sm)
          .enabled(this.pz > 0)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L450'; })
          .onBlur(() => { if (this.tvFocus === 'L450') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L450', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.tryMove(0, 0, -1); }); })
          .onClick(() => {
            Haptics.tap();
            this.tryMove(0, 0, -1);
          })
        Button(TG('▲ 上层'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.sm).layoutWeight(1).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32))
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink)
          .borderRadius(Radius.sm)
          .enabled(this.pz < this.diffTotal - 1)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L462'; })
          .onBlur(() => { if (this.tvFocus === 'L462') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L462', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.tryMove(0, 0, 1); }); })
          .onClick(() => {
            Haptics.tap();
            this.tryMove(0, 0, 1);
          })
      }
      .width('100%')

      // 方向键
      Column({ space: Space.xs }) {
        Text(('↑'))
        .fontSize(FontSize.lg)
        .fontColor(this.theme.ink)
        .textAlign(TextAlign.Center)
        .width(64).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32))
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.sm)
        .shadow(Shadow.card)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L482'; })
        .onBlur(() => { if (this.tvFocus === 'L482') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L482', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.tryMove((0), (-1), 0); }); })
        .onClick(() => {
        Haptics.tap();
        this.tryMove((0), (-1), 0);
        })
        Row({ space: Space.xs }) {
          Text(('←'))
          .fontSize(FontSize.lg)
          .fontColor(this.theme.ink)
          .textAlign(TextAlign.Center)
          .width(64).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32))
          .backgroundColor(this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L498'; })
          .onBlur(() => { if (this.tvFocus === 'L498') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L498', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tryMove((-1), (0), 0); }); })
          .onClick(() => {
          Haptics.tick();
          this.tryMove((-1), (0), 0);
          })
          Text(('↓'))
          .fontSize(FontSize.lg)
          .fontColor(this.theme.ink)
          .textAlign(TextAlign.Center)
          .width(64).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32))
          .backgroundColor(this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L513'; })
          .onBlur(() => { if (this.tvFocus === 'L513') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L513', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tryMove((0), (1), 0); }); })
          .onClick(() => {
          Haptics.tick();
          this.tryMove((0), (1), 0);
          })
          Text(('→'))
          .fontSize(FontSize.lg)
          .fontColor(this.theme.ink)
          .textAlign(TextAlign.Center)
          .width(64).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32))
          .backgroundColor(this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L528'; })
          .onBlur(() => { if (this.tvFocus === 'L528') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L528', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tryMove((1), (0), 0); }); })
          .onClick(() => {
          Haptics.tick();
          this.tryMove((1), (0), 0);
          })
        }
      }
      .width('100%')

      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk)
        .backgroundColor(Palette.primary).borderRadius(Radius.md)
        .width('100%').height(Cell.tap(32))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L543'; })
        .onBlur(() => { if (this.tvFocus === 'L543') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L543'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width(Math.min(Bp.width - 2 * Space.lg, Math.max(140, Bp.height - 360)))
    .height('100%')
    .padding(Space.md)
  }






}
