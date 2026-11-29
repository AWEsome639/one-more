/**
 * 释义冲刺 —— 限时选释义：整局 60 秒，答得越快分越高，答完即换下一题
 * 胜负：答对 ≥8 题通关；错 3 次或时间耗尽即失败　进度：题号 / 答对 / 失误 / 倒计时
 */
import { FontSize, Space, Radius, Palette, Theme, Shadow, Cell } from '../core/Design';
import { Sec, I18n } from '../core/I18n';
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
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const ROUNDS: number = 10; const PASS: number = 8; const MISS_MAX: number = 3;
const LIMIT_S: number = 60; const TICK_MS: number = 1000;

interface Q { w: string; opts: string[] }

/** opts[0] 恒为正确释义，运行时打乱 */
/**
 * ★ 2026-11-26（内容本地化）：英文在英文界面直接用英文词 + 英文释义（原来英文界面是
 *   「英文题干 + 中文选项」，非中文玩家只能靠猜）。opts[0] 恒为正确释义，运行时打乱。
 */
function poolZh(): Q[] {
  return [
    { w: 'ephemeral', opts: [TG('转瞬即逝的'), TG('坚不可摧的'), TG('笨重迟缓的')] }, { w: 'loquacious', opts: [TG('话多的'), TG('沉默寡言的'), TG('耳背的')] },
    { w: 'zenith', opts: [TG('顶点；天顶'), TG('深渊'), TG('起点')] }, { w: 'candor', opts: [TG('坦率'), TG('欺骗'), TG('胆怯')] },
    { w: 'obdurate', opts: [TG('固执的'), TG('温顺的'), TG('慷慨的')] }, { w: 'salient', opts: [TG('显著的'), TG('隐蔽的'), TG('潮湿的')] },
    { w: 'verbose', opts: [TG('冗长的'), TG('精炼的'), TG('晦涩的')] }, { w: 'benign', opts: [TG('良性的；和善的'), TG('恶性的'), TG('有毒的')] },
    { w: 'taciturn', opts: [TG('沉默寡言的'), TG('健谈的'), TG('粗鲁的')] }, { w: 'adroit', opts: [TG('熟练的'), TG('笨拙的'), TG('迟缓的')] },
    { w: 'myriad', opts: [TG('无数的'), TG('稀少的'), TG('单一的')] }, { w: 'placate', opts: [TG('安抚'), TG('激怒'), TG('忽视')] },
    { w: 'lucid', opts: [TG('清晰易懂的'), TG('混乱的'), TG('昏暗的')] }, { w: 'audacious', opts: [TG('大胆的'), TG('胆怯的'), TG('谦逊的')] }
  ];
}

const BANK_EN: Q[] = [
  { w: 'ephemeral', opts: ['fleeting', 'unbreakable', 'sluggish'] },
  { w: 'loquacious', opts: ['talkative', 'taciturn', 'hard of hearing'] },
  { w: 'zenith', opts: ['peak; zenith', 'abyss', 'starting point'] },
  { w: 'candor', opts: ['frankness', 'deceit', 'timidity'] },
  { w: 'obdurate', opts: ['stubborn', 'docile', 'generous'] },
  { w: 'salient', opts: ['notable', 'hidden', 'damp'] },
  { w: 'verbose', opts: ['wordy', 'concise', 'obscure'] },
  { w: 'benign', opts: ['harmless; kindly', 'malignant', 'poisonous'] },
  { w: 'taciturn', opts: ['silent', 'chatty', 'rude'] },
  { w: 'adroit', opts: ['skilful', 'clumsy', 'slow'] },
  { w: 'myriad', opts: ['countless', 'scarce', 'single'] },
  { w: 'placate', opts: ['appease', 'enrage', 'ignore'] },
  { w: 'lucid', opts: ['clear', 'confused', 'dim'] },
  { w: 'audacious', opts: ['bold', 'timid', 'humble'] }
];

function isZhUi(): boolean {
  const l: string = I18n.current();
  return l === 'zh' || l === 'zh-Hant';
}

function pool(): Q[] {
  return isZhUi() ? poolZh() : BANK_EN;
}

@Component
export struct GDefinitionDash {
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

  @State order: number[] = []; @State qi: number = 0; @State opts: string[] = [];
  @State ans: number = 0; @State correct: number = 0; @State miss: number = 0;
  @State leftS: number = LIMIT_S; @State score: number = 0; @State over: boolean = false;
  @State won: boolean = false; @State msg: string = '';
  @State private k: number = 1;
  private startAt: number = 0; private done: boolean = false; private timer: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GDefinitionDash')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  aboutToDisappear(): void { if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; } }

  private cur(): Q { return pool()[this.order[this.qi]]; }

  /** ★ 2026-10-14 动画补齐：进度/得分脉冲（本款原来一处 .animation() 都没有） */

  private bumpK(): void {

    this.k = 1.16;

    animateTo({ duration: 180, curve: Curve.EaseOut }, () => { this.k = 1; });

  }


