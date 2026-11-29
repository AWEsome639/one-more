/**
 * 上下文线索 —— 读英文例句，从语境推断生词的意思（四选一）
 * 胜负：10 题答对 ≥8 题通关；错 3 次即失败
 * 进度：题号 / 答对数 / 生命 / 得分
 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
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
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';
const ROUNDS: number = 10; const PASS: number = 8; const LIVES: number = 3;
interface Q { s: string; w: string; opts: string[] }
/** opts[0] 恒为正确释义，运行时打乱 */
const POOL: Q[] = [
  { s: 'The arid desert offered no shade for miles.', w: 'arid', opts: [TG('干旱的'), TG('潮湿的'), TG('寒冷的'), TG('肥沃的')] },
  { s: 'She gave a terse reply and hurried out.', w: 'terse', opts: [TG('简短生硬的'), TG('冗长啰嗦的'), TG('热情洋溢的'), TG('含糊不清的')] },
  { s: 'The doctor said the drug alleviated her pain.', w: 'alleviated', opts: [TG('减轻了'), TG('加剧了'), TG('忽视了'), TG('引发了')] },
  { s: 'He was meticulous about every detail of the plan.', w: 'meticulous', opts: [TG('一丝不苟的'), TG('粗心大意的'), TG('漫不经心的'), TG('慷慨大方的')] },
  { s: 'The boisterous crowd drowned out the speaker.', w: 'boisterous', opts: [TG('喧闹的'), TG('安静的'), TG('悲伤的'), TG('整齐的')] },
  { s: 'They shared a frugal meal of bread and soup.', w: 'frugal', opts: [TG('节俭的'), TG('奢侈的'), TG('丰盛的'), TG('辛辣的')] },
  { s: 'The evidence was ambiguous, so the jury hesitated.', w: 'ambiguous', opts: [TG('模棱两可的'), TG('确凿无疑的'), TG('伪造的'), TG('充分的')] },
  { s: 'She remained stoic through the whole ordeal.', w: 'stoic', opts: [TG('坚忍克制的'), TG('惊慌失措的'), TG('兴高采烈的'), TG('犹豫不决的')] },
  { s: 'The rancid butter made the whole kitchen smell.', w: 'rancid', opts: [TG('变质发臭的'), TG('新鲜可口的'), TG('香甜的'), TG('昂贵的')] },
  { s: 'He tends to procrastinate until the last night.', w: 'procrastinate', opts: [TG('拖延'), TG('提前完成'), TG('彻底放弃'), TG('不断抱怨')] },
  { s: 'The view from the ridge was sublime.', w: 'sublime', opts: [TG('壮丽崇高的'), TG('平庸乏味的'), TG('恐怖吓人的'), TG('熟悉亲切的')] },
  { s: 'Her candid remarks surprised the whole room.', w: 'candid', opts: [TG('坦率的'), TG('虚伪的'), TG('含糊的'), TG('客套的')] }
];
@Component
export struct GContextClues {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：ROUNDS 按难度换算（简单/普通/困难）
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
  // ★ 2026-11-28：题池只有 12 条，任何入口都不能超过它。
  @State private diffTotal: number = Math.min(POOL.length, GameDiff.sizeNow(ROUNDS));
  onFinish: (r: GameResult) => void = () => {};
  @State order: number[] = []; @State qi: number = 0; @State opts: string[] = [];
  @State ans: number = 0; @State picked: number = -1; @State correct: number = 0;
  @State life: number = LIVES; @State score: number = 0; @State over: boolean = false;
  @State won: boolean = false; @State msg: string = '';
  private startAt: number = 0; private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GContextClues')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    // ★ 2026-11-28（第八批）：题池只有 12 条，困难档 13 题会越界。
    this.diffTotal = Math.min(POOL.length, GameDiff.sizeNow(ROUNDS));
     this.reset(); }
  private cur(): Q { return POOL[this.order[this.qi]]; }
  private reset(): void {
    this.qi = 0; this.correct = 0; this.life = LIVES; this.score = 0;
    this.picked = -1; this.over = false; this.won = false; this.done = false;
    this.startAt = Date.now();
    const idx: number[] = []; const out: number[] = [];
    for (let i = 0; i < POOL.length; i++) { idx.push(i); }
    for (let i = 0; i < this.diffTotal; i++) {
      const p: number = Math.floor(Math.random() * idx.length);
      out.push(idx[p]); idx.splice(p, 1);
    }
    this.order = out;
    this.deal();
  }
  private deal(): void {
    const arr: string[] = this.cur().opts.slice();
    for (let i = arr.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: string = arr[i]; arr[i] = arr[j]; arr[j] = t;
    }
    this.opts = arr; this.ans = arr.indexOf(this.cur().opts[0]);
    this.picked = -1; this.msg = TG('这句话里，这个词是什么意思？');
  }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 答案就在状态里（this.ans）+ 有"已答"守卫
  /** 提示：直接报正确的那个选项（这款的答案就存在 this.ans 里） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const n: number = this.ans;
    return Hint.make([n],
      TG2('答案是「{0}」', this.opts[n]),
      TG2('The answer is "{0}"', this.opts[n]), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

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
      // ★ 这款**没有定时器**：「下一题」是玩家自己点的按钮（第 198 行）
      //   所以代打必须自己按，否则会一直在原地等
      this.nextQ();
      return !this.over;
    }
    this.choose(this.ans);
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

  private choose(i: number): void {
    if (this.over || this.picked >= 0) { return; }
    this.picked = i;
    if (i === this.ans) {
      this.correct = this.correct + 1; this.score = this.score + 100;
      this.msg = TG2('✅ 对！「{0}」正是此意', this.cur().w);
    } else {
      this.life = this.life - 1;
      this.msg = TG2("❌ 不对，正解是「{0}」，还剩 {1} 条命", this.cur().opts[0],Digits(String(this.life), this.langCode));
    }
    if (this.life <= 0) { this.end(); }
  }
  private nextQ(): void {
    if (this.over) { return; }
    if (this.qi + 1 >= this.diffTotal) { this.end(); return; }
    this.qi = this.qi + 1;
    this.deal();
  }
  private end(): void {
    // ★ 第八批：通关线按题数缩放。
    this.over = true; this.won = this.correct >= Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS)) && this.life > 0;
    this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("答对 {0} / {1}", this.correct, this.diffTotal);
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'context_clues', solved: this.won, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.correct };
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
        Column({ space: 2 }) {
        Text((TG('题号'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).textOverflow({ overflow: TextOverflow.Ellipsis }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((Math.min(this.qi + 1, this.diffTotal) + '/' + this.diffTotal)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.sky))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).textOverflow({ overflow: TextOverflow.Ellipsis }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.correct + '/' + Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS)))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('生命'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.life + '/' + LIVES)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).textOverflow({ overflow: TextOverflow.Ellipsis }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
      }
      .width('100%')
      Column({ space: Space.sm }) {
        Text(this.cur().s).fontSize(FontSize.md).fontColor(this.theme.ink).width('100%')
        Text(TG2('生词：{0}', this.cur().w)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor(Palette.berry)
      }
      .width('100%').padding(Space.md).backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg).shadow(Shadow.card)
      Text((this.opts.length > 0 ? this.opts[0] : '')).fontSize(FontSize.md).textAlign(TextAlign.Center).width('100%').constraintSize({ minHeight: Bp.isShort() ? Cell.of(36) : Cell.of(44) })   /* ★ 2026-11-12（判据 1939）：需腾 ~84px ÷ 4 个选项 = 21px/行 ⇒ 44→36 正好 */.maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      .fontColor(this.picked >= 0 && ((0) === this.ans || (0) === this.picked) ? '#FFFFFF' : this.theme.ink)
      .backgroundColor(this.bg((0))).borderRadius(Radius.md).shadow(Shadow.card)
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L307'; })
      .onBlur(() => { if (this.tvFocus === 'L307') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L307'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.choose((0)); }); })
      .onClick(() => { Haptics.tick(); this.choose((0)); })
      Text((this.opts.length > 1 ? this.opts[1] : '')).fontSize(FontSize.md).textAlign(TextAlign.Center).width('100%').constraintSize({ minHeight: Bp.isShort() ? Cell.of(36) : Cell.of(44) })   /* ★ 2026-11-12（判据 1939）：需腾 ~84px ÷ 4 个选项 = 21px/行 ⇒ 44→36 正好 */.maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      .fontColor(this.picked >= 0 && ((1) === this.ans || (1) === this.picked) ? '#FFFFFF' : this.theme.ink)
      .backgroundColor(this.bg((1))).borderRadius(Radius.md).shadow(Shadow.card)
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L315'; })
      .onBlur(() => { if (this.tvFocus === 'L315') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L315'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.choose((1)); }); })
      .onClick(() => { Haptics.tick(); this.choose((1)); })
      Text((this.opts.length > 2 ? this.opts[2] : '')).fontSize(FontSize.md).textAlign(TextAlign.Center).width('100%').constraintSize({ minHeight: Bp.isShort() ? Cell.of(36) : Cell.of(44) })   /* ★ 2026-11-12（判据 1939）：需腾 ~84px ÷ 4 个选项 = 21px/行 ⇒ 44→36 正好 */.maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      .fontColor(this.picked >= 0 && ((2) === this.ans || (2) === this.picked) ? '#FFFFFF' : this.theme.ink)
      .backgroundColor(this.bg((2))).borderRadius(Radius.md).shadow(Shadow.card)
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L323'; })
      .onBlur(() => { if (this.tvFocus === 'L323') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L323'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.choose((2)); }); })
      .onClick(() => { Haptics.tick(); this.choose((2)); })
      Text((this.opts.length > 3 ? this.opts[3] : '')).fontSize(FontSize.md).textAlign(TextAlign.Center).width('100%').constraintSize({ minHeight: Bp.isShort() ? Cell.of(36) : Cell.of(44) })   /* ★ 2026-11-12（判据 1939）：需腾 ~84px ÷ 4 个选项 = 21px/行 ⇒ 44→36 正好 */.maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      .fontColor(this.picked >= 0 && ((3) === this.ans || (3) === this.picked) ? '#FFFFFF' : this.theme.ink)
      .backgroundColor(this.bg((3))).borderRadius(Radius.md).shadow(Shadow.card)
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L331'; })
      .onBlur(() => { if (this.tvFocus === 'L331') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L331'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.choose((3)); }); })
      .onClick(() => { Haptics.tick(); this.choose((3)); })
      Text(this.msg).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).width('100%')
        .textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.sm }) {
        Button(this.picked < 0 ? TG('选一个释义') : TG('下一题 →'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk)
          .backgroundColor(Palette.primary).borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32))
          .enabled(this.picked >= 0).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L341'; })
          .onBlur(() => { if (this.tvFocus === 'L341') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L341')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.nextQ(); }); }).onClick(() => { Haptics.tap(); this.nextQ(); })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).width(96).height(Bp.isShort() ? Cell.of(32) : Cell.tap(32))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L346'; })
          .onBlur(() => { if (this.tvFocus === 'L346') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L346'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


  /** 作答后上色：正解绿、选错的那个红 */
  private bg(i: number): string {
    if (this.picked < 0) { return this.theme.surface; }
    if (i === this.ans) { return Palette.emerald; }
    if (i === this.picked) { return Palette.rose; }
    return this.theme.surface;
  }
}
