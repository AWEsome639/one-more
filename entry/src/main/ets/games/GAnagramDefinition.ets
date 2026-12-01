/**
 * 字谜定义 —— 看中文释义，按顺序点字母把单词拼回来
 * 胜负：6 题答对 ≥4 ⇒ 通关｜进度：题号 / 答对 / 每题倒计时（点错罚 3 秒） */
import { Hint, HintResult } from '../ai/Hint';
import { Sec, I18n } from '../core/I18n';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const QN: number = 6; const PASS: number = 4;
const LIMIT_MS: number = 20000; const TICK_MS: number = 100;
const PENALTY_MS: number = 3000; const FEED_MS: number = 800;
const EIGHT: number[] = [0, 1, 2, 3, 4, 5, 6, 7];
interface AnaQ { word: string; def: string }
/**
 * ★ 2026-11-26（内容本地化）：中文表 + 英文表分开；中文 call-time 求值，非中文走英文，
 *   按语言缓存（避免每帧重建）。英文表见下；w/word 保持原样，只换释义字段。
 */
function zhBank(): AnaQ[] {
  return [
  { word: 'ORANGE', def: '橙子；橙色' }, { word: 'GARDEN', def: TG('花园') }, { word: 'WINTER', def: TG('冬天') }, { word: 'PLANET', def: '行星' },
  { word: 'SILVER', def: '银；银色的' }, { word: 'MARKET', def: '市场' }, { word: 'BRIDGE', def: TG('桥') }, { word: 'CASTLE', def: '城堡' },
  { word: 'PENCIL', def: TG('铅笔') }, { word: 'CLOUD', def: '云' }, { word: 'MUSIC', def: '音乐' }, { word: 'RIVER', def: TG('河流') }
];
}

const BANK_EN: AnaQ[] = [
  { word: 'ORANGE', def: 'citrus fruit; its colour' }, { word: 'GARDEN', def: 'where flowers are planted' },
  { word: 'WINTER', def: 'the coldest season' }, { word: 'PLANET', def: 'a world orbiting a star' },
  { word: 'SILVER', def: 'shiny grey metal; its colour' }, { word: 'MARKET', def: 'where things are bought and sold' },
  { word: 'BRIDGE', def: 'it spans water or a valley' }, { word: 'CASTLE', def: 'fortified stone home of a lord' },
  { word: 'PENCIL', def: 'it writes and can be rubbed out' }, { word: 'CLOUD', def: 'white or grey shape in the sky' },
  { word: 'MUSIC', def: 'organised sound; tunes' }, { word: 'RIVER', def: 'water running to the sea' }
];

let bankLang: string = '';
let bankCache: AnaQ[] = [];

function bank(): AnaQ[] {
  const l: string = I18n.current();
  if (bankLang !== l) {
    bankLang = l;
    bankCache = (l === 'zh' || l === 'zh-Hant') ? zhBank() : BANK_EN;
  }
  return bankCache;
}

/** 从 0..total-1 里随机取 k 个互不相同的下标 */
function pickIndexes(total: number, k: number): number[] {
  const out: number[] = [];
  while (out.length < k) {
    const j: number = Math.floor(Math.random() * total);
    if (out.indexOf(j) < 0) { out.push(j); }
  }
  return out;
}
function shuffleStr(arr: string[]): string[] {
  const out: string[] = arr.slice();
  for (let i = out.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: string = out[i]; out[i] = out[j]; out[j] = t;
  }
  return out;
}
@Component
export struct GAnagramDefinition {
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
  onFinish: (r: GameResult) => void = () => {};

