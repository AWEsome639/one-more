/**
 * 方向回忆 📐 —— 一串箭头依次闪出，然后凭记忆按原顺序点回来
 * 共 5 关，长度 3→7；点错即本关失败、自动进下一关（回放不扣分）
 * 胜负：5 关过 ≥3 关通关　进度：关号 / 长度 / 得分
 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';

const ROUNDS: number[] = [3, 4, 5, 6, 7];
const PASS: number = 3;
const FLASH_MS: number = 600;
const GAP_MS: number = 220;
const ARROW: string[] = ['↑', '→', '↓', '←'];

@Component
export struct GDirectionsRecall {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：PASS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(PASS);
  onFinish: (r: GameResult) => void = () => {};

  @State private seq: number[] = [];
  /** ★ 2026-11-08 代打的记忆副本（演完后抄下） */
  private aiMem: number[] = [];
  @State private input: number[] = [];
  @State private flash: number = -1;
  @State private round: number = 0;
  @State private phase: string = 'show';      // show | input | done
  @State private wins: number = 0;
  @State private score: number = 0;
  @State private note: string = '';
  private startAt: number = 0;
  private over: boolean = false;
  private timers: number[] = [];

  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GDirectionsRecall')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(PASS);
     this.reset(); }

  private clearTimers(): void {
    for (let i = 0; i < this.timers.length; i++) { clearTimeout(this.timers[i]); }
    this.timers = [];
  }

  private reset(): void {
    this.clearTimers();
    this.round = 0; this.wins = 0; this.score = 0; this.note = '';
    this.startAt = Date.now();
    this.over = false;
    this.show(0);
  }

  /** 依次闪出本关序列 */
  private show(idx: number): void {
    const len: number = ROUNDS[idx];
    const seq: number[] = [];
    for (let i = 0; i < len; i++) { seq.push(Math.floor(Math.random() * 4)); }
    this.seq = seq; this.input = []; this.flash = -1;
    this.phase = 'show';
    this.note = TG2('看好了 —— {0} 个箭头', len);
    for (let i = 0; i < len; i++) {
      this.timers.push(setTimeout(() => { this.flash = seq[i]; }, GAP_MS + i * FLASH_MS));
      this.timers.push(setTimeout(() => { this.flash = -1; }, GAP_MS + i * FLASH_MS + FLASH_MS - 120));
    }
    this.timers.push(setTimeout(() => {
      this.phase = 'input';
      // ★ 2026-11-08（ai-fixer-a）代打「记住」刚演完的方向序列
      this.aiMem = this.seq.slice();
      this.note = TG(TG(TG('轮到你了 —— 按原顺序点回来')));
    }, GAP_MS + len * FLASH_MS));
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
    if (this.phase !== 'input') {
      return true;
    }
    // ★ 2026-11-08 只读自己的记忆副本；没记到就停手
    if (this.aiMem.length === 0) {
      return false;
    }
    this.tap(this.aiMem[this.input.length]);
    return true;
  }

  /** 提示：按闪出的顺序报出这一步该点的箭头 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.phase !== 'input') { return Hint.none('none'); }
    if (this.input.length >= this.seq.length) { return Hint.none('none'); }
    const d: number = this.seq[this.input.length];
    return Hint.make([],
      TG2('这一步按 {0}（第 {1} 个）', ARROW[d], String(this.input.length + 1)),
      'Next arrow: ' + ARROW[d], t0);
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

  private tap(d: number): void {
    const ph: string = this.phase;
    if (ph !== 'input') { return; }
    const seq: number[] = this.seq;
    const at: number = this.input.length;
    if (seq[at] !== d) {
      this.note = TG2('第 {0} 步点错了 ❌', String(at + 1));
      this.nextRound();
      return;
    }
    const grown: number[] = this.input.slice();
    grown.push(d);
    this.input = grown;
    if (grown.length === seq.length) {
      this.wins++; this.score += seq.length * 60;
      this.note = TG(TG(TG('整串对了 ✅')));
      this.nextRound();
    }
  }

  private nextRound(): void {
    if (this.over) {
      return;
    }
    this.phase = 'done';
    if (this.round + 1 >= ROUNDS.length) {
      this.over = true;
      LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
      this.onFinish({
        gameId: 'directions_recall', solved: this.wins >= this.diffTotal,
        score: this.score, durationMs: Date.now() - this.startAt, levelReached: this.wins
      });
      return;
    }
    this.round++;
    this.timers.push(setTimeout(() => { this.show(this.round); }, 900));
  }

  aboutToDisappear(): void { this.clearTimers(); }

  /** show 阶段第 i 格是不是正在闪；input 阶段显示已按的箭头 */
  @Builder
  slot(i: number) {
    Stack() {
      Text(this.flash === i ? ARROW[this.seq[i]] : (i < this.input.length ? ARROW[this.input[i]] : ''))
        .fontSize(FontSize.xl).fontWeight(FontWeight.Bold).fontColor(Accent.inkOn(this.flash === i ? Palette.rose : (i < this.input.length ? Palette.sky : this.theme.surfaceAlt)))
    }
    .layoutWeight(1).height(Cell.of(52))
    .backgroundColor(this.flash === i ? Palette.rose : (i < this.input.length ? Palette.sky : this.theme.surfaceAlt))
    .borderRadius(Radius.sm)
    .animation({ duration: Motion.fast, curve: Motion.snap() })
  }

  @Builder
  dirBtn(d: number) {
    Text(ARROW[d])
      .fontSize(FontSize.xxl).fontColor(this.theme.ink).textAlign(TextAlign.Center)
      .layoutWeight(1).height(Cell.of(64))
      .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L281'; })
      .onBlur(() => { if (this.tvFocus === 'L281') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L281'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap(d); }); })
      .onClick(() => { Haptics.tick(); this.tap(d); })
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
            Row({ space: Space.md }) {
        Text(TG2("第 {0}/{1}", Math.min(this.round + 1, ROUNDS.length), ROUNDS.length)).fontSize(FontSize.md).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG2('长度 {0}', String(this.seq.length > 0 ? this.seq.length : ROUNDS[0]))).fontSize(FontSize.md).fontColor(Accent.textOn(this.theme.isDark, Palette.sky)).layoutWeight(1)
        Text(TG2('得分 {0}', String(this.score))).fontSize(FontSize.md).fontColor(this.theme.inkSoft).layoutWeight(1)
      }.width('100%')

      Text('📐 ' + this.note).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%')

      Row({ space: Space.xs }) {
        ForEach(this.seq, (v: number, i: number) => {
          this.slot(i)
        }, (v: number, i: number) => 's' + i)
      }.width('100%').height(Cell.of(56))

      Text(this.phase === 'input' ? TG2('已按 {0}/{1}', this.input.length, this.seq.length) : ' ')
        .fontSize(FontSize.xs).fontColor(this.theme.inkFaint).width('100%')

      Column({ space: Space.sm }) {
        Row({ space: Space.sm }) {
          this.dirBtn(0)
          this.dirBtn(1)
        }.width('100%')
        Row({ space: Space.sm }) {
          this.dirBtn(3)
          this.dirBtn(2)
        }.width('100%')
      }.width('100%')

      
      Button(this.phase === 'done' ? TG('下一关…') : TG('重开'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .height(Cell.tap(44)).fontSize(FontSize.md).fontColor(Palette.primaryInk)
        .backgroundColor(Palette.primary).borderRadius(Radius.md).width('100%')
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L332'; })
        .onBlur(() => { if (this.tvFocus === 'L332') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L332'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => { Haptics.tap(); this.reset(); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }
}
