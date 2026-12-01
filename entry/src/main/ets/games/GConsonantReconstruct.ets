/**
 * 辅音重建 —— 单词里的元音被挖成下划线，靠辅音骨架 + 中文提示还原整词
 * 胜负：6 个词全部还原通关；答错或跳过扣一条命，命尽即失败
 * 进度：第几词 / 已还原数 / 生命 / 得分
 */
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Theme, Shadow, Motion, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';
const ROUNDS: number = 6; const LIVES: number = 3; const VOWELS: string = 'AEIOU';
interface Item { w: string; hint: string }
const POOL: Item[] = [
  { w: 'ELEPHANT', hint: TG('大象 🐘') }, { w: 'MOUNTAIN', hint: TG('高山 ⛰️') },
  { w: 'KITCHEN', hint: TG('厨房 🍳') }, { w: 'WINDOW', hint: TG('窗户 🪟') },
  { w: 'GIRAFFE', hint: TG('长颈鹿 🦒') }, { w: 'UMBRELLA', hint: TG('雨伞 ☂️') },
  { w: 'BICYCLE', hint: TG('自行车 🚲') }, { w: 'DOLPHIN', hint: TG('海豚 🐬') },
  { w: 'LIBRARY', hint: TG('图书馆 📚') }, { w: 'CHOCOLATE', hint: TG('巧克力 🍫') },
  { w: 'PENGUIN', hint: TG('企鹅 🐧') }, { w: 'SANDWICH', hint: TG('三明治 🥪') }
];
/** 元音换成下划线，辅音与字母总数原样保留 */
function skeleton(w: string): string {
  const out: string[] = [];
  for (let i = 0; i < w.length; i++) {
    const ch: string = w.charAt(i);
    out.push(VOWELS.indexOf(ch) >= 0 ? '_' : ch);
  }
  return out.join(' ');
}
@Component
export struct GConsonantReconstruct {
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
  @State private diffTotal: number = GameDiff.sizeNow(ROUNDS);
  @State private pulse: number = 1;   // ★ 2026-10-16 得分跳动
  /**
   * ★★★ 2026-11-08 代打「不抄答案」**顺带把题面变成显式字段**：
   *   原来 UI 直接渲染 `skeleton(this.cur().w)`（题面 = 答案算出来的），AI 只能读答案。
   *   ⇒ 把"屏幕上那串辅音骨架"存成 `skelText`（题面），UI 与 AI 都读它。
   */
  @State private skelText: string = '';
  onFinish: (r: GameResult) => void = () => {};
  @State order: number[] = []; @State qi: number = 0; @State solved: number = 0;
  @State life: number = LIVES; @State score: number = 0; @State input: string = '';
  @State msg: string = ''; @State over: boolean = false; /** ★ 动效：进度数字弹动 */ @State bump: number = 1; @State won: boolean = false;
  private startAt: number = 0; private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GConsonantReconstruct')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  private cur(): Item { return POOL[this.order[this.qi]]; }
  private reset(): void {
    this.qi = 0; this.solved = 0; this.life = LIVES; this.score = 0; this.input = '';
    this.over = false; this.won = false; this.done = false;
    this.msg = TG(TG(TG('补全元音，拼出这个单词'))); this.startAt = Date.now();
    const idx: number[] = []; const out: number[] = [];
    for (let i = 0; i < POOL.length; i++) { idx.push(i); }
    for (let i = 0; i < this.diffTotal; i++) {
      const p: number = Math.floor(Math.random() * idx.length);
      out.push(idx[p]); idx.splice(p, 1);
    }
    this.order = out;
    this.skelText = out.length > 0 ? skeleton(POOL[out[0]].w) : '';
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

  /** 用「屏幕上的辅音骨架」在 POOL 里找唯一匹配的词（不读 cur().w） */
  private aiWord(): string {
    if (this.skelText.length === 0) {
      return '';
    }
    for (let i = 0; i < POOL.length; i++) {
      if (skeleton(POOL[i].w) === this.skelText) {
        return POOL[i].w;
      }
    }
    return '';
  }

  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    // ★ 2026-11-08 代打「不抄答案」（判据 1824）：题面是**辅音骨架**（元音换成 `_`）
    //   ⇒ 拿屏幕上的骨架去 `POOL` 里匹配（12 个词的骨架**互不重复**，模拟已验证）⇒ 唯一解
    const want: string = this.aiWord();
    if (want.length === 0) {
      return false;              // 匹配不到 ⇒ 停手（不读 cur().w）
    }
    this.autoSubmit(want);
    return !this.over;
  }

