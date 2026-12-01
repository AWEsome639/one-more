/**
 * 词汇冲刺 —— 60 秒内按中文释义抢答英文单词，连击加分
 * 胜负：答对 12 个通关｜时间耗尽失败｜进度：答对 / 连击 / 剩余时间
 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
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
const LIMIT_MS: number = 60000; const TICK_MS: number = 100;
const TARGET: number = 12; const PENALTY_MS: number = 3000; const FEED_MS: number = 900;
interface Quiz { w: string; hint: string }
const BANK: Quiz[] = [
  { w: 'APPLE', hint: TG('苹果') }, { w: 'BRIDGE', hint: TG('桥') }, { w: 'CANDLE', hint: TG('蜡烛') },
  { w: 'DOCTOR', hint: TG('医生') }, { w: 'ENGINE', hint: TG('发动机') }, { w: 'FOREST', hint: TG('森林') },
  { w: 'GARDEN', hint: TG('花园') }, { w: 'HARBOR', hint: TG('港口') }, { w: 'ISLAND', hint: TG('岛屿') },
  { w: 'JUNGLE', hint: TG('丛林') }, { w: 'KITCHEN', hint: TG('厨房') }, { w: 'LADDER', hint: TG('梯子') },
  { w: 'MARKET', hint: TG('市场') }, { w: 'NEEDLE', hint: TG('针') }, { w: 'ORCHID', hint: TG('兰花') },
  { w: 'POCKET', hint: TG('口袋') }, { w: 'QUARTZ', hint: TG('石英') }, { w: 'RIBBON', hint: TG('丝带') },
  { w: 'SILVER', hint: TG('银') }, { w: 'TEMPLE', hint: TG('庙宇') }, { w: 'UMBRELLA', hint: TG('雨伞') },
  { w: 'VILLAGE', hint: TG('村庄') }, { w: 'WHISPER', hint: TG('低语') }, { w: 'YELLOW', hint: TG('黄色') }
];
function mixQuiz(src: Quiz[]): Quiz[] {
  const out: Quiz[] = src.slice();
  for (let i = out.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: Quiz = out[i]; out[i] = out[j]; out[j] = t;
  }
  return out;
}
function mixText(src: string[]): string[] {
  const out: string[] = src.slice();
  for (let i = out.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: string = out[i]; out[i] = out[j]; out[j] = t;
  }
  return out;
}
@Component
export struct GWordSurge {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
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
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  onFinish: (r: GameResult) => void = () => {};
  @State hint: string = ''; @State answer: string = ''; @State opts: string[] = [];
  @State hits: number = 0; @State score: number = 0; @State streak: number = 0;
  @State best: number = 0; @State leftMs: number = this.diffTotal; @State picked: number = -1;
  @State msg: string = ''; @State over: boolean = false; @State won: boolean = false;
  // ★ 2026-11-08 常驻结果行：反馈不再依赖显示的几秒，随时能回看上一题的对错
  @State private lastFb: string = '';
  @State private lastOk: boolean = true;
  private pool: Quiz[] = []; private at: number = 0; private penalty: number = 0;
  private startAt: number = 0; private timer: number = -1; private feed: number = -1;
  private settled: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = AppClock.netNow(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GWordSurge')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.timeNow(LIMIT_MS);
     this.reset(); }
  aboutToDisappear(): void { this.stopAll(); }
  private stopAll(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    if (this.feed >= 0) { clearTimeout(this.feed); this.feed = -1; }
  }
  private reset(): void {
    this.lastFb = ''; this.lastOk = true;   // ★ 重开清常驻结果行
    this.stopAll();
    this.pool = mixQuiz(BANK);
    this.at = 0; this.hits = 0; this.score = 0; this.streak = 0; this.best = 0;
    this.penalty = 0; this.leftMs = this.diffTotal; this.picked = -1;
    this.over = false; this.won = false; this.settled = false; this.startAt = AppClock.netNow();
    this.load();
    this.timer = setInterval(() => { this.tick(); }, TICK_MS);
  }
  private load(): void {
    // ★ 2026-11-08 常驻结果行：在加载下一题之前，把上一题的反馈存下来（窗口再短也能回看）
      const fbV: string = this.msg;
      if (fbV.indexOf('✅') >= 0 || fbV.indexOf('🎉') >= 0) { this.lastFb = fbV; this.lastOk = true; }
      else if (fbV.indexOf('❌') >= 0 || fbV.indexOf('💤') >= 0 || fbV.indexOf('😵') >= 0 || fbV.indexOf('⏰') >= 0 || fbV.indexOf('⌛') >= 0) { this.lastFb = fbV; this.lastOk = false; }

    const q: Quiz = this.pool[this.at % this.pool.length];
    const others: string[] = [];
    for (let i = 0; i < this.pool.length; i++) {
      if (this.pool[i].w !== q.w) { others.push(this.pool[i].w); }
    }
    this.answer = q.w; this.hint = q.hint;
    this.opts = mixText(mixText(others).slice(0, 3).concat([q.w]));
    this.picked = -1;
  }
  private tick(): void {
    if (AppClock.isPaused() || this.over) { return; }
    const gap: number = AppClock.netNow() - this.startAt + this.penalty;
    this.leftMs = gap >= this.diffTotal ? 0 : this.diffTotal - gap;
    if (gap >= this.diffTotal) {
      this.over = true; this.won = false; this.msg = TG2("⌛ 时间到 —— 答对 {0} 个", this.hits); this.finish(false);
    }
  }
  /** 提示：和代打同一个循环，只把"点"换成"说" */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    for (let i = 0; i < this.opts.length; i++) {
      if (this.opts[i] === this.answer) {
        return Hint.make([i],
          TG2('点第 {0} 个', String(i + 1)),
          TG2('Tap number {0}', String(i + 1)), t0);
      }
    }
    return Hint.none('none');
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 选项型直取：找 opts[i] === answer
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
      return true;              // 答完了，等它换下一题
    }
    for (let i = 0; i < this.opts.length; i++) {
      if (this.opts[i] === this.answer) {
        this.tap(i);
        return true;
      }
    }
    return false;
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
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
    if (this.over || this.picked >= 0 || this.opts.length <= i) { return; }
    this.picked = i;
    if (this.opts[i] === this.answer) {
      this.hits = this.hits + 1; this.streak = this.streak + 1;
      if (this.streak > this.best) { this.best = this.streak; }
      this.score = this.score + 100 + this.streak * 20;
      this.msg = TG2('✅ {0} = {1}（连击 {2}）', this.answer, this.hint, this.streak);
      if (this.hits >= TARGET) {
        this.over = true; this.won = true; this.msg = TG2('🎉 答对 {0} 个，通关！', String(TARGET));
        this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true); return;
      }
    } else {
      this.streak = 0; this.penalty = this.penalty + PENALTY_MS;
      this.score = this.score > 30 ? this.score - 30 : 0;
      this.msg = TG2('❌ 正确是 {0}（{1}），扣 3 秒', this.answer, this.hint);
    }
    this.feed = setTimeout(() => { this.feed = -1; this.at = this.at + 1; this.load(); }, FEED_MS);
  }
  private finish(solved: boolean): void {
    if (this.settled) { return; }
    this.settled = true; this.stopAll();
    const r: GameResult = { gameId: 'word_surge', solved: solved, score: this.score,
      durationMs: AppClock.netNow() - this.startAt, levelReached: this.hits };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  private toneAt(i: number): string {
    if (this.picked < 0 || this.opts.length <= i) { return this.theme.surface; }
    if (this.opts[i] === this.answer) { return Palette.emerald; }
    return i === this.picked ? Palette.rose : this.theme.surface;
  }
  private inkAt(i: number): string {
    if (this.picked >= 0 && this.opts.length > i
      && (this.opts[i] === this.answer || i === this.picked)) { return '#FFFFFF'; }
    return this.theme.ink;
  }
  build() {
    // ★ 2026-11-16（判据 2782/2785）：矮屏容器间距 sm→xs
    Column({ space: Bp.isShort() ? Space.xs : Space.md }) {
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
        Column({ space: Space.xs }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.hits + ' / ' + TARGET)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('连击'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.streak), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.violet))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('剩余'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(((this.leftMs / 1000).toFixed(1) + Sec())).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Column({ space: Space.xs }) {
        Text('「' + this.hint + '」').fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        Text(TG('选出对应的英文单词')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%').padding(Bp.isShort() ? Space.sm : Space.md).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
      Text(this.msg).fontSize(FontSize.sm)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() }).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center).fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      // ★ 常驻结果行：答过之后固定显示上一次对错（用全角空格占位，避免布局跳动）
      Text(this.lastFb.length > 0 && this.lastFb !== this.msg ? this.lastFb : '　')
        .fontSize(FontSize.xxs).fontColor(this.lastOk ? Palette.emerald : Palette.rose)
        .width('100%').textAlign(TextAlign.Center)
      // ★ 2026-11-23（Windows 实测）：short 屏 4 个选项 × minHeight 52vp + 提示卡 padding
      //   超出 533vp ⇒ 第 4 个选项整块出屏（截图 Word Surge 底部 TEMPLE 被切）。
      //   short 下降 minHeight 到 40、选项间距 sm→xs；高屏逐字不变。
      Column({ space: Bp.isShort() ? Space.xs : Space.sm }) {
        ForEach([0, 1, 2, 3], (i: number) => { Text(this.opts.length > (i) ? this.opts[(i)] : '').fontSize(FontSize.lg).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center).fontColor(this.inkAt((i))).width('100%').constraintSize({ minHeight: Cell.of(Bp.isShort() ? 40 : 52) }).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).backgroundColor(this.toneAt((i))).borderRadius(Radius.md).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() }).onClick(() => { Haptics.tick(); this.tap((i)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L328'; })
        .onBlur(() => { if (this.tvFocus === 'L328') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L328'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((i)); }); }) }, (i: number) => 'o' + i)
      }.width('100%')
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary).borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L338'; })
      .onBlur(() => { if (this.tvFocus === 'L338') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L338'))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      // ★ 2026-11-23（Windows 实测）：short 屏这行页脚会被屏底切掉一半 ⇒ 矮屏不渲染
      //   （分数/最高连击都是本局统计，页头已有答对/连击/剩余，不丢信息）。
      Text(TG2("得分 {0}｜最好连击 {1}｜答错扣 3 秒",Digits(String(this.score), this.langCode),Digits(String(this.best), this.langCode))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
        .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


}
