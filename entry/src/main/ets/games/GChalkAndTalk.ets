/** 边写边说 —— 双任务：判断词语类别（说）+ 等光标踩中 ✦ 时落笔（写）
 * 胜负：得分 ≥12 且落笔 ≥3 即通关｜说对 +2 / 说错 -2 / 写对 +1 / 写歪 -1｜进度：剩余 / 得分 / 说·写 */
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
import { Digits, Sec } from '../core/I18n';
import { Tv } from '../core/Tv';

const SLOTS: number = 8; const SLOT_IDX: number[] = [0, 1, 2, 3, 4, 5, 6, 7];
const TOTAL_S: number = 30; const TICK_MS: number = 500;
const PASS: number = 12; const WRITE_MIN: number = 3; const SAY_GAP_MS: number = 600;

/** ★ 2026-11-26（i18n 审计）：模块级 TG 常量只在加载时求值一次，切语言后不更新。
 *  改为函数：渲染到哪取到哪（本文件引用已改成 CAT_NAMES()）。 */
function CAT_NAMES(): string[] {
  return [TG('水果'), TG('动物'), TG('颜色'), TG('交通工具')];
}
/**
 * ★ 2026-11-26（真机 i18n 验证发现）：词表里一半没包 TG ⇒ 英文界面出题会变成
 *   「does “红色” belong to “Vehicles”?」—— 选项翻了、被判断的词还是中文。
 *   这些词在字典里本来就有 10 语言，全部包上即可（key 覆盖率不变）。
 */
const CATS: string[][] = [
  [TG('苹果'), TG('香蕉'), TG('橙子'), TG('葡萄')],
  [TG('老虎'), TG('大象'), TG('熊猫'), TG('兔子')],
  [TG('红色'), TG('蓝色'), TG('绿色'), TG('黄色')],
  [TG('汽车'), TG('火车'), TG('飞机'), TG('轮船')]
];

@Component
export struct GChalkAndTalk {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：PASS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(PASS);
  onFinish: (r: GameResult) => void = () => {};