  private reset(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    this.qi = 0; this.correct = 0; this.miss = 0; this.score = 0;
    this.over = false; this.won = false; this.done = false;
    this.msg = TG('六十秒，越快分越高'); this.startAt = Date.now();
    const idx: number[] = []; const out: number[] = [];
    const all: Q[] = pool();
    for (let i = 0; i < all.length; i++) { idx.push(i); }
    for (let i = 0; i < this.diffTotal; i++) {
      const p: number = Math.floor(Math.random() * idx.length);
      out.push(idx[p]); idx.splice(p, 1);
    }
    this.order = out; this.deal();
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      this.tick();
    }, TICK_MS);
  }

  private deal(): void {
    const arr: string[] = this.cur().opts.slice();
    for (let i = arr.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: string = arr[i]; arr[i] = arr[j]; arr[j] = t;
    }
    this.opts = arr; this.ans = arr.indexOf(this.cur().opts[0]);
  }

  private tick(): void {
    if (this.over) { return; }
    this.leftS = this.leftS - 1;
    if (this.leftS <= 0) { this.end(); }
  }

  /** 答完立刻换下一题，上一题的判定留在提示行里 */
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 判定式：i === this.ans   ｜ 守卫条件取自它自己的 if (...) { return; }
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
    if (this.over) {
      return true;              // 还没到能作答的时刻 / 已经答过，等推进
    }
    this.answer(this.ans);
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

  private answer(i: number): void {
    if (this.over) { return; }
    const q: Q = this.cur();
    if (i === this.ans) {
      const gain: number = 50 + this.leftS;
      this.correct = this.correct + 1;
    this.bumpK(); this.score = this.score + gain;
      this.msg = '✅ ' + q.w + ' = ' + q.opts[0] + '（+' + gain + '）';
    } else {
      this.miss = this.miss + 1;
      this.msg = '❌ ' + q.w + ' = ' + q.opts[0];
      if (this.miss >= MISS_MAX) { this.end(); return; }
    }
    if (this.qi + 1 >= this.diffTotal) { this.end(); return; }
    this.qi = this.qi + 1; this.deal();
  }

  private end(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    // ★ 2026-11-27（规则审计第二批）：题数随难度缩放（简单 7），PASS 恒 8 ⇒ 必败。
    this.over = true; this.won = this.correct >= Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS)) && this.miss < MISS_MAX;
    this.msg = this.won ? TG2('🎉 通关：答对 {0} / {1}', this.correct, this.diffTotal) : TG2('💤 结束：答对 {0} / {1}', this.correct, this.diffTotal);
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'definition_dash', solved: this.won, score: this.score,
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
        .scale({ x: this.k, y: this.k })
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('失误'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.miss + '/' + MISS_MAX)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('倒计时'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).textOverflow({ overflow: TextOverflow.Ellipsis }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(((this.over ? 0 : this.leftS) + Sec())).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
      }
      .width('100%')

      Column({ space: Space.sm }) {
        Text(this.cur().w).fontSize(FontSize.xxxl).fontWeight(FontWeight.Bold)
          .fontColor(Palette.violet)
        Text(TG('它的意思是？')).fontSize(FontSize.xs).fontColor(this.theme.inkFaint).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%').padding(Space.lg).backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg).shadow(Shadow.card)

      Text((this.opts.length > 0 ? this.opts[0] : '')).fontSize(FontSize.md).textAlign(TextAlign.Center).width('100%').constraintSize({ minHeight: Bp.isShort() ? Cell.of(40) : Cell.tap(40) }).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      .fontColor(this.theme.ink).backgroundColor(this.theme.surface).borderRadius(Radius.md)
      .shadow(Shadow.card).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L333'; })
      .onBlur(() => { if (this.tvFocus === 'L333') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L333')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((0)); }); }).onClick(() => { Haptics.tick(); this.answer((0)); })
      Text((this.opts.length > 1 ? this.opts[1] : '')).fontSize(FontSize.md).textAlign(TextAlign.Center).width('100%').constraintSize({ minHeight: Bp.isShort() ? Cell.of(40) : Cell.tap(40) }).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      .fontColor(this.theme.ink).backgroundColor(this.theme.surface).borderRadius(Radius.md)
      .shadow(Shadow.card).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L336'; })
      .onBlur(() => { if (this.tvFocus === 'L336') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L336')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((1)); }); }).onClick(() => { Haptics.tick(); this.answer((1)); })
      Text((this.opts.length > 2 ? this.opts[2] : '')).fontSize(FontSize.md).textAlign(TextAlign.Center).width('100%').constraintSize({ minHeight: Bp.isShort() ? Cell.of(40) : Cell.tap(40) }).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      .fontColor(this.theme.ink).backgroundColor(this.theme.surface).borderRadius(Radius.md)
      .shadow(Shadow.card).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L339'; })
      .onBlur(() => { if (this.tvFocus === 'L339') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L339')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((2)); }); }).onClick(() => { Haptics.tick(); this.answer((2)); })

      Text(this.msg).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).width('100%')
        .textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })


      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L348'; })
        .onBlur(() => { if (this.tvFocus === 'L348') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L348')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }




}
