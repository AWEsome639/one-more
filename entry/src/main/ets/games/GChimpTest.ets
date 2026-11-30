/**
 * 黑猩猩测验 —— 数字位置瞬时记忆：点下 1 后数字全部隐藏，仍须按升序点完
 * 胜负：连过 7 关（4→10 个数字）通关；点错扣一条命，命尽即失败
 * 进度：关卡 / 本关个数 / 得分 / 生命
 */
import { Bp } from '../core/Bp';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';
const N: number = 5;
const LEVELS: number = 7; const BASE: number = 4; const LIVES: number = 3;
@Component
export struct GChimpTest {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：LEVELS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(LEVELS);
  onFinish: (r: GameResult) => void = () => {};
  @State cells: number[] = []; @State hidden: boolean = false; @State next: number = 1;
  @State level: number = 1; @State score: number = 0; @State life: number = LIVES;
  @State over: boolean = false; @State won: boolean = false; @State msg: string = '';
  private startAt: number = 0; private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★★★ 2026-11-08（退出恢复最小版）：从上次玩到的那一关接着玩（level 1 基，1 = 默认）
    // ★ 每进程只恢复一次：`再来一局` 会重建组件、`aboutToAppear` 会再跑 —— 不设闸门就会破坏「再来一局 = 从头」
    const lastLv: number = ProgressStore.shouldRestoreNow('chimp_test') ? ProgressStore.lastLevel('chimp_test') : 0;
    if (lastLv > 1 && lastLv < this.diffTotal) {
      this.level = lastLv;
      this.deal();
    }
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GChimpTest')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(LEVELS);
     this.reset(); }
  private count(): number { return BASE + this.level - 1; }
  private reset(): void {
    this.level = 1; this.score = 0; this.life = LIVES;
    this.over = false; this.won = false; this.done = false; this.startAt = Date.now();
    this.deal();
  }
  /** 随机格子撒 1..count */
  private deal(): void {
    const grid: number[] = new Array<number>(N * N).fill(0);
    const pool: number[] = [];
    for (let i = 0; i < N * N; i++) { pool.push(i); }
    for (let k = 1; k <= this.count(); k++) {
      const p: number = Math.floor(Math.random() * pool.length);
      grid[pool[p]] = k; pool.splice(p, 1);
    }
    this.cells = grid; this.hidden = false; this.next = 1;
    this.msg = TG2("记住这 {0} 个数字的位置", this.count());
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
    if (this.next > this.count()) {
      return true;
    }
    this.tap(this.cells.indexOf(this.next));
    return !this.over;
  }

  /** 提示：报「现在该点几」+ 它在第几行第几列（数字已藏起来，位置就是内容） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const k: number = this.cells.indexOf(this.next);
    if (k < 0) {
      return Hint.none('none');
    }
    const r: number = Math.floor(k / N) + 1;
    const c: number = k - Math.floor(k / N) * N + 1;
    return Hint.make([k],
      TG2('现在该点 {0}（第 {1} 行第 {2} 列）', String(this.next), String(r), String(c)),
      TG2('Tap {0} now (row {1}, column {2})', String(this.next), String(r), String(c)), t0);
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

  private tap(idx: number): void {
    if (this.over) { return; }
    const v: number = this.cells[idx];
    if (v <= 0) { return; }
    if (!this.hidden) { this.hidden = true; this.msg = TG2('数字已藏起 → 依次点 1 到 {0}', this.count()); }
    if (v !== this.next) {
      this.life = this.life - 1;
      if (this.life <= 0) { this.end(false); return; }
      this.hidden = false; this.msg = TG2('❌ 点错了，只剩 {0} 条命 —— 数字已显示回来',Digits(String(this.life), this.langCode));
      return;
    }
    const grid: number[] = this.cells.slice();
    grid[idx] = -v; this.cells = grid; this.next = this.next + 1;
    this.score = this.score + 10 + this.level * 5;
    if (this.next > this.count()) { this.levelUp(); }
  }
  private levelUp(): void {
    this.score = this.score + 100;
    if (this.level >= this.diffTotal) { this.end(true); return; }
    this.level = this.level + 1; this.deal();
    // ★ 2026-11-08（退出恢复最小版）：记下当前关卡（1 基）
    ProgressStore.saveLastWhere('chimp_test', this.level, String(GameDiff.of('chimp_test')));
    this.msg = TG2('✅ 过关！第 {0} 关：{1} 个数字',Digits(String(this.level), this.langCode), this.count());
  }
  private end(solved: boolean): void {
    this.over = true; this.won = solved;
    this.msg = solved ? TG("🎉 七关全过，通关！") : TG("💤 命用完了");
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'chimp_test', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.level };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  /** ★ 2026-11-18（判据 2907）：格子尺寸由算式保证（宽度驱动格子在矮屏上会溢出）。*/
  private gs(): number {
    const byH: number = Math.floor((Bp.height - 440) / Math.max(2, N));
    const byW: number = Math.floor((Bp.width - 80) / Math.max(2, N));
    return Math.max(16, Math.min(byH, byW));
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
        Text((TG('关卡'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.level + '/' + this.diffTotal)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.sky))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('本关'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((this.count() + TG(' 个'))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).textOverflow({ overflow: TextOverflow.Ellipsis }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('生命'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.life + '/' + LIVES)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
      }
      .width('100%')
      Column({ space: Space.xs }) {
        ForEach([0, 1, 2, 3, 4], (r: number) => {
          Row({ space: Space.xs }) {
            ForEach([0, 1, 2, 3, 4], (c: number) => {
              Stack() {
              Text((this.cells[r * N + c]) === 0 ? '' : ((this.cells[r * N + c]) < 0 ? String(-(this.cells[r * N + c])) : (this.hidden ? '' : String((this.cells[r * N + c])))))
              .fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
              .fontColor((this.cells[r * N + c]) < 0 ? Accent.inkOn((this.cells[r * N + c]) < 0 ? Palette.emerald : ((this.cells[r * N + c]) === 0 ? this.theme.surfaceAlt : this.theme.surface)) : this.theme.ink)
              }
              .width(this.gs()).height(this.gs()).borderRadius(Radius.sm)
              .backgroundColor((this.cells[r * N + c]) < 0 ? Palette.emerald : ((this.cells[r * N + c]) === 0 ? this.theme.surfaceAlt : this.theme.surface))
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              // ★ 2026-10-15 补动画：ForEach 重建的元素加 transition（否则是硬切）
              .transition(TransitionEffect.OPACITY.animation({ duration: Motion.fast, curve: Motion.snap() })
                .combine(TransitionEffect.scale({ x: 0.85, y: 0.85 })))
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L293'; })
              .onBlur(() => { if (this.tvFocus === 'L293') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L293', Radius.sm))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((r * N + c)); }); })
              .onClick(() => { Haptics.tick(); this.tap((r * N + c)); })
            }, (c: number) => 'c' + c)
          }
          .width('100%')
        }, (r: number) => 'r' + r)
      }
      .width('100%').padding(Space.sm)
      .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.lg)
      Text(this.msg).fontSize(FontSize.md).fontWeight(FontWeight.Bold).width('100%')
        .textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.md }) {
        Button(this.hidden ? TG('数字已藏起') : (Bp.tinyScreen() || Bp.isWatch() ? TG('记住再点 1') : TG('看好位置，再点 1')))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.sm)
          .fontColor(this.theme.inkSoft).backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(46)).enabled(false)
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
          .borderRadius(Radius.md).width(96).height(Cell.of(46)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L313'; })
          .onBlur(() => { if (this.tvFocus === 'L313') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L313')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')
      Text(TG('提示：点下 1 之后数字全部消失，全靠脑内地图；点错会重新显示但扣一条命'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


}