  @State queue: number[] = []; @State letters: string[] = []; @State picked: number[] = [];
  @State qIndex: number = 0; @State right: number = 0; @State score: number = 0;
  @State leftMs: number = this.diffTotal; @State msg: string = '';
  @State over: boolean = false; @State won: boolean = false;
  private startAt: number = 0; private roundAt: number = 0;
  private timer: number = -1; private feed: number = -1; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = AppClock.netNow(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GAnagramDefinition')) {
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
  private reset(): void {
    this.stop();
    this.queue = pickIndexes(bank().length, QN);
    this.qIndex = 0; this.right = 0; this.score = 0; this.over = false; this.won = false;
    this.done = false; this.startAt = AppClock.netNow(); this.load();
    this.timer = setInterval(() => { this.tick(); }, TICK_MS);
  }
  private load(): void {
    this.letters = shuffleStr(this.curWord().split(''));
    this.picked = []; this.leftMs = this.diffTotal; this.roundAt = AppClock.netNow(); this.msg = TG('把字母拼回这个单词');
  }
  private cur(): AnaQ { return this.qIndex >= QN ? bank()[0] : bank()[this.queue[this.qIndex]]; }
  /** ★ 2026-11-08 变位词求解：给定字母排序后与词库比对（不读答案） */
  private aiSolve(): string {
    const key: string = this.aiKey(this.letters.join(''));
    for (let i = 0; i < bank().length; i++) {
      const w: string = bank()[i].word;
      if (w.length === this.letters.length && this.aiKey(w) === key) {
        return w;
      }
    }
    return '';
  }

  private aiKey(s: string): string {
    const arr: string[] = s.split('');
    arr.sort();
    return arr.join('');
  }

  private curWord(): string { return this.qIndex >= QN ? '' : this.cur().word; }
  private guess(): string { return this.picked.map((k: number) => this.letters[k]).join(''); }
  private tick(): void {
    if (AppClock.isPaused() || this.over || this.feed >= 0) { return; }
    const gap: number = AppClock.netNow() - this.roundAt;
    this.leftMs = gap >= this.diffTotal ? 0 : this.diffTotal - gap;
    if (gap >= this.diffTotal) { this.msg = TG2('⌛ 超时，答案是 {0}', this.curWord()); this.picked = []; this.advance(); }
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
    // ★ 2026-11-08（ai-fixer-a）**不再读 curWord()（答案）**：用给出的字母做**变位词匹配**。
    const w: string = this.aiSolve();
    if (w.length === 0) {
      return false;
    }
    const want: string = w.charAt(this.picked.length);
    const idxs: number[] = this.letters.map((ch: string, i: number) => (ch === want && this.picked.indexOf(i) < 0) ? i : -1).filter((v: number) => v >= 0);
    if (idxs.length === 0) {
      return false;
    }
    this.tap(idxs[0]);
    return !this.over;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const w: string = this.curWord();
    // ★ 单词里可能有重复字母（RIVER 有两个 R）⇒ 必须跳过已经点过的位置
    const cs: number[] = [];
    const used: number[] = [];
    for (let i = 0; i < w.length; i++) {
      for (let k = 0; k < this.letters.length; k++) {
        if (this.letters[k] === w.charAt(i) && used.indexOf(k) < 0) {
          cs.push(k);
          used.push(k);
          break;
        }
      }
    }
    return Hint.make(cs,
      TG2('答案是「{0}」', w),
      TG2('The answer is "{0}"', w), t0);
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
    if (this.over || this.feed >= 0 || i >= this.letters.length || this.picked.indexOf(i) >= 0) { return; }
    this.picked = this.picked.concat([i]);
    if (this.picked.length >= this.curWord().length) { this.check(); }
  }
  private check(): void {
    const word: string = this.curWord();
    if (this.guess() === word) {
      const gain: number = 100 + Math.floor(this.leftMs / 100);
      this.right = this.right + 1; this.score = this.score + gain;
      this.msg = TG2('✅ {0} 正确！+{1}', word, gain); this.picked = []; this.advance();
      return;
    }
    this.msg = TG('❌ 拼错了，再试一次'); this.picked = [];
    const keep: number = this.leftMs - PENALTY_MS > 600 ? this.leftMs - PENALTY_MS : 600;
    this.leftMs = keep; this.roundAt = AppClock.netNow() - (this.diffTotal - keep);
  }
  private advance(): void {
    this.qIndex = this.qIndex + 1;
    if (this.qIndex >= QN) {
      this.over = true; this.won = this.right >= PASS;
      this.msg = this.won ? TG2('🎉 通关：答对 {0} / {1}', this.right, QN) : TG2('💤 结束：答对 {0} / {1}', this.right, QN); this.finish(this.won);
      return;
    }
    this.feed = setTimeout(() => { this.feed = -1; this.load(); }, FEED_MS);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'anagram_definition', solved: solved, score: this.score, durationMs: AppClock.netNow() - this.startAt, levelReached: this.right };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  private bar(): string {
    return TG('题 ') + Math.min(this.qIndex + 1, QN) + '/' + QN + TG('　答对 ') + this.right + TG('　剩余 ') + (this.leftMs / 1000).toFixed(1) + Sec();
  }
  private answerText(): string {
    const w: string = this.curWord(); const parts: string[] = [];
    for (let i = 0; i < w.length; i++) { parts.push(i < this.picked.length ? this.letters[this.picked[i]] : '·'); }
    return parts.join(' ');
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
      Text(this.bar()).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(Palette.rose)
        .width('100%').textAlign(TextAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      Column({ space: Space.xs }) {
        Text(this.qIndex >= QN ? TG('本局结束') : this.cur().def).fontSize(FontSize.xl).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(TG2("共 {0} 个字母　点字母拼词", this.curWord().length)).fontSize(FontSize.xs).fontColor(this.theme.inkFaint).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%').padding(Space.md).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.lg)
      Text(this.answerText()).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(Palette.rose)
        .width('100%').textAlign(TextAlign.Center).height(Cell.of(44))
      Row({ space: Space.xs }) {
        ForEach(EIGHT, (i: number) => { this.letterBtn(i) }, (i: number) => 'L' + i)
      }.width('100%')
      Row({ space: Space.sm }) {
        Button(TG('退一格'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L313'; })
          .onBlur(() => { if (this.tvFocus === 'L313') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L313')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.picked = this.picked.slice(0, this.picked.length - 1); }); }).onClick(() => { Haptics.tap(); this.picked = this.picked.slice(0, this.picked.length - 1); })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
          .borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L316'; })
          .onBlur(() => { if (this.tvFocus === 'L316') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L316')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      }.width('100%')
      Text(this.msg).fontSize(FontSize.md).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

  @Builder
  letterBtn(i: number) {
    Text(i < this.letters.length ? this.letters[i] : '')
      .fontSize(FontSize.lg).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
      .fontColor(this.picked.indexOf(i) >= 0 ? this.theme.inkFaint : this.theme.ink)
      .layoutWeight(1).aspectRatio(1)
      .backgroundColor(this.picked.indexOf(i) >= 0 ? this.theme.line : this.theme.surface)
      .borderRadius(Radius.sm).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L336'; })
      .onBlur(() => { if (this.tvFocus === 'L336') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L336', Radius.sm))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap(i); }); })
      .onClick(() => { Haptics.tick(); this.tap(i); })
  }
}
