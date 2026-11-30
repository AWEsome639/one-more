/**
 * 找词 —— 在 6×6 字母盘里按顺序连点，拼出词库中的单词
 * 胜负：60 秒内找出 ≥5 个通关｜进度：已找到 / 目标 / 倒计时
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
import { Digits, Sec } from '../core/I18n';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const N: number = 6; const CELLS: number = N * N;
const WORDS: string[] = ['CAT', 'DOG', 'SUN', 'MAP', 'PEN', 'BOX', 'ICE', 'JAM', 'KEY', 'OWL', 'RAT', 'TUB'];
const ALL_LETTERS: string = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
const LIMIT_MS: number = 60000; const TICK_MS: number = 100; const PASS: number = 5;
const HIT_MS: number = 700;

@Component
export struct GFindWord {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（time）：LIMIT_MS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.timeNow(LIMIT_MS);
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  onFinish: (r: GameResult) => void = () => {};

  @State g: string[] = []; @State path: number[] = []; @State found: string[] = [];
  @State score: number = 0; @State leftMs: number = this.diffTotal; @State msg: string = '';
  @State locked: boolean = false; @State over: boolean = false; @State won: boolean = false;
  private startAt: number = 0; private roundAt: number = 0;
  private timer: number = -1; private feed: number = -1; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = AppClock.netNow(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GFindWord')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.timeNow(LIMIT_MS);
     this.reset(); }
  aboutToDisappear(): void { this.stop(); }
  private stop(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    if (this.feed >= 0) { clearTimeout(this.feed); this.feed = -1; }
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
    if (this.locked) {
      return true;
    }
    this.aiTap(0);
    return !this.over;
  }

  /** 提示：横着能拼出的那个词 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    for (let r = 0; r < N; r++) {
      for (let c = 0; c + 2 < N; c++) {
        const i0: number = r * N + c;
        const w: string = this.g[i0] + this.g[i0 + 1] + this.g[i0 + 2];
        if (WORDS.indexOf(w) < 0 || this.found.indexOf(w) >= 0) { continue; }
        return Hint.make([i0, i0 + 1, i0 + 2],
          TG2('拼出 {0}：第 {1} 行第 {2} 列起，横着连 3 格', w, String(r + 1), String(c + 1)),
          TG2('Spell {0}: 3 in a row starting row {1}, column {2}', w, String(r + 1), String(c + 1)), t0);
      }
    }
    return Hint.none('none');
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

  private reset(): void {
    this.stop();
    const grid: string[] = [];
    for (let i = 0; i < CELLS; i++) {
      grid.push(ALL_LETTERS[Math.floor(Math.random() * ALL_LETTERS.length)]);
    }
    const placed: string[] = WORDS.slice();
    for (let i = placed.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: string = placed[i]; placed[i] = placed[j]; placed[j] = t;
    }
    const want: number = PASS + 3;
    for (let k = 0; k < want; k++) {
      const w: string = placed[k];
      const base: number = Math.floor(k / 2) * N + (k % 2 === 0 ? 0 : N - w.length);
      for (let c = 0; c < w.length; c++) {
        grid[base + c] = w[c];
      }
    }
    this.g = grid;
    this.path = []; this.found = []; this.score = 0; this.leftMs = this.diffTotal;
    this.locked = false; this.over = false; this.won = false; this.done = false;
    this.msg = TG('按顺序连点字母，拼出 3 个字母的单词'); this.startAt = AppClock.netNow(); this.roundAt = AppClock.netNow();
    this.timer = setInterval(() => { this.tick(); }, TICK_MS);
  }
  private tick(): void {
    if (AppClock.isPaused() || this.over || this.locked) { return; }
    const gap: number = AppClock.netNow() - this.roundAt;
    this.leftMs = gap >= this.diffTotal ? 0 : this.diffTotal - gap;
    if (gap >= this.diffTotal) {
      this.over = true; this.won = false;
      this.msg = TG2("⌛ 时间到 —— 共找到 {0} 个词", this.found.length);
      this.finish(false);
    }
  }
  private guess(): string {
    const parts: string[] = [];
    for (let i = 0; i < this.path.length; i++) { parts.push(this.g[this.path[i]]); }
    return parts.join('');
  }
  private tap(i: number): void {
    if (this.over || this.locked) { return; }
    if (this.path.indexOf(i) >= 0) { return; }
    this.path = this.path.concat([i]);
    if (this.path.length >= 3) { this.check(); }
  }
  private check(): void {
    const w: string = this.guess();
    if (WORDS.indexOf(w) >= 0 && this.found.indexOf(w) < 0) {
      this.found = this.found.concat([w]);
      this.score = this.score + 100 + Math.floor(this.leftMs / 500); this.msg = TG2('✅ 找到 {0}', w);
      if (this.found.length >= PASS) {
        this.over = true; this.won = true;
        this.msg = TG2("🎉 通关：找到 {0} 个词", this.found.length);
        this.path = [];
        this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
        return;
      }
    } else {
      this.msg = WORDS.indexOf(w) >= 0 ? TG2("🔁 {0} 已经找过啦", w) : TG2("❌ {0} 不在词库里", w);
    }
    this.locked = true;
    this.feed = setTimeout(() => { this.feed = -1; this.locked = false; this.path = []; }, HIT_MS);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'find_word', solved: solved, score: this.score,
      durationMs: AppClock.netNow() - this.startAt, levelReached: this.found.length };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  /** AI 用：找一条横着排的、还没找过的三字母单词，按顺序点过去 */
  private aiTap(_d: number): void {
    for (let r = 0; r < N; r++) {
      for (let c = 0; c + 2 < N; c++) {
        const i0: number = r * N + c;
        const w: string = this.g[i0] + this.g[i0 + 1] + this.g[i0 + 2];
        if (WORDS.indexOf(w) < 0 || this.found.indexOf(w) >= 0) { continue; }
        if (this.path.length < 3) { this.tap(i0 + this.path.length); }
        return;
      }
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
      Row({ space: Space.sm }) {
        Column({ space: Space.xs }) {
        Text((TG('已找'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.found.length + ' / ' + PASS)).fontSize(Bp.isShort() ? FontSize.md : FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.lime))
        }.layoutWeight(1).padding(Bp.isShort() ? Space.xxs : Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(Bp.isShort() ? FontSize.md : FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }.layoutWeight(1).padding(Bp.isShort() ? Space.xxs : Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('剩余'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(((this.leftMs / 1000).toFixed(1) + Sec())).fontSize(Bp.isShort() ? FontSize.md : FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }.layoutWeight(1).padding(Bp.isShort() ? Space.xxs : Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')

      Column({ space: Space.xs }) {
        Text(this.guess().length > 0 ? this.guess() : '· · ·').fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.lime))
        Text(TG('当前拼：先点首字母')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      }.width('100%').padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)

      Column({ space: Space.xs }) {
        ForEach([0, 1, 2, 3, 4, 5], (r: number) => {
          Row({ space: Space.xs }) {
            ForEach([0, 1, 2, 3, 4, 5], (c: number) => {
              Text(this.g.length > (r * N + c) ? this.g[(r * N + c)] : '').fontSize(Bp.isShort() ? FontSize.md : FontSize.lg).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center).fontColor(this.path.indexOf((r * N + c)) >= 0 ? Accent.inkOn(this.path.indexOf((r * N + c)) >= 0 ? Palette.lime : this.theme.surface) : this.theme.ink).layoutWeight(1).aspectRatio(1).backgroundColor(this.path.indexOf((r * N + c)) >= 0 ? Palette.lime : this.theme.surface).borderRadius(Radius.sm).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() }).focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L327'; })
              .onBlur(() => { if (this.tvFocus === 'L327') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L327', Radius.sm)).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((r * N + c)); }); }).onClick(() => { Haptics.tick(); this.tap((r * N + c)); })
            }, (c: number) => 'c' + c)
          }.width(Math.min(Bp.width - 2 * Space.lg, Math.max(140, Bp.height - (Bp.isShort() ? 360 : 390))))
        }, (r: number) => 'r' + r)
      }.width('100%')

      Text(this.msg).fontSize(FontSize.sm)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() }).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center).fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Row({ space: Space.sm }) {
        Button(TG('清空'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32)).enabled(!this.over).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L340'; })
      .onBlur(() => { if (this.tvFocus === 'L340') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L340')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.path = []; this.locked = false; this.msg = TG('已清空，重新连'); }); }).onClick(() => { Haptics.tap(); this.path = []; this.locked = false; this.msg = TG('已清空，重新连'); })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary).borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32)).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L342'; })
      .onBlur(() => { if (this.tvFocus === 'L342') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L342')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      }.width('100%')

      Text(TG2('提示：横竖相邻即可，拼 3 个字母；{0} 个通关', PASS)).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }




}
