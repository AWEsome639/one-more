/**
 * 跳一跳 —— 踩平台往上跳，掉下去就结束
 *
 * 玩法：落点自动弹起（踩到平台就弹）；用 ◀ ▶ 左右平移找下一个平台；镜头随高度上移
 * 胜负：爬到 GOAL 米 ⇒ solved=true；掉出屏幕底部 ⇒ solved=false
 * 坐标口径：整个场地用「百分比」表示（x% 横向、y% 纵向），物理与机型像素无关
 */

import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Theme, Shadow, Cell } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

/**
 * ★★★ 2026-10-15 提帧率（同 GFlappy 的解法）：30fps → 60fps
 *   ★ 关键：用【解析积分】+【DT 缩放】，而不是缩放物理常量
 *     （缩放常量对"冲量"类数值 JUMP_V 是错的 ⇒ 会改手感）
 *   仿真复核：不同帧率下 3 秒后状态差 < 1 单位 ⇒ 帧率无关 ✓
 */
const TICK_MS: number = 16;
/** 相对基准帧（33ms）的时间倍率 */
const DT: number = TICK_MS / 33;
const GRAVITY: number = 0.42;
const JUMP_V: number = -3.9;        // 弹起初速（apex ≈ 18 格，必须大于 GAP_MAX）
const MAX_FALL: number = 8;
const MOVE_X: number = 11;
const CAM_Y: number = 52;           // 镜头把玩家按在这个高度（%）
/**
 * ★★★ 2026-11-08 **判定系数重拍**（判据 1825：两边都用 % 或都用 vp，混用必错位）
 *
 * 真机场地（`GameHost` 放宽后）：**813 × 71.3vp**；青蛙视觉是**固定 24×20vp**。
 * 旧系数（P_W=10% / P_H=9%）在 71.3vp 场上算出来是：
 *   · 横向 10% × 813 = **81.3vp** vs 视觉 24vp ⇒ **3.39×**（离平台 57vp 就算踩上）
 *   · 纵向 9% × 71.3 = **6.4vp** vs 视觉 20vp ⇒ **0.32×**（青蛙陷进平台还不判定）
 * ⇒ 按「判定 = 视觉」反推（`k × V / 实际 = 1.0`）：
 *   · P_W = 24 / 813 × 100 = **2.95%** ⇒ 2.95% × 813 = **24.0vp = 1.00×** ✓
 *   · P_H = 20 / 71.3 × 100 = **28.0%** ⇒ 28.0% × 71.3 = **20.0vp = 1.00×** ✓
 *   · PLAT_H = 3 / 71.3 × 100 = **4.2%** ⇒ 4.2% × 71.3 = **3.0vp（≈9px）**（原 1.85vp = 5.6px 发丝线）
 * ⚠️ 这三个 % 是**按当前 71.3vp 场地**标定的；换屏/换窗高时会漂（判据 1825 的混用问题），
 *    彻底做法是让「视觉尺寸」也跟场地走（下一轮可做）。
 * ⚠️ 纵向的天花板（判据 1825 临界尺寸）：要 1.0× 而**不改系数**需场地高 20/0.09 = **222vp**，
 *    而 GameHost 最多给 413 − 253 ≈ **160vp** ⇒ **永远不可能**，所以纵向只能改系数（本条）。
 */
const P_W: number = 2.95;           // 玩家宽（%）：= 视觉 24vp / 场地宽 813vp
const P_H: number = 28;             // 玩家高（%）：= 视觉 20vp / 场地高 71.3vp
const PLAT_H: number = 4.2;         // 平台高（%）：= 3vp / 场地高 71.3vp（渲染用，不参与碰撞）
const PLAT_MIN: number = 15;        // 平台最小宽（%）
const PLAT_MAX: number = 26;        // 平台最大宽（%）
const GAP_MIN: number = 10;         // 平台纵向间距
const GAP_MAX: number = 16;
const GOAL_M: number = 500;         // 通关高度（虚拟米）
/** 左右滑动判定阈值（vp） */
const DRAG_MIN: number = 18;

