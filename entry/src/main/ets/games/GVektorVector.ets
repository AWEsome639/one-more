/**
 * 向量运算 —— 给出两个平面向量，算 a ± b，从四个候选里选出正确分量
 * 胜负：8 题拿满 600 分以上 ⇒ 通关；进度：题号 / 得分 / 用时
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
const NEED: number = 600;

interface VecPair { ax: number; ay: number; bx: number; by: number; }
interface VecChoice { x: number; y: number; ok: boolean; }
const SLOTS: number[] = [0, 1, 2, 3];

function fmt(n: number): string { return n < 0 ? '−' + String(-n) : String(n); }

@Component
export struct GVektorVector {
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
  @State private cur: VecPair = { ax: 3, ay: 2, bx: 1, by: 4 };
  @State private plus: boolean = true;
  @State private opts: VecChoice[] = [];
  @State private round: number = 1;
  @State private score: number = 0;
  /** ★ 2026-10-15 得分跳动 */
  @State private scorePulse: number = 1;
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private msg: string = '';
  @State private clock: number = 0;
  @State private pick: number = -1;
  private startAt: number = 0;
  private timer: number = -1;
  private nextTo: number = -1;
  private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GVektorVector')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }
  private clearAll(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    if (this.nextTo >= 0) { clearTimeout(this.nextTo); this.nextTo = -1; }
  }
  private reset(): void {
    this.clearAll();
    this.round = 1; this.score = 0; this.over = false; this.won = false;
    this.done = false; this.msg = ''; this.clock = 0; this.startAt = Date.now();
    this.nextRound();
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      if (!this.over) { this.clock = this.clock + 1; }
    }, 1000);
  }
  /** ★ 2026-11-08 按 a ± b 自己算分量，返回匹配选项的下标（不读 ok 标记） */
  private aiVec(): number {
    const tx: number = this.plus ? this.cur.ax + this.cur.bx : this.cur.ax - this.cur.bx;
    const ty: number = this.plus ? this.cur.ay + this.cur.by : this.cur.ay - this.cur.by;
    for (let i = 0; i < this.opts.length; i++) {
      if (this.opts[i].x === tx && this.opts[i].y === ty) {
        return i;
      }
    }
    return -1;
  }

  private trueAns(): VecChoice {
    return {
      x: this.plus ? this.cur.ax + this.cur.bx : this.cur.ax - this.cur.bx,
      y: this.plus ? this.cur.ay + this.cur.by : this.cur.ay - this.cur.by, ok: true
    };
  }
  /** 造 4 个候选（含正确答案），打乱后展示 */
  private nextRound(): void {
    this.pick = -1;
    this.plus = Math.random() < 0.5;
    this.cur = {
      ax: 1 + Math.floor(Math.random() * 8), ay: 1 + Math.floor(Math.random() * 8),
      bx: 1 + Math.floor(Math.random() * 8), by: 1 + Math.floor(Math.random() * 8)
    };
    const tru: VecChoice = this.trueAns();
    const pool: VecChoice[] = [tru];
    while (pool.length < 4) {
      const cand: VecChoice = {
        x: tru.x + Math.floor(Math.random() * 5) - 2,
        y: tru.y + Math.floor(Math.random() * 5) - 2, ok: false
      };
      if (cand.x === tru.x && cand.y === tru.y) { continue; }
      let dup: boolean = false;
      for (let i = 0; i < pool.length; i++) {
        if (pool[i].x === cand.x && pool[i].y === cand.y) { dup = true; }
      }
      if (!dup) { pool.push(cand); }
    }
    const mixed: VecChoice[] = [];
    while (pool.length > 0) { mixed.push(pool.splice(Math.floor(Math.random() * pool.length), 1)[0]); }
    this.opts = mixed;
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
          TG2('答案是第 {0} 个', String(i + 1)),
          TG2('The answer is option {0}', String(i + 1)), t0);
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
    if (this.over || this.pick >= 0) {
      return true;
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 opts[i].ok（答案标记）**：
    //   屏幕给了 a、b 两个向量和 '+/−' ⇒ 自己算分量，再去选项里找这个结果。
    const k: number = this.aiVec();
    if (k >= 0) {
      this.answer(k);
      return true;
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

  private answer(i: number): void {
    if (this.over || this.pick >= 0) { return; }
    this.pick = i;
    if (this.opts[i].ok) {
      this.score += 100 + Math.max(0, 40 - this.clock); this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
      this.msg = TG('✅ 对了！');
    } else {
      const t: VecChoice = this.trueAns();
      this.msg = TG2('❌ 正确答案是 ({0}, {1})', fmt(t.x), fmt(t.y));
    }
    this.nextTo = setTimeout(() => {
      this.nextTo = -1;
      if (this.round >= this.diffTotal) {
        this.over = true;
        this.won = this.score >= NEED;
        this.msg = (this.won ? TG('🎉 通关 ') : TG('💤 结束 ')) +TG2("得分 {0}",Digits(String(this.score), this.langCode));
        this.clearAll();
        this.finish(this.won);
        return;
      }
      this.round = this.round + 1;
      this.nextRound();
    }, 680);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = {
      gameId: 'vektor_vector', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.round
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  build() {
    Column({ space: Space.xxs }) {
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
      Text((TG('题目'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs); Text((this.round + '/' + this.diffTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
      }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card); Column({ space: 2 }) {
      Text((TG('得分'))).fontSize(FontSize.xxs)
        // ★ 得分跳动
        .scale({ x: this.scorePulse, y: this.scorePulse })
        .animation({ duration: Motion.fast, curve: Motion.spring() }).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis }); Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
      }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card); Column({ space: 2 }) {
      Text((TG('用时'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs); Text((this.clock + Sec())).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card) }.width('100%')
      Column({ space: Space.sm }) {
        Text(this.plus ? 'a + b = ?' : 'a − b = ?').fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.emerald))
        Row({ space: Space.sm }) {
        Text(('a')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(Accent.inkOn((Palette.emerald)))
        .width(34).height(Cell.of(34)).textAlign(TextAlign.Center).backgroundColor((Palette.emerald)).borderRadius(Radius.sm)
        Text('(' + fmt((this.cur.ax)) + ', ' + fmt((this.cur.ay)) + ')').fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.width('100%')
        Row({ space: Space.sm }) {
        Text(('b')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(Accent.inkOn((Palette.amber)))
        .width(34).height(Cell.of(34)).textAlign(TextAlign.Center).backgroundColor((Palette.amber)).borderRadius(Radius.sm)
        Text('(' + fmt((this.cur.bx)) + ', ' + fmt((this.cur.by)) + ')').fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.width('100%')
      }.width('100%').padding(Space.lg).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
      Row({ space: Space.sm }) { Text('(' + fmt(this.opts[(0)].x) + ', ' + fmt(this.opts[(0)].y) + ')')
      .fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
      .fontColor(this.pick === (0) ? '#FFFFFF' : this.theme.ink).textAlign(TextAlign.Center)
      .layoutWeight(1).height(Cell.of(56))
      .backgroundColor(this.pick === (0) ? Palette.primaryDeep : this.theme.surfaceAlt).borderRadius(Radius.md)
      .shadow(Shadow.card).scale({ x: this.pick === (0) ? Motion.pressScale : 1, y: this.pick === (0) ? Motion.pressScale : 1 })
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .onClick(() => { Haptics.tick(); this.answer((0)); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L339'; })
      .onBlur(() => { if (this.tvFocus === 'L339') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L339'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((0)); }); }); Text('(' + fmt(this.opts[(1)].x) + ', ' + fmt(this.opts[(1)].y) + ')')
      .fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
      .fontColor(this.pick === (1) ? '#FFFFFF' : this.theme.ink).textAlign(TextAlign.Center)
      .layoutWeight(1).height(Cell.of(56))
      .backgroundColor(this.pick === (1) ? Palette.primaryDeep : this.theme.surfaceAlt).borderRadius(Radius.md)
      .shadow(Shadow.card).scale({ x: this.pick === (1) ? Motion.pressScale : 1, y: this.pick === (1) ? Motion.pressScale : 1 })
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .onClick(() => { Haptics.tick(); this.answer((1)); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L349'; })
      .onBlur(() => { if (this.tvFocus === 'L349') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L349'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((1)); }); }) }.width('100%')
      Row({ space: Space.sm }) { Text('(' + fmt(this.opts[(2)].x) + ', ' + fmt(this.opts[(2)].y) + ')')
      .fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
      .fontColor(this.pick === (2) ? '#FFFFFF' : this.theme.ink).textAlign(TextAlign.Center)
      .layoutWeight(1).height(Cell.of(56))
      .backgroundColor(this.pick === (2) ? Palette.primaryDeep : this.theme.surfaceAlt).borderRadius(Radius.md)
      .shadow(Shadow.card).scale({ x: this.pick === (2) ? Motion.pressScale : 1, y: this.pick === (2) ? Motion.pressScale : 1 })
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .onClick(() => { Haptics.tick(); this.answer((2)); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L360'; })
      .onBlur(() => { if (this.tvFocus === 'L360') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L360'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((2)); }); }); Text('(' + fmt(this.opts[(3)].x) + ', ' + fmt(this.opts[(3)].y) + ')')
      .fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
      .fontColor(this.pick === (3) ? '#FFFFFF' : this.theme.ink).textAlign(TextAlign.Center)
      .layoutWeight(1).height(Cell.of(56))
      .backgroundColor(this.pick === (3) ? Palette.primaryDeep : this.theme.surfaceAlt).borderRadius(Radius.md)
      .shadow(Shadow.card).scale({ x: this.pick === (3) ? Motion.pressScale : 1, y: this.pick === (3) ? Motion.pressScale : 1 })
      .animation({ duration: Motion.fast, curve: Motion.snap() })
      .onClick(() => { Haptics.tick(); this.answer((3)); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L370'; })
      .onBlur(() => { if (this.tvFocus === 'L370') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L370'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((3)); }); }) }.width('100%')
      Text(this.msg.length > 0 ? this.msg : TG('选一个正确答案')).fontSize(FontSize.sm).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).width('100%').textAlign(TextAlign.Center)
      Button(this.over ? TG('再来一局') : TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.emerald))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.emerald)
        .borderRadius(Radius.md).width('100%').height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L379'; })
        .onBlur(() => { if (this.tvFocus === 'L379') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L379'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      Text(TG('提示：a − b 是逐分量相减，符号别弄反')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }



}