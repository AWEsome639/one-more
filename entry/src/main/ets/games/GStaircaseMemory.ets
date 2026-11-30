/**
 * 阶梯记忆 —— 六级台阶逐级点亮成一段升序路线，暗下后照着顺序点回来
 * 胜负：4 关从 3 级加到 6 级，全过通关，错一级即失败
 */
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const STEPS: number = 6;
const LEVELS: number = 4;
const STEP_MS: number = 620;

@Component
export struct GStaircaseMemory {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：LEVELS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(LEVELS);
  @State private pulse: number = 1;   // ★ 2026-10-16 得分跳动
  onFinish: (r: GameResult) => void = () => {};

  @State private order: number[] = [];   // 本关要走的台阶
  @State private cursor: number = 0;      // 演示到第几级（-1 = 演示结束 / 0 = 还没开始）
  /** ★ 本关要复述的级数（= 界面上写着的 n），代打只用它，不读答案数组 */
  @State private spanCount: number = 0;
  @State private cur: number = 0;         // 轮到玩家点第几级
  @State private level: number = 1;
  @State private phase: number = 0;       // 0 演示 1 作答 2 判错
  @State private score: number = 0;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private won: boolean = false;
  private startAt: number = 0;
  private flashId: number = -1;
  private stepTo: number = -1;
  private wrongTo: number = -1;
  private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★★★ 2026-11-08（退出恢复最小版）：从上次玩到的那一关接着玩（level 1 基）
    // ★ 每进程只恢复一次：`再来一局` 会重建组件、`aboutToAppear` 会再跑 —— 不设闸门就会破坏「再来一局 = 从头」
    const lastLv: number = ProgressStore.shouldRestoreNow('staircase_memory') ? ProgressStore.lastLevel('staircase_memory') : 0;
    if (lastLv > 1 && lastLv < this.diffTotal) {
      this.level = lastLv;
      this.newLevel();
    }
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GStaircaseMemory')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(LEVELS);
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }

  private clearAll(): void {
    if (this.flashId >= 0) { clearInterval(this.flashId); this.flashId = -1; }
    if (this.stepTo >= 0) { clearTimeout(this.stepTo); this.stepTo = -1; }
    if (this.wrongTo >= 0) { clearTimeout(this.wrongTo); this.wrongTo = -1; }
  }

  /** ★ 2026-11-28（第六批）：阶数 = 2+关数（3..7），渲染原来恒 6 行 ⇒ 简单多幻影阶、困难第 7 阶点不到。 */
  private stepRows(): number[] {
    const a: number[] = [];
    for (let i = 0; i < 2 + this.level; i++) { a.push(i); }
    return a;
  }

  private reset(): void {
    this.clearAll();
    this.order = []; this.cursor = 0; this.cur = 0; this.level = 1; this.phase = 0; this.score = 0;
    this.over = false; this.won = false; this.done = false;
    this.startAt = Date.now();
    this.newLevel();
  }

  /** 本关台阶数 = 2 + 关数；从底级往上一级一级亮 */
  private newLevel(): void {
    const n: number = 2 + this.level;
    const pick: number[] = [];
    for (let i = 0; i < n; i++) { pick.push(i); }
    this.order = pick;
    this.spanCount = n;      // ★ 级数 = 界面上写着的「看它亮 {n} 级」⇒ AI 用这个就够，不必读答案数组
    this.cur = 0;
    this.cursor = 0;
    this.phase = 0;
    this.msg = TG2('第 {0}/{1} 关 · 看它亮 {2} 级', String(this.level), String(this.diffTotal), String(n));
    this.flashId = setInterval(() => {
      if (this.cursor >= this.order.length - 1) {
        if (this.flashId >= 0) { clearInterval(this.flashId); this.flashId = -1; }
        this.phase = 1;
        this.cursor = -1;
        this.msg = TG(TG(TG('照着顺序点回来（从最低一级起）')));
        return;
      }
      this.cursor = this.cursor + 1;
    }, STEP_MS);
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

  /**
   * ★★★ 2026-11-08 代打「不抄答案」：原来读 `this.order[this.cur]`（答案数组）。
   *   这款的玩法固定是「从最低一级起，一层一层往上」（`newLevel()` 里 order 恒为 [0..n-1]），
   *   玩家照着亮过的顺序点就是 0、1、2… ⇒ AI 按**规则**点第 `cur` 级即可，不必读答案。
   */
  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    if (this.phase !== 1 || this.cur >= this.spanCount) {
      return true;
    }
    this.tap(this.cur);
    return !this.over;
  }

  // 答案就在 this.order[this.cur]（tap(i) 比的就是 order[cur] !== i）
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.phase !== 1 || this.cur >= this.order.length) {
      return Hint.none('none');
    }
    const step: number = this.order[this.cur];
    return Hint.make([step],
      TG4('第 {0} 个点第 {1} 阶（本关共 {2} 阶）', this.cur + 1, step + 1, this.order.length, ''),
      'Tap step ' + String(step + 1) + ' (number ' + String(this.cur + 1) + ' of ' + String(this.order.length) + ')', t0);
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
    if (this.over || this.phase !== 1) { return; }
    if (this.order[this.cur] !== i) {
      this.phase = 2;
      this.msg = TG2('❌ 错在第 {0} 级', String(this.cur + 1));
      this.wrongTo = setTimeout(() => { this.wrongTo = -1; this.stop(false); }, 900);
      return;
    }
    this.cur = this.cur + 1;
    if (this.cur < this.order.length) {
      this.msg = TG2('还差 {0} 级', String(this.order.length - this.cur));
      return;
    }
    this.score = this.score + this.order.length * 60;
    if (this.level >= this.diffTotal) { this.stop(true); return; }
    this.phase = 3;
    this.msg = TG2('✅ 第 {0} 关走通，下一关更陡', String(this.level));
    this.stepTo = setTimeout(() => {
      this.stepTo = -1;
      this.level = this.level + 1; this.pulse = 1.045; setTimeout(() => { this.pulse = 1; }, 110);
      // ★ 2026-11-08（退出恢复最小版）：记下当前关卡（1 基；打满就清零）
      ProgressStore.saveLastWhere('staircase_memory', this.level < this.diffTotal ? this.level : 0,
        String(GameDiff.of('staircase_memory')));
      this.newLevel();
    }, 800);
  }

  private stop(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    this.clearAll();
    this.over = true; this.won = solved;
    this.msg = (solved ? TG('🎉 通关 ') : TG('💤 失败 ')) +TG2("走到第 {0} 关 · 得分 {1}",Digits(String(this.level), this.langCode),Digits(String(this.score), this.langCode));
    const res: GameResult = {
      gameId: 'staircase_memory', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.level
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(res);
  }

  /** 演示阶段：亮到第 cursor 级之前都算走过；作答阶段显示台阶号 */
  private lit(i: number): boolean {
    return this.phase === 0 && i < this.cursor;
  }

  private face(i: number): string {
    if (this.phase === 2 && i === this.order[this.cur]) { return '❌'; }
    return this.lit(i) ? '✔' : String(i + 1);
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
      Row() {
        Text(TG2('关卡 {0}/{1}',Digits(String(this.level), this.langCode),Digits(String(this.diffTotal), this.langCode))).fontSize(FontSize.sm).fontColor(this.theme.ink).scale({ x: this.pulse, y: this.pulse }).animation({ duration: Motion.fast, curve: Motion.snap() })
        Text(TG2('级数 {0}', String(this.order.length))).fontSize(FontSize.sm).fontColor(Palette.berry)
        Text(TG2("得分 {0}",Digits(String(this.score), this.langCode))).fontSize(FontSize.sm).fontColor(this.theme.ink)
      }
      .width('100%').padding(Space.sm).backgroundColor(this.theme.surface)
      .borderRadius(Radius.md).shadow(Shadow.card).justifyContent(FlexAlign.SpaceBetween)
      Column({ space: Space.xs }) {
        ForEach(this.stepRows(), (i: number) => {
          this.stepRow(i)
        }, (i: number) => 's' + i)
      }
      .width('100%').padding(Space.sm)
      .backgroundColor(this.theme.isDark ? '#141414' : '#E2E8F0').borderRadius(Radius.lg)
      Text(this.msg)
        .fontSize(FontSize.sm).fontColor(this.phase === 2 ? Palette.rose : this.theme.inkSoft)
        .width('100%').textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(this.over ? TG('再来一局') : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.berry))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.berry)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L319'; })
        .onBlur(() => { if (this.tvFocus === 'L319') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L319'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

  /** 台阶越高越窄 —— 形状本身就在提示"只能往上走" */
  @Builder
  stepRow(i: number) {
    Row() {
      Blank()
      Text(this.face(i))
        .fontSize(FontSize.md).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
        .fontColor(this.lit(i) ? Accent.inkOn(this.lit(i) ? Palette.berry : this.theme.surface) : this.theme.ink)
        .width(48 + (STEPS - i) * 26).height(Cell.of(34))
        .backgroundColor(this.lit(i) ? Palette.berry : this.theme.surface)
        .borderRadius(Radius.sm)
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.tap(i); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L343'; })
        .onBlur(() => { if (this.tvFocus === 'L343') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L343', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap(i); }); })
    }.width('100%')
  }
}