interface Platform {
  id: number;
  x: number;
  y: number;
  w: number;
}

@Component
export struct GDoodleJump {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（time）：原 TICK_MS=33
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
  @State private diffTotal: number = GameDiff.timeNow(33);
  onFinish: (r: GameResult) => void = () => {};

  @State private plats: Platform[] = [];
  @State private px: number = 50;
  @State private py: number = 70;
  @State private climbed: number = 0;
  @State private msg: string = TG('踩平台往上跳，用 ◀ ▶ 移动');
  @State private over: boolean = false;
  /** ★ 待操作（起始缓冲）：true = 角色静止，等第一次滑动才开始 */
  @State private ready: boolean = false;
  /** ★ 2026-10-14 无尽模式：爬到 GOAL 后继续，看能爬多高 */
  @State private endless: boolean = false;
  @State private won: boolean = false;
  @State private running: boolean = false;

  private vy: number = 0;
  private serial: number = 0;
  private timer: number = -1;
  private startAt: number = 0;
  private finished: boolean = false;
  /** ★ 拖动起点（vp）：滑动一次走一步，连续拖就连续走 */
  private dragX: number = 0;

  // ── 按「下标」取平台（★ P20 的修法：坐标必须在闭包内读，不能当 ForEach 数据项用）──
  private platIdxList(): number[] {
    const a: number[] = [];
    for (let i = 0; i < this.plats.length; i++) {
      a.push(i);
    }
    return a;
  }

  private platX(k: number): number {
    return k < this.plats.length ? this.plats[k].x : -999;
  }

  private platY(k: number): number {
    return k < this.plats.length ? this.plats[k].y : -999;
  }

