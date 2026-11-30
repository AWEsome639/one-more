/**
 * 打字速度 —— 照抄屏幕上的一句话，实时统计 WPM 与正确率
 * 胜负：5 句都在本档时限内打完且正确率 ≥ 90% 通关 ｜ 进度：第几句 / WPM / 正确率 / 剩余秒
 */
import { FontSize, Space, Radius, Palette, Theme, Shadow, Cell, Accent } from '../core/Design';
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
import { AppClock } from '../core/AppClock';

const ROUNDS: number = 5; const LIMIT_MS: number = 25000;
const TICK_MS: number = 100; const PASS_ACC: number = 90;

const LINES: string[] = [
  'the quick brown fox jumps over the lazy dog', 'practice every day and the fingers will remember',
  'a small step today becomes a long road tomorrow', 'keep the rhythm steady and the errors will fall away',
  'type with your eyes ahead and your hands will follow', 'slow is smooth and smooth is fast in the end',
  'every long word is only a row of small letters', 'read the whole line first then let the hands run'
];

function norm(s: string): string {
  const parts: string[] = s.trim().toLowerCase().split(' '); const out: string[] = [];
  for (let i = 0; i < parts.length; i++) { if (parts[i].length > 0) { out.push(parts[i]); } }
  return out.join(' ');
}

function matched(typed: string, target: string): number {
  const n: number = typed.length < target.length ? typed.length : target.length;
  let ok: number = 0;
  for (let i = 0; i < n; i++) { if (typed.charAt(i) === target.charAt(i)) { ok = ok + 1; } }
  return ok;
}

/** 从 0..total-1 中随机取 k 个互不相同的下标 */
function pickIndexes(total: number, k: number): number[] {
  const pool: number[] = []; const out: number[] = [];
  for (let i = 0; i < total; i++) { pool.push(i); }
  while (out.length < k) { const j: number = Math.floor(Math.random() * pool.length); out.push(pool[j]); pool.splice(j, 1); }
  return out;
}

@Component
export struct GTypingSpeed {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  /** 代打计时器（-1 = 未运行）。必须 @State */
  @State private autoId: number = -1;
  /** ★ 第 1158 轮：焦点框自绘（`.outline()`）。空串 = 无焦点 */
  @State private tvFocus: string = '';
  /** 演示动画（项目 C）：-1 = 未运行 */
  @State private demoId: number = -1;
  @State private demoLeft: number = 0;
  // ★ 2026-11-01 演示三拍（共用组件 DemoBar 承载展示）
  @State private demoMsg: string = '';
  @State private demoPhase: number = 0;
  @State private demoRound: number = 0;
  private demoHintText: string = '';   // 演示第 1 轮算出的提示，后续复用
  @State private order: number[] = []; @State private qi: number = 0;
  @State private typed: string = ''; // ★ 难度作用到玩法：本局时限 = 基础 × 难度倍率（简单 1.5× / 普通 1× / 困难 0.7×）
  private total: number = GameDiff.timeNow(LIMIT_MS);
  @State private leftMs: number = 0;
  @State private wpm: number = 0; @State private acc: number = 100;
  @State private doneRounds: number = 0; @State private msg: string = '';
  @State private over: boolean = false; @State private won: boolean = false;
  @State private k: number = 1;

  private startAt: number = 0; private roundAt: number = 0; private timer: number = -1;
  private baseOk: number = 0; private baseTyped: number = 0; private finished: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = AppClock.netNow(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GTypingSpeed')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.total = GameDiff.timeNow(LIMIT_MS);   // 难度可能刚变过，必须重算
     this.reset(); }
  aboutToDisappear(): void { this.stop(); }

