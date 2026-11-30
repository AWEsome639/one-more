/**
 * 二进制码 —— 8 个位开关拼出目标数
 *
 * 玩法：给出目标数（十进制 1~255），点亮 8 个位开关凑出它；凑对自动进下一关。
 * 胜负：60 秒内拼对 6 关 ⇒ 通关；时间归零还没拼够 ⇒ 失败。
 */

import { Bp } from '../core/Bp';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2, TG4 } from '../core/GameI18n';
// ★ 2026-10-23 第二期：通用提示层
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits, Sec } from '../core/I18n';
import { AppClock } from '../core/AppClock';
import { Tv } from '../core/Tv';

const BITS: number = 8;
const COLS: number = 4;
const GOAL: number = 6;          // 通关关数
const TIME_LIMIT: number = 60;   // 总秒数
const NEXT_MS: number = 620;
const TICK_MS: number = 1000;
const WEIGHTS: number[] = [128, 64, 32, 16, 8, 4, 2, 1];

@Component
export struct GBinaryCode {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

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
  @State private flag: boolean[] = new Array<boolean>(BITS).fill(false);
  @State private target: number = 0;
  @State private level: number = 1;
  @State private score: number = 0;
  // ★ 难度作用到玩法：本局时限 = 基础 × 难度倍率（简单 1.5× / 普通 1× / 困难 0.7×）
  private total: number = GameDiff.timeNow(TIME_LIMIT);
  @State private left: number = 0;
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private msg: string = '';

  private startAt: number = 0;
  private timer: number = -1;
  private nextTo: number = -1;
  private finished: boolean = false;
  private rows: number[] = [0, 1];
  private cols: number[] = [0, 1, 2, 3];

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GBinaryCode')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  /** 宿主点了「换一局」 */
  onRestart(): void {
    this.total = GameDiff.timeNow(TIME_LIMIT);   // 难度可能刚变过，必须重算
        this.reset();
  }

  aboutToDisappear(): void {
    this.clearAll();
  }

  private clearAll(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
    if (this.nextTo >= 0) {
      clearTimeout(this.nextTo);
      this.nextTo = -1;
    }
  }