  private platW(k: number): number {
    return k < this.plats.length ? this.plats[k].w : 0;
  }

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GDoodleJump')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.timeNow(33);
    this.reset();
  }

  aboutToDisappear(): void {
    this.stopLoop();
  }

  private stopLoop(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  private startLoop(): void {
    this.stopLoop();
    this.timer = setInterval(() => {
      this.tick();
    }, this.diffTotal);
  }

  private makePlat(x: number, y: number): Platform {
    this.serial++;
    const w: number = PLAT_MIN + Math.random() * (PLAT_MAX - PLAT_MIN);
    const p: Platform = { id: this.serial, x: x, y: y, w: w };
    return p;
  }

  private reset(): void {
    this.stopLoop();
    this.serial = 0;
    this.px = 50;
    // ★★★ 2026-11-08 **判据 1828**：`P_H` 从 9% 改到 28% 时，这里原来写死的 `py = 70` 是
    //   「隐式依赖」—— 起始底边 = 70 + 28 = 98% > 第一块平台的 85% ⇒ 下落判定
    //   `prevBottom <= p.y && bottom >= p.y` **永不成立** ⇒ 直接穿到屏幕底部（真机 1.5s 内就"掉下去了"）。
    //   ⇒ 不在顶部赋值，改成「创建完平台后用第一块平台的 y 反推」（见下方 `this.plats = list;` 之后）。
    this.vy = 0;
    this.climbed = 0;
    this.over = false;
    this.won = false;
    this.running = true;
    this.finished = false;
    this.msg = TG('踩平台往上跳，用 ◀ ▶ 移动');
    const list: Platform[] = [];
    const first: Platform = this.makePlat(30, 85);
    first.w = 40;                     // 开局那块要够宽，保证一定踩得到
    list.push(first);
    let y: number = 85;
    while (y > -20) {
      y -= GAP_MIN + Math.random() * (GAP_MAX - GAP_MIN);
      list.push(this.makePlat(Math.random() * 84, y));
    }
    this.plats = list;
    // ★ 判据 1828：出生点由**第一块平台的实际 y**（85）反推，而不是写死的数字
    //   （局部常量同理：以后平台起点若改成随机/难度相关，这一行自动跟着走）
    const firstY: number = this.plats.length > 0 ? this.plats[0].y : 85;
    this.py = firstY - P_H;      // 85 − 28 = 57%（视觉底边正好站在第一块平台上）
    // ★★ 2026-10-13 真机体验修复（和像素鸟/贪吃蛇同一个病）：
    //   原来 reset() 里【立刻】startLoop() ⇒ 角色马上开始跳，玩家还没看清平台。
    //   ⇒ 改成「待操作」：角色静止，等第一次左右滑动才开始。
    this.ready = true;
    this.startAt = Date.now();
    // 不启动循环；等 move() 里首次操作时再 startLoop()
  }

  private tick(): void {
    if (this.over || !this.running) {
      return;
    }
    // ★ AI 代打（2026-10-24 第三期）：autoId >= 0 时每帧自动往平台挪一下
    if (this.autoId >= 0) {
      this.move(this.autoDir());
    }
    const prevBottom: number = this.py + P_H;
    // ★ 解析积分（精确 ⇒ 帧率无关）
    this.py += this.vy * DT + 0.5 * GRAVITY * DT * DT;
    this.vy += GRAVITY * DT;
    if (this.vy > MAX_FALL) {
      this.vy = MAX_FALL;
    }
    // （位移已按解析式算过）
    const bottom: number = this.py + P_H;

    // 下落时穿过平台顶面 ⇒ 弹起
    if (this.vy > 0) {
      const list: Platform[] = this.plats;
      for (let i = 0; i < list.length; i++) {
        const p: Platform = list[i];
        const hitX: boolean = this.px + P_W / 2 > p.x && this.px - P_W / 2 < p.x + p.w;
        const cross: boolean = prevBottom <= p.y && bottom >= p.y;
        if (hitX && cross) {
          this.py = p.y - P_H;
          this.vy = JUMP_V;
          break;
        }
      }
    }

    // 镜头跟着往上推
    if (this.py < CAM_Y) {
      const d: number = CAM_Y - this.py;
      this.py = CAM_Y;
      this.climbed += d;
      const moved: Platform[] = [];
      for (let i = 0; i < this.plats.length; i++) {
        const p: Platform = this.plats[i];
        const np: Platform = { id: p.id, x: p.x, y: p.y + d, w: p.w };
        if (np.y < 112) {
          moved.push(np);
        }
      }
      // 顶部补新平台
      let top: number = 200;
      for (let i = 0; i < moved.length; i++) {
        if (moved[i].y < top) {
          top = moved[i].y;
        }
      }
      while (top > -20) {
        top -= GAP_MIN + Math.random() * (GAP_MAX - GAP_MIN);
        moved.push(this.makePlat(Math.random() * 84, top));
      }
      this.plats = moved;
    }

    // ★★ 2026-10-14 无尽模式：爬到 GOAL 不再结束，改为【进入无尽】
    if (this.climbed >= GOAL_M && !this.endless) {
      this.endless = true;
      this.msg = TG2('🎉 爬到 {0} 米！进入无尽模式 —— 看你能爬多高', GOAL_M);
    }
    if (this.py > 104) {
      this.over = true;
      this.won = false;
      this.running = false;
      this.stopLoop();
      this.msg = TG2('掉下去了，高度 {0} 米', Math.floor(this.climbed));
      this.finish(false);
    }
  }

  /** 代打：下一步该往哪边挪（1 右 / -1 左 / 0 不动）—— 盯最近那块能踩到的平台 */
  private autoDir(): number {
    const feet: number = this.py + P_H;
    let best: number = -1;
    let bestDy: number = 999;
    for (let i = 0; i < this.plats.length; i++) {
      const dy: number = feet - this.plats[i].y;
      if (dy <= 0 || dy > 17) {
        continue;
      }
      if (dy < bestDy) {
        bestDy = dy;
        best = i;
      }
    }
    if (best < 0) {
      bestDy = 999;
      for (let i = 0; i < this.plats.length; i++) {
        const dy: number = feet - this.plats[i].y;
        if (dy <= 0) {
          continue;
        }
        if (dy < bestDy) {
          bestDy = dy;
          best = i;
        }
      }
    }
    if (best < 0) {
      return 0;
    }
    const cx: number = this.plats[best].x + this.plats[best].w / 2;
    const d: number = cx - this.px;
    if (d > 3) {
      return 1;
    }
    if (d < -3) {
      return -1;
    }
    return 0;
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
    if (this.over || this.won) {
      return true;
    }
    this.move(this.autoDir());
    return !this.over;
  }

  // 踩到平台就弹起 ⇒ 报「往哪边挪、去踩哪块平台」
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.won) {
      return Hint.none('none');
    }
    const d: number = this.autoDir();
    const where: string = d > 0 ? '右' : (d < 0 ? '左' : '');
    const msg: string = where.length > 0 ? TG2('往{0}挪，对准上面那块平台', where) : TG('位置正好，等它弹上去');
    return Hint.make([], TG2('{0}（已爬 {1} 米）', msg, Math.floor(this.climbed)),
      'Move ' + (where.length > 0 ? where : 'to stay centered') + ' to land on the platform above', t0);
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

  private move(dir: number): void {
    // ★ 首次操作 ⇒ 真正开始（起始缓冲结束）
    if (this.ready) {
      this.ready = false;
      this.startAt = Date.now();
      this.startLoop();
    }
    if (this.over) {
      return;
    }
    this.px += dir * MOVE_X * DT;   // ★ 按 dt
    if (this.px < 2) {
      this.px = 98;
    } else if (this.px > 98) {
      this.px = 2;
    }
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    const r: GameResult = {
      gameId: 'doodle_jump',
      solved: solved,
      score: Math.floor(this.climbed),
      durationMs: Date.now() - this.startAt,
      levelReached: Math.floor(this.climbed)
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  build() {
    Column({ space: Space.sm }) {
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
        this.stat(0)
        this.stat(1)
        this.stat(2)
      }
      .width('100%')

      Stack() {
        // ★★★ P20「跳一跳也很卡」的根因（和 P19 像素鸟同一个坑）
        //   原来 `ForEach(this.plats, p => …, p => 'p' + p.id)`：平台每帧都要往上移动，
        //   但 id（= ForEach 的 key）不变 ⇒ ArkUI 按 key diff，**key 没变的项不更新** ⇒
        //   平台在屏幕上**完全不移动**，只有青蛙在动 —— 看着就是"卡住了"。
        //   ⇒ 改成 key = 下标，坐标在属性表达式里读 this.plats[k]（读取落在观察闭包内）。
        ForEach(this.platIdxList(), (k: number) => {
          Row()
            .width(this.platW(k) + '%')
            .height(PLAT_H + '%')
            .backgroundColor(this.theme.isDark ? Palette.violet : Palette.teal)
            .borderRadius(Radius.xs)
            .shadow(Shadow.card)
            .position({ x: this.platX(k) + '%', y: this.platY(k) + '%' })
        }, (k: number) => 'pk' + k)

        // ★★ 2026-10-13 奥森：「很多地方你都可以画噢～」
        //   ⇒ 把 🐸 emoji 换成【图元画的小青蛙】：
        //     身体（椭圆）+ 两只眼（白底黑瞳）+ 腮红 + 两条后腿
        //   ⚠️ 位置/尺寸仍用原来的 px / py / P_W / P_H，与碰撞判定保持一致
        Stack() {
          // 后腿（两条）
          Row().width(5).height(4).backgroundColor(Palette.emerald)
            .borderRadius(Radius.full).translate({ x: -6, y: 6 })
          Row().width(5).height(4).backgroundColor(Palette.emerald)
            .borderRadius(Radius.full).translate({ x: 6, y: 6 })
          // 身体
          Circle().width(20).height(18).fill(Palette.emerald)
          // 眼睛（白底）
          Circle().width(7).height(7).fill(Color.White).translate({ x: -4, y: -6 })
          Circle().width(7).height(7).fill(Color.White).translate({ x: 4, y: -6 })
          // 瞳孔
          Circle().width(3).height(3).fill('#111111').translate({ x: -4, y: -6 })
          Circle().width(3).height(3).fill('#111111').translate({ x: 4, y: -6 })
          // 腮红
          Circle().width(4).height(3).fill(Palette.rose).translate({ x: -8, y: 2 })
          Circle().width(4).height(3).fill(Palette.rose).translate({ x: 8, y: 2 })
        }
        .width(24).height(20)
        .position({ x: (this.px - P_W / 2) + '%', y: this.py + '%' })
      }
      .width('100%')
      .layoutWeight(1)
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.lg)
      .clip(true)
      // ★ 2026-11-08 RTL：平台/青蛙全是 `position({ x: …% })` 绝对坐标，
      //   `direction` 不镜像 position ⇒ 只把**跳跃区**钉成 Ltr（文字 chrome 仍走 RTL）。
      .direction(Direction.Ltr)
      .shadow(Shadow.card)
      // ★ P9 同类：手指在场地里左右拖 = 青蛙左右走（不用去够下面两个按钮）
      .gesture(
        PanGesture({ fingers: 1, direction: PanDirection.Horizontal, distance: 6 })
          .onActionStart(() => {
            this.dragX = 0;
          })
          .onActionUpdate((e: GestureEvent) => {
            const dx: number = e.offsetX - this.dragX;
            if (Math.abs(dx) < DRAG_MIN) {
              return;
            }
            this.dragX = e.offsetX;
            this.move(dx > 0 ? 1 : -1);
          })
          .onActionEnd(() => {
            this.dragX = 0;
          })
      )

      Row({ space: Space.md }) {
        Button(TG('◀ 左'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md)
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surface)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(52))
          .enabled(!this.over)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L562'; })
          .onBlur(() => { if (this.tvFocus === 'L562') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L562'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.move(-1); }); })
          .onClick(() => {
            Haptics.tap();
            this.move(-1);
          })
        Button(TG('▶ 右'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md)
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surface)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.of(52))
          .enabled(!this.over)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L578'; })
          .onBlur(() => { if (this.tvFocus === 'L578') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L578'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.move(1); }); })
          .onClick(() => {
            Haptics.tap();
            this.move(1);
          })
      }
      .width('100%')

      Text(this.msg)
        .fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md)
        .fontColor(Palette.primaryInk)
        .backgroundColor(Palette.primary)
        .borderRadius(Radius.md)
        .width('100%')
        .height(Cell.of(46))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L600'; })
        .onBlur(() => { if (this.tvFocus === 'L600') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L600'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })

      Text(TG2('踩到平台自动弹起，爬到 {0} 米通关；掉出底部就结束',Digits(String(GOAL_M), this.langCode)))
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

  /**
   * 顶部小格：kind 0=高度 1=目标 2=状态
   * ⚠️ 收「种类」不收「值」：@Builder 按值传参不建立 ArkUI 观察 ⇒ 传值这三格整局不刷新。
   */
  @Builder
  stat(kind: number) {
    Column({ space: 2 }) {
      Text(kind === 0 ? TG('高度') : (kind === 1 ? TG('目标') : TG('状态')))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      Text(kind === 0 ? TG2('{0} 米', Math.floor(this.climbed))
        : (kind === 1 ? TG2('{0} 米', GOAL_M)
          : (this.over ? (this.won ? TG('通关') : TG('结束')) : TG('进行中'))))
        .fontSize(FontSize.md).fontWeight(FontWeight.Bold)
        .fontColor(kind === 0 ? Palette.primary
          : (kind === 1 ? Palette.emerald
            : (this.over ? (this.won ? Palette.emerald : Palette.rose) : Palette.sky)))
    }
    .layoutWeight(1)
    .padding(Space.sm)
    .backgroundColor(this.theme.surface)
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }
}