  private stop(): void { if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; } }

  private target(): string { return LINES[this.order[this.qi]]; }

  /** ★ 2026-10-14 动画补齐：进度/得分脉冲（本款原来一处 .animation() 都没有） */

  private bumpK(): void {

    this.k = 1.16;

    animateTo({ duration: 180, curve: Curve.EaseOut }, () => { this.k = 1; });

  }


  private reset(): void {
    this.stop();
    this.order = pickIndexes(LINES.length, ROUNDS);
    this.qi = 0; this.typed = ''; this.leftMs = this.total; this.wpm = 0; this.acc = 100;
    this.doneRounds = 0; this.over = false; this.won = false; this.finished = false;
    this.baseOk = 0; this.baseTyped = 0;
    this.startAt = AppClock.netNow(); this.roundAt = AppClock.netNow();
    this.msg = TG('照着上面那句打，打完自动换句');
    this.timer = setInterval(() => { this.tick(); }, TICK_MS);
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 没有"答案字段"—— 要打的就是 this.target()，填满再走玩家的结算（roundDone）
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
    this.typed = this.target();
    this.roundDone();
    return !this.over;
  }

  /** 提示：报这一句里还没打的部分 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const t: string = this.target();
    if (this.typed.length >= t.length) {
      return Hint.none('none');
    }
    const rest: string = t.substring(this.typed.length);
    return Hint.make([], TG2('接下来要打：{0}', rest),
      TG2('Coming up: {0}', rest), t0);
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

  private statsNow(): void {
    const totalOk: number = this.baseOk + matched(this.typed, this.target());
    const totalTyped: number = this.baseTyped + this.typed.length;
    const mins: number = (AppClock.netNow() - this.startAt) / 60000;
    this.wpm = mins > 0 ? Math.round((totalOk / 5) / mins) : 0;
    this.bumpK();
    this.acc = totalTyped > 0 ? Math.round(totalOk * 100 / totalTyped) : 100;
  }

  private roundDone(): void {
    this.baseOk = this.baseOk + matched(this.typed, this.target());
    this.baseTyped = this.baseTyped + this.target().length;
    this.typed = ''; this.statsNow();
    this.doneRounds = this.doneRounds + 1;
    if (this.qi + 1 >= ROUNDS) { this.end(); return; }
    this.qi = this.qi + 1; this.leftMs = this.total; this.roundAt = AppClock.netNow();
  }

  private tick(): void {
    if (AppClock.isPaused() || this.over) { return; }
    const gap: number = AppClock.netNow() - this.roundAt;
    if (gap >= this.total) {
      if (this.leftMs === 0) { return; }
      this.leftMs = 0; this.msg = TG('⌛ 超时，这句算错');
      this.roundDone();
      return;
    }
    this.leftMs = this.total - gap; this.statsNow();   // ★ 2026-11-28（第七批）：倒计时改用本档时限
  }

  private end(): void {
    this.stop();
    if (this.finished) { return; }
    this.finished = true; this.over = true;
    this.won = this.doneRounds >= ROUNDS && this.acc >= PASS_ACC;
    this.msg = TG2("{0}{1} WPM ｜ 正确率 {2}%", (this.won ? TG('🎉 通关：') : TG('💤 结束：')), this.wpm, this.acc);
    const r: GameResult = { gameId: 'typing_speed', solved: this.won, score: this.wpm,
      durationMs: AppClock.netNow() - this.startAt, levelReached: this.doneRounds };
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
        Text(TG2('句 {0}/{1}　{2} WPM　正确率 ', Math.min(this.qi + 1, ROUNDS), ROUNDS, this.wpm)
          + this.acc + TG2('%　剩余 {0}s', (this.leftMs / 1000).toFixed(1)))
          .fontSize(FontSize.xs).fontColor(this.theme.inkSoft).layoutWeight(1)
        .scale({ x: this.k, y: this.k })
        // ★ 2026-11-29（视觉审计 #11）：右侧只有一个橙色数字、没有标签
        //   ⇒ 补「通关」二字，读者才知道 0 是「通关句数」而不是得分。
        Text(TG('通关') + ' ' + Digits(String(this.doneRounds), this.langCode))
          .fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.amber))
      }.width('100%').padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
      Column({ space: Space.xs }) {
        Text(TG('照着打这一句')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(this.target()).fontSize(FontSize.lg).minFontSize(12).maxFontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%').padding(Space.md).backgroundColor(this.theme.surface)
        .borderRadius(Radius.lg).shadow(Shadow.card)
      TextInput({ text: this.typed, placeholder: TG('在这里输入…') })
        .placeholderFont({ size: FontSize.sm }).placeholderColor(this.theme.inkFaint)
        .fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).width('100%').height(Cell.of(52)).padding({ left: Space.sm, right: Space.sm })
        .enabled(!this.over)
        .onChange((v: string) => {
          this.typed = v; this.statsNow();
          const local: string = norm(v);
          if (local.length > 0 && local === norm(this.target())) {
            this.msg = TG('✅ 这一句拿下'); this.roundDone();
          }
        })
      Row({ space: Space.md }) {
        Text(this.msg).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).layoutWeight(1).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft)
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
          .borderRadius(Radius.md).width(88).height(Cell.tap(44)).onClick(() => { Haptics.tap(); this.reset(); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L336'; })
          .onBlur(() => { if (this.tvFocus === 'L336') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L336'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      }.width('100%')
      // ★ 2026-11-28（真机验收发现）：提示写死 25 秒，而困难档实际 17.5 秒。
        Text(TG2('提示：不区分大小写；{0} 秒没打完算这句错', String(Math.floor(this.total / 1000)))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }
}
