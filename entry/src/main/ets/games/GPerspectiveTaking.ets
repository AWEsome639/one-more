/**
 * 观点采择 📐
 * 规则：房间里站着一位观察者（箭头 = 他面朝的方向）；按他看到的方位，选出对应的物品。
 * 胜负：8 题答对 ≥6 ⇒ 通关；否则失败。　进度：第几题 / 已答对
 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const N: number = 5; const TOTAL: number = 8; const NEED: number = 6;
const IDXN: number[] = [0, 1, 2, 3, 4];
const LETTERS: string[] = ['A', 'B', 'C'];
/** 房间里那 3 件物品，A/B/C 与之一一对应 */
const EMO: string[] = ['🍎', '🏀', '📚'];
const FACING: string[] = ['⬆️', '➡️', '⬇️', '⬅️'];
const ASK: string[] = [TG('左手边'), TG('右手边'), TG('正前方'), TG('身后')];
/** 前向量 / 右向量，下标 = 面朝方向（0 北 1 东 2 南 3 西） */
const FX: number[] = [-1, 0, 1, 0]; const FY: number[] = [0, 1, 0, -1];
const RX: number[] = [0, 1, 0, -1]; const RY: number[] = [1, 0, -1, 0];

/**
 * t：0 左 1 右 2 前 3 后 —— 判断某格物品落在观察者的哪个方位
 *
 * ★ 2026-10-23：加 n 参数。
 *   棋盘是按 diffTotal 生成和渲染的（4/5/6），
 *   但这里原来用模块常量 N=5 把 cell 换成坐标
 *   ⇒ 4×4 与 6×6 时几乎每一格都算成别的方位。
 *   调用处本来就传的是 diffTotal 算出来的 or/oc，两边对齐即可。
 */
function rel(or: number, oc: number, cell: number, face: number, t: number, n: number): boolean {
  const dr: number = Math.floor(cell / n) - or; const dc: number = cell % n - oc;
  if (t === 2) { return dr * FX[face] + dc * FY[face] > 0; }
  if (t === 3) { return dr * FX[face] + dc * FY[face] < 0; }
  if (t === 1) { return dr * RX[face] + dc * RY[face] > 0; }
  return dr * RX[face] + dc * RY[face] < 0;
}

@Component
export struct GPerspectiveTaking {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：棋盘边长（原 N=5）
  //   ⚠️ 原本 ForEach(IDXN, …) 是常量数组，已改成按尺寸生成
  @State private diffTotal: number = GameDiff.sizeNow(5);
  @State private pulse: number = 1;   // ★ 2026-10-16 得分跳动

