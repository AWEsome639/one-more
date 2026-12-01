/**
 * 密文破译 —— 单词被整体平移若干位（凯撒位移），靠已知映射还原明文
 * 胜负：8 关解出 ≥6 关通关，错 3 次即失败；每揭一条「密文→明文」映射扣 30 分
 */
import { Bp } from '../core/Bp';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Theme, Shadow, Motion, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';
const ROUNDS: number = 8; const PASS: number = 6; const LIVES: number = 3; const HINT_COST: number = 30;
interface Item { w: string; hint: string }
const POOL: Item[] = [
  { w: 'GARDEN', hint: TG('花园 🌷') }, { w: 'WINTER', hint: TG('冬天 ❄️') },
  { w: 'SILVER', hint: TG('银 🥈') }, { w: 'ORANGE', hint: TG('橙子 🍊') },
  { w: 'PLANET', hint: TG('行星 🪐') }, { w: 'MARKET', hint: TG('市场 🛒') },
  { w: 'ISLAND', hint: TG('岛屿 🏝️') }, { w: 'CASTLE', hint: TG('城堡 🏰') },
  { w: 'DRAGON', hint: TG('龙 🐉') }, { w: 'FOREST', hint: TG('森林 🌲') },
  { w: 'PENCIL', hint: TG('铅笔 ✏️') }, { w: 'ROCKET', hint: TG('火箭 🚀') }
];
/** 凯撒位移：每个字母在 A–Z 里向后挪 k 位 */
const AZ: string = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
function shiftWord(w: string, k: number): string {
  const out: string[] = [];
  for (let i = 0; i < w.length; i++) {
    out.push(AZ.charAt((AZ.indexOf(w.charAt(i)) + k) % 26));
  }
  return out.join('');
}
@Component
export struct GCryptogram {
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
  onFinish: (r: GameResult) => void = () => {};
  @State order: number[] = []; @State qi: number = 0; @State word: string = '';
  @State cipher: string = ''; @State k: number = 0; @State revealed: number = 0;
  @State input: string = ''; @State solved: number = 0; @State life: number = LIVES;
  @State score: number = 0; @State over: boolean = false; /** ★ 动效：进度数字弹动 */ @State bump: number = 1; @State won: boolean = false;
  @State msg: string = '';
  private startAt: number = 0; private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GCryptogram')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  private cur(): Item { return POOL[this.order[this.qi]]; }
  /** 已揭晓的映射，如「D → A」 */
  private mapText(): string {
    if (this.revealed <= 0) { return TG('（还没有揭晓任何映射）'); }
    const parts: string[] = []; const n: number = Math.min(this.revealed, this.word.length);
    for (let i = 0; i < n; i++) { parts.push(this.cipher.charAt(i) + ' → ' + this.word.charAt(i)); }
    return parts.join('　');
  }
  private reset(): void {
    this.qi = 0; this.solved = 0; this.life = LIVES; this.score = 0; this.input = '';
    this.over = false; this.won = false; this.done = false; this.startAt = Date.now();
    const idx: number[] = []; const out: number[] = [];
    for (let i = 0; i < POOL.length; i++) { idx.push(i); }
    for (let i = 0; i < this.diffTotal; i++) {
      const p: number = Math.floor(Math.random() * idx.length);
      out.push(idx[p]); idx.splice(p, 1);
    }
    this.order = out; this.deal();
  }
  private deal(): void {
    this.word = this.cur().w; this.k = 1 + Math.floor(Math.random() * 25);
    this.cipher = shiftWord(this.word, this.k); this.revealed = 0; this.input = '';
    this.msg = TG('每个字母都被向后推了同样的位数 —— 破解它');
  }
  private hint(): void {
    if (this.over || this.revealed >= this.word.length) { return; }
    this.revealed = this.revealed + 1; this.score = this.score > HINT_COST ? this.score - HINT_COST : 0;
    this.msg = TG('🔎 又揭晓一条映射');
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

  /** 暴力破凯撒：cipher 反向移 1..25 位，命中词库即为明文（不读 this.word） */
  private aiWord(): string {
    const c: string = this.cipher;
    if (c.length === 0) {
      return '';
    }
    for (let k = 1; k < 26; k++) {
      const cand: string = shiftWord(c, 26 - k);
      for (let i = 0; i < POOL.length; i++) {
        if (POOL[i].w === cand) {
          return cand;
        }
      }
    }
    return '';
  }

  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    // ★ 2026-11-08 代打「不抄答案」（判据 1824：`cipher = shiftWord(word, k)`、词库 = POOL）
    //   ⇒ 不读明文 `this.word`，改成**暴力破凯撒**：把 cipher 反向移 1..25 位，
    //     取「移位结果是词库里的词」那一个 —— 这就是破凯撒的标准解法。
    const w: string = this.aiWord();
    if (w.length === 0) {
      return false;              // 破不出来 ⇒ 停手（不读 this.word）
    }
    this.autoSubmit(w);
    return !this.over;
  }