  // 答案就在 this.cur().w（submit 比的就是 guess === cur().w）
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const it: Item = this.cur();
    return Hint.make([],
      TG2('答案是「{0}」（{1}）', it.w, it.hint),
      'The answer is "' + it.w + '"', t0);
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

  private autoSubmit(s: string): void {
    this.input = s;
    this.submit();
  }

  private submit(): void {
    if (this.over) { return; }
    const guess: string = this.input.trim().toUpperCase();
    this.input = '';
    if (guess.length === 0) { return; }
    if (guess === this.cur().w) {
      this.solved = this.solved + 1; this.score = this.score + 120; this.pulse = 1.045; setTimeout(() => { this.pulse = 1; }, 110);
      this.msg = TG2('✅ {0} —— 正确！', this.cur().w);
      this.nextQ();
    } else {
      this.life = this.life - 1;
      this.msg = TG2('❌ 「{0}」不对，还剩 {1} 条命', guess, String(this.life));
      if (this.life <= 0) { this.end(); }
    }
  }
  private skip(): void {
    if (this.over) { return; }
    this.life = this.life - 1; this.input = '';
    this.msg = TG2('⏭ 跳过：答案是 {0}', this.cur().w);
    if (this.life <= 0) { this.end(); return; }
    this.nextQ();
  }
  /** 换词时把上一个词的长度报进度，玩家能对上下题 */
  /** ★ 弹一下 */
  private doBump(): void {
    this.bump = 1.14;
    setTimeout(() => { this.bump = 1; }, 150);
  }

  private nextQ(): void {
    if (this.qi + 1 >= this.diffTotal) { this.end(); return; }
    this.qi = this.qi + 1;
    this.skelText = this.qi < this.order.length ? skeleton(POOL[this.order[this.qi]].w) : '';
    this.doBump();   // ★ 弹一下
    this.msg = TG2('{0}　｜　下一词：{1} 个字母', this.msg, String(this.cur().w.length));
  }
  private end(): void {
    this.over = true; this.won = this.solved >= this.diffTotal;
    this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("还原 {0} / {1}", this.solved, this.diffTotal);
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'consonant_reconstruct', solved: this.won, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.solved };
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
        Text((TG('进度'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).scale({ x: this.pulse, y: this.pulse }).animation({ duration: Motion.fast, curve: Motion.snap() }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((Math.min(this.qi + 1, this.diffTotal) + '/' + this.diffTotal)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.sky))
// ★ 动效：进度一变就弹一下
.scale({ x: this.bump, y: this.bump })
.animation({ duration: Motion.fast, curve: Motion.spring() })
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG(TG('还原')))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).textOverflow({ overflow: TextOverflow.Ellipsis }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.solved), this.langCode)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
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
        Text(this.cur().hint).fontSize(FontSize.md).fontColor(this.theme.inkSoft)
        Text(this.skelText).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold)
          .fontColor(Accent.textOn(this.theme.isDark, Palette.primary))
        Text(TG2("共 {0}", this.cur().w.length)).fontSize(FontSize.xxs)
          .fontColor(this.theme.inkFaint)
      }
      .width('100%').padding(Space.lg).backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg).shadow(Shadow.card)
      Row({ space: Space.sm }) {
        TextInput({ text: this.input, placeholder: TG('输入完整单词') })
          .placeholderFont({ size: FontSize.sm }).placeholderColor(this.theme.inkFaint)
          .fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surface)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(40))
          .padding({ left: Space.sm, right: Space.sm })
          .onChange((v: string) => { this.input = v; }).onSubmit(() => { this.submit(); })
        Button(TG('提交'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.emerald)).backgroundColor(Palette.emerald)
          .borderRadius(Radius.md).width(84).height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).enabled(!this.over)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L323'; })
          .onBlur(() => { if (this.tvFocus === 'L323') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L323'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.submit(); }); })
          .onClick(() => { Haptics.tap(); this.submit(); })
      }
      .width('100%')
      Text(this.msg).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).width('100%')
        .textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.sm }) {
        Button(TG('跳过（-1 命）'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(40) : Cell.tap(40))
          .enabled(!this.over).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L335'; })
          .onBlur(() => { if (this.tvFocus === 'L335') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L335')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.skip(); }); }).onClick(() => { Haptics.tap(); this.skip(); })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
          .borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L338'; })
          .onBlur(() => { if (this.tvFocus === 'L338') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L338')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')
      Text(TG('提示：下划线是被人挖走的元音，字母总数照原样保留'))
        // ★ 2026-11-09：矮屏不渲染说明行（A1 可删，判据 1853/1867）
        .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

}
