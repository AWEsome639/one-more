/**
 * 频率点击 —— 跟着 100 BPM 的节拍点圆盘，测节奏同步
 * 胜负：20 拍命中 ≥ 16 ⇒ 通关；进度：拍号 / 命中数 / 上次误差 ms
 */
import { Hint, HintResult } from '../ai/Hint';
import { Bp } from '../core/Bp';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits, Ms } from '../core/I18n';
import { Tv } from '../core/Tv';

const BEATS: number = 20;
const GAP: number = 600;        // 100 BPM
const HIT_MS: number = 170;
const WIN_HITS: number = 16;

@Component
export struct GFrequencyTap {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：BEATS 按难度换算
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
  @State private diffTotal: number = GameDiff.sizeNow(BEATS);
  onFinish: (r: GameResult) => void = () => {};

  @State private phase: number = 0;      // 0 待开始 1 进行中 2 结束
  @State private beatN: number = 0;
  @State private hitN: number = 0;
  @State private tapN: number = 0;
  @State private lastErr: number = 0;
  @State private pulse: boolean = false;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private won: boolean = false;

  private beatTs: number[] = [];
  private hitFlags: boolean[] = [];
  private startAt: number = 0;
  private timer: number = -1;
  private endTo: number = -1;
  private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GFrequencyTap')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(BEATS);
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }

  private clearAll(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    if (this.endTo >= 0) { clearTimeout(this.endTo); this.endTo = -1; }
  }

  private reset(): void {
    this.clearAll();
    this.phase = 0; this.beatN = 0; this.hitN = 0; this.tapN = 0; this.lastErr = 0;
    this.pulse = false; this.over = false; this.won = false; this.done = false;
    this.beatTs = []; this.hitFlags = [];
    this.msg = TG(TG(TG('按「开始」，然后每拍点一下圆盘')));
    this.startAt = Date.now();
  }

  private start(): void {
    this.reset();
    this.phase = 1;
    this.msg = TG(TG(TG('跟住节拍：点圆盘')));
    this.timer = setInterval(() => { this.onBeat(); }, GAP);
  }

  private onBeat(): void {
    this.beatTs.push(Date.now());      // 记真实时刻，不用"理想节拍"
    this.hitFlags.push(false);
    this.beatN = this.beatN + 1;
    this.pulse = !this.pulse;
    // ═════════════════════════════════════════════════════════════════════
    // ★★★ 2026-11-05（第 1365 轮）**修「代打等于随机」的真 bug**
    //
    // 现象（真机实测）：AI 代打跑满 20 拍，命中 **11 拍 = 55%**
    //
    // 根因（可复算）：
    //   · 代打原来只靠 `Hint.autoRun` 每 **`AUTO_MS = 320ms`** 轮询 `autoStep()`
    //   · 而本游戏节拍周期 **`GAP = 600ms`**、命中窗口 **`HIT_MS = 170ms`**
    //   · 320 与 600 **无公倍对齐** ⇒ 点击相位会**扫过全部偏移**
    //     ⇒ 期望命中率 = 2×170/600 = **56.7%**
    //   · 而实测 11/20 = **55%** ⇒ **代打就是随机敲击**
    //   · 更糟的是 `AUTO_MS(320) > HIT_MS(170)`
    //     ⇒ 即使每次都在节拍后立刻 tick，也可能**已经超窗**
    //
    // 修法（判据 1045：事件驱动 > 轮询）：
    //   节拍一响就**立刻**替玩家点一下 ⇒ 此刻误差 ≈ 0ms
    //   `autoStep()` 只负责「开局 + 保活」，不再盲点
    // ═════════════════════════════════════════════════════════════════════
    if (this.autoId >= 0) {
      this.tap();
    }
    if (this.beatN >= this.diffTotal) {
      this.clearAll();
      this.endTo = setTimeout(() => { this.endTo = -1; this.judge(); }, GAP + 200);
    }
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
   * 代打的一步。
   * ★★★ 2026-11-05（第 1365 轮，判据 1045）：**点击已交给 `onBeat` 事件驱动**
   *   原来这里每 tick 都 `tap()` ⇒ 点击频率 = `Hint.AUTO_MS(320)`，
   *   与节拍 600ms 无公倍对齐 ⇒ 命中率等于随机（实测 55% ≈ 期望 57%）。
   *   ⇒ 现在这里只做两件事：① `phase === 0` 时开局 ② 保活（返回 true 让 tick 继续）
   */
  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    if (this.phase === 2) {
      return true;
    }
    if (this.phase === 0) {
      this.start();
      return true;
    }
    return true;
  }

  // 这款没有"答案格"，只有节拍 ⇒ 提示报节拍间隔与本拍进度
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.phase === 2) {
      return Hint.none('none');
    }
    if (this.beatTs.length === 0) {
      return Hint.make([], TG2('先按「开始」，之后每 {0} 毫秒点一下圆盘（误差 ±{1}ms 都算命中）', GAP, HIT_MS),
        'Press start, then tap once every ' + String(GAP) + ' ms', t0);
    }
    const last: number = this.beatTs[this.beatTs.length - 1];
    const next: number = last + GAP;
    return Hint.make([], TG4('跟着节拍点：下一拍还有 {0} ms（已命中 {1}/{2}）', Math.max(0, next - Date.now()), this.hitN, this.diffTotal, ''),
      'Next beat in ' + String(Math.max(0, next - Date.now())) + ' ms', t0);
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

  private tap(): void {
    if (this.phase === 0) { this.start(); return; }
    if (this.phase !== 1) { return; }
    const now: number = Date.now();
    let bestI: number = -1;
    let bestD: number = 99999;
    for (let i = 0; i < this.beatTs.length; i++) {
      const d: number = Math.abs(now - this.beatTs[i]);
      if (d < bestD) { bestD = d; bestI = i; }
    }
    if (bestI < 0 || bestD > HIT_MS * 2) { this.msg = TG(TG(TG('⚠️ 完全没踩上，再跟紧一点'))); return; }
    this.tapN = this.tapN + 1;
    this.lastErr = now - this.beatTs[bestI];
    const early: boolean = this.lastErr < 0;
    if (bestD <= HIT_MS && !this.hitFlags[bestI]) {
      const flags: boolean[] = this.hitFlags.slice();
      flags[bestI] = true;
      this.hitFlags = flags;
      this.hitN = this.hitN + 1;
      this.msg = TG("✅ 误差 ") + (early ? '' : '+') + String(this.lastErr) + ' ms';
    } else {
      this.msg = TG2('😐 偏差 {0} ms（{1}）', String(this.lastErr), early ? TG('偏快') : TG('偏慢'));
    }
  }

  private judge(): void {
    // ★ 2026-11-27（第三批）：简单档拍数 14 < WIN_HITS 16 ⇒ 必然失败；按拍数缩放。
    this.phase = 2; this.over = true; this.won = this.hitN >= Math.max(1, Math.round(WIN_HITS * this.diffTotal / BEATS));
    this.msg = TG2(this.won ? '🎉 节奏稳！命中 {0}/{1} 拍' : '💤 结束，命中 {0}/{1} 拍',Digits(String(this.hitN), this.langCode),Digits(String(this.diffTotal), this.langCode));
    if (!this.done) {
      this.done = true;
      const r: GameResult = {
        gameId: 'frequency_tap', solved: this.won,
        score: Math.max(0, this.hitN * 60 - (this.diffTotal - this.hitN) * 20),
        durationMs: Date.now() - this.startAt, levelReached: this.hitN
      };
      LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
      this.onFinish(r);
    }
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
      Row({ space: Space.sm }) {
        Column({ space: Space.xs }) {
        Text((TG(TG('拍号')))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.beatN) + '/' + String(this.diffTotal))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('命中'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.hitN), this.langCode)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG(TG('上次误差')))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((this.tapN > 0 ? (String(this.lastErr) + Ms()) : '—')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')

      Stack() {
        Text(this.phase === 1 ? '👆' : (this.phase === 2 ? (this.won ? '🎉' : '💤') : '▶️'))
          .fontSize(FontSize.hero)
      }.width('64%').aspectRatio(1)
      // 2026-11-13: `%` 宽 + aspectRatio(1) ⇒ 高度被宽度锁死；限高后 aspectRatio 反推宽度
      .constraintSize({ maxHeight: Math.max(120, Bp.height - 400) })
      .backgroundColor(this.pulse ? Palette.rose : this.theme.surfaceAlt)
      .borderRadius(Radius.full).shadow(Shadow.card)
      .scale({ x: this.pulse ? 1.05 : 0.95, y: this.pulse ? 1.05 : 0.95 })
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L317'; })
      .onBlur(() => { if (this.tvFocus === 'L317') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L317', Radius.full))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap(); }); })
      .onClick(() => { Haptics.tick(); this.tap(); })

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
        .width('100%').textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Button(this.phase === 0 ? TG('开始') : (this.phase === 2 ? TG('再来一局') : TG('重开')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.berry))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.berry)
        .borderRadius(Radius.md).width('100%').height(Space.xxxl)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L330'; })
        .onBlur(() => { if (this.tvFocus === 'L330') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L330'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); if (this.phase === 0) { this.start(); } else { this.reset(); } }); })
        .onClick(() => { Haptics.tap(); if (this.phase === 0) { this.start(); } else { this.reset(); } })

      Text(TG2("{0}{1} 拍即通关", TG2('判定：每拍误差 ≤ {0} ms 记命中，{1} 拍中 ', String(HIT_MS), String(this.diffTotal)),Digits(String(Math.max(1, Math.round(WIN_HITS * this.diffTotal / BEATS))), this.langCode)))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


}