  /** 0..diffTotal-1（读 @State 建依赖） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};
  @State private obs: number = 12; @State private face: number = 0;
  @State private items: number[] = [];
  @State private ask: number = 0; @State private answer: number = 0;
  @State private q: number = 1; @State private correct: number = 0; @State private chosen: number = -1;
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
  @State private over: boolean = false; @State private won: boolean = false; @State private msg: string = '';
  private startAt: number = 0; private delay: number = -1; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GPerspectiveTaking')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(5);
     this.reset(); }
  aboutToDisappear(): void { this.halt(); }
  private halt(): void {
    if (this.delay >= 0) { clearTimeout(this.delay); this.delay = -1; }
  }
  private reset(): void {
    this.halt(); this.q = 1; this.correct = 0; this.chosen = -1;
    this.over = false; this.won = false; this.done = false; this.startAt = Date.now();
    this.question();
    this.msg = TG(TG(TG('箭头是他面朝的方向，按他的视角来选')));
  }
  /** 随机摆人 + 3 件物品，再挑一个「恰好只有一件」的方位来问 */
  private question(): void {
    let ok: boolean = false; let guard: number = 0;
    let spot: number = 12; let way: number = 0; let cells: number[] = [];
    let ask: number = 2; let ans: number = 0;
    while (!ok && guard < 100) {
      guard = guard + 1;
      spot = Math.floor(Math.random() * this.diffTotal * this.diffTotal);
      way = Math.floor(Math.random() * 4);
      const free: number[] = [];
      for (let i = 0; i < this.diffTotal * this.diffTotal; i++) { if (i !== spot) { free.push(i); } }
      cells = [];
      for (let k = 0; k < 3; k++) {
        const j: number = Math.floor(Math.random() * free.length);
        cells.push(free[j]); free.splice(j, 1);
      }
      const types: number[] = []; const who: number[] = [-1, -1, -1, -1];
      for (let t = 0; t < 4; t++) {
        let cnt: number = 0;
        for (let k = 0; k < 3; k++) {
          if (rel(Math.floor(spot / this.diffTotal), spot % this.diffTotal, cells[k], way, t, this.diffTotal)) { cnt = cnt + 1; who[t] = k; }
        }
        if (cnt === 1) { types.push(t); }
      }
      if (types.length > 0) {
        ask = types[Math.floor(Math.random() * types.length)]; ans = who[ask]; ok = true;
      }
    }
    if (!ok) {
      // ★ 2026-11-28（第七批·低）：兜底原来是 5×5 的固定下标（22 在 4×4 上越界）。按本档棋盘取。
      const n: number = this.diffTotal;
      const c0: number = Math.min(n * n - 1, Math.floor(n * n / 2));
      spot = c0; way = 0;
      cells = [c0, Math.min(n * n - 1, c0 + 1), Math.min(n * n - 1, c0 + n)];
      ask = 2; ans = 0;
    }
    this.obs = spot; this.face = way; this.items = cells; this.ask = ask; this.answer = ans;
  }
  /** 提示：直接报答案（代打用的就是这个字段） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    return Hint.make([this.answer],
      TG2('答案是第 {0} 个', String(this.answer + 1)),
      TG2('The answer is option {0}', String(this.answer + 1)), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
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
    // ★ 关键：choose() 答完会等 1000ms 才 next()。
    //   如果这里每拍都重置 chosen 再作答，1 秒内会被调用 3 次
    //   ⇒ 每题多加几次 correct、排多个 next() ⇒ 题目被跳过、计数错乱。
    //   ⇒ 答过的这一轮什么都不做，只等 next()。
    if (this.chosen >= 0) {
      return true;
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 this.answer（答案）**：
    //   方位题有现成规则函数 rel()（观察者 + 朝向 + 方位）⇒ 对 3 件物品逐个判，
    //   落在被问方位里的那一件就是答案。
    const n: number = this.diffTotal;
    const or: number = Math.floor(this.obs / n);
    const oc: number = this.obs % n;
    for (let k = 0; k < this.items.length; k++) {
      if (rel(or, oc, this.items[k], this.face, this.ask, n)) {
        this.choose(k);
        return !this.over;
      }
    }
    return false;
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

  private choose(k: number): void {
    if (this.over || this.chosen >= 0) { return; }
    this.chosen = k;
    if (k === this.answer) { this.correct = this.correct + 1; this.pulse = 1.045; setTimeout(() => { this.pulse = 1; }, 110); }
    this.msg = k === this.answer ? TG("✅ 他看到的正是这一件") : TG("❌ 正确答案已标绿");
    this.halt();
    this.delay = setTimeout(() => { this.delay = -1; this.next(); }, 1000);
  }
  private next(): void {
    if (this.q >= TOTAL) { this.finish(); return; }
    this.q = this.q + 1; this.chosen = -1;
    this.question();
    this.msg = TG2("继续：第 {0} 题", String(this.q));
  }
  private finish(): void {
    if (this.done) { return; }
    this.done = true; this.halt();
    const solved: boolean = this.correct >= NEED;
    const raw: number = this.correct * 60 - (TOTAL - this.correct) * 20;
    this.over = true; this.won = solved;
    this.msg = solved ? TG('🎉 视角全对！') : TG2("本局答对 {0}/{1} 题",Digits(String(this.correct), this.langCode), String(TOTAL));
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish({
      gameId: 'perspective_taking', solved: solved, score: raw > 0 ? raw : 0,
      durationMs: Date.now() - this.startAt, levelReached: this.correct
    });
  }
  private mark(i: number): string {
    if (i === this.obs) { return FACING[this.face]; }
    const k: number = this.items.indexOf(i);
    return k < 0 ? '' : EMO[k];
  }
  private optBorder(k: number): string {
    if (this.chosen < 0) { return this.theme.line; }
    if (k === this.answer) { return Palette.emerald; }
    if (k === this.chosen) { return Palette.rose; }
    return this.theme.line;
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
      Text(TG4('第 {0}/{1} 题 · 答对 {2} · 需要 {3} 题', this.q, TOTAL, this.correct, NEED))
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%')
      Row({ space: Space.md }) {
        Column({ space: 2 }) {
          ForEach(this.rowIdx(), (r: number) => {
            Row({ space: 2 }) {
              ForEach(this.rowIdx(), (c: number) => { Stack() {
              Text(this.mark((r * this.diffTotal + c))).fontSize(FontSize.lg).scale({ x: this.pulse, y: this.pulse }).animation({ duration: Motion.fast, curve: Motion.snap() })
              }.layoutWeight(1).aspectRatio(1)
              .backgroundColor((r * this.diffTotal + c) === this.obs ? Palette.emerald : this.theme.surfaceAlt)
              .borderRadius(Radius.xs)
              .animation({ duration: Motion.fast, curve: Motion.snap() }) }, (c: number) => 'c' + c)
            }.width('100%')
          }, (r: number) => 'r' + r)
        }
        // ★ 2026-11-22（判据 3126）：**横屏**底部「重开」被切在屏沿（实测最低点底 1600）。
        //   根因：网格格子是 `layoutWeight(1).aspectRatio(1)`、宽由这列分配，
        //   而横屏这列吃满半个屏宽（≈426vp）⇒ 每格 ≈142 ⇒ 3 行 = 426 ≫ 可用 377。
        //   ⇒ 横屏给这列**固定宽度**（3 格 × ~83 = 250vp，每格 83vp 仍远大于 44vp 可点）；
        //     竖屏保持 `layoutWeight(1)` 逐字不变。
        .width(Bp.isShort() ? Math.min(Bp.width / 2, 250) : undefined)
        .layoutWeight(Bp.isShort() ? 0 : 1)
        Column({ space: Space.xs }) {
          Text(TG('他在哪')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          Text(TG2('面朝 {0}', FACING[this.face])).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
            .fontColor(Accent.textOn(this.theme.isDark, Palette.emerald))
          Text(TG2('{0}的是哪一件？', ASK[this.ask])).fontSize(FontSize.md).fontColor(this.theme.ink)
        }.layoutWeight(1).alignItems(HorizontalAlign.Start)
      }.width('100%').alignItems(VerticalAlign.Center).layoutWeight(1)
        // ★ 2026-11-18（判据 2901，同 GShadowPivot）：根列 height('100%')+Start、
        //   而这个 Row 没有高度 ⇒ 按内容撑高 ⇒ 网格底行被屏沿切。加 layoutWeight(1) 取剩余空间。
      Row({ space: Space.sm }) {
        ForEach(this.rowIdx(), (k: number) => { Column({ space: 2 }) {
        Text(EMO[(k)]).fontSize(FontSize.xxl)
        Text(LETTERS[(k)]).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        }.layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .borderWidth(2).borderColor(this.optBorder((k)))
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.choose((k)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L351'; })
        .onBlur(() => { if (this.tvFocus === 'L351') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L351'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.choose((k)); }); }) }, (k: number) => 'opt' + k)
      }.width('100%')
      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(this.over ? (this.won ? TG('再来一局 🎉') : TG('再试一次')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.won ? Palette.emerald : Palette.primary)).backgroundColor(this.won ? Palette.emerald : Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L360'; })
        .onBlur(() => { if (this.tvFocus === 'L360') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L360'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


}
