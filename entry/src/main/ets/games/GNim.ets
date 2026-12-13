/**
 * 尼姆博弈（反着玩）—— 拿走最后一颗就输 🎲
 *
 * 规则：三堆石子（3 / 5 / 7）。轮流从任意一堆拿走任意多颗，
 *      谁拿走最后一颗谁就输。点第 k 颗石子 = 从这一堆拿走 k 颗。
 * 胜负：让 AI 拿走最后一颗 = 通关；自己拿了最后一颗 = 失败
 */

import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { LanMatch } from '../core/LanMatch';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

@Component
export struct GNim {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  /** 按难度给出初始堆 */
  private static startPiles(): number[] {
    const d: number = GameDiff.now();
    if (d === 0) { return [2, 3, 4]; }
    if (d === 2) { return [4, 7, 10]; }
    return [3, 5, 7];
  }
  onFinish: (r: GameResult) => void = () => {};

  // ★ 难度作用到玩法：每堆的豆子数（简单 [2,3,4] / 普通 [3,5,7] / 困难 [4,7,10]）
  /** 代打计时器（-1 = 未运行）。必须 @State */
  /** ★ 第 1161 轮：焦点框自绘用的当前聚焦元素 id
   *   （`.focusBox()` 从不渲染 ⇒ 改用 `.outline()` 自己画）*/
  @State private tvFocus: string = '';
  /** 复盘面板（联机） */
  @State private replayOn: boolean = false;
  @State private autoId: number = -1;
  /** 演示动画（项目 C）：-1 = 未运行 */
  @State private demoId: number = -1;
  @State private demoLeft: number = 0;
  // ★ 2026-11-01 演示三拍（共用组件 DemoBar 承载展示）
  @State private demoMsg: string = '';
  @State private demoPhase: number = 0;
  @State private demoRound: number = 0;
  private demoHintText: string = '';   // 演示第 1 轮算出的提示，后续复用
  @State private piles: number[] = GNim.startPiles();
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  @State private turn: number = 0;      // 0 = 你，1 = AI
  @State private moves: number = 0;
  @State private over: boolean = false;
  /** ★ 2026-11-08 重入闩锁（结算函数可能被多路径调用；over 由调用方先置，不能当守卫） */
  private settled: boolean = false;
  @State private won: boolean = false;
  @State private msg: string = TG('点某堆的第 k 颗石子 = 从这堆拿走 k 颗');

