/**
 * 词汇联想 —— 先记 6 组「词—关联词」，再凭记忆把每个词和它的关联词配回来
 * 胜负：6 题里回忆对 ≥ 4 题通关 ｜ 进度：第几题 / 回忆对数 / 剩余秒 / 得分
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
import { Digits, I18n } from '../core/I18n';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const SETS: number = 6; const PASS: number = 4; const STUDY_MS: number = 9000;
const Q_MS: number = 8000; const TICK_MS: number = 100; const FEED_MS: number = 800;

interface Pair { cue: string; mate: string }
interface Opt { text: string; ok: boolean }

/**
 * ★ 2026-11-26（内容本地化）：中文表 + 英文表分开（题目内容，不是界面文案）。
 *   中文路径 call-time 求值（切语言即时生效）；非中文走英文；按语言缓存，避免每帧重建。
 */
function zhPairs(): Pair[] {
  return [
  { cue: '医生 👨‍⚕️', mate: '医院 🏥' }, { cue: '蜜蜂 🐝', mate: '蜂蜜 🍯' }, { cue: '下雨 🌧️', mate: TG('雨伞 ☂️') },
  { cue: '小鱼 🐟', mate: '河水 💧' }, { cue: TG('冬天 ❄️'), mate: '雪人 ⛄' }, { cue: '钥匙 🔑', mate: '门锁 🔒' },
  { cue: '月亮 🌙', mate: '夜晚 🌃' }, { cue: TG('铅笔 ✏️'), mate: '白纸 📄' }, { cue: '厨房 🍳', mate: '厨师 👨‍🍳' },
  { cue: TG('书本 📚'), mate: TG('书架 🗄️') } ];
}

const PAIRS_EN: Pair[] = [
  { cue: 'doctor 👨‍⚕️', mate: 'hospital 🏥' }, { cue: 'bee 🐝', mate: 'honey 🍯' }, { cue: 'rain 🌧️', mate: 'umbrella ☂️' },
  { cue: 'little fish 🐟', mate: 'river water 💧' }, { cue: 'winter ❄️', mate: 'snowman ⛄' }, { cue: 'key 🔑', mate: 'door lock 🔒' },
  { cue: 'moon 🌙', mate: 'night 🌃' }, { cue: 'pencil ✏️', mate: 'blank paper 📄' }, { cue: 'kitchen 🍳', mate: 'chef 👨‍🍳' },
  { cue: 'book 📚', mate: 'bookshelf 🗄️' }
];

let pairsDataLang: string = '';
let pairsDataCache: Pair[] = [];

function pairsData(): Pair[] {
  const l: string = I18n.current();
  if (pairsDataLang !== l) {
    pairsDataLang = l;
    pairsDataCache = (l === 'zh' || l === 'zh-Hant') ? zhPairs() : PAIRS_EN;
  }
  return pairsDataCache;
}

/** 从 0..total-1 中随机取 k 个互不相同的下标（k=total 就是整段洗牌） */
function pickIndexes(total: number, k: number): number[] {
  const pool: number[] = []; const out: number[] = [];
  for (let i = 0; i < total; i++) { pool.push(i); }
  while (out.length < k) { const j: number = Math.floor(Math.random() * pool.length); out.push(pool[j]); pool.splice(j, 1); }
  return out;
}

@Component
export struct GWordAssociationRecall {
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
  /** ★ 2026-11-09 代打的记忆：学习阶段看到的那几组配对（PAIRS 下标） */
  private aiMem: number[] = [];

  /** ★ 2026-11-09 屏幕上问的是哪一组（用屏幕上的提示词反查） */
  private aiCue(): string {
    return pairsData()[this.pairIdx()].cue;
  }

  /** ★ 2026-11-09 从自己记住的配对里查 mate */
  private aiMateOf(cue: string): string {
    for (let i = 0; i < this.aiMem.length; i++) {
      const p: Pair = pairsData()[this.aiMem[i]];
      if (p.cue === cue) {
        return p.mate;
      }
    }
    return '';
  }
  @State private study: number[] = []; @State private order: number[] = [];
  @State private pulse: number = 1;   // ★ 2026-10-16 得分跳动
  @State private qi: number = 0; @State private opts: Opt[] = [];
  @State private right: number = 0; @State private score: number = 0;
  // ★ 难度作用到玩法（本局时长按难度换算）
  private total: number = GameDiff.timeNow(STUDY_MS);
  @State private leftMs: number = 0; @State private phase: number = 0;
  @State private picked: number = -1; @State private locked: boolean = false;
  @State private msg: string = ''; @State private over: boolean = false; @State private won: boolean = false;

  private startAt: number = 0; private roundAt: number = 0; private timer: number = -1;
  private feed: number = -1; private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = AppClock.netNow(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GWordAssociationRecall')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.total = GameDiff.timeNow(STUDY_MS);   // 难度可能刚变过，必须重算
     this.reset(); }
  aboutToDisappear(): void { this.stop(); }

