/**
 * 阅读广度 —— 一句一句读并判断通不通顺，一组读完再按顺序回忆每句的关键词
 * 胜负：组长度 2 → 3 → 4 全部走通 ⇒ 通关；判断错或回忆错顺序 ⇒ 失败
 * 进度：组长度 / 记住几句 / 得分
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

interface Sent {
  text: string;
  ok: boolean;
  key: string;
}

/**
 * ★ 2026-11-26（内容本地化）：中文表 + 英文表分开（题目内容，不是界面文案）。
 *   中文路径 call-time 求值（切语言即时生效）；非中文走英文；按语言缓存，避免每帧重建。
 */
function zhSents(): Sent[] {
  return [
  { text: '太阳从东边升起', ok: true, key: TG('太阳') }, { text: '鱼在树上打盹', ok: false, key: '鱼' },
  { text: '冬天下雪', ok: true, key: TG('冬天') }, { text: '石头会自己走路', ok: false, key: '石头' },
  { text: '春天花开', ok: true, key: '春天' }, { text: '猫会飞上天', ok: false, key: TG('猫') },
  { text: '海水是咸的', ok: true, key: '海水' }, { text: '火车在水底跑', ok: false, key: TG('火车') },
  { text: '小鸟会筑巢', ok: true, key: '小鸟' }, { text: '铅笔能写字', ok: true, key: TG('铅笔') },
  { text: TG('蚂蚁比大象重'), ok: false, key: TG('蚂蚁') }, { text: TG('雨后常有彩虹'), ok: true, key: TG('彩虹') }
];
}

const SENTS_EN: Sent[] = [
  { text: 'The sun rises in the east', ok: true, key: 'sun' },
  { text: 'A fish can nap in a tree', ok: false, key: 'fish' },
  { text: 'It snows in winter', ok: true, key: 'winter' },
  { text: 'A stone can walk by itself', ok: false, key: 'stone' },
  { text: 'Flowers bloom in spring', ok: true, key: 'spring' },
  { text: 'A cat can fly into the sky', ok: false, key: 'cat' },
  { text: 'The sea tastes salty', ok: true, key: 'sea' },
  { text: 'A train runs under the sea', ok: false, key: 'train' },
  { text: 'A bird builds a nest', ok: true, key: 'bird' },
  { text: 'A pencil can write', ok: true, key: 'pencil' },
  { text: 'An ant weighs more than an elephant', ok: false, key: 'ant' },
  { text: 'A rainbow often follows rain', ok: true, key: 'rainbow' }
];

let sentsDataLang: string = '';
let sentsDataCache: Sent[] = [];

function sentsData(): Sent[] {
  const l: string = I18n.current();
  if (sentsDataLang !== l) {
    sentsDataLang = l;
    sentsDataCache = (l === 'zh' || l === 'zh-Hant') ? zhSents() : SENTS_EN;
  }
  return sentsDataCache;
}

const START_SPAN: number = 2;
const MAX_SPAN: number = 4;
const ROWS: number[] = [0, 1];
const COLS: number[] = [0, 1, 2];

