/**
 * 时间顺序 —— 把打乱的 4 件事按"发生先后"依次点出来
 * 胜负：5 题答对 ≥ 4 ⇒ 通关　｜　进度：题号 / 答对 / 得分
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

interface Ev { e: string; t: string; }

const ROUNDS: number = 5; const PASS: number = 4; const FEED_MS: number = 1100;

const SETS: Ev[][] = [
  [{ e: '🌱', t: TG('播种') }, { e: '🌿', t: TG('发芽') }, { e: '🌸', t: TG('开花') }, { e: '🍎', t: TG('结果') }],
  [{ e: '🥚', t: TG('下蛋') }, { e: '🐣', t: TG('破壳') }, { e: '🐥', t: TG('雏鸟') }, { e: '🐔', t: TG('成鸡') }],
  [{ e: '🧊', t: TG('冰块') }, { e: '💧', t: TG('化成水') }, { e: '♨️', t: TG('烧成汽') }, { e: '☁️', t: TG('聚成云') }],
  [{ e: '🌰', t: TG('种子') }, { e: '🌳', t: TG('长成树') }, { e: '🪵', t: TG('伐成木') }, { e: '🪑', t: TG('做成椅') }],
  [{ e: '🍇', t: TG('采摘') }, { e: '🧺', t: TG('装筐') }, { e: '🍷', t: TG('压榨') }, { e: '🍾', t: TG('装瓶') }],
  [{ e: '📄', t: TG('写草稿') }, { e: '✏️', t: TG('反复改') }, { e: '🖨️', t: TG('打印') }, { e: '📮', t: TG('寄出去') }]
];

@Component
export struct GTemporalOrder {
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
  // ★ 2026-11-28（第九批）：题组只有 SETS.length 组，困难 7 轮会越界。
  @State private diffTotal: number = Math.min(SETS.length, GameDiff.sizeNow(ROUNDS));
  onFinish: (r: GameResult) => void = () => {};
  @State opts: Ev[] = []; @State orig: number[] = []; @State picked: number[] = []; @State plan: number[] = [];
  @State round: number = 1; @State hits: number = 0; @State score: number = 0;
  @State locked: boolean = false; @State over: boolean = false; @State won: boolean = false; @State msg: string = '';
  private startAt: number = 0; private timer: number = -1; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GTemporalOrder')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = Math.min(SETS.length, GameDiff.sizeNow(ROUNDS));
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }
  private clearAll(): void { if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; } }

  private reset(): void {
    this.clearAll();
    const pl: number[] = [0, 1, 2, 3, 4, 5];
    for (let i = pl.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = pl[i]; pl[i] = pl[j]; pl[j] = t;
    }
    this.plan = pl; this.round = 1; this.hits = 0; this.score = 0; this.locked = false;
    this.over = false; this.won = false; this.done = false; this.startAt = Date.now();
    this.loadRound();
  }

  private loadRound(): void {
    const set: Ev[] = SETS[this.plan[this.round - 1]];
    const order: number[] = [0, 1, 2, 3];
    for (let i = 3; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = order[i]; order[i] = order[j]; order[j] = t;
    }
    const shown: Ev[] = [];
    for (let i = 0; i < order.length; i++) { shown.push(set[order[i]]); }
    this.opts = shown; this.orig = order; this.picked = []; this.locked = false;
    this.msg = TG2("第 {0} / {1} 题：按发生先后依次点",Digits(String(this.round), this.langCode),Digits(String(this.diffTotal), this.langCode));
  }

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
    if (this.over || this.locked || this.nextIdx() < 0) {
      return true;
    }
    this.tap(this.nextIdx());
    return !this.over;
  }

  // ═══════════ AI 代打（2026-10-28 第七批）═══════════
  // 真值在 orig 里：orig[j] = 第 j 张牌在正确顺序里的位次
  /** 下一次该点哪张（找不到返回 -1） */
  private nextIdx(): number {
    const k: number = this.picked.length;
    if (k >= 4) {
      return -1;
    }
    for (let j = 0; j < this.orig.length; j++) {
      if (this.orig[j] === k) {
        return j;
      }
    }
    return -1;
  }

  /** 提示：报下一步是哪一个事件（名字 + 图标，不报下标） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    const j: number = this.nextIdx();
    if (this.over || this.locked || j < 0) {
      return Hint.none('none');
    }
    const ev: Ev = this.opts[j];
    return Hint.make([j],
      TG2('第 {0} 步是 {1}', String(this.picked.length + 1), ev.t) + ' ' + ev.e,
      TG2('Step {0}: {1}', String(this.picked.length + 1), ev.t), t0);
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

  private tap(i: number): void {
    if (this.over || this.locked) { return; }
    const p: number[] = this.picked.slice();
    const hit: number = p.indexOf(i);
    if (hit >= 0) { p.splice(hit, 1); this.picked = p; return; }
    if (p.length >= 4) { return; }
    p.push(i); this.picked = p;
    if (p.length === 4) { this.judge(p); }
  }

  private judge(p: number[]): void {
    this.locked = true;
    let ok: boolean = true;
    for (let k = 0; k < p.length; k++) { if (this.orig[p[k]] !== k) { ok = false; } }
    if (ok) { this.hits = this.hits + 1; this.score = this.score + 15; this.msg = TG('✅ 顺序完全正确'); } else { this.msg = TG('❌ 正确顺序：') + this.answerText(); }
    this.timer = setTimeout(() => { this.timer = -1; this.next(); }, FEED_MS);
  }

  private answerText(): string {
    let s: string = '';
    for (let k = 0; k < 4; k++) {
      for (let j = 0; j < this.orig.length; j++) {
        if (this.orig[j] === k) { s = s + this.opts[j].e; }
      }
    }
    return s;
  }
  private next(): void {
    if (this.round >= this.diffTotal) {
      // ★ 第九批：按轮数缩放通关线。
    this.over = true; this.won = this.hits >= Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS));
      this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("答对 {0} / {1}", this.hits, this.diffTotal);
      this.finish(this.won); return;
    }
    this.round = this.round + 1; this.loadRound();
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'temporal_order', solved: solved, score: this.score, durationMs: Date.now() - this.startAt, levelReached: this.round };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  private badge(i: number): string {
    const hit: number = this.picked.indexOf(i);
    return hit >= 0 ? String(hit + 1) : '·';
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
        Column({ space: Space.xs }) {
        Text((TG('题号'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((this.round + ' / ' + this.diffTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.primaryDeep))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.hits + ' / ' + Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS)))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Column({ space: Space.sm }) {
        ForEach([0, 1, 2, 3], (i: number) => {
          Row({ space: Space.md }) {
          Text(this.badge((i))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(Accent.inkOn(this.badge((i)) === '·' ? this.theme.lineSoft : Palette.primary))
          .textAlign(TextAlign.Center).width(32).height(Cell.of(32))
          .backgroundColor(this.badge((i)) === '·' ? this.theme.lineSoft : Palette.primary).borderRadius(Radius.full)
          Text(this.opts[(i)].e).fontSize(FontSize.xxl)
          Text(this.opts[(i)].t).fontSize(FontSize.md).fontColor(this.theme.ink).layoutWeight(1)
          Text(this.picked.indexOf((i)) >= 0 ? TG('第 ') + this.badge((i)) + TG(' 步') : '').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
          .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          }.width('100%').height(Cell.of(62)).padding(Space.sm)
          .backgroundColor(this.picked.indexOf((i)) >= 0 ? Palette.tint('33') : this.theme.surface)
          .borderRadius(Radius.md).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
          // ★ 2026-10-15 补动画：ForEach 重建的元素加 transition（否则是硬切）
          .transition(TransitionEffect.OPACITY.animation({ duration: Motion.fast, curve: Motion.snap() })
            .combine(TransitionEffect.scale({ x: 0.85, y: 0.85 })))
          .onClick(() => { Haptics.tick(); this.tap((i)); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L332'; })
          .onBlur(() => { if (this.tvFocus === 'L332') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L332'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((i)); }); })
        }, (i: number) => 'o' + i)
      }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
      Text(this.msg).fontSize(FontSize.sm).width('100%').textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L342'; })
        .onBlur(() => { if (this.tvFocus === 'L342') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L342'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      Text(TG('点错了再点一下即可取消；四件点满才判定')).fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


}
