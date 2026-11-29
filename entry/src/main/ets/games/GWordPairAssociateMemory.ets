/**
 * 词对记忆 —— 先记住 6 组词对，再看词选搭档
 * 胜负：6 题答对 ≥5 ⇒ 通关｜进度：记忆倒计时 / 题号 / 答对 / 得分
 */
import { Hint, HintResult } from '../ai/Hint';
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
import { Digits, Sec, I18n } from '../core/I18n';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const PAIRS_N: number = 6; const PASS: number = 5; const OPT_N: number = 4;
const STUDY_S: number = 8; const TICK_MS: number = 1000; const FEED_MS: number = 900;

interface WordPair { a: string; b: string }

/**
 * ★ 2026-11-26（内容本地化）：中文表 + 英文表分开（题目内容，不是界面文案）。
 *   中文路径 call-time 求值（切语言即时生效）；非中文走英文；按语言缓存，避免每帧重建。
 */
function zhBank(): WordPair[] {
  return [
  { a: '太阳', b: '月亮' }, { a: '蜜蜂', b: '花朵' }, { a: '钥匙', b: '锁' }, { a: TG('铅笔'), b: '橡皮' },
  { a: '大海', b: '鲸鱼' }, { a: TG('冬天'), b: '雪花' }, { a: '舞台', b: '演员' }, { a: '厨师', b: '炒锅' },
  { a: TG('电脑'), b: '键盘' }, { a: '雨伞', b: '阵雨' }, { a: '医生', b: '听诊器' }, { a: '森林', b: TG('老虎') },
  { a: TG('图书馆'), b: '书架' }, { a: '足球', b: '球门' }, { a: TG('咖啡'), b: '杯子' }, { a: '相机', b: '镜头' }
];
}

const BANK_EN: WordPair[] = [
  { a: 'sun', b: 'moon' }, { a: 'bee', b: 'flower' }, { a: 'key', b: 'lock' }, { a: 'pencil', b: 'eraser' },
  { a: 'ocean', b: 'whale' }, { a: 'winter', b: 'snowflake' }, { a: 'stage', b: 'actor' }, { a: 'chef', b: 'frying pan' },
  { a: 'computer', b: 'keyboard' }, { a: 'umbrella', b: 'rain shower' }, { a: 'doctor', b: 'stethoscope' }, { a: 'forest', b: 'tiger' },
  { a: 'library', b: 'bookshelf' }, { a: 'football', b: 'goal' }, { a: 'coffee', b: 'cup' }, { a: 'camera', b: 'lens' }
];

let bankDataLang: string = '';
let bankDataCache: WordPair[] = [];

