/**
 * 元音重建 —— 单词里的元音在 AEIOU 里被整体挪了若干格，点亮元音把它一格一格转回来
 * 胜负：题数（简单 4/普通 6/困难 8）里还原 ≥ 通关线（3/5/7）个通关
 *       ★ 通关线原来固定 5，但简单档只有 4 个词 ⇒ 数学上不可能赢；改为随题数换算（passNeed）。
 *       进度：第几词 / 已还原 / 剩余步数 / 得分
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
import { Digits, I18n } from '../core/I18n';
import { Tv } from '../core/Tv';

const ROUNDS: number = 6; const PASS: number = 5; const VOWELS: string = 'AEIOU'; const FEED_MS: number = 900;

interface VW { w: string; gloss: string }

/**
 * ★ 2026-11-26（内容本地化）：中文表 + 英文表分开；中文 call-time 求值，非中文走英文，
 *   按语言缓存（避免每帧重建）。英文表见下；w/word 保持原样，只换释义字段。
 */
function zhBank(): VW[] {
  return [
  { w: 'MUSIC', gloss: '音乐 🎵' }, { w: 'GARDEN', gloss: '花园 🌷' }, { w: 'PENCIL', gloss: TG('铅笔 ✏️') },
  { w: 'CASTLE', gloss: TG('城堡 🏰') }, { w: 'RIVER', gloss: '河流 🏞️' }, { w: 'TIGER', gloss: '老虎 🐯' },
  { w: 'WINTER', gloss: TG('冬天 ❄️') }, { w: 'DOCTOR', gloss: '医生 🩺' }, { w: 'PLANET', gloss: '行星 🪐' },
  { w: 'MARKET', gloss: TG('市场 🛒') }, { w: 'SUMMER', gloss: '夏天 ☀️' }, { w: 'ROBOT', gloss: '机器人 🤖' },
  { w: 'CANDLE', gloss: '蜡烛 🕯️' }, { w: 'SILVER', gloss: TG('银 🥈') }, { w: 'WINDOW', gloss: '窗户 🪟' },
  { w: 'BRIDGE', gloss: '桥 🌉' }, { w: 'KITCHEN', gloss: TG('厨房 🍳') }, { w: 'MONKEY', gloss: '猴子 🐒' }
];
}

const BANK_EN: VW[] = [
  { w: 'MUSIC', gloss: 'tunes you listen to 🎵' }, { w: 'GARDEN', gloss: 'where flowers and herbs grow 🌷' },
  { w: 'PENCIL', gloss: 'graphite stick you write with ✏️' }, { w: 'CASTLE', gloss: 'stone home for a king 🏰' },
  { w: 'RIVER', gloss: 'water flowing to the sea 🏞️' }, { w: 'TIGER', gloss: 'big striped cat 🐯' },
  { w: 'WINTER', gloss: 'the coldest season ❄️' }, { w: 'DOCTOR', gloss: 'someone who treats the sick 🩺' },
  { w: 'PLANET', gloss: 'a world orbiting a star 🪐' }, { w: 'MARKET', gloss: 'where people go shopping 🛒' },
  { w: 'SUMMER', gloss: 'the hottest season ☀️' }, { w: 'ROBOT', gloss: 'a machine that moves by itself 🤖' },
  { w: 'CANDLE', gloss: 'wax with a burning flame 🕯️' }, { w: 'SILVER', gloss: 'shiny grey metal, second place 🥈' },
  { w: 'WINDOW', gloss: 'glass in a wall to look through 🪟' }, { w: 'BRIDGE', gloss: 'it carries a road over water 🌉' },
  { w: 'KITCHEN', gloss: 'the room where you cook 🍳' }, { w: 'MONKEY', gloss: 'climbing ape with a long tail 🐒' }
];

let bankLang: string = '';
let bankCache: VW[] = [];

function bank(): VW[] {
  const l: string = I18n.current();
  if (bankLang !== l) {
    bankLang = l;
    bankCache = (l === 'zh' || l === 'zh-Hant') ? zhBank() : BANK_EN;
  }
  return bankCache;
}