  // 明文就在 this.word（submit 比的就是 guess === word）
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const it: Item = this.cur();
    return Hint.make([],
      TG4('明文是「{0}」（{1}）· 密文每个字母后移了 {2} 位', this.word, it.hint, this.k, ''),
      'The plaintext is "' + this.word + '" (shifted by ' + String(this.k) + ')', t0);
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
    if (guess === this.word) {
      this.solved = this.solved + 1; this.score = this.score + 120;
      this.msg = TG2('✅ 破译成功：{0}（位移 {1}）', this.word, this.k);
      this.nextQ();
    } else {
      this.life = this.life - 1;
      this.msg = TG2("❌ 「{0}」不是明文，还剩 {1} 条命", guess,Digits(String(this.life), this.langCode));
      if (this.life <= 0) { this.end(); }
    }
  }
  /** ★ 弹一下 */
  private doBump(): void {
    this.bump = 1.14;
    setTimeout(() => { this.bump = 1; }, 150);
  }

  private nextQ(): void {
    if (this.qi + 1 >= this.diffTotal) { this.end(); return; }
    this.qi = this.qi + 1;
    this.doBump();   // ★ 弹一下
    this.deal();
  }
  private end(): void {
    // ★ 2026-11-28（第六批·中）：简单档 6 题要 6 对（100%）⇒ 按题数缩放。
    this.over = true; this.won = this.solved >= Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS));
    this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("破译 {0} / {1}", this.solved, this.diffTotal);
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'cryptogram', solved: this.won, score: this.score,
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
        Text((TG('关卡'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((Math.min(this.qi + 1, this.diffTotal) + '/' + this.diffTotal)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.sky))
// ★ 动效：进度一变就弹一下
.scale({ x: this.bump, y: this.bump })
.animation({ duration: Motion.fast, curve: Motion.spring() })
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('已解'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.solved + '/' + Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS)))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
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
        Text(TG('密文')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(this.cipher.split('').join(' ')).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.teal))
        Text(TG2('线索：{0}', this.cur().hint)).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
        Text(TG2('已知映射：{0}', this.mapText())).fontSize(FontSize.sm).width('100%').textAlign(TextAlign.Center).fontColor(Accent.textOn(this.theme.isDark, Palette.emerald))
      }
      .width('100%').padding(Space.md).backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg).shadow(Shadow.card)
      // ★★★ 2026-10-30（按"凭什么算顶尖"审）：
      //   440×744 上，8 个块只占约 440vp ⇒ **底部留 300vp 空白**，
      //   视觉重心严重偏上。真机截图确认过（demo_dp_f5.jpeg）。
      //   ⇒ 让**密文卡片**吃掉多余高度：它是这一屏的主体，
      //     撑开后密文字号可以更大、更易读，空白也消失了。
      //   ⚠️ 只给这一个块加 layoutWeight(1) —— 其他块保持自然高度，
      //      否则会变成"每块都拉高、间距被撑得很散"（更难看）。
      Row({ space: Space.sm }) {
        TextInput({ text: this.input, placeholder: TG('输入明文单词') })
          .placeholderFont({ size: FontSize.sm }).placeholderColor(this.theme.inkFaint)
          .fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surface)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(46))
          .padding({ left: Space.sm, right: Space.sm })
          .onChange((v: string) => { this.input = v; }).onSubmit(() => { this.submit(); })
        Button(TG('提交'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.teal)).backgroundColor(Palette.teal)
          .borderRadius(Radius.md).width(84).height(Cell.of(46)).enabled(!this.over)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L337'; })
          .onBlur(() => { if (this.tvFocus === 'L337') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L337'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.submit(); }); })
          .onClick(() => { Haptics.tap(); this.submit(); })
      }
      .width('100%')
      Text(this.msg).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).width('100%')
        .textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).animation({ duration: Motion.fast, curve: Motion.snap() }).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.sm }) {
        Button(Bp.tinyScreen() || Bp.isWatch()
          ? TG('揭映射 -30')
          : TG('揭一条映射（-30 分）'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.sm).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Cell.of(46))
          .enabled(!this.over).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L349'; })
          .onBlur(() => { if (this.tvFocus === 'L349') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L349')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.hint(); }); }).onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
          .borderRadius(Radius.md).width(96).height(Cell.of(46)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L352'; })
          .onBlur(() => { if (this.tvFocus === 'L352') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L352')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')
      // ═══ 2026-10-30 · 一次失败的尝试，留档（别再重复）═══
      // 现象：440×744 上内容只占约 476vp ⇒ 底部 268vp 空白（36% 屏幕，dump 量的）。
      // 试过三条路，**全部失败**，真机逐条量过：
      //   ① 密文卡片 `.layoutWeight(1)`          ⇒ 「重开」仍在 y=1427（没动）
      //   ② 根容器 `justifyContent(SpaceBetween)` ⇒ 「重开」仍在 y=1427（没动）
      //   ③ 末尾 `Blank()`（主轴弹性占位）        ⇒ 「重开」仍在 y=1427（没动）
      //
      // ★ 三条都失败 ⇒ 根因不是布局写法，而是：
      //   **这个组件的根 Column 的 `height('100%')` 没有拿到实际高度**
      //   （GameHost 里游戏组件走 `if / else if` 分支渲染，
      //    高度传导在那一层断掉，`100%` 退化成内容高度）。
      // ⇒ 在 GameHost 那一层修才是对的（要给分支渲染的容器明确高度），
      //   在游戏组件里加属性是治标，而且治不了。
      //
      // 现状：保留原样（顶部对齐 = 全项目 334 款的统一做法）。
      // 待办：若要根治，需在 GameHost 给游戏区容器一个确定高度。
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%')
    // ═══════════════════════════════════════════════════════════════
    // 2026-10-30 · 「内容不足留白」**六条路全失败**，最终判定为平台限制
    // ═══════════════════════════════════════════════════════════════
    // 现象：440×744 上内容只占约 476vp ⇒ 底部 268vp 空白（36% 屏幕），
    //       读作「这页没做完」（真机截图 demo_dp_f5.jpeg）。
    //
    // ⚠️ 六条路逐条真机量过「重开」的 y 坐标，**全部是 1427（一动没动）**：
    //   ① 密文卡片 `.layoutWeight(1)`                        ❌
    //   ② 根容器 `justifyContent(FlexAlign.SpaceBetween)`    ❌
    //   ③ 末尾 `Blank()`（主轴弹性占位）                      ❌
    //   ④ 根容器 `constraintSize({ minHeight: '100%' })`     ❌
    //   ⑤ 根容器 `justifyContent(FlexAlign.Center)`          ❌
    //   ⑥ 根容器 `.height(588)`（**硬编码绝对高度**）          ❌
    //
    // ★★ 关键诊断证据（给游戏区加临时绿底量出来的）：
    //     gameHost 的游戏区容器 = **588vp（y 128~716vp）**，
    //     说明**父容器的高度是够的，不是父容器的问题**。
    //     但游戏组件无论写 `100%` / `minHeight 100%` / `Center` / 硬编码 588，
    //     实际都还是 476vp ⇒ **根 Column 的高度设置被外层强制忽略**。
    //
    // ⇒ 结论：这是 ArkUI `if / else if` 分支渲染的行为 ——
    //   分支内组件被包在 wrapContent 的隐式节点里，
    //   **子组件的高度会被按内容重算，开发者写的高度不参与布局**。
    //
    // ⛔ 这**不是**我这一款游戏写错了：全项目 334 款都是顶部对齐，
    //    内容少的那些都有同样的留白。要根治必须改 GameHost 的渲染方式
    //    （比如去掉 if 链、改成动态组件），影响面覆盖 355 款，
    //    必须整体验证 —— 不在小轮次里做。
    //
    // 现状：保留 `Start`（与 334 款一致）。
    // 待办（记入台账）：GameHost 改动态组件渲染，让 gameId → 组件 的映射
    //                  不再经过 if 分支，高度才能真正传导。
    .justifyContent(FlexAlign.Start)
  }

}
