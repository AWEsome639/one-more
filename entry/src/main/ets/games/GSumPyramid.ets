/** 数字金字塔 —— 下层相邻两数之和等于上层
 *  玩法：底层 4 个数已知，自下而上把金字塔填满（每格 4 选 1）
 *  胜负：6 格全填对 ⇒ 通关；错 3 次 ⇒ 失败 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Demo } from '../core/Demo';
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
const LIVES: number = 3; const CELLS: number = 10; const ORDER: number[] = [4, 5, 6, 7, 8, 9];
function shuffle(a: number[]): number[] {
  const out: number[] = a.slice();
  for (let i = out.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1)); const t: number = out[i]; out[i] = out[j]; out[j] = t;
  }
  return out;
}
function buildOpts(ans: number, mates: number[]): number[] {
  const cands: number[] = [ans + 1, ans - 1, ans + 2, ans - 2, ans + 10];
  for (let i = 0; i < mates.length; i++) { cands.push(mates[i]); }
  const out: number[] = [ans];
  for (let i = 0; i < cands.length && out.length < 4; i++) {
    const v: number = cands[i];
    if (v > 0 && v !== ans && out.indexOf(v) < 0) { out.push(v); }
  }
  let extra: number = 3;
  while (out.length < 4) {
    const v: number = ans + extra * 7;
    if (out.indexOf(v) < 0) { out.push(v); }
    extra++;
  }
  return out;
}
@Component
export struct GSumPyramid {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light(); @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（lives）：原 LIVES=3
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
  @State private diffTotal: number = GameDiff.livesNow(3);
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  onFinish: (r: GameResult) => void = () => {};
  @State private vals: number[] = []; @State private opts: number[] = []; @State private answer: number = 0;
  @State private cursor: number = 0; @State private wrong: number = 0; @State private score: number = 0;
  /** ★ 2026-10-15 得分跳动 */
  @State private scorePulse: number = 1;
  @State private pick: number = -1; @State private msg: string = ''; @State private over: boolean = false;
  @State private won: boolean = false;
  private sol: number[] = []; private startAt: number = 0; private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GSumPyramid')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.livesNow(3);
     this.reset(); }
  private reset(): void {
    this.startAt = Date.now(); this.done = false; this.cursor = 0; this.wrong = 0; this.score = 0; this.over = false;
    this.won = false; const pyramid: number[] = [];
    for (let i = 0; i < 4; i++) { pyramid.push(2 + Math.floor(Math.random() * 8)); }
    pyramid[4] = pyramid[0] + pyramid[1]; pyramid[5] = pyramid[1] + pyramid[2]; pyramid[6] = pyramid[2] + pyramid[3];
    pyramid[7] = pyramid[4] + pyramid[5]; pyramid[8] = pyramid[5] + pyramid[6]; pyramid[9] = pyramid[7] + pyramid[8]; this.sol = pyramid;
    const shown: number[] = [];
    for (let i = 0; i < CELLS; i++) { shown.push(i < 4 ? pyramid[i] : -1); }
    this.vals = shown; this.msg = TG('从下往上填：每格 = 下面相邻两格之和'); this.ask();
  }
  /** ★ 2026-11-08 由底层 4 格重算整座金字塔（0..3 是题面，4..9 推算） */
  private aiPyramid(): number[] {
    const pyr: number[] = this.vals.slice();
    for (let i = 0; i < 4; i++) {
      if (pyr.length <= i) {
        return [];
      }
    }
    pyr[4] = pyr[0] + pyr[1];
    pyr[5] = pyr[1] + pyr[2];
    pyr[6] = pyr[2] + pyr[3];
    pyr[7] = pyr[4] + pyr[5];
    pyr[8] = pyr[5] + pyr[6];
    pyr[9] = pyr[7] + pyr[8];
    return pyr;
  }

  private current(): number { return this.cursor < ORDER.length ? ORDER[this.cursor] : -1; }
  private ask(): void {
    const idx: number = this.current();
    if (idx < 0) { return; }
    const mates: number[] = [this.sol[idx] + 3, this.sol[idx] - 3]; this.answer = this.sol[idx];
    this.opts = shuffle(buildOpts(this.answer, mates)); this.pick = -1;
  }
  /** 提示：直接报答案（代打用的就是这个字段） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    // ★★★ 2026-11-04（第 1225 轮）**与 GQuickMath 同一 bug：数值当索引用**
    //   `this.answer` 是**答案的数值**（L97 `this.answer = this.sol[idx]`，
    //   判定处 L235 `if (v === this.answer)` 按值比）；
    //   而 `HintResult.cells` 的定义是「提示指向的**格子下标**」
    //   （`ai/Hint.ets` L39-40），文案 `「答案是第 {0} 个」` 也要的是**选项序号**。
    //   ⇒ 传数值会让文案变成「第 33 个」这种荒谬值（选项只有 4 个）。
    //   对照正确写法：`GLetterFrequencyScan` 存的时候就是 `ans: opts.indexOf(ans)`。
    const idxRaw: number = this.opts.indexOf(this.answer);
    const idx: number = idxRaw < 0 ? 0 : idxRaw;
    return Hint.make([idx],
      TG2('答案是第 {0} 个', String(idx + 1)),
      TG2('The answer is option {0}', String(idx + 1)), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 判定式直取：choose(答案值)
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
    if (this.current() < 0) {
      return true;              // 还没出题，等
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 this.answer（答案）**：
    //   屏幕上给了底层 4 格 ⇒ 按「每格 = 下面相邻两格之和」自己重算整座金字塔。
    const idx: number = this.current();
    const pyr: number[] = this.aiPyramid();
    if (idx < 0 || pyr.length < CELLS) {
      return false;
    }
    this.choose(pyr[idx]);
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

  private choose(v: number): void {
    if (this.over || v === this.pick) { return; }
    this.pick = v; const idx: number = this.current();
    if (idx < 0) { return; }
    if (v === this.answer) {
      const next: number[] = this.vals.slice(); next[idx] = v; this.vals = next; this.cursor = this.cursor + 1;
      this.score = this.score + 20; this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
      if (this.cursor >= ORDER.length) {
        this.over = true; this.won = true; this.msg = TG2('🎉 金字塔封顶，顶峰 {0}！', String(this.sol[9])); this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
        return;
      }
      this.msg = TG2("✅ 已填 {0}/{1} 格", String(this.cursor), String(ORDER.length)); this.ask();
    } else {
      this.wrong = this.wrong + 1; this.score = Math.max(0, this.score - 10); this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
      if (this.wrong >= this.diffTotal) {
        this.over = true; this.won = false; this.msg = TG2('😵 错 {0} 次，金字塔没搭起来',Digits(String(this.diffTotal), this.langCode)); this.finish(false);
        return;
      }
      this.msg = TG2('❌ {0} 不对，看看它下面那两格', String(v));
    }
  }
  private finish(solved: boolean): void { if (this.done) { return; } this.done = true;
    const r: GameResult = { gameId: 'sum_pyramid', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.cursor };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r); }

  private rowBase(lvl: number): number {
    if (lvl === 0) { return 9; }
    if (lvl === 1) { return 7; }
    return lvl === 2 ? 4 : 0;
  }
  private rowCells(lvl: number): number[] {
    const base: number = this.rowBase(lvl); const out: number[] = [];
    for (let i = 0; i <= lvl; i++) { out.push(base + i); }
    return out;
  }
  build() {
    Column({ space: Space.xxs }) {
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('已填'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.cursor) + '/' + String(ORDER.length))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg)
        // ★ 得分跳动
        .scale({ x: this.scorePulse, y: this.scorePulse })
        .animation({ duration: Motion.fast, curve: Motion.spring() }).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('失误'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.wrong) + '/' + String(this.diffTotal))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .shadow(Shadow.card)
      }.width('100%')
      Column({ space: Space.xs }) {
        Text(TG('🔺 数字金字塔')).fontSize(FontSize.md).fontColor(this.theme.inkSoft)
        ForEach([0, 1, 2, 3], (lvl: number) => {
          Row({ space: Space.xs }) {
            ForEach(this.rowCells(lvl), (idx: number) => {
              Stack() {
              Text(this.vals[(idx)] < 0 ? '?' : String(this.vals[(idx)])).fontSize(FontSize.md).fontWeight(FontWeight.Bold)
              .fontColor(this.vals[(idx)] < 0
              ? ((idx) === this.current() ? Palette.lime : this.theme.inkFaint)
              : this.theme.ink)
              }.layoutWeight(1).aspectRatio(1).backgroundColor(this.vals[(idx)] < 0 ? this.theme.surfaceAlt : this.theme.surface)
              .borderRadius(Radius.sm).border({ width: (idx) === this.current() ? 2 : 0, color: Palette.lime })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
            }, (idx: number) => 'c' + idx + '_' + this.vals[idx] + (idx === this.current() ? 'a' : ''))
          }.width(String((lvl + 1) * 25) + '%')
        }, (lvl: number) => 'r' + lvl)
      }// ★★ 2026-11-01 真机（横屏 853×533）：金字塔无宽度上限，格子 1:1 ⇒ 高度 = 宽度，撑破屏幕
      .width(Math.min(Bp.width - 2 * Space.lg, Math.max(200, Bp.height - (Bp.isShort() ? 360 : 372)))).padding(Space.md).backgroundColor(this.theme.surface).borderRadius(Radius.lg)
      .shadow(Shadow.card)
      Text(this.msg).fontSize(FontSize.sm)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() })
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.sm }) {
        ForEach([0, 1, 2, 3], (i: number) => {
          // ★ 演示条（共用组件；未演示时高度为 0，不占位）
          HintBar({
            onHintTap: () => { this.askHint(); },
  onAutoTap: () => { this.askAuto(); },
            showHint: true,
            demoOn: false,
            disabled: this.demoId >= 0,
            autoOn: this.autoId >= 0
          })
          Button(this.opts.length > (i) ? String(this.opts[(i)]) : '—')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg)
          .fontColor(this.opts.length > (i) && this.opts[(i)] === this.pick ? Accent.inkOn(this.opts.length > (i) && this.opts[(i)] === this.pick ? (this.opts[(i)] === this.answer ? Palette.emerald : Palette.rose) : this.theme.surfaceAlt) : this.theme.ink)
          .backgroundColor(this.opts.length > (i) && this.opts[(i)] === this.pick
          ? (this.opts[(i)] === this.answer ? Palette.emerald : Palette.rose)
          : this.theme.surfaceAlt)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(52)).animation({ duration: Motion.fast, curve: Motion.snap() })
          .onClick(() => {
          Haptics.tap();
          if (this.opts.length > (i)) { this.choose(this.opts[(i)]); }
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L335'; })
          .onBlur(() => { if (this.tvFocus === 'L335') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L335'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); if (this.opts.length > (i)) { this.choose(this.opts[(i)]); } }); })
        }, (i: number) => 'o' + i)
      }.width('100%')
      Button(this.over ? (this.won ? TG('已通关 🎉') : TG('再来一局')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.primary))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.primary).borderRadius(Radius.md)
        .width('100%').height(Cell.of(46)).onClick(() => {
          Haptics.tap();
          this.reset();
        })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L347'; })
        .onBlur(() => { if (this.tvFocus === 'L347') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L347'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      Text(TG('提示：相邻两格之和往上搬，一层层来')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }



}
