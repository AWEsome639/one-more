/**
 * 数牌记忆 —— 8 张牌快速闪过（其中一张出现两次），说完后点出重复的那张
 * 胜负：8 轮答对 6 轮以上 ⇒ 通关；进度：轮次 / 答对 / 用时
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

const ROUNDS: number = 8;
const NEED: number = 6;
const SUITS: string[] = ['♠️', '♥️', '♦️', '♣️'];
const RANKS: string[] = ['A', '2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K'];
const SLOTS: number[] = [0, 1, 2, 3, 4, 5, 6, 7];

function cardFace(id: number): string { return RANKS[id % 13] + SUITS[Math.floor(id / 13)]; }
function cardRed(id: number): boolean { const s: number = Math.floor(id / 13); return s === 1 || s === 2; }

@Component
export struct GCardCountingMemory {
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
  @State private stream: number[] = [];
  @State private idx: number = -1;
  @State private showing: boolean = false;
  @State private phase: number = 0;     // 0=准备 1=发牌中 2=作答
  @State private round: number = 1;
  @State private right: number = 0;
  @State private dupIdx: number = -1;
  /** ★ 2026-11-08 代打的「记忆」：看牌阶段逐张记下来的牌面 */
  private aiSeen: number[] = [];
  @State private pick: number = -1;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private clock: number = 0;
  private startAt: number = 0;
  private timer: number = -1;
  private tickTo: number = -1;
  private nextTo: number = -1;
  private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GCardCountingMemory')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }
  private clearAll(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    if (this.tickTo >= 0) { clearTimeout(this.tickTo); this.tickTo = -1; }
    if (this.nextTo >= 0) { clearTimeout(this.nextTo); this.nextTo = -1; }
  }
  private reset(): void {
    this.clearAll();
    this.round = 1; this.right = 0; this.over = false; this.won = false; this.done = false; this.clock = 0;
    this.startAt = Date.now();
    this.newRound();
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      if (!this.over) { this.clock = this.clock + 1; }
    }, 1000);
  }
  /** 造 8 张牌：5 张不同 + 其中一张的重份 + 1 张新的 ⇒ 恰好一张出现两次 */
  private newRound(): void {
    this.aiSeen = [];   // ★ 新一轮：清空代打记忆
    const base: number[] = [];
    while (base.length < 5) {
      const c: number = Math.floor(Math.random() * 52);
      if (base.indexOf(c) < 0) { base.push(c); }
    }
    const dup: number = base[Math.floor(Math.random() * base.length)];
    let extra: number = Math.floor(Math.random() * 52);
    while (base.indexOf(extra) >= 0) { extra = Math.floor(Math.random() * 52); }
    const list: number[] = [base[0], base[1], dup, base[2], base[3], dup, base[4], extra];
    let seen: number = 0;
    let at: number = -1;
    for (let i = 0; i < list.length; i++) {
      if (list[i] === dup) {
        seen = seen + 1;
        if (seen === 2) { at = i; }
      }
    }
    this.stream = list;
    this.dupIdx = at;
    this.pick = -1; this.phase = 0; this.idx = -1;
    this.msg = TG2("第 {0} 轮：盯住闪过的牌，有一张会出现两次",Digits(String(this.round), this.langCode));
    this.nextTo = setTimeout(() => { this.nextTo = -1; this.deal(0); }, 700);
  }
  /** 每张亮 380ms、灭 90ms */
  private deal(k: number): void {
    if (k >= this.stream.length) {
      this.idx = 99;
      this.showing = false;
      this.phase = 2;
      this.msg = TG('哪一张出现了两次？点它');
      return;
    }
    this.phase = 1;
    this.idx = k;
    this.showing = true;
    // ★ 代打「看到」这一张：记进自己的记忆里（不读 stream 的答案字段）
    if (this.aiSeen.length <= k) {
      this.aiSeen = this.aiSeen.concat([this.stream[k]]);
    }
    this.tickTo = setTimeout(() => {
      this.tickTo = -1;
      this.showing = false;
      this.tickTo = setTimeout(() => { this.tickTo = -1; this.deal(k + 1); }, 90);
    }, 380);
  }
  /** 提示：直接报答案（代打用的就是这个字段） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    return Hint.make([this.dupIdx],
      TG2('答案是第 {0} 个', String(this.dupIdx + 1)),
      TG2('The answer is option {0}', String(this.dupIdx + 1)), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 字段直取：重复计数，答案就在 this.dupIdx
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
    if (this.over || this.phase !== 2 || this.pick >= 0) {
      return true;
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 dupIdx（答案）**：
    //   在 phase 1「看牌」时把看到的牌面记进 aiSeen（见 deal()），作答时从自己的记录里找重复。
    const dup: number = this.aiDupFromSeen();
    if (dup < 0) {
      return false;
    }
    this.answer(dup);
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

  /** ★ 2026-11-08 从自己的记忆里找出第一次重复出现的位置 */
  private aiDupFromSeen(): number {
    for (let i = 0; i < this.aiSeen.length; i++) {
      for (let j = 0; j < i; j++) {
        if (this.aiSeen[j] === this.aiSeen[i]) {
          return i;
        }
      }
    }
    return -1;
  }

  private answer(i: number): void {
    if (this.phase !== 2 || this.pick >= 0) { return; }
    this.pick = i;
    if (i === this.dupIdx) {
      this.right = this.right + 1;
      this.msg = TG2('✅ 就是 {0}', cardFace(this.stream[i]));
    } else {
      this.msg = TG2('❌ 重复的是 {0}', cardFace(this.stream[this.dupIdx]));
    }
    this.nextTo = setTimeout(() => {
      this.nextTo = -1;
      if (this.round >= this.diffTotal) {
        this.over = true;
        // ★ 2026-11-27（中置信度）：简单 6 轮要 6 对（100%）；按轮数缩放。
    this.won = this.right >= Math.max(1, Math.round(NEED * this.diffTotal / ROUNDS));
        this.msg = (this.won ? TG('🎉 通关 ') : TG('💤 结束 ')) +TG2("答对 {0}/{1}", String(this.right), String(this.diffTotal));
        this.clearAll();
        this.finish(this.won);
        return;
      }
      this.round = this.round + 1;
      this.newRound();
    }, 800);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = {
      gameId: 'card_counting_memory', solved: solved, score: this.right * 130,
      durationMs: Date.now() - this.startAt, levelReached: this.round
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  private faceInk(id: number): string { return cardRed(id) ? '#E11D48' : '#0F172A'; }
  build() {
    Column({ space: Space.xs }) {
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
      Row({ space: Space.sm }) { Column({ space: 2 }) {
      Text((TG('轮次'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint); Text((this.round + '/' + this.diffTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
      }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card); Column({ space: 2 }) {
      Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint); Text(Digits(String(this.right), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
      }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card); Column({ space: 2 }) {
      Text((TG('用时'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint); Text((this.clock + Sec())).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
      }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card) }.width('100%')
      Stack() {
        if (this.showing && this.idx >= 0 && this.idx < this.stream.length) {
          Text(cardFace(this.stream[this.idx])).fontSize(FontSize.hero).fontWeight(FontWeight.Bold)
            .fontColor(this.faceInk(this.stream[this.idx]))
        } else {
          Text(this.phase === 2 ? '🂠' : '🎴').fontSize(FontSize.hero)
        }
      }.width('100%').height(110).backgroundColor(Palette.surface).borderRadius(Radius.md)
        .border({ width: 3, color: Palette.rose }).shadow(Shadow.card)
      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Grid() {
        ForEach(SLOTS, (i: number) => { GridItem() {
        Text(cardFace(this.stream[(i)])).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (i) ? '#FFFFFF' : this.faceInk(this.stream[(i)]))
        .textAlign(TextAlign.Center).width('100%').height(Cell.of(48))
        .backgroundColor(this.pick === (i) ? Palette.primaryDeep : '#FFFFFF')
        .borderRadius(Radius.sm).border({ width: 2, color: Palette.rose })
        .scale({ x: this.pick === (i) ? Motion.pressScale : 1, y: this.pick === (i) ? Motion.pressScale : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L334'; })
        .onBlur(() => { if (this.tvFocus === 'L334') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L334', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((i)); }); })
        .onClick(() => { Haptics.tick(); this.answer((i)); })

        } }, (i: number) => 'cc' + i)
      }.columnsTemplate('1fr 1fr 1fr 1fr').rowsGap(Space.sm).columnsGap(Space.sm)
        .width('100%').height(Bp.isShort() ? 110 : 150).opacity(this.phase === 2 ? 1 : 0.35)
      Button(this.over ? TG('再来一局') : TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.primaryDeep))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.primaryDeep)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L344'; })
        .onBlur(() => { if (this.tvFocus === 'L344') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L344')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      Text(TG('提示：下面 8 张就是刚才闪过的牌，只有一张出现两次')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        // 2026-11-13 真机截图：矮屏上这一行被屏幕底边切掉一半 ⇒ 静态提示，矮屏隐藏
        .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible).width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


}