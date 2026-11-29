/**
 * 影子旋转 🔄（id: shadow_pivot）
 * 给出原形与光源转过的角度，从 4 张剪影里挑出「转过该角度」的那张影子。
 * 胜负：6 题答对 ≥4 ⇒ 通关；进度：题号 / 答对 / 光源角度。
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

const M: number = 5; const CELLS: number = M * M;
// ★★ 2026-10-13 修复：Difficulty 困难档 ×1.3 ⇒ 棋盘 7×7 = 49 格，
//   数组原来按 CELLS=25 开 ⇒【困难档必越界】✗
const MAX_N: number = 7; const MAX_CELLS: number = MAX_N * MAX_N; const ROUNDS: number = 6; const NEED: number = 4;
const ROWS: number[] = [0, 1, 2, 3, 4];
/** 每个图形 5 行 × 5 列；四个朝向互不相同，正好当四张剪影 */
const SHAPES: string[] = [
  '01100,01100,00100,00000,00000', '01000,11100,01000,00000,00000',
  '11000,01100,00100,00000,00000', '01110,00100,00100,00000,00000',
  '10000,11000,01100,00100,00000', '01100,00100,01100,00000,00000'
];

function parse(s: string): number[] {
  const flat: string = s.split(',').join(''); const out: number[] = [];
  for (let i = 0; i < flat.length; i++) { out.push(flat.charAt(i) === '1' ? 1 : 0); }
  return out;
}
/** 顺时针 90°：(r,c) → (c, M-1-r) */
// ★★ 2026-10-13 修复循环上界（困难档 ×1.3 ⇒ 棋盘更大，原来只转前 CELLS 格）
//   ⇒ 加 n 参数（= 实际边长），M/CELLS 全换成 n/n*n
function rot(a: number[], n: number): number[] {
  const out: number[] = new Array<number>(MAX_CELLS).fill(0);
  for (let i = 0; i < n * n; i++) { if (a[i] === 1) { out[(i % n) * n + (n - 1 - Math.floor(i / n))] = 1; } }
  return out;
}
/** 原形 + 90°/180°/270° 三个朝向 */
function ring4(b: number[], n: number): number[][] {
  const out: number[][] = [b];
  for (let i = 0; i < 3; i++) { out.push(rot(out[i], n)); }
  return out;
}