  @State cursor: number = 0; @State goal: number = 3; @State ticks: number = 0;
  @State leftS: number = TOTAL_S; @State score: number = 0; @State talkOk: number = 0;
  @State writeOk: number = 0; @State word: string = ''; @State cat: string = '';
  @State truth: boolean = true; @State trueCat: string = ''; @State msg: string = '';
  @State sayLock: boolean = false; @State over: boolean = false; @State won: boolean = false;
  private startAt: number = 0; private timer: number = -1; private gap: number = -1; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GChalkAndTalk')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(PASS);
     this.reset(); }
  aboutToDisappear(): void { this.stop(); }
  private stop(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; } if (this.gap >= 0) { clearTimeout(this.gap); this.gap = -1; } }
  private reset(): void {
    this.stop();
    this.cursor = 0; this.ticks = 0; this.leftS = TOTAL_S; this.score = 0;
    this.talkOk = 0; this.writeOk = 0; this.over = false; this.won = false;
    this.done = false; this.sayLock = false; this.startAt = Date.now();
    this.newGoal(); this.newTalk();
    this.msg = TG('两件事同时干：说类别 + 踩点落笔');
    this.timer = setInterval(() => { this.tick(); }, TICK_MS);
  }
  private tick(): void {
    if (this.over) { return; }
    this.ticks = this.ticks + 1;
    this.cursor = (this.cursor + 1) % SLOTS;
    if (this.ticks % 2 === 0) {
      this.leftS = this.leftS - 1;
      if (this.leftS <= 0) { this.end(); }
    }
  }
  private newGoal(): void { this.goal = Math.floor(Math.random() * SLOTS); }
  /** 一半概率抽到真类别，一半概率抽到错的 */
  private newTalk(): void {
    const a: number = Math.floor(Math.random() * CATS.length);
    const b: number = (a + 1 + Math.floor(Math.random() * (CATS.length - 1))) % CATS.length;
    const ok: boolean = Math.random() < 0.5;
    this.word = CATS[a][Math.floor(Math.random() * CATS[a].length)];
    this.cat = ok ? CAT_NAMES()[a] : CAT_NAMES()[b];
    this.trueCat = CAT_NAMES()[a]; this.truth = ok;
  }
  /** 通关 = 说得准 + 真落过笔，防「只刷说」或「只刷写」 */
  private target(): boolean { return this.score >= this.diffTotal && this.writeOk >= WRITE_MIN; }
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
    if (this.cursor === this.goal) {
      this.write();
      return !this.over;
    }
    if (this.sayLock) {
      return true;
    }
    this.say(this.truth);
    return !this.over;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.cursor === this.goal) {
      return Hint.make([],
        TG2('光标正踩在 ✦ 上 ⇒ 立刻点「落笔 ✍️」'),
        TG2('The cursor is on ✦ — tap 落笔 ✍️ now'), t0);
    }
    if (this.truth) {
      return Hint.make([],
        TG2('「{0}」确实属于{1} ⇒ 说「是」', this.word, this.trueCat),
        TG2('{0} really is a kind of {1} — answer 是', this.word, this.trueCat), t0);
    }
    return Hint.make([],
      TG2('「{0}」其实属于{1}，不是{2} ⇒ 说「否」', this.word, this.trueCat, this.cat),
      TG2('{0} is a {1}, not a {2} — answer 否', this.word, this.trueCat, this.cat), t0);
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

  private say(said: boolean): void {
    if (this.over || this.sayLock) { return; }
    if (said === this.truth) {
      this.score = this.score + 2; this.talkOk = this.talkOk + 1; this.msg = TG('✅ 说对了 +2');
    } else {
      this.score = this.score > 2 ? this.score - 2 : 0;
      this.msg = TG2('❌ 说错了 -2（{0} 属于{1}）', this.word, this.trueCat);
    }
    this.newTalk(); this.sayLock = true;
    this.gap = setTimeout(() => { this.gap = -1; this.sayLock = false; }, SAY_GAP_MS);
    if (this.target()) { this.end(); }
  }
  private write(): void {
    if (this.over) { return; }
    if (this.cursor === this.goal) {
      this.score = this.score + 1; this.writeOk = this.writeOk + 1; this.msg = TG('✍️ 落笔成功 +1');
      this.newGoal(); if (this.target()) { this.end(); }
      return;
    }
    this.score = this.score > 0 ? this.score - 1 : 0; this.msg = TG('✍️ 写歪了 -1');
  }
  private end(): void {
    this.stop();
    this.over = true; this.won = this.target();
    this.msg = TG2("{0}得分 {1}　落笔 {2}", (this.won ? TG('🎉 通关：') : TG('💤 结束：')),Digits(String(this.score), this.langCode),Digits(String(this.writeOk), this.langCode)); this.finish(this.won);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'chalk_and_talk', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.talkOk + this.writeOk };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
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
            Row({ space: Space.sm }) {
        Column({ space: Space.xs }) {
        Text((TG('剩余'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.leftS + Sec())).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.orange))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('说/写'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((this.talkOk + '/' + this.writeOk)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.sky))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Column({ space: Space.xs }) {
        Text(TG2('说：「{0}」属于「{1}」吗？', this.word, this.cat)).fontSize(FontSize.lg).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontWeight(FontWeight.Bold).fontColor(this.theme.ink).width('100%').textAlign(TextAlign.Center)
        Row({ space: Space.sm }) {
          Button((TG('是')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(Accent.inkOn((true) ? Palette.emerald : Palette.rose))
          .backgroundColor((true) ? Palette.emerald : Palette.rose)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.tap(44))
          .enabled(!this.over && !this.sayLock).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L308'; })
          .onBlur(() => { if (this.tvFocus === 'L308') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L308')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.say((true)); }); }).onClick(() => { Haptics.tap(); this.say((true)); })
          Button((TG('否')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(Accent.inkOn((false) ? Palette.emerald : Palette.rose))
          .backgroundColor((false) ? Palette.emerald : Palette.rose)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.tap(44))
          .enabled(!this.over && !this.sayLock).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L313'; })
          .onBlur(() => { if (this.tvFocus === 'L313') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L313')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.say((false)); }); }).onClick(() => { Haptics.tap(); this.say((false)); })
        }.width('100%')
      }.width('100%').padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      Text(TG2("写：光标踩中 ✦ 时落笔　得分 ≥{0} 且落笔 ≥{1} 通关",Digits(String(this.diffTotal), this.langCode), WRITE_MIN)).fontSize(FontSize.xs).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
      Row({ space: Space.xs }) {
        ForEach(SLOT_IDX, (i: number) => { Text((i) === this.cursor ? '✍️' : ((i) === this.goal ? '✦' : '·'))
        .fontSize(FontSize.md).textAlign(TextAlign.Center).layoutWeight(1).height(Cell.of(36))
        .backgroundColor((i) === this.cursor ? Palette.orange : ((i) === this.goal ? Palette.amber : this.theme.surface))
        .borderRadius(Radius.xs).animation({ duration: Motion.fast, curve: Motion.snap() }) }, (i: number) => 's' + i)
      }.width('100%').padding(Space.sm).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
      Button(TG('落笔 ✍️'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontColor(Accent.inkOn(Palette.orange)).backgroundColor(Palette.orange)
        .borderRadius(Radius.md).width('100%').height(Cell.of(56))
        .animation({ duration: Motion.fast, curve: Motion.snap() }).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L327'; })
        .onBlur(() => { if (this.tvFocus === 'L327') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L327')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.write(); }); }).onClick(() => { Haptics.tap(); this.write(); })
      Text(this.msg).fontSize(FontSize.md).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L332'; })
        .onBlur(() => { if (this.tvFocus === 'L332') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L332')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }




}