function isVowel(ch: string): boolean { return VOWELS.indexOf(ch) >= 0; }

function vowelCount(w: string): number {
  let n: number = 0;
  for (let i = 0; i < w.length; i++) { if (isVowel(w.charAt(i))) { n = n + 1; } }
  return n;
}

/** 每个元音在 AEIOU 里往后挪 shift 格（循环），辅音不动 */
function encodeWord(w: string, shift: number): string {
  const out: string[] = [];
  for (let i = 0; i < w.length; i++) {
    const ch: string = w.charAt(i); const k: number = VOWELS.indexOf(ch);
    out.push(k < 0 ? ch : VOWELS.charAt((k + shift) % 5));
  }
  return out.join('');
}

/** 往前转一格：A→U，E→A，I→E，O→I，U→O */
function backOne(ch: string): string {
  const k: number = VOWELS.indexOf(ch);
  return k < 0 ? ch : VOWELS.charAt((k + 4) % 5);
}
/** 从 0..total-1 中随机取 k 个互不相同的下标 */
function pickIndexes(total: number, k: number): number[] {
  const pool: number[] = []; const out: number[] = [];
  for (let i = 0; i < total; i++) { pool.push(i); }
  while (out.length < k) { const j: number = Math.floor(Math.random() * pool.length); out.push(pool[j]); pool.splice(j, 1); }
  return out;
}

@Component
export struct GVowelReconstruct {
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

  @State private order: number[] = []; @State private qi: number = 0;
  @State private letters: string[] = []; @State private stepsLeft: number = 0;
  @State private solvedCount: number = 0; @State private score: number = 0;
  /** ★ 2026-10-15 得分跳动 */
  @State private scorePulse: number = 1;
  @State private msg: string = ''; @State private over: boolean = false;
  @State private won: boolean = false; @State private pressed: number = -1;

  private startAt: number = 0; private feed: number = -1; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GVowelReconstruct')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  aboutToDisappear(): void { if (this.feed >= 0) { clearTimeout(this.feed); this.feed = -1; } }