  private aiTimer: number = -1;
  private aiWhy: number = 2;
  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    // ★ 联机对局：对方走 AI 那一方 —— 收到「堆:颗数」就当成 AI 的那一步应用
    LanMatch.setHandler((d: string) => {
      const p: string[] = d.split(':');
      if (p.length < 2) {
        return;
      }
      const i: number = Number.parseInt(p[0], 10);
      const t: number = Number.parseInt(p[1], 10);
      if (isNaN(i) || isNaN(t) || this.over || t > this.piles[i]) {
        return;
      }
      const n: number[] = this.piles.slice();
      n[i] = n[i] - t;
      this.piles = n;
      this.moves = this.moves + 1;
      this.turn = 0;
      if (this.total(n) === 0) {
        this.over = true;
        this.won = true;          // 对手拿了最后一颗 ⇒ 我赢
        this.msg = TG('对手拿走了最后一颗…这局你赢了');
        this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
        return;
      }
      this.msg = TG('轮到你拿');
    });
    this.reset();
    this.runWhyTest();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (!LanMatch.isActive() && Hint.demoOnce('GNim')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  aboutToDisappear(): void {
    this.clearAi();
  }

  onRestart(): void {
    this.piles = GNim.startPiles();
    this.reset();
  }

  private clearAi(): void {
    if (this.aiTimer !== -1) {
      clearTimeout(this.aiTimer);
      this.aiTimer = -1;
    }
  }

  private reset(): void {
    this.clearAi();
    // ★ 2026-11-27（规则审计第二批）：原来无条件写死 [3,5,7]，startPiles() 的难度初始堆
    //   在每局开始时立刻被覆盖 ⇒ 三档实际都是 3/5/7。
    this.piles = GNim.startPiles();
    this.turn = 0;
    this.moves = 0;
    this.over = false;
    this.settled = false;
    this.won = false;
    this.msg = TG('点某堆的第 k 颗石子 = 从这堆拿走 k 颗');
    this.startAt = Date.now();
  }

  private total(p: number[]): number {
    let s: number = 0;
    for (let i = 0; i < p.length; i++) {
      s += p[i];
    }
    return s;
  }

  private stones(n: number): string {
    let s: string = '';
    for (let i = 0; i < n; i++) {
      s += '●';
    }
    return s;
  }

  /** 反尼姆：把「留给对手的局面」判成必败局 */
  private losingFor(h: number[]): boolean {
    let big: number = 0;
    let ones: number = 0;
    let x: number = 0;
    for (let i = 0; i < h.length; i++) {
      if (h[i] > 1) {
        big++;
      }
      if (h[i] === 1) {
        ones++;
      }
      x = x ^ h[i];
    }
    if (big === 0) {
      return ones % 2 === 1;
    }
    return x === 0;
  }

  /** 暴力找一步最优：拿完后对手必败 */
  /** 一步的「为什么」：把你逼进必败位 / 只能拖一手（纯函数） */
  private whyNim(code: number): string {
    if (code === 1) { return TG('把你逼进必败位'); }
    return TG('只能拖一手');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyNim(1) === TG('把你逼进必败位');
    const b: boolean = this.whyNim(2) === TG('只能拖一手');
    console.info('NIMWHYTEST self=' + ((a && b) ? 'PASS' : 'FAIL'));
  }

  private aiPick(): number[] {
    for (let i = 0; i < this.piles.length; i++) {
      for (let t = 1; t <= this.piles[i]; t++) {
        const n: number[] = this.piles.slice();
        n[i] = n[i] - t;
        if (this.total(n) === 0) {
          continue;   // 拿最后一颗 = 自己输
        }
        if (this.losingFor(n)) {
          this.aiWhy = 1;
          const out: number[] = [i, t];
          return out;
        }
      }
    }
    let big: number = 0;
    for (let i = 0; i < this.piles.length; i++) {
      if (this.piles[i] > this.piles[big]) {
        big = i;
      }
    }
    this.aiWhy = 2;
    const out2: number[] = [big, 1];
    return out2;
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
    if (this.turn !== 0) {
      return true;
    }
    const mv: number[] = this.aiPick();
    if (mv.length < 2) {
      return false;
    }
    this.take(mv[0], mv[1]);
    return !this.over;
  }

  /** 提示：反尼姆的最优一步（走完把必败局留给对手） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.turn !== 0) {
      return Hint.none(TG('等对手拿完再提示'));
    }
    const mv: number[] = this.aiPick();
    if (mv.length < 2) {
      return Hint.none('none');
    }
    const i: number = mv[0];
    const t: number = mv[1];
    return Hint.make([i],
      TG2('从第 {0} 堆拿走 {1} 颗（这堆还剩 {2} 颗）', String(i + 1), String(t), String(this.piles[i] - t)),
      TG2('Take {1} from pile {0} ({2} left)', String(i + 1), String(t), String(this.piles[i] - t)), t0);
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

  private take(i: number, t: number): void {
    if (this.over || this.turn !== 0 || t > this.piles[i]) {
      return;
    }
    // ★ 联机时：不是我的回合就不接受操作
    if (LanMatch.isActive() && !LanMatch.myTurn()) {
      this.msg = TG('等对手拿…');
      return;
    }
    const n: number[] = this.piles.slice();
    n[i] = n[i] - t;
    this.piles = n;
    this.moves = this.moves + 1;
    // ★ 联机时：把「哪一堆、拿几颗」发给对方，然后**不跑 AI**
    if (LanMatch.isActive()) {
      LanMatch.record(String(i) + ':' + String(t));
      if (this.total(n) === 0) {
        this.over = true;
        this.won = false;
        this.msg = TG('你拿走了最后一颗…按规矩这局你输了');
        this.finish(false);
        return;
      }
      this.msg = TG('等对手拿…');
      return;
    }
    if (this.total(n) === 0) {
      this.over = true;
      this.won = false;
      this.msg = TG('你拿走了最后一颗…按规矩这局你输了');
      this.finish(false);
      return;
    }
    this.turn = 1;
    this.msg = TG('AI 正在想…');
    this.clearAi();
    this.aiTimer = setTimeout(() => {
      this.aiTimer = -1;
      this.aiTurn();
    }, 650);
  }

  private aiTurn(): void {
    if (this.over || this.turn !== 1) {
      return;
    }
    const pick: number[] = this.aiPick();
    const n: number[] = this.piles.slice();
    n[pick[0]] = n[pick[0]] - pick[1];
    this.piles = n;
    if (this.total(n) === 0) {
      this.over = true;
      this.won = true;
      this.msg = TG('AI 拿走了最后一颗，你赢了！');
      this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
      return;
    }
    this.turn = 0;
    this.msg = TG('AI：') + this.whyNim(this.aiWhy) + ' · ' + TG2('AI 从第 {0} 堆拿走 {1} 颗，轮到你了', String(pick[0] + 1), String(pick[1]));
  }

  private finish(solved: boolean): void {
    if (this.settled) {
      return;
    }
    const r: GameResult = {
      gameId: 'nim',
      solved: solved,
      score: solved ? Math.max(100, 1000 - this.moves * 30) : 0,
      durationMs: Date.now() - this.startAt,
      levelReached: this.moves
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.settled = true;
    this.onFinish(r);
  }

  build() {
    Column({ space: Space.xs }) {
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
        Row({ space: Space.xs }) {
        Text((TG('剩余石子'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((String(this.total(this.piles)))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.xs).justifyContent(FlexAlign.SpaceBetween)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Row({ space: Space.xs }) {
        Text((TG('你的步数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.moves), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.xs).justifyContent(FlexAlign.SpaceBetween)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Row({ space: Space.xs }) {
        Text((TG('轮到'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.over ? '—' : (this.turn === 0 ? TG('你') : 'AI'))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.xs).justifyContent(FlexAlign.SpaceBetween)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Row({ space: Space.xs }) {
          Text((TG('复盘'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text('↺').fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.xs).justifyContent(FlexAlign.SpaceBetween)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        .visibility(LanMatch.isActive() ? Visibility.Visible : Visibility.None)
        .onClick(() => { Haptics.tap(); this.replayOn = !this.replayOn; })
      }
      .width('100%')

      if (this.replayOn && LanMatch.isActive()) {
        Text(LanMatch.replayText().length > 0 ? LanMatch.replayText() : TG('还没有落子'))
          .fontSize(FontSize.xs)
          .fontColor(this.theme.inkSoft)
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
          .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
      }

      Button(TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.emerald))
        .backgroundColor(Palette.emerald).borderRadius(Radius.md)
        .width('100%').height(Cell.tap(44))
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L505'; })
        .onBlur(() => { if (this.tvFocus === 'L505') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L505'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })

      ForEach([0, 1, 2], (i: number) => {
        Column({ space: Space.xs }) {
        Row() {
        // ★ 2026-11-07（参考 StatsTab:621-640 的「数值 + 单位」写法）：13vp 标签 + 16vp 数值同行，
        //   默认 VerticalAlign.Center 会让数字上下各溢出 ~1.5vp（再叠加 CJK vs 数字的行盒差异）
        //   ⇒ 加 .margin({bottom}) 把标签提到底边，靠 Row 的 Bottom 对齐
        Text(TG2("第 {0} 堆", String((i) + 1))).fontSize(FontSize.xs).fontColor(this.theme.inkFaint)
          .margin({ bottom: 2 })
        Text(this.stones(this.piles[(i)]))
        .fontSize(FontSize.md)
        .fontColor(this.piles[(i)] > 0 ? Palette.emerald : this.theme.lineSoft)
        .layoutWeight(1)
        .textAlign(TextAlign.End)
        // ★ 2026-10-13 动效（奥森：「动画要拉满」）：
        //   石子数变化时缩放弹一下 —— 拿走后"少了一截"看得见
        .scale({ x: this.piles[(i)] > 0 ? 1 : 0.92, y: this.piles[(i)] > 0 ? 1 : 0.92 })
        .animation({ duration: Motion.fast, curve: Motion.spring() })
        }
        .alignItems(VerticalAlign.Bottom)
        .width('100%')

        Row({ space: Space.xs }) {
        ForEach([1, 2, 3, 4, 5, 6, 7], (k: number) => {
        if (k <= this.piles[(i)]) {
        Text(String(k))
        .fontSize(FontSize.xs)
        .fontColor(this.theme.ink)
        .textAlign(TextAlign.Center)
        .layoutWeight(1)
        .height(Cell.of(40))
        .backgroundColor(this.turn === 0 && !this.over ? '#1A10B981' : this.theme.surfaceAlt)
        .borderRadius(Radius.sm)
        .border({ width: 1, color: this.theme.line })
        // ★ 2026-10-13 动效：被拿走的按钮【缩放淡出】，留下的【缩放淡入】
        //   （原来 if 一收一放是硬切，看不出"少了哪几颗"）
        .transition(TransitionEffect.OPACITY
          .combine(TransitionEffect.scale({ x: 0.75, y: 0.75 }))
          .animation({ duration: Motion.fast, curve: Motion.spring() }))
        .onClick(() => {
        Haptics.tick();
        this.take((i), k);
        })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L470'; })
        .onBlur(() => { if (this.tvFocus === 'L470') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L470', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.take((i), k); }); })
        }
        }, (k: number) => 'p' + (i) + '-' + k)
        }
        .width('100%')
        }
        .width('100%')
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        // ★ 2026-10-13 动效：整堆卡片的尺寸变化走弹簧，不会"跳"
        .animation({ duration: Motion.base, curve: Motion.spring() })
      }, (i: number) => 'pile' + i)

      Text(this.over ? this.msg : (this.turn === 0 ? this.msg : TG('AI 思考中…')))
        .fontSize(FontSize.sm)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() })
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft)
        .textAlign(TextAlign.Center)
        .width('100%')


      Text(TG('小提示：三堆都只剩 1 颗时，谁先动手谁输'))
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