  private reset(): void {
    this.clearAll();
    this.level = 1;
    this.score = 0;
    this.left = this.total;
    this.over = false;
    this.won = false;
    this.finished = false;
    this.startAt = Date.now();
    this.newLevel(true);
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      if (!this.over) {
        this.left = this.left - 1;
        if (this.left <= 0) {
          this.left = 0;
          this.lose(TG2('⏰ 时间到，拼对 {0} 关', String(this.level - 1)));
        }
      }
    }, TICK_MS);
  }

  private newLevel(first: boolean): void {
    this.target = 1 + Math.floor(Math.random() * 255);
    this.flag = new Array<boolean>(BITS).fill(false);
    this.msg = first
      ? TG2('点亮开关凑出 {0}', this.target)
      : TG2('第 {0} 关：凑出 {1}', String(this.level), String(this.target));
  }

  private value(): number {
    let v: number = 0;
    for (let i = 0; i < BITS; i++) {
      if (this.flag[i]) {
        v += WEIGHTS[i];
      }
    }
    return v;
  }


  /**
   * ★ 2026-10-23 第二期：二进制码提示
   *
   * 玩法：8 个位（128..1）开关，拼出目标数。
   * 提示 = **找第一个"当前状态与目标二进制不一致"的位**，直接说它该是 0 还是 1。
   *   「第 3 位（值 32）现在应该是 1，你还没点亮」
   * ⇒ 精确、可执行，且每次只泄露一个位（不是整串答案）。
   */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    const tgt: number = this.target;
    if (!(tgt > 0)) {
      return Hint.none('none');
    }
    for (let k = 0; k < BITS; k++) {
      const should: boolean = ((tgt >> (BITS - 1 - k)) & 1) === 1;
      if (this.flag[k] !== should) {
        const w: number = WEIGHTS[k];
        const pos: string = String(k + 1);
        const weight: string = String(w);
        if (should) {
          return Hint.make([k],
            TG2('第 {0} 位（值 {1}）应该是 1 —— 还没点亮', pos, weight),
            TG2('Bit {0} (value {1}) should be ON — it is still off', pos, weight), t0);
        }
        return Hint.make([k],
          TG2('第 {0} 位（值 {1}）应该是 0 —— 该关掉', pos, weight),
          TG2('Bit {0} (value {1}) should be OFF — turn it off', pos, weight), t0);
      }
    }
    return Hint.none('none');
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 提示驱动：computeHint 每次给出"下一格" ⇒ 照它点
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
    if (this.nextTo >= 0) {
      return true;              // ★ 正在换关的间隙，toggle 会被拒绝，等一等
    }
    const r: HintResult = this.computeHint();
    if (!r.ok || r.cells.length === 0) {
      return false;
    }
    this.toggle(r.cells[0]);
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

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一步算不出来'));
  }

  private bitsText(): string {
    let s: string = '';
    for (let i = 0; i < BITS; i++) {
      s = s + (this.flag[i] ? '1' : '0');
    }
    return s;
  }

  private toggle(i: number): void {
    if (this.over || this.nextTo >= 0) {
      return;
    }
    const n: boolean[] = this.flag.slice();
    n[i] = !n[i];
    this.flag = n;
    const v: number = this.value();
    if (v === this.target) {
      this.clearLevel();
      return;
    }
    this.msg = v > this.target ? TG2('当前 {0}（{1}）· 大了 {2}', String(v), this.bitsText(), String(v - this.target))
      : TG2('当前 {0}（{1}）· 还差 {2}', String(v), this.bitsText(), String(this.target - v));
  }

  private clearLevel(): void {
    if (this.nextTo >= 0) {
      return;
    }
    this.score += 100 + Math.max(0, this.left * 2);
    if (this.level >= GOAL) {
      this.over = true;
      this.won = true;
      this.msg = TG2('🎉 拼对 {0} 关，通关！',Digits(String(GOAL), this.langCode));
      this.clearAll();
      this.finish(true);
      return;
    }
    this.msg = TG2('✅ {0} = {1}，下一关',Digits(String(this.target), this.langCode), this.bitsText());
    this.nextTo = setTimeout(() => {
      this.nextTo = -1;
      this.level = this.level + 1;
      this.newLevel(false);
    }, NEXT_MS);
  }

  private lose(why: string): void {
    if (this.finished) {
      return;
    }
    this.over = true;
    this.won = false;
    this.msg = why;
    this.clearAll();
    this.finish(false);
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    const r: GameResult = {
      gameId: 'binary_code',
      solved: solved,
      score: this.score,
      durationMs: Date.now() - this.startAt,
      levelReached: this.level
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  build() {
    Column({ space: Space.xs }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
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

      // 时间条
      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height('100%')
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.full)
        Row()
          .width(this.left * 100 / this.total + '%')
          .height('100%')
          .backgroundColor(this.left <= 15 ? Palette.rose : Palette.primaryDeep)
          .borderRadius(Radius.full)
          .animation({ duration: Motion.base, curve: Motion.snap() })
      }
      .width('100%')
      .height(8)

      // 目标 + 当前二进制
      Column({ space: Space.xs }) {
        Text(Digits(String(this.target), this.langCode))
          .fontSize(FontSize.hero)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.value() === this.target ? Palette.emerald : Palette.primaryDeep)
        // ★★★ 2026-11-04（第 1247 轮，判据 657）**动态文本折行风险**
        //   本行内容 = `bitsText()`（BITS 位 '0'/'1'）+ `'₂ = '` + 十进制 + `'₁₀'`
        //   ⇒ 最长 = **BITS + 9 个字符**（如 8 位 ⇒ `11111111₂ = 255₁₀` = 17 字符）
        //   而 195×195 上本卡片可用宽度 ≈ 151 vp = 10.8 em
        //   ⇒ 17 字符 × ~0.6em ≈ 10.2 em ⇒ **卡在边缘**
        //   修法：极小屏降一档字号 + `maxLines(1)` 保证不折行（宁可变小不换行）
        Text(this.bitsText() + '₂ = ' + String(this.value()) + '₁₀')
          .fontSize(Bp.tinyScreen() || Bp.isWatch() ? FontSize.sm : FontSize.lg)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor(this.theme.inkSoft)
      }
      .width('100%')
      .padding(Space.lg)
      .backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg)
      .shadow(Shadow.card)

      // 8 个位开关
      Column({ space: Space.sm }) {
        ForEach(this.rows, (r: number) => {
          Row({ space: Space.sm }) {
            ForEach(this.cols, (c: number) => {
              this.bitCell(r * COLS + c)
            }, (c: number) => 'bc' + r + '-' + c)
          }
          .width('100%')
        }, (r: number) => 'br' + r)
      }
      .width('100%')

      Text(this.msg)
        .fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft)
        .width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Button(TG('提示'))
        // ★ 2026-11-09：矮屏不渲染页内「提示」（`HintBar` 已有同名入口，判据 1859/1867）
        .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
        .fontSize(FontSize.sm)
        .fontColor(this.theme.ink)
        .backgroundColor(this.theme.surfaceAlt)
        .borderRadius(Radius.md)
        .width('100%')
        .height(Cell.of(36))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L445'; })
        .onBlur(() => { if (this.tvFocus === 'L445') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L445'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
        .onClick(() => {
          this.askHint();
        })
      Button(this.over ? (this.won ? TG('已通关 🎉') : TG('再来一局')) : TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859）——`Visibility.None` 不占布局
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md)
        .fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.primaryDeep))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.primaryDeep)
        .borderRadius(Radius.md)
        .width('100%')
        .height(Cell.of(40))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L459'; })
        .onBlur(() => { if (this.tvFocus === 'L459') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L459'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })

      Text(TG('提示：从左到右每位的权重是 128 64 32 16 8 4 2 1，亮 = 1、灭 = 0'))
        // ★ 2026-11-09：矮屏不渲染这句「权重说明」（次要信息，判据 1853）
        .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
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

  /** kind: 0=关卡 1=剩余 2=得分 */
  @Builder
  stat(kind: number) {
    Column({ space: 2 }) {
      Text(kind === 0 ? TG('关卡') : (kind === 1 ? TG('剩余') : TG('得分')))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
      Text(kind === 0 ? this.level + '/' + GOAL
        : (kind === 1 ? this.left + Sec() : String(this.score)))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(kind === 1 && this.left <= 15 ? Palette.rose : this.theme.ink)
    }
    .layoutWeight(1)
    .padding(Space.sm)
    .backgroundColor(this.theme.surface)
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
  }

  @Builder
  bitCell(i: number) {
    Column({ space: 2 }) {
      Text(this.flag[i] ? '💡' : '⚫')
        .fontSize(FontSize.sm)
      Text(this.flag[i] ? '1' : '0')
        .fontSize(FontSize.xl)   // ★ 2026-11-09：xxl → xl（2 行 × 4 列，每行都高）
        .fontWeight(FontWeight.Bold)
        .fontColor(this.flag[i] ? '#FFFFFF' : this.theme.inkFaint)
      Text(String(WEIGHTS[i]))
        .fontSize(FontSize.xxs)
        .fontColor(this.flag[i] ? '#FFFFFF' : this.theme.inkFaint)
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .padding({ top: Space.xxs, bottom: Space.xxs })   // ★ 2026-11-09：sm → xxs（省 8vp/格，两行省 48px）
    .backgroundColor(this.flag[i] ? Palette.primaryDeep : this.theme.surface)
    .borderRadius(Radius.md)
    .shadow(Shadow.card)
    .scale({ x: this.flag[i] ? 1.03 : 1, y: this.flag[i] ? 1.03 : 1 })
    .animation({ duration: Motion.fast, curve: Motion.snap() })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'L522'; })
    .onBlur(() => { if (this.tvFocus === 'L522') { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'L522'))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.toggle(i); }); })
    .onClick(() => {
      Haptics.tick();
      this.toggle(i);
    })
  }
}