@Component
export struct GReadingSpan {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：原 START_SPAN=2，按难度换算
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
  @State private diffTotal: number = GameDiff.sizeNow(2);
  onFinish: (r: GameResult) => void = () => {};
  @State phase: number = 0;        // 0 判断　1 回忆　2 结算
  @State span: number = this.diffTotal; @State pos: number = 0; @State got: number = 0;
  @State curText: string = ''; @State curOk: boolean = true; @State curKey: string = '';
  @State keys: string[] = []; @State pool: string[] = [];
  @State right: number = 0; @State score: number = 0; @State msg: string = '';
  @State over: boolean = false; @State won: boolean = false;
  private order: number[] = []; private startAt: number = 0; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GReadingSpan')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(2);
     this.reset(); }

  private shuffle(src: string[]): string[] {
    const out: string[] = src.slice();
    for (let i = out.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: string = out[i]; out[i] = out[j]; out[j] = t;
    }
    return out;
  }

  private reset(): void {
    this.span = this.diffTotal; this.right = 0; this.score = 0; this.startAt = Date.now();
    this.over = false; this.won = false; this.done = false;
    this.newSet();
  }

  private newSet(): void {
    this.keys = []; this.pos = 0; this.got = 0; this.pool = []; this.phase = 0;
    const picked: number[] = [];
    while (picked.length < this.span) {
      const k: number = Math.floor(Math.random() * sentsData().length);
      if (picked.indexOf(k) < 0) { picked.push(k); }
    }
    this.order = picked;
    this.showSentence();
  }

  private showSentence(): void {
    const s: Sent = sentsData()[this.order[this.pos]];
    this.curText = s.text; this.curOk = s.ok; this.curKey = s.key;
    this.msg = TG2("第 {0} / {1} 句：这句话通顺吗？", (this.pos + 1), this.span);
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
    if (this.phase === 0) {
      this.judge(this.curOk);
      return !this.over;
    }
    if (this.phase === 1) {
      const want: string = this.keys[this.got];
      for (let i = 0; i < this.pool.length; i++) {
        if (this.pool[i] === want) {
          this.pickPool(i);
          return !this.over;
        }
      }
    }
    return false;
  }

  /** 提示：判断阶段报「这句通不通」，回忆阶段报「下一个关键词」 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.phase === 0) {
      return this.curOk
        ? Hint.make([], TG2('这句是通顺的：{0}', this.curText), TG2('This sentence makes sense: {0}', this.curText), t0)
        : Hint.make([], TG2('这句不通：「{0}」', this.curText), TG2('This sentence is wrong: {0}', this.curText), t0);
    }
    if (this.phase === 1) {
      const want: string = this.keys[this.got];
      return Hint.make([this.pool.indexOf(want)],
        TG2('第 {0} 个关键词是「{1}」', String(this.got + 1), want),
        TG2('Keyword {0} is "{1}"', String(this.got + 1), want), t0);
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

  private judge(sayOk: boolean): void {
    if (this.phase !== 0) { return; }
    const truth: boolean = this.curOk;
    if (sayOk !== truth) {
      this.end(false, '❌ 「' + this.curText + '」' + (truth ? TG('是通顺的') : TG('是不通的')));
      return;
    }
    this.right = this.right + 1; this.score = this.score + 30;
    this.keys = this.keys.concat([this.curKey]);
    this.pos = this.pos + 1;
    if (this.pos >= this.span) { this.beginRecall(); return; }
    this.showSentence();
  }

  private beginRecall(): void {
    this.phase = 1; this.got = 0;
    const pool: string[] = this.keys.slice();
    let extra: number = 0; let guard: number = 0;
    while (extra < 2 && guard < 80) {
      const cand: string = sentsData()[Math.floor(Math.random() * sentsData().length)].key;
      if (pool.indexOf(cand) < 0) { pool.push(cand); extra = extra + 1; }
      guard = guard + 1;
    }
    this.pool = this.shuffle(pool);
    this.msg = TG('读完了，按出现顺序点出这些关键词');
  }

  private pickPool(i: number): void {
    if (this.phase !== 1 || this.pool[i] === '✔') { return; }
    const want: string = this.keys[this.got];
    if (this.pool[i] !== want) {
      this.end(false, TG2('❌ 第 {0} 个关键词应该是「{1}」', String(this.got + 1), want));
      return;
    }
    const next: string[] = this.pool.slice();
    next[i] = '✔'; this.pool = next;
    this.got = this.got + 1; this.score = this.score + 40;
    if (this.got >= this.keys.length) {
      if (this.span >= MAX_SPAN) { this.end(true, TG2('✅ {0} 句的关键词全对',Digits(String(MAX_SPAN), this.langCode))); return; }
      this.span = this.span + 1; this.newSet();
      return;
    }
    this.msg = TG2('对，继续点第 {0} 个关键词', (this.got + 1));
  }

  private end(solved: boolean, note: string): void {
    if (this.done) { return; }
    this.done = true;
    this.over = true; this.won = solved; this.phase = 2;
    this.msg = note + (solved ? TG("　🎉 通关") : TG("　💤 结束"));
    const r: GameResult = { gameId: 'reading_span', solved: solved, score: this.score, durationMs: Date.now() - this.startAt, levelReached: this.span };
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
      Row({ space: Space.sm }) { Column({ space: Space.xs }) {
      Text((TG('组长度'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis }); Text(Digits(String(this.span), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.berry))
      }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card); Column({ space: Space.xs }) {
      Text((TG('记住'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs); Text((this.keys.length + ' / ' + this.span)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
      }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card); Column({ space: Space.xs }) {
      Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis }); Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
      }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card) }.width('100%')
      Stack() {
        if (this.phase === 0) {
          Text(this.curText).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).textAlign(TextAlign.Center)
        } else if (this.phase === 1) {
          Text(TG2('按顺序回忆第 {0} 个关键词', (this.got + 1))).fontSize(FontSize.md).fontColor(this.theme.inkSoft)
        } else {
          Text(this.won ? '🎉' : '🏁').fontSize(FontSize.hero)
        }
      }.width('100%').height(140).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
      if (this.phase === 0) {
        Row({ space: Space.sm }) {
          Button((TG('✔ 通顺')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(Accent.inkOn((true) ? Palette.emerald : Palette.rose)).backgroundColor((true) ? Palette.emerald : Palette.rose)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(56)).enabled(this.phase === 0).onClick(() => { Haptics.tap(); this.judge((true)); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L346'; })
          .onBlur(() => { if (this.tvFocus === 'L346') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L346'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.judge((true)); }); })
          Button((TG('✖ 不通')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(Accent.inkOn((false) ? Palette.emerald : Palette.rose)).backgroundColor((false) ? Palette.emerald : Palette.rose)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(56)).enabled(this.phase === 0).onClick(() => { Haptics.tap(); this.judge((false)); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L352'; })
          .onBlur(() => { if (this.tvFocus === 'L352') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L352'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.judge((false)); }); })
        }.width('100%')
      } else if (this.phase === 1) {
        Column({ space: Space.sm }) {
          ForEach(ROWS, (row: number) => {
            Row({ space: Space.sm }) {
              ForEach(COLS, (col: number) => {
                if (row * 3 + col < this.pool.length) { Button(this.pool[(row * 3 + col)])
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(this.pool[(row * 3 + col)] === '✔' ? Palette.lime : Palette.berry)).backgroundColor(this.pool[(row * 3 + col)] === '✔' ? Palette.lime : Palette.berry)
                .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(52)).enabled(this.pool[(row * 3 + col)] !== '✔').onClick(() => { Haptics.tap(); this.pickPool((row * 3 + col)); })
                .focusable(Tv.on())
                .onFocus(() => { this.tvFocus = 'L364'; })
                .onBlur(() => { if (this.tvFocus === 'L364') { this.tvFocus = ''; } })
                .outline(Tv.focusOutline(this.tvFocus === 'L364'))
                .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.pickPool((row * 3 + col)); }); }) }
              }, (col: number) => 'rc' + row + '_' + col)
            }.width('100%')
          }, (row: number) => 'rr' + row)
        }.width('100%')
      }
      Text(this.msg).fontSize(FontSize.sm).width('100%').textAlign(TextAlign.Center).fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary).borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L375'; })
      .onBlur(() => { if (this.tvFocus === 'L375') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L375'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      Text(TG('提示：先判断通不通顺，整组读完再按顺序回忆关键词')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }






}