@Component
export struct GShadowPivot {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：原 M=5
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
  @State private diffTotal: number = GameDiff.sizeNow(5);
  onFinish: (r: GameResult) => void = () => {};
  @State base: number[] = []; @State angle: number = 90; @State opts: number[][] = [];
  @State answerAt: number = 0; @State asked: number = 0; @State hits: number = 0;
  @State picked: number = -1; @State over: boolean = false; @State won: boolean = false;
  @State note: string = '';
  private startAt: number = 0; private done: boolean = false; private nextTimer: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GShadowPivot')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(5);
     this.reset(); }
  aboutToDisappear(): void { this.stopTimer(); }
  private stopTimer(): void { if (this.nextTimer >= 0) { clearTimeout(this.nextTimer); this.nextTimer = -1; } }
  private reset(): void {
    this.stopTimer(); this.asked = 0; this.hits = 0; this.picked = -1;
    this.over = false; this.won = false; this.done = false; this.startAt = Date.now();
    const b: number[] = parse(SHAPES[0]); const ring: number[][] = ring4(b, this.diffTotal);
    this.base = b; this.opts = [ring[1], ring[2], ring[3], b]; this.answerAt = 3;
    this.note = TG('光源转多少度，影子就转多少度');
    this.newRound();
  }
  private newRound(): void {
    const b: number[] = parse(SHAPES[Math.floor(Math.random() * SHAPES.length)]);
    const k: number = 1 + Math.floor(Math.random() * 3);       // 影子转 k 个 90°
    const ring: number[][] = ring4(b, this.diffTotal);
    const want: number[] = ring[k];
    // 一正三误：另外三个朝向 + 正确朝向，再整体随机转一圈，正确项位置就随机了
    const list: number[][] = [want, ring[(k + 1) % 4], ring[(k + 2) % 4], ring[(k + 3) % 4]];
    const shift: number = Math.floor(Math.random() * 4);
    const opts: number[][] = [list[shift], list[(shift + 1) % 4], list[(shift + 2) % 4], list[(shift + 3) % 4]];
    let ans: number = 0;
    for (let i = 0; i < 4; i++) { if (opts[i] === want) { ans = i; } }
    this.base = b; this.angle = k * 90; this.opts = opts; this.answerAt = ans;
    this.picked = -1; this.note = TG2('光源顺时针转 {0}°，哪张是它的影子？', (k * 90));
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
    if (i === this.answerAt) { this.hits++; this.note = TG('✅ 影子就是它'); }
    else { this.note = TG('❌ 不是这张，绿框才是对的'); }
    this.stopTimer();
    this.nextTimer = setTimeout(() => {
      this.nextTimer = -1;
      if (this.asked >= ROUNDS) { this.finish(this.hits >= NEED); return; }
      this.newRound();
    }, 900);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true; this.over = true; this.won = solved; this.stopTimer();
    const res: GameResult = { gameId: 'shadow_pivot', solved: solved, score: this.hits * 15, durationMs: Date.now() - this.startAt, levelReached: this.hits };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(res);
  }
  /** mode < 0 ⇒ 原形整块同色；mode ≥ 0 ⇒ 第 mode 张剪影 */
  private cellColor(cells: number[], mode: number, i: number): string {
    if (cells.length <= i || cells[i] !== 1) { return this.theme.surfaceAlt; }
    if (mode < 0) { return Palette.rose; }
    return this.picked >= 0 && mode === this.answerAt ? Palette.emerald : (this.theme.isDark ? '#E2E8F0' : '#334155');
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
      Text(TG2("题号 {0}/{1}", Math.min(this.asked + 1, ROUNDS), ROUNDS))
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%')
      Row({ space: Space.md }) {
        Column({ space: 2 }) {
          Text(TG('原形')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          Column() { Column({ space: 2 }) {
          ForEach(ROWS, (r: number) => {
          Row({ space: 2 }) {
          ForEach(ROWS, (c: number) => {
          Stack().layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
          .backgroundColor(this.cellColor((this.base), (-1), r * this.diffTotal + c))
          }, (c: number) => 'gc' + c)
          }.width('100%')
          }, (r: number) => 'gr' + r)
          }.width('100%') }.width(104)
        }.layoutWeight(1)
        Column({ space: 2 }) {
          Text(TG('光线')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          Text('🔄').accessibilityLevel('no').fontSize(FontSize.xxl).rotate({ angle: this.angle }).animation({ duration: Motion.base, curve: Motion.snap() })
          Text(TG2('顺时针 {0}°', this.angle)).fontSize(FontSize.xs).fontColor(Palette.rose)
        }.layoutWeight(1)
      }.width('100%').layoutWeight(1)
        // ★ 2026-11-18（判据 2900）：根列是 height('100%')+FlexAlign.Start、
        //   而这个 Row 只有 width 没有高度 ⇒ 按内容撑高 ⇒ 面板底行溢出。
        //   加 layoutWeight(1) 让它取「剩余空间」。
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Column() { Column({ space: 2 }) {
        ForEach(ROWS, (r: number) => {
        Row({ space: 2 }) {
        ForEach(ROWS, (c: number) => {
        Stack().layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
        .backgroundColor(this.cellColor((this.opts[(0)]), ((0)), r * this.diffTotal + c))
        }, (c: number) => 'gc' + c)
        }.width('100%')
        }, (r: number) => 'gr' + r)
        }.width('100%') }.width(Bp.isShort()
            // ★ 2026-11-19（判据 3061）：**横屏只显示 2 块面板，第二排整排在屏外**（截图为证）——
            //   这是功能性损坏（4 块里只够得着 2 块），和 `Simon Command`/`Simon Says` 同类。
            //   `blk` 显示 `72px` 是**饱和**（3 块 × 24 封顶），真实溢出远大于此。
            //   可用高：面板顶 `680px` → 阈值 `1576px` = `896px`；两排 + 间距 ⇒ 每块 `~430px`。
            //   当前方块 `696px` ⇒ 比例 `430/696 = 0.618` ⇒ `72% × 0.618 = 45%`。
            // ★ 2026-11-22（判据 3126）：横屏底部提问「光源顺时针转 180°，哪张是它的影子？」被切在屏沿
            //   （实测最低点底 1600、只露 15px）。`32%` 是 11-19 按「两排各 ~143vp」定的，
            //   实测仍差约 30vp ⇒ 收一档到 `28%`（每块省 15vp、两排共 30vp）。竖屏逐字不变。
            ? '28%'
            : Math.max(100, Bp.height - 643))
        // ★ 2026-11-19（判据 3048/3053/3055）：**限「分配宽度的容器」，不是限 `Stack`** ——
        //   格子是 `layoutWeight(1).aspectRatio(1)`，宽由这个容器分配；前 5 次改 `Stack` 全被忽略。
        //   竖屏 `832−643=189vp` ⇒ 格子 `232→189vp` ⇒ 两行省 `43vp×2=258px` ≈ 缺口 260px；横屏仍 `72%`。
        }.layoutWeight(1).alignItems(HorizontalAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .borderWidth(this.picked >= 0 || this.over ? 3 : 1)
        .borderColor(this.picked >= 0 || this.over
        ? ((0) === this.answerAt ? Palette.emerald : Palette.rose) : this.theme.line)
        .shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((0)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L319'; })
        .onBlur(() => { if (this.tvFocus === 'L319') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L319'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((0)); }); })
        Column({ space: 2 }) {
        Column() { Column({ space: 2 }) {
        ForEach(ROWS, (r: number) => {
        Row({ space: 2 }) {
        ForEach(ROWS, (c: number) => {
        Stack().layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
        .backgroundColor(this.cellColor((this.opts[(1)]), ((1)), r * this.diffTotal + c))
        }, (c: number) => 'gc' + c)
        }.width('100%')
        }, (r: number) => 'gr' + r)
        }.width('100%') }.width(Bp.isShort()
            // ★ 2026-11-19（判据 3061）：**横屏只显示 2 块面板，第二排整排在屏外**（截图为证）——
            //   这是功能性损坏（4 块里只够得着 2 块），和 `Simon Command`/`Simon Says` 同类。
            //   `blk` 显示 `72px` 是**饱和**（3 块 × 24 封顶），真实溢出远大于此。
            //   可用高：面板顶 `680px` → 阈值 `1576px` = `896px`；两排 + 间距 ⇒ 每块 `~430px`。
            //   当前方块 `696px` ⇒ 比例 `430/696 = 0.618` ⇒ `72% × 0.618 = 45%`。
            // ★ 2026-11-22（判据 3126）：横屏底部提问「光源顺时针转 180°，哪张是它的影子？」被切在屏沿
            //   （实测最低点底 1600、只露 15px）。`32%` 是 11-19 按「两排各 ~143vp」定的，
            //   实测仍差约 30vp ⇒ 收一档到 `28%`（每块省 15vp、两排共 30vp）。竖屏逐字不变。
            ? '28%'
            : Math.max(100, Bp.height - 643))
        // ★ 2026-11-19（判据 3048/3053/3055）：**限「分配宽度的容器」，不是限 `Stack`** ——
        //   格子是 `layoutWeight(1).aspectRatio(1)`，宽由这个容器分配；前 5 次改 `Stack` 全被忽略。
        //   竖屏 `832−643=189vp` ⇒ 格子 `232→189vp` ⇒ 两行省 `43vp×2=258px` ≈ 缺口 260px；横屏仍 `72%`。
        }.layoutWeight(1).alignItems(HorizontalAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .borderWidth(this.picked >= 0 || this.over ? 3 : 1)
        .borderColor(this.picked >= 0 || this.over
        ? ((1) === this.answerAt ? Palette.emerald : Palette.rose) : this.theme.line)
        .shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((1)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L340'; })
        .onBlur(() => { if (this.tvFocus === 'L340') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L340'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((1)); }); })
      }.width('100%')
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Column() { Column({ space: 2 }) {
        ForEach(ROWS, (r: number) => {
        Row({ space: 2 }) {
        ForEach(ROWS, (c: number) => {
        Stack().layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
        .backgroundColor(this.cellColor((this.opts[(2)]), ((2)), r * this.diffTotal + c))
        }, (c: number) => 'gc' + c)
        }.width('100%')
        }, (r: number) => 'gr' + r)
        }.width('100%') }.width(Bp.isShort()
            // ★ 2026-11-19（判据 3061）：**横屏只显示 2 块面板，第二排整排在屏外**（截图为证）——
            //   这是功能性损坏（4 块里只够得着 2 块），和 `Simon Command`/`Simon Says` 同类。
            //   `blk` 显示 `72px` 是**饱和**（3 块 × 24 封顶），真实溢出远大于此。
            //   可用高：面板顶 `680px` → 阈值 `1576px` = `896px`；两排 + 间距 ⇒ 每块 `~430px`。
            //   当前方块 `696px` ⇒ 比例 `430/696 = 0.618` ⇒ `72% × 0.618 = 45%`。
            // ★ 2026-11-22（判据 3126）：横屏底部提问「光源顺时针转 180°，哪张是它的影子？」被切在屏沿
            //   （实测最低点底 1600、只露 15px）。`32%` 是 11-19 按「两排各 ~143vp」定的，
            //   实测仍差约 30vp ⇒ 收一档到 `28%`（每块省 15vp、两排共 30vp）。竖屏逐字不变。
            ? '28%'
            : Math.max(100, Bp.height - 643))
        // ★ 2026-11-19（判据 3048/3053/3055）：**限「分配宽度的容器」，不是限 `Stack`** ——
        //   格子是 `layoutWeight(1).aspectRatio(1)`，宽由这个容器分配；前 5 次改 `Stack` 全被忽略。
        //   竖屏 `832−643=189vp` ⇒ 格子 `232→189vp` ⇒ 两行省 `43vp×2=258px` ≈ 缺口 260px；横屏仍 `72%`。
        }.layoutWeight(1).alignItems(HorizontalAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .borderWidth(this.picked >= 0 || this.over ? 3 : 1)
        .borderColor(this.picked >= 0 || this.over
        ? ((2) === this.answerAt ? Palette.emerald : Palette.rose) : this.theme.line)
        .shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((2)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L363'; })
        .onBlur(() => { if (this.tvFocus === 'L363') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L363'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((2)); }); })
        Column({ space: 2 }) {
        Column() { Column({ space: 2 }) {
        ForEach(ROWS, (r: number) => {
        Row({ space: 2 }) {
        ForEach(ROWS, (c: number) => {
        Stack().layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
        .backgroundColor(this.cellColor((this.opts[(3)]), ((3)), r * this.diffTotal + c))
        }, (c: number) => 'gc' + c)
        }.width('100%')
        }, (r: number) => 'gr' + r)
        }.width('100%') }.width(Bp.isShort()
            // ★ 2026-11-19（判据 3061）：**横屏只显示 2 块面板，第二排整排在屏外**（截图为证）——
            //   这是功能性损坏（4 块里只够得着 2 块），和 `Simon Command`/`Simon Says` 同类。
            //   `blk` 显示 `72px` 是**饱和**（3 块 × 24 封顶），真实溢出远大于此。
            //   可用高：面板顶 `680px` → 阈值 `1576px` = `896px`；两排 + 间距 ⇒ 每块 `~430px`。
            //   当前方块 `696px` ⇒ 比例 `430/696 = 0.618` ⇒ `72% × 0.618 = 45%`。
            // ★ 2026-11-22（判据 3126）：横屏底部提问「光源顺时针转 180°，哪张是它的影子？」被切在屏沿
            //   （实测最低点底 1600、只露 15px）。`32%` 是 11-19 按「两排各 ~143vp」定的，
            //   实测仍差约 30vp ⇒ 收一档到 `28%`（每块省 15vp、两排共 30vp）。竖屏逐字不变。
            ? '28%'
            : Math.max(100, Bp.height - 643))
        // ★ 2026-11-19（判据 3048/3053/3055）：**限「分配宽度的容器」，不是限 `Stack`** ——
        //   格子是 `layoutWeight(1).aspectRatio(1)`，宽由这个容器分配；前 5 次改 `Stack` 全被忽略。
        //   竖屏 `832−643=189vp` ⇒ 格子 `232→189vp` ⇒ 两行省 `43vp×2=258px` ≈ 缺口 260px；横屏仍 `72%`。
        }.layoutWeight(1).alignItems(HorizontalAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .borderWidth(this.picked >= 0 || this.over ? 3 : 1)
        .borderColor(this.picked >= 0 || this.over
        ? ((3) === this.answerAt ? Palette.emerald : Palette.rose) : this.theme.line)
        .shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((3)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L384'; })
        .onBlur(() => { if (this.tvFocus === 'L384') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L384'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((3)); }); })
      }.width('100%')
      Text(this.note).fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft)
      Button(this.over ? (this.won ? TG('再来一局 🎉') : TG('再试一次')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.won ? Palette.emerald : Palette.primary)).backgroundColor(this.won ? Palette.emerald : Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L394'; })
        .onBlur(() => { if (this.tvFocus === 'L394') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L394'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }



}
