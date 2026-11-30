/**
 * 二进制天平 —— 只用 2 的幂砝码称重
 *
 * 玩法：右盘只有 1/2/4/8/16/32/64 各一枚，每枚「放=1、不放=0」，
 *       把开关拨到加起来刚好等于物体重量。
 * 胜负：连过 6 关 ⇒ 通关；任何一关超重 ⇒ 天平翻，立刻失败。
 * 出题：目标 = 随机几枚砝码之和 ⇒ 一定是二的幂之和，必有解。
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
import { Digits, Sec } from '../core/I18n';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const WEIGHTS: number[] = [1, 2, 4, 8, 16, 32, 64];
const COUNT: number = 7;
const LEVELS: number = 6;
const TICK_MS: number = 1000;

@Component
export struct GBinaryScaleBalance {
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
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  onFinish: (r: GameResult) => void = () => {};

  @State private on: boolean[] = new Array<boolean>(COUNT).fill(false);
  @State private target: number = 0;
  @State private level: number = 1;
  @State private score: number = 0;
  @State private seconds: number = 0;
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private msg: string = '';

  private startAt: number = 0;
  private timer: number = -1;
  private finished: boolean = false;
  private rowA: number[] = [0, 1, 2, 3];
  private rowB: number[] = [4, 5, 6];

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GBinaryScaleBalance')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  /** 宿主点了「换一局」 */
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(LEVELS);
    this.reset();
  }

  aboutToDisappear(): void {
    this.stopTick();
  }

  private stopTick(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  private reset(): void {
    this.stopTick();
    this.level = 1;
    this.score = 0;
    this.seconds = 0;
    this.over = false;
    this.won = false;
    this.finished = false;
    this.startAt = Date.now();
    this.newLevel(true);
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      if (!this.over) {
        this.seconds = this.seconds + 1;
      }
    }, TICK_MS);
  }

  private newLevel(first: boolean): void {
    let t: number = 0;
    let picked: number = 0;
    while (picked < 2) {                       // 至少两枚，避免一开始就太简单
      t = 0;
      picked = 0;
      for (let i = 0; i < COUNT; i++) {
        if (Math.random() < 0.5) {
          t += WEIGHTS[i];
          picked = picked + 1;
        }
      }
    }
    this.target = t;
    this.on = new Array<boolean>(COUNT).fill(false);
    this.msg = first
      ? TG2('拨开关，把右盘凑到 {0}', t)
      : TG2('第 {0} 关：凑到 {1}', String(this.level), String(t));
  }

  private sum(): number {
    let s: number = 0;
    for (let i = 0; i < COUNT; i++) {
      if (this.on[i]) {
        s += WEIGHTS[i];
      }
    }
    return s;
  }

  /** 当前选中的砝码写成二进制串（高位在左），顺带展示「这就是二进制」 */
  private bitsText(): string {
    let s: string = '';
    for (let i = COUNT - 1; i >= 0; i--) {
      s = s + (this.on[i] ? '1' : '0');
    }
    return s;
  }

  private expr(): string {
    let s: string = '';
    for (let i = 0; i < COUNT; i++) {
      if (this.on[i]) {
        s = s === '' ? String(WEIGHTS[i]) : s + ' + ' + WEIGHTS[i];
      }
    }
    return s === '' ? TG('空盘') : s;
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
    if (this.over || this.needBit() < 0) {
      return true;
    }
    this.toggle(this.needBit());
    return !this.over;
  }

  // ═══════════ AI 代打（2026-10-28 第七批）═══════════
  // 砝码是 1/2/4/…/64：该放哪些就是 target 的二进制位
  /** 下一枚要拨的砝码（不在位就返回它，超重永远不会发生） */
  private needBit(): number {
    for (let i = 0; i < COUNT; i++) {
      const want: boolean = (((this.target >> i) & 1) === 1);
      if (want && !this.on[i]) {
        return i;
      }
      if (!want && this.on[i]) {
        return i;
      }
    }
    return -1;
  }

  /** 提示：报要拨的那一枚和它的重量 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const i: number = this.needBit();
    if (i < 0) {
      return Hint.none('none');
    }
    const want: boolean = (((this.target >> i) & 1) === 1);
    return Hint.make([i],
      TG2('第 {0} 枚砝码（{1}）要{2}', String(i + 1), String(WEIGHTS[i]), want ? '放上' : '拿掉'),
      TG2('Weight {0} ({1}) goes {2}', String(i + 1), String(WEIGHTS[i]), want ? 'ON' : 'OFF'), t0);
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

  private toggle(i: number): void {
    if (this.over) {
      return;
    }
    const n: boolean[] = this.on.slice();
    n[i] = !n[i];
    this.on = n;
    const s: number = this.sum();
    if (s === this.target) {
      this.clearLevel();
      return;
    }
    if (s > this.target) {
      this.over = true;
      this.won = false;
      this.msg = TG2('💥 右盘 {0} 比物体 {1} 重，天平翻了', String(s), String(this.target));
      this.stopTick();
      this.finish(false);
      return;
    }
    this.msg = TG2('右盘 {0} · 还差 {1}', String(s), String(this.target - s));
  }

  private clearLevel(): void {
    this.score += 150 + Math.max(0, 120 - this.seconds * 4);
    if (this.level >= this.diffTotal) {
      this.over = true;
      this.won = true;
      this.msg = TG2('🎉 连过 {0} 关，全部称准！',Digits(String(this.diffTotal), this.langCode));
      this.stopTick();
      this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
      return;
    }
    this.level = this.level + 1;
    this.newLevel(false);
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    const r: GameResult = {
      gameId: 'binary_scale_balance',
      solved: solved,
      score: this.score,
      durationMs: Date.now() - this.startAt,
      levelReached: this.level
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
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
        this.stat(0)
        this.stat(1)
        this.stat(2)
      }
      .width('100%')

      // 天平
      Row({ space: Space.sm }) {
        this.pan(0)
        Text('⚖️').accessibilityLevel('no').fontSize(FontSize.xxl).width(32).height(32).textAlign(TextAlign.Center)
        this.pan(1)
      }
      .width('100%')

      // 七个二进制开关
      Column({ space: Space.sm }) {
        Row({ space: Space.sm }) {
          ForEach(this.rowA, (i: number) => {
            this.sw(i)
          }, (i: number) => 'sa' + i)
        }
        .width('100%')
        Row({ space: Space.sm }) {
          ForEach(this.rowB, (i: number) => {
            this.sw(i)
          }, (i: number) => 'sb' + i)
        }
        .width('100%')
      }
      .width('100%')

      Text(this.msg)
        .fontSize(FontSize.sm)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() })
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft)
        .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Button(this.over ? (this.won ? TG('已通关 🎉') : TG('再来一局')) : TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859）——`Visibility.None` 不占布局
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md)
        .fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.berry))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.berry)
        .borderRadius(Radius.md)
        .width('100%')
        .height(Cell.of(46))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L423'; })
        .onBlur(() => { if (this.tvFocus === 'L423') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L423'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })

      Text(TG('提示：右盘一旦超过物体重量，天平就翻了 —— 本局结束'))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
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

  /** kind: 0=关卡 1=得分 2=用时 */
  @Builder
  stat(kind: number) {
    Column({ space: 2 }) {
      Text(kind === 0 ? TG('关卡') : (kind === 1 ? TG('得分') : TG('用时')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
      Text(kind === 0 ? this.level + '/' + this.diffTotal
        : (kind === 1 ? String(this.score) : this.seconds + Sec()))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
    }
    .layoutWeight(1)
    .padding(Space.sm)
    .backgroundColor(this.theme.surface)
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  /** kind: 0=物体 1=右盘 */
  @Builder
  pan(kind: number) {
    Column({ space: 2 }) {
      Text(kind === 0 ? TG('📦 物体') : TG('🧱 右盘'))
        .fontSize(FontSize.xs)
        .fontColor(this.theme.inkFaint)
      Text(String(kind === 0 ? this.target : this.sum()))
        .fontSize(FontSize.xxl)
        .fontWeight(FontWeight.Bold)
        .fontColor(kind === 0 ? Palette.teal : Palette.berry)
      Text(kind === 0 ? TG('重量') : this.bitsText() + '₂')
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
    }
    .layoutWeight(1)
    .padding(Space.md)
    .backgroundColor(this.theme.surface)
    .borderRadius(Radius.lg)
    .border({ width: 2, color: kind === 0 ? Palette.teal : this.theme.line })
    .shadow(Shadow.card)
  }

  @Builder
  sw(i: number) {
    Column({ space: 2 }) {
      Text(this.on[i] ? '1' : '0')
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.on[i] ? '#FFFFFF' : this.theme.inkFaint)
      Text(String(WEIGHTS[i]))
        .fontSize(FontSize.sm)
        .fontColor(this.on[i] ? Accent.inkOn(this.on[i] ? Palette.berry : this.theme.surface) : this.theme.ink)
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .padding({ top: Space.sm, bottom: Space.sm })
    .backgroundColor(this.on[i] ? Palette.berry : this.theme.surface)
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
    .scale({ x: this.on[i] ? 1.04 : 1, y: this.on[i] ? 1.04 : 1 })
    .animation({ duration: Motion.fast, curve: Motion.snap() })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'L507'; })
    .onBlur(() => { if (this.tvFocus === 'L507') { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'L507'))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.toggle(i); }); })
    .onClick(() => {
      Haptics.tick();
      this.toggle(i);
    })
  }
}