function bankData(): WordPair[] {
  const l: string = I18n.current();
  if (bankDataLang !== l) {
    bankDataLang = l;
    bankDataCache = (l === 'zh' || l === 'zh-Hant') ? zhBank() : BANK_EN;
  }
  return bankDataCache;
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
@Component
export struct GWordPairAssociateMemory {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：原 PAIRS_N=6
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
  @State private diffTotal: number = GameDiff.sizeNow(6);
  onFinish: (r: GameResult) => void = () => {};

  @State pairs: WordPair[] = []; @State opts: string[] = [];
  /** ★ 2026-11-08 代打的记忆：记忆阶段看过的配对 */
  private aiPairs: WordPair[] = [];
  @State phase: number = 0; @State leftS: number = STUDY_S;
  @State qIndex: number = 0; @State right: number = 0; @State score: number = 0;
  @State pickedOk: number = -1; @State lastPick: string = ''; @State msg: string = '';
  @State over: boolean = false; @State won: boolean = false;
  private startAt: number = 0; private timer: number = -1;
  private feed: number = -1; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GWordPairAssociateMemory')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(6);
     this.reset(); }
  aboutToDisappear(): void { this.stop(); }
  private stop(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    if (this.feed >= 0) { clearTimeout(this.feed); this.feed = -1; } }
  private reset(): void {
    this.stop();
    this.pairs = pickIndexes(bankData().length, this.diffTotal).map((k: number) => bankData()[k]);
    this.phase = 0; this.leftS = STUDY_S; this.qIndex = 0; this.right = 0; this.score = 0;
    this.pickedOk = -1; this.lastPick = ''; this.over = false; this.won = false; this.done = false;
    this.msg = TG2("记住这 {0} 组词对", this.diffTotal); this.startAt = Date.now();
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      this.countdown();
    }, TICK_MS);
  }
  private countdown(): void {
    this.leftS = this.leftS - 1;
    if (this.leftS <= 0) { this.startQuiz(); }
  }
  private startQuiz(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    // ★ 2026-11-08（ai-fixer-a）代打「记住」刚配对过的词表
    this.aiPairs = this.pairs.slice();
    this.phase = 1; this.leftS = 0; this.ask();
  }
  /** 3 个别的搭档 + 正确答案塞进随机位置 */
  /** ★ 2026-11-08 从「记住的配对」里找当前提问词的另一半（不读答案字段） */
  private aiLookup(): string {
    const qa: string = this.pairs[this.qIndex].a;   // 屏幕上的提问词（题面）
    for (let i = 0; i < this.aiPairs.length; i++) {
      if (this.aiPairs[i].a === qa) {
        return this.aiPairs[i].b;
      }
    }
    return '';
  }

  private ask(): void {
    const p: WordPair = this.pairs[this.qIndex];
    const others: string[] = [];
    while (others.length < OPT_N - 1) {
      const cand: string = this.pairs[Math.floor(Math.random() * this.pairs.length)].b;
      if (cand !== p.b && others.indexOf(cand) < 0) { others.push(cand); }
    }
    others.splice(Math.floor(Math.random() * OPT_N), 0, p.b);
    this.opts = others; this.pickedOk = -1; this.lastPick = '';
    this.msg = TG2('「{0}」的搭档是？', p.a);
  }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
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
    if (this.pickedOk >= 0) {
      return true;
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 pairs[qIndex].b（答案配对）**：
    //   记忆阶段把「看到过的配对」抄进 aiPairs，作答时按自己记的那对来点。
    const want: string = this.aiLookup();
    if (want.length === 0) {
      return false;
    }
    this.pick(want);
    return !this.over;
  }

  /** 提示：直接报搭档词 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.pickedOk >= 0 || this.over) {
      return Hint.none('none');
    }
    const correct: string = this.pairs[this.qIndex].b;
    return Hint.make([], TG2('它的搭档是「{0}」', correct),
      TG2('Its partner is {0}', correct), t0);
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

  private pick(o: string): void {
    if (this.pickedOk >= 0 || this.over) { return; }
    const correct: string = this.pairs[this.qIndex].b;
    this.lastPick = o;
    if (o === correct) {
      this.pickedOk = 1; this.right = this.right + 1; this.score = this.score + 100; this.msg = TG('✅ 记住了');
    } else {
      this.pickedOk = 0; this.msg = TG2('❌ 它的搭档是「{0}」', correct);
    }
    this.feed = setTimeout(() => { this.feed = -1; this.advance(); }, FEED_MS);
  }
  private advance(): void {
    this.qIndex = this.qIndex + 1;
    if (this.qIndex >= this.diffTotal) {
      // ★ 2026-11-27（全库扫描）：题数随难度缩放（简单 4 题），PASS 恒 5 ⇒ 简单档必败。
    this.phase = 2; this.over = true; this.won = this.right >= Math.max(1, Math.round(PASS * this.diffTotal / 6));
      this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("答对 {0} / {1}", this.right, this.diffTotal);
      this.finish(this.won);
      return;
    }
    this.ask();
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'word_pair_associate_memory', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.right };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  private bar(): string {
    const stage: string = this.phase === 0 ? '记忆 ' + this.leftS + Sec()
      : (this.phase === 1 ? '回忆 ' + Math.min(this.qIndex + 1, this.diffTotal) + '/' + this.diffTotal : TG('结束'));
    return TG2("{0}　答对 {1}　得分 {2}", stage,Digits(String(this.right), this.langCode),Digits(String(this.score), this.langCode));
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
      Text(this.bar()).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(Palette.violet)
        .width('100%').textAlign(TextAlign.Center).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      if (this.phase === 0) {
        ForEach(this.pairs, (p: WordPair) => { this.pairRow(p) }, (p: WordPair) => p.a)
      } else if (this.phase === 1) {
        Text(TG2('「{0}」的搭档是？', this.pairs[this.qIndex].a)).fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).width('100%').textAlign(TextAlign.Center)
        ForEach(this.opts, (o: string) => { this.optBtn(o) }, (o: string) => o)
      }
      Text(this.msg).fontSize(FontSize.md).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L303'; })
        .onBlur(() => { if (this.tvFocus === 'L303') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L303'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

  @Builder
  pairRow(p: WordPair) {
    Row({ space: Space.sm }) {
      Text(p.a).fontSize(FontSize.md).fontColor(this.theme.ink).layoutWeight(1).textAlign(TextAlign.End)
      Text('↔').accessibilityText(TG('对应')).fontSize(FontSize.sm).fontColor(this.theme.inkFaint).width(19).height(19).textAlign(TextAlign.Center)
        .accessibilityLevel('no')
      Text(p.b).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(Palette.violet).layoutWeight(1)
    }.width('100%').padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.sm)
  }
  @Builder
  optBtn(o: string) {
    Button(o)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor('#FFFFFF')
      .backgroundColor(this.tone(o)).borderRadius(Radius.md).width('100%').height(Bp.isShort() ? Cell.of(42) : Cell.tap(42))
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .onClick(() => { Haptics.tap(); this.pick(o); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L329'; })
      .onBlur(() => { if (this.tvFocus === 'L329') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L329'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pick(o); }); })
  }
  private tone(o: string): string {
    if (this.pickedOk < 0 || this.qIndex >= this.diffTotal) { return Palette.violet; }
    return o === this.pairs[this.qIndex].b ? Palette.emerald
      : (o === this.lastPick ? Palette.rose : Palette.violet);
  }
}