  private stop(): void { if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; } if (this.feed >= 0) { clearTimeout(this.feed); this.feed = -1; } }
  /** 当前第 qi 题考的是 study 里的第 order[qi] 组 */
  private pairIdx(): number { return this.study[this.order[this.qi]]; }
  private reset(): void {
    this.stop();
    this.study = pickIndexes(pairsData().length, SETS); this.order = pickIndexes(SETS, SETS);
    this.qi = 0; this.right = 0; this.score = 0; this.picked = -1; this.locked = false;
    this.phase = 0; this.over = false; this.won = false; this.done = false;
    this.leftMs = this.total;
    // ★ 2026-11-28（第六批·中）：文案写死 9 秒，而本档 total 是 6.3/9/13.5 秒。
    this.msg = TG2('记住每一组搭配，{0} 秒后开始回忆', String(Math.round(this.total / 1000)));
    this.startAt = AppClock.netNow(); this.roundAt = AppClock.netNow();
    this.timer = setInterval(() => { this.tick(); }, TICK_MS);
  }
  private loadQuestion(): void {
    const idx: number = this.pairIdx();
    const raw: Opt[] = [{ text: pairsData()[idx].mate, ok: true }];
    const others: number[] = this.study.filter((p: number) => p !== idx);
    const seq: number[] = pickIndexes(others.length, 3);
    for (let i = 0; i < seq.length; i++) { raw.push({ text: pairsData()[others[seq[i]]].mate, ok: false }); }
    this.opts = pickIndexes(raw.length, raw.length).map((k: number) => raw[k]);
    this.picked = -1; this.locked = false; this.leftMs = Q_MS; this.roundAt = AppClock.netNow();
    this.msg = TG(TG('它刚才和谁配成一对？'));
  }
  private tick(): void {
    if (AppClock.isPaused() || this.over) { return; }
    const gap: number = AppClock.netNow() - this.roundAt;
    // ★ 2026-11-29（回归审查）：记忆阶段要按本档 total，否则文案 14/9/6 秒但实际恒 9 秒。
    const limit: number = this.phase === 0 ? this.total : Q_MS;
    if (gap < limit) { this.leftMs = limit - gap; return; }
    if (this.leftMs === 0) { return; }
    this.leftMs = 0;
    if (this.phase === 0) {
      // ★ 2026-11-09（ai-fixer-a）代打「记住」刚才那一屏配对
      this.aiMem = this.study.slice();
      this.phase = 1; this.qi = 0; this.loadQuestion(); return;
    }
    if (this.locked) { return; }
    this.locked = true; this.msg = TG2('⏰ 没想起来，它配的是 {0}', pairsData()[this.pairIdx()].mate);
    this.feed = setTimeout(() => { this.feed = -1; this.next(); }, FEED_MS);
  }
  /** 提示：哪个选项是对的（代打就是找 opts[i].ok） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    for (let i = 0; i < this.opts.length; i++) {
      if (this.opts[i].ok) {
        return Hint.make([i],
          TG2('选「{0}」', this.opts[i].text),
          TG2('Pick "{0}"', this.opts[i].text), t0);
      }
    }
    // ★ 找不到 ok ⇒ 不是"算不出"，是"还没出题"：明确告诉玩家等一等
    return Hint.make([],
      TG('还没出题，等一下再点'),
      TG('Not dealt yet — try again in a moment'), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 选项对象自带对错：opts[i].ok ｜ 守卫取自它自己的第一道 if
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
    if (this.over || this.locked || this.phase === 0) {
      return true;
    }
    // ★ 2026-11-09（ai-fixer-a）**不再读 opts[i].ok（答案标记）**：
    //   记忆阶段把「看过的配对」抄进 aiMem，作答时拿屏幕上的提示词去自己记忆里查另一半。
    const mate: string = this.aiMateOf(this.aiCue());
    if (mate.length === 0) {
      return false;
    }
    for (let i = 0; i < this.opts.length; i++) {
      if (this.opts[i].text === mate) {
        this.tap(i);
        return true;
      }
    }
    return false;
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

  private tap(i: number): void {
    if (this.over || this.locked || this.phase === 0) { return; }
    this.locked = true; this.picked = i;
    if (this.opts[i].ok) { this.right = this.right + 1; this.score = this.score + 150; this.pulse = 1.045; setTimeout(() => { this.pulse = 1; }, 110); this.msg = TG(TG('✅ 配对了')); }
    else { this.msg = TG('❌ 应该是 ') + pairsData()[this.pairIdx()].mate; }
    this.feed = setTimeout(() => { this.feed = -1; this.next(); }, FEED_MS);
  }
  private next(): void {
    if (this.qi + 1 >= SETS) { this.end(); return; }
    this.qi = this.qi + 1; this.loadQuestion();
  }
  private end(): void {
    this.stop();
    if (this.done) { return; }
    this.done = true; this.over = true; this.phase = 2; this.won = this.right >= PASS;
    this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("回忆对 {0}/{1}", this.right, SETS);
    const r: GameResult = { gameId: 'word_association_recall', solved: this.won, score: this.score,
      durationMs: AppClock.netNow() - this.startAt, levelReached: this.right };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  build() {
    Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
        onHintTap: () => { this.askHint(); },
  onAutoTap: () => { this.askAuto(); },
        showHint: true,
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
      Row({ space: Space.sm }) {
        Text(TG2("{0}　回忆对 {1}", (this.phase === 0 ? TG('记忆 ') : TG('题 ') + Math.min(this.qi + 1, SETS) + '/' + SETS), this.right)).fontSize(FontSize.xs).scale({ x: this.pulse, y: this.pulse }).animation({ duration: Motion.fast, curve: Motion.snap() })
          .fontColor(this.theme.inkSoft).layoutWeight(1)
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.xl).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.amber))
      }.width('100%').padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      Column({ space: Space.xs }) {
        Text(this.phase === 1 ? TG('回忆') : TG('记忆时间')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(this.phase === 1 ? pairsData()[this.pairIdx()].cue : TG('把 6 组搭配记牢')).fontSize(FontSize.xl)
          .fontWeight(FontWeight.Bold).fontColor(Palette.berry)
      }.width('100%').padding(Space.md).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
      if (this.phase !== 1) {
        if (Bp.isShort()) {
          // ★ 2026-11-18（判据 2880）：矮屏 6 组配对放不进一屏 ⇒ 两列 × 3 行（高度砍半）
          Column({ space: Space.xs }) {
            ForEach([0, 1, 2], (r: number) => {
              Row({ space: Space.xs }) {
                if (r < this.study.length) { this.pairRowHalf(this.study[r]) }
                if (r + 3 < this.study.length) { this.pairRowHalf(this.study[r + 3]) }
              }.width('100%')
            }, (r: number) => 'row' + r)
          }.width('100%')
        } else {
          Column({ space: Space.xs }) {
            ForEach(this.study, (p: number) => { this.pairRow(p) }, (p: number) => 's' + p)
          }.width('100%')
        }
      } else {
        Column({ space: Space.xs }) {
          ForEach(this.opts, (o: Opt, i: number) => { this.option(o, i) }, (o: Opt, i: number) => 'w' + i + o.text)
        }.width('100%')
      }
      Row({ space: Space.md }) {
        Text(this.msg).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).layoutWeight(1).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft)
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
          .borderRadius(Radius.md).width(88).height(Cell.tap(44)).onClick(() => { Haptics.tap(); this.reset(); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L317'; })
          .onBlur(() => { if (this.tvFocus === 'L317') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L317'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      }.width('100%')
      Text(TG('提示：只考记忆时间里的那 6 组')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }
  @Builder
  pairRow(p: number) {
    Row({ space: Space.sm }) {
      Text(pairsData()[p].cue).fontSize(FontSize.md).layoutWeight(1).fontColor(this.theme.ink)
      Text('→').accessibilityText(TG('指向')).fontSize(FontSize.sm).fontColor(this.theme.inkFaint).width(19).height(19).textAlign(TextAlign.Center)
        .accessibilityLevel('no')
      Text(pairsData()[p].mate).fontSize(FontSize.md).layoutWeight(1).textAlign(TextAlign.End).fontColor(Palette.berry)
    }.width('100%').padding(Bp.isShort() ? Space.xs : Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
  }
  /** ★ 判据 2880：两列用的半宽版（内容与 pairRow 一致，只改宽度） */
  @Builder
  pairRowHalf(p: number) {
    Row({ space: Space.xs }) {
      Text(pairsData()[p].cue).fontSize(FontSize.sm).layoutWeight(1).fontColor(this.theme.ink)
      Text('→').accessibilityText(TG('指向')).fontSize(FontSize.xs).fontColor(this.theme.inkFaint)
        .accessibilityLevel('no')
      Text(pairsData()[p].mate).fontSize(FontSize.sm).layoutWeight(1).textAlign(TextAlign.End).fontColor(Palette.berry)
    }.width('48%').padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
  }
  @Builder
  option(o: Opt, i: number) {
    Text(o.text).fontSize(FontSize.md).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
      .fontColor(this.locked && (this.picked === i || o.ok) ? Accent.inkOn(this.locked && o.ok ? Palette.emerald : (this.locked && this.picked === i ? Palette.rose : this.theme.surface)) : this.theme.ink)
      .width('100%').height(Bp.isShort() ? Cell.of(42) : Cell.of(48)).borderRadius(Radius.md).shadow(Shadow.card)
      .backgroundColor(this.locked && o.ok
        ? Palette.emerald : (this.locked && this.picked === i ? Palette.rose : this.theme.surface))
      .scale({ x: this.picked === i ? Motion.pressScale : 1, y: this.picked === i ? Motion.pressScale : 1 })
      .animation({ duration: Motion.fast, curve: Motion.snap() }).onClick(() => { Haptics.tick(); this.tap(i); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L346'; })
      .onBlur(() => { if (this.tvFocus === 'L346') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L346'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap(i); }); })
  }
}
