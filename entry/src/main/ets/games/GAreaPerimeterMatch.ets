/**
 * 面积周长 —— 两个矩形，比面积或比周长（题面随机）；长宽按真实比例画，可以目测
 * 判据：面积 = 长×宽，周长 = 2×(长+宽)　胜负：10 题答对 ≥7 通关　进度：题号 / 答对 / 得分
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
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';
const MAXSIDE: number = 12; const TOTAL: number = 10; const PASS: number = 7; const NEXT_MS: number = 820;
/** ★ 2026-11-26（i18n 审计）：模块级 TG 常量只在加载时求值一次，切语言后不更新。
 *  改为函数：渲染到哪取到哪（本文件引用已改成 CHOICES()）。 */
function CHOICES(): string[] {
  return [TG('A 更大'), TG('B 更大'), TG('一样大')];
}
@Component
export struct GAreaPerimeterMatch {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：题数（简单 8 / 普通 10 / 困难 13）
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
  @State private qTotal: number = GameDiff.sizeNow(10);
  onFinish: (r: GameResult) => void = () => {};
  @State w1: number = 4; @State h1: number = 3; @State w2: number = 6; @State h2: number = 2;
  @State metric: number = 0; @State ansIdx: number = 0; @State picked: number = -1;
  @State round: number = 1; @State rightN: number = 0; @State score: number = 0;
  @State over: boolean = false; @State won: boolean = false; @State msg: string = '';
  // ★ 2026-11-08 常驻结果行：反馈不再依赖显示的几秒，随时能回看上一题的对错
  @State private lastFb: string = '';
  @State private lastOk: boolean = true;
  private startAt: number = 0; private finished: boolean = false; private nextTo: number = -1;
  private slots: number[] = [0, 1, 2];
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GAreaPerimeterMatch')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.qTotal = GameDiff.sizeNow(10);
     this.reset(); }
  aboutToDisappear(): void { this.clearNext(); }
  private clearNext(): void { if (this.nextTo >= 0) { clearTimeout(this.nextTo); this.nextTo = -1; } }
  private reset(): void {
    this.lastFb = ''; this.lastOk = true;   // ★ 重开清常驻结果行
    this.clearNext(); this.round = 1; this.rightN = 0; this.score = 0; this.over = false;
    this.won = false; this.finished = false; this.startAt = Date.now(); this.ask();
  }
  private rnd(): number { return 2 + Math.floor(Math.random() * (MAXSIDE - 1)); }
  private area(w: number, h: number): number { return w * h; }
  private peri(w: number, h: number): number { return 2 * (w + h); }
  private val(w: number, h: number): number { return this.metric === 0 ? this.area(w, h) : this.peri(w, h); }
  private pct(v: number): string { return Math.round(v / MAXSIDE * 100) + '%'; }
  private ask(): void {
    const w1: number = this.rnd(); const h1: number = this.rnd();
    const w2: number = this.rnd(); let h2: number = this.rnd();
    while (w1 === w2 && h1 === h2) { h2 = this.rnd(); }
    this.w1 = w1; this.h1 = h1; this.w2 = w2; this.h2 = h2;
    this.metric = Math.random() < 0.5 ? 0 : 1; this.picked = -1; this.ansIdx = this.cmp();
    this.msg = TG('看图比一比，然后再选');
  }
  /** 0 = A 大，1 = B 大，2 = 一样大 */
  private cmp(): number {
    const a: number = this.val(this.w1, this.h1);
    const b: number = this.val(this.w2, this.h2);
    if (a > b) { return 0; }
    return a === b ? 2 : 1;
  }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 答案就在状态里（this.ansIdx）+ 有"已答"守卫
  /** 提示：直接报正确的那个选项（这款的答案就存在 this.ansIdx 里） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const n: number = this.ansIdx;
    return Hint.make([n],
      TG2('答案是第 {0} 个', String(n + 1)),
      TG2('The answer is option {0}', String(n + 1)), t0);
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
    if (this.picked >= 0) {
      return true;              // 这题答过了，等 setTimeout 进下一题
    }
    // ★ 2026-11-09（ai-fixer-a）**不再读 ansIdx**：
    //   图上给了两个矩形的宽高，比面积或周长（metric 写在屏幕上）⇒ 自己算两个再比。
    const a: number = this.val(this.w1, this.h1);
    const b: number = this.val(this.w2, this.h2);
    this.pick(a > b ? 0 : (a === b ? 2 : 1));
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

  private pick(i: number): void {
    if (this.picked >= 0 || this.over) { return; }
    this.picked = i;
    const a: number = this.val(this.w1, this.h1);
    const b: number = this.val(this.w2, this.h2);
    if (i === this.ansIdx) { this.rightN = this.rightN + 1; this.score = this.score + 130; this.msg = TG2('✅ 对了 —— A {0}，B {1}', a, b); }
    else { this.score = Math.max(0, this.score - 20); this.msg = TG2('❌ 错了 —— A {0}，B {1}', a, b); }
    this.clearNext();
    this.nextTo = setTimeout(() => { this.nextTo = -1; this.next(); }, NEXT_MS);
  }
  private next(): void {
    // ★ 2026-11-08 常驻结果行：在加载下一题之前，把上一题的反馈存下来（窗口再短也能回看）
      const fbV: string = this.msg;
      if (fbV.indexOf('✅') >= 0 || fbV.indexOf('🎉') >= 0) { this.lastFb = fbV; this.lastOk = true; }
      else if (fbV.indexOf('❌') >= 0 || fbV.indexOf('💤') >= 0 || fbV.indexOf('😵') >= 0 || fbV.indexOf('⏰') >= 0 || fbV.indexOf('⌛') >= 0) { this.lastFb = fbV; this.lastOk = false; }

    if (this.over) { return; }
    if (this.round < this.qTotal) { this.round = this.round + 1; this.ask(); return; }
    // ★ 2026-11-27：题数随难度（7/10/13），通关线按题数缩放。
    this.over = true; this.won = this.rightN >= Math.max(1, Math.round(PASS * this.qTotal / TOTAL));
    this.msg = this.won ? TG2("🎉 答对 {0}/{1}，通关！",Digits(String(this.rightN), this.langCode),Digits(String(this.qTotal), this.langCode)) : TG2("😵 只答对 {0}/{1}，差 {2} 题", this.rightN, this.qTotal, (Math.max(1, Math.round(PASS * this.qTotal / TOTAL)) - this.rightN));
    this.finish(this.won);
  }
  private finish(solved: boolean): void {
    if (this.finished) { return; }
    this.finished = true;
    const r: GameResult = { gameId: 'area_perimeter_match', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.rightN };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  build() {
    Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('题号'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((this.round + '/' + this.qTotal)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.sky))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.rightN + '/' + Math.max(1, Math.round(PASS * this.qTotal / TOTAL)))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((String(this.score))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }
      .width('100%')
      Text(this.metric === 0 ? TG('谁的面积更大？') : TG('谁的周长更大？'))
        .fontSize(FontSize.lg).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center)
        .fontColor(Accent.textOn(this.theme.isDark, Palette.primaryDeep))
      Row({ space: Space.sm }) {
        Column({ space: Space.xs }) {
        Column() {
        Stack() {
        Text((this.w1) + '×' + (this.h1)).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(Accent.inkOn((Palette.emerald)))
        }
        .width(this.pct((this.w1))).height(this.pct((this.h1))).backgroundColor((Palette.emerald)).borderRadius(Radius.xs)
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        }
        .width('100%').height(Bp.isShort() ? 70 : 96).justifyContent(FlexAlign.Center)
        Text(true ? 'A' : 'B').fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        Text(this.picked < 0 ? TG('面积 ?  周长 ?')
          : TG2('面积 {0} · 周长 {1}', this.area((this.w1), (this.h1)), this.peri((this.w1), (this.h1))))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
        Column({ space: Space.xs }) {
        Column() {
        Stack() {
        Text((this.w2) + '×' + (this.h2)).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(Accent.inkOn((Palette.sky)))
        }
        .width(this.pct((this.w2))).height(this.pct((this.h2))).backgroundColor((Palette.sky)).borderRadius(Radius.xs)
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        }
        .width('100%').height(Bp.isShort() ? 70 : 96).justifyContent(FlexAlign.Center)
        Text(false ? 'A' : 'B').fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor((Palette.sky))
        Text(this.picked < 0 ? TG('面积 ?  周长 ?')
          : TG2('面积 {0} · 周长 {1}', this.area((this.w2), (this.h2)), this.peri((this.w2), (this.h2))))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
      }
      .width('100%')
      Text(this.msg).fontSize(FontSize.sm).width('100%').textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      // ★ 常驻结果行：答过之后固定显示上一次对错（用全角空格占位，避免布局跳动）
      Text(this.lastFb.length > 0 && this.lastFb !== this.msg ? this.lastFb : '　')
        .fontSize(FontSize.xxs).fontColor(this.lastOk ? Palette.emerald : Palette.rose)
        .width('100%').textAlign(TextAlign.Center)
      Row({ space: Space.sm }) {
        ForEach(this.slots, (i: number) => {
          Text(CHOICES()[(i)]).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
          .fontColor(this.picked >= 0 && ((i) === this.ansIdx || (i) === this.picked) ? Accent.inkOn(this.picked < 0 ? this.theme.surface : ((i) === this.ansIdx ? Palette.emerald : ((i) === this.picked ? Palette.rose : this.theme.surface))) : this.theme.ink)
          .layoutWeight(1).height(Cell.of(50))
          .backgroundColor(this.picked < 0 ? this.theme.surface
          : ((i) === this.ansIdx ? Palette.emerald : ((i) === this.picked ? Palette.rose : this.theme.surface)))
          .borderRadius(Radius.md).shadow(Shadow.card)
          .animation({ duration: Motion.fast, curve: Motion.snap() }).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L303'; })
          .onBlur(() => { if (this.tvFocus === 'L303') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L303')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((i)); }); }).onClick(() => { Haptics.tick(); this.pick((i)); })
        }, (i: number) => 'c' + i)
      }
      .width('100%')
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      HintBar({
        showHint: true,
        onHintTap: () => { this.askHint(); },
  onAutoTap: () => { this.askAuto(); },
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
      Button(this.over ? (this.won ? TG('已通关 🎉') : TG('再来一局')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.primary)).borderRadius(Radius.md).width('100%').height(Cell.of(46))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.primary).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L321'; })
        .onBlur(() => { if (this.tvFocus === 'L321') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L321')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      Text(TG('提示：面积看长宽之积，周长看四条边之和 —— 细长条的周长往往更大'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

  /** kind: 0 = A，1 = B */


}
