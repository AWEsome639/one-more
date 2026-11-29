/**
 * 连续再认 —— 图形一个接一个，判断「刚才见过没有」
 * 胜负：24 题答对 ≥ 17 通关，错满 6 题判负　｜　进度：题号 / 答对 / 错误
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
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const POOL: string[] = ['🍎', '🌙', '⚽', '🎈', '🐟', '🔔', '🍀', '🚀',
  '🎲', '🪁', '🧩', '🌻', '🍄', '⚓', '🎩', '🪐'];
const TRIALS: number = 24;
const PASS: number = 17;
const LAG: number = 4;          // 至少隔 4 个位置才允许重复
const REPEAT_P: number = 0.45;  // 重复题占比
const MAX_WRONG: number = 6;
const PER_HIT: number = 50;

interface RecItem {
  icon: string;
  isOld: boolean;
}

@Component
export struct GContinuousRecognition {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：TRIALS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(TRIALS);
  onFinish: (r: GameResult) => void = () => {};

  @State seq: RecItem[] = [];
  /** ★ 2026-11-08 代打见过的图标（按出现顺序，自己记的） */
  private aiSeen: string[] = [];
  @State trial: number = 0;
  @State correct: number = 0;
  @State wrong: number = 0;
  @State msg: string = '';
  @State over: boolean = false;
  @State won: boolean = false;
  private startAt: number = 0;
  private finished: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GContinuousRecognition')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(TRIALS);
     this.reset(); }

  private reset(): void {
    this.trial = 0; this.correct = 0; this.wrong = 0;
    this.over = false; this.won = false; this.finished = false;
    this.msg = TG('第一次见点 🆕，见过点 🔁');
    this.seq = this.buildSeq();
    this.startAt = Date.now();
  }

  /** 生成题流：新图形 + 带间隔的旧图形 */
  private buildSeq(): RecItem[] {
    const seq: RecItem[] = [];
    const seen: string[] = [];
    for (let i = 0; i < this.diffTotal; i++) {
      const fresh: string[] = this.unused(seen);
      const wantOld: boolean = i >= LAG && seen.length >= 3 && Math.random() < REPEAT_P;
      if (wantOld || fresh.length === 0) {
        const j: number = Math.floor(Math.random() * seen.length);
        const oldOne: RecItem = { icon: seen[j], isOld: true };
        seq.push(oldOne);
      } else {
        const ic: string = fresh[Math.floor(Math.random() * fresh.length)];
        seen.push(ic);
        const newOne: RecItem = { icon: ic, isOld: false };
        seq.push(newOne);
      }
    }
    return seq;
  }

  private unused(seen: string[]): string[] {
    const out: string[] = [];
    for (let i = 0; i < POOL.length; i++) {
      if (seen.indexOf(POOL[i]) < 0) { out.push(POOL[i]); }
    }
    return out;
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
    if (this.trial >= this.seq.length) {
      return true;
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 isOld（答案）**：
    //   屏幕上出现的图标是题面；「见过没有」用自己按顺序记下的清单判断。
    const cur: string = this.seq[this.trial].icon;
    let old: boolean = false;
    for (let i = 0; i < this.aiSeen.length; i++) {
      if (this.aiSeen[i] === cur) {
        old = true;
        break;
      }
    }
    this.aiSeen = this.aiSeen.concat([cur]);
    this.answer(old);
    return !this.over;
  }

  /** 提示：直接说是/否 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.trial >= this.seq.length) {
      return Hint.none('none');
    }
    const truth: boolean = this.seq[this.trial].isOld;
    return Hint.make([],
      truth ? TG('是旧的') : TG('是新的'),
      truth ? TG('It is old') : TG('It is new'), t0);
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

  private answer(sayOld: boolean): void {
    if (this.over || this.trial >= this.seq.length) { return; }
    const it: RecItem = this.seq[this.trial];
    const truth: boolean = it.isOld;
    if (sayOld === truth) {
      this.correct++;
      this.msg = TG2("✅ 答对 {0} 题", this.correct);
    } else {
      this.wrong++;
      this.msg = truth ? TG("❌ 它前面出现过") : TG("❌ 它是第一次出现");
    }
    this.trial++;
    if (this.wrong >= MAX_WRONG) { this.end(false); return; }
    // ★ 2026-11-27（规则审计第三批）：试次数随难度缩放（简单 17），PASS 恒 17 ⇒ 必然失败。
    if (this.trial >= this.diffTotal) { this.end(this.correct >= Math.max(1, Math.round(PASS * this.diffTotal / TRIALS))); return; }
  }

  private end(solved: boolean): void {
    this.over = true;
    this.won = solved;
    this.msg = solved ? TG("🎉 通关：答对 ") + this.correct + ' / ' + this.diffTotal
      : TG2('答对 {0} 题，再来一局', String(this.correct));
    if (this.finished) { return; }
    this.finished = true;
    const r: GameResult = {
      gameId: 'continuous_recognition', solved: solved, score: this.correct * PER_HIT,
      durationMs: Date.now() - this.startAt, levelReached: this.correct
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  build() {
    Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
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
        Text((TG('题号'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((Math.min(this.trial + 1, this.diffTotal) + ' / ' + this.diffTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.primary))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.correct), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('错误'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.wrong + ' / ' + MAX_WRONG)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')

      Stack() {
        Text(this.seq.length > 0 && this.trial < this.seq.length ? this.seq[this.trial].icon : '🏁')
          .fontSize(FontSize.hero)
      }.width('100%').layoutWeight(1).backgroundColor(this.theme.surface)
        .borderRadius(Radius.lg).shadow(Shadow.card)
        .animation({ duration: Motion.fast, curve: Motion.snap() })

      Row({ space: Space.sm }) {
        Button((TG('🆕 第一次见')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn((false) ? Palette.primary : Palette.sky))
        .backgroundColor((false) ? Palette.primary : Palette.sky).animation({ duration: Motion.fast, curve: Motion.snap() })
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(52)).enabled(!this.over)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L317'; })
        .onBlur(() => { if (this.tvFocus === 'L317') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L317'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer((false)); }); })
        .onClick(() => { Haptics.tap(); this.answer((false)); })
        Button((TG('🔁 见过')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn((true) ? Palette.primary : Palette.sky))
        .backgroundColor((true) ? Palette.primary : Palette.sky)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(52)).enabled(!this.over)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L325'; })
        .onBlur(() => { if (this.tvFocus === 'L325') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L325'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer((true)); }); })
        .onClick(() => { Haptics.tap(); this.answer((true)); })
      }.width('100%')

      Text(this.msg).fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L335'; })
        .onBlur(() => { if (this.tvFocus === 'L335') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L335')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })

      Text(TG2('答满 {0} 题且答对 ≥ {1} 即通关',Digits(String(this.diffTotal), this.langCode),Digits(String(Math.max(1, Math.round(PASS * this.diffTotal / TRIALS))), this.langCode)))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }




}