  private cur(): VW { return bank()[this.order[this.qi]]; }
  private reset(): void {
    if (this.feed >= 0) { clearTimeout(this.feed); this.feed = -1; }
    this.order = pickIndexes(bank().length, this.diffTotal);
    this.qi = 0; this.solvedCount = 0; this.score = 0; this.over = false; this.won = false;
    this.done = false; this.pressed = -1; this.startAt = Date.now(); this.load();
  }
  private load(): void {
    const word: VW = this.cur(); const shift: number = 1 + Math.floor(Math.random() * 3);
    this.letters = encodeWord(word.w, shift).split('');
    this.stepsLeft = vowelCount(word.w) * 3 + 3; this.msg = TG('点亮元音，一格一格转回来');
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
    if (this.feed >= 0) {
      return true;
    }
    this.tap(this.letters.map((ch: string, i: number) => (isVowel(ch) && ch !== this.cur().w.charAt(i)) ? i : -1).filter((v: number) => v >= 0)[0]);
    return !this.over;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const w: VW = this.cur();
    return Hint.make([],
      TG2('要还原成「{0}」（{1}）', w.w, w.gloss),
      TG2('The word should become "{0}"', w.w), t0);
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
    if (this.over || this.feed >= 0) { return; }
    const ch: string = this.letters[i];
    if (!isVowel(ch)) { return; }
    const next: string[] = this.letters.slice(); next[i] = backOne(ch);
    this.letters = next; this.stepsLeft = this.stepsLeft - 1;
    if (this.score >= 10) { this.score = this.score - 10; }
    const word: VW = this.cur();
    if (next.join('') === word.w) {
      this.solvedCount = this.solvedCount + 1; this.score = this.score + 150; this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
      this.msg = '✅ ' + word.w + '　' + word.gloss;
      this.feed = setTimeout(() => { this.feed = -1; this.next(); }, FEED_MS);
      return;
    }
    if (this.stepsLeft <= 0) {
      this.msg = TG2('⌛ 步数用完，答案是 {0}', word.w);
      this.feed = setTimeout(() => { this.feed = -1; this.next(); }, FEED_MS * 2);
      return;
    }
    this.msg = TG2("还剩 {0} 步",Digits(String(this.stepsLeft), this.langCode));
  }
  private next(): void {
    if (this.qi + 1 >= this.diffTotal) { this.end(); return; }
    this.qi = this.qi + 1; this.load();
  }
  /**
   * ★ 2026-10-28 修正：通关线不能是常量 —— 题数按难度变（简单 4 / 普通 6 / 困难 8），
   *   原来固定 PASS=5，简单档最多只能还原 4 个 ⇒ 数学上不可能赢。
   *   公式 = min(题数, PASS + (题数 - ROUNDS))：简单 4→3、普通 6→5、困难 8→7。
   *   每个词都能还原（步数 = 元音数×3+3 ≥ 需要的最大步数 元音数×3），所以「实际能拿到的最大值 = 题数」。
   */
  private passNeed(): number {
    const v: number = PASS + (this.diffTotal - ROUNDS);
    return Math.max(1, Math.min(this.diffTotal, v));
  }
  private end(): void {
    if (this.done) { return; }
    this.done = true; this.over = true; this.won = this.solvedCount >= this.passNeed();
    this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("还原 {0}/{1}", this.solvedCount, this.diffTotal);
    const r: GameResult = { gameId: 'vowel_reconstruct', solved: this.won, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.solvedCount };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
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
      Row({ space: Space.sm }) {
        Text(TG2('词 {0}/{1}　还原 {2}', Math.min(this.qi + 1, this.diffTotal), this.diffTotal, this.solvedCount)
          + TG2('　步数 {0}',Digits(String(this.stepsLeft), this.langCode))).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).layoutWeight(1)
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.xl)
        // ★ 得分跳动
        .scale({ x: this.scorePulse, y: this.scorePulse })
        .animation({ duration: Motion.fast, curve: Motion.spring() }).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.amber))
      }.width('100%').padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      Column({ space: Space.sm }) {
        Text(TG2('释义：{0}', this.cur().gloss)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        Row({ space: Space.xs }) {
          ForEach(this.letters, (ch: string, i: number) => { this.letterTile(ch, i) },
            (ch: string, i: number) => 'v' + i + ch)
        }.width('100%')
        Text(TG('点元音字母：A→U，E→A，I→E，O→I，U→O')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      }.width('100%').padding(Space.md).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
      Row({ space: Space.md }) {
        Text(this.msg).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).layoutWeight(1).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).animation({ duration: Motion.fast, curve: Motion.snap() })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
          .borderRadius(Radius.md).width(88).height(Cell.tap(44)).onClick(() => { Haptics.tap(); this.reset(); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L327'; })
          .onBlur(() => { if (this.tvFocus === 'L327') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L327'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      }.width('100%')
      Text(TG('提示：元音被整体挪过 1～3 格，辅音位置没动')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }
  @Builder
  letterTile(ch: string, i: number) {
    Text(ch).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
      .fontColor(isVowel(ch) ? Accent.inkOn(isVowel(ch) ? Palette.primary : this.theme.surfaceAlt) : this.theme.inkFaint)
      .layoutWeight(1).height(Cell.of(46)).borderRadius(Radius.sm)
      .backgroundColor(isVowel(ch) ? Palette.primary : this.theme.surfaceAlt)
      .scale({ x: this.pressed === i ? Motion.pressScale : 1, y: this.pressed === i ? Motion.pressScale : 1 })
      .animation({ duration: Motion.fast, curve: Motion.snap() }).onClick(() => { Haptics.tick(); this.tap(i); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L346'; })
      .onBlur(() => { if (this.tvFocus === 'L346') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L346', Radius.sm))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap(i); }); })
      .onTouch((e: TouchEvent) => { if (e.type === TouchType.Down) { this.pressed = i; } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) { this.pressed = -1; } })
  }
}
