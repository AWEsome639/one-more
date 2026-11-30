/**
 * 齿轮转向 ⚙️
 * 玩法：A 是主动轮（方向已给），B 与 A 之间要么啮合、要么用皮带相连 —— 判断 B 的转向。
 * 口诀：啮合反向、皮带同向。
 * 胜负：8 题全过 = 通关；答错 3 题 = 失败。
 */
import { FontSize, Space, Radius, Palette, Theme, Shadow, Motion, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';

const ROUNDS: number = 8;
const LIVES: number = 3;

function spinText(cw: boolean): string {
  return cw ? TG('↻ 顺时针') : TG('↺ 逆时针');
}

@Component
export struct GGearRotation {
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
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  onFinish: (r: GameResult) => void = () => {};

  @State private idx: number = 0;
  @State private aCw: boolean = true;
  @State private meshed: boolean = true;
  @State private score: number = 0;
  @State private wrong: number = 0;
  @State private over: boolean = false;
  /** ★ 2026-10-14 动效：齿轮转角（持续旋转，方向跟着 aCw） */
  @State private gearA: number = 0;
  @State private gearB: number = 0;
  @State private won: boolean = false;
  @State private note: string = '';

  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GGearRotation')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }

  private roll(): void {
    this.aCw = Math.random() < 0.5;
    this.meshed = Math.random() < 0.5;
  }

  /** ★ 让两个齿轮转起来（无限循环）—— 方向按啮合/皮带规则 */
  private spinGears(): void {
    const dirA: number = this.aCw ? 1 : -1;
    // 啮合 ⇒ 反向；皮带 ⇒ 同向
    const dirB: number = this.meshed ? -dirA : dirA;
    animateTo({ duration: 2600, curve: Curve.Linear, iterations: -1 }, () => {
      this.gearA = this.gearA + 360 * dirA;
      this.gearB = this.gearB + 360 * dirB;
    });
  }

  private reset(): void {
    this.spinGears();   // ★ 齿轮转起来
    this.idx = 0;
    this.score = 0;
    this.wrong = 0;
    this.over = false;
    this.won = false;
    this.note = TG(TG(TG('看 A 的转向，判断 B ⚙️')));
    this.roll();
    this.startAt = Date.now();
  }

  /** 提示：该齿轮往哪转（代打用的同一个判断） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const drive: boolean = this.aCw;
    const mesh: boolean = this.meshed;
    const cw: boolean = mesh ? !drive : drive;
    return Hint.make([], cw ? TG('顺时针') : TG('逆时针'),
      cw ? TG('Clockwise') : TG('Counter-clockwise'), t0);
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 布尔现算：mesh ? !drive : drive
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
      return true;
    }
    const drive: boolean = this.aCw;
    const mesh: boolean = this.meshed;
    this.answer(mesh ? !drive : drive);
    return !this.over;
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

  private answer(userCw: boolean): void {
    if (this.over) { return; }
    const drive: boolean = this.aCw;
    const mesh: boolean = this.meshed;
    const expect: boolean = mesh ? !drive : drive;
    if (userCw === expect) {
      this.score += 10;
      this.note = mesh ? TG("对！啮合必然反向 ✅") : TG("对！皮带传动同向 ✅");
    } else {
      this.wrong++;
      this.note = mesh ? TG("错：啮合的两轮方向相反") : TG("错：皮带传动的两轮方向相同");
      this.note = this.note + TG2('（失误 {0}/{1}）', this.wrong, LIVES);
    }
    this.idx++;
    if (this.wrong >= LIVES) {
      this.finish(false);
      return;
    }
    if (this.idx >= this.diffTotal) {
      this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
      return;
    }
    this.roll();
  }

  private finish(solved: boolean): void {
    this.over = true;
    this.won = solved;
    if (solved) {
      this.note = TG(TG(TG('八题全过，通关 🎉')));
    } else {
      this.note = TG(TG(TG('失误三次，齿轮停了 😵')));
    }
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish({
      gameId: 'gear_rotation',
      solved: solved,
      score: this.score,
      durationMs: Date.now() - this.startAt,
      levelReached: this.idx + 1
    });
  }

  build() {
    Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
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
      Text(TG4('第 {0}/{1} 题　得分 {2}', Math.min(this.idx + 1, this.diffTotal), this.diffTotal, this.score)
        + TG2('　失误 {0}/{1}', this.wrong, LIVES))
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%')
      Row({ space: Space.sm }) {
        Column({ space: Space.xs }) {
          Text(TG('A 主动轮')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          Text('⚙️').accessibilityLevel('no').fontSize(FontSize.xxl)
            // ★ 动效：齿轮真的在转（方向 = aCw）
            .rotate({ angle: this.gearA })
            // ★ 2026-10-15 补动画：没有 .animation() 时 rotate 是【瞬变】= 硬切
            .animation({ duration: Motion.slow, curve: Curve.Linear })
          Text(spinText(this.aCw)).fontSize(FontSize.sm).fontColor(Accent.textOn(this.theme.isDark, Palette.primary))
        }.layoutWeight(1)
        Column({ space: Space.xs }) {
          Text(this.meshed ? '⛓' : '🪢').fontSize(FontSize.xl)
          Text(this.meshed ? TG('啮合') : TG('皮带')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        }.width(64)
        Column({ space: Space.xs }) {
          Text(TG('B 从动轮')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          Text('⚙️').accessibilityLevel('no').fontSize(FontSize.xxl)
            // ★ 动效：B 轮按【啮合反向 / 皮带同向】转
            .rotate({ angle: this.gearB })
            // ★ 2026-10-15 补动画：同上
            .animation({ duration: Motion.slow, curve: Curve.Linear })
          Text('?').accessibilityText(TG('待求')).fontSize(FontSize.lg).fontColor(Accent.textOn(this.theme.isDark, Palette.amber))
        }.layoutWeight(1)
      }
      .width('100%').padding(Space.md)
      .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      Text(this.note)
        .fontSize(FontSize.xs)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() }).fontColor(this.theme.inkFaint)
        .width('100%').textAlign(TextAlign.Center)
      Row({ space: Space.sm }) {
        Button(TG('↻ 顺时针'))
            // ★ 测试 stateStyles（按下反馈）
            .stateStyles({
              pressed: { .scale({ x: 0.95, y: 0.95 }) },
              normal: { .scale({ x: 1, y: 1 }) }
            })
          .fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(48))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L335'; })
          .onBlur(() => { if (this.tvFocus === 'L335') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L335'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(true); }); })
          .onClick(() => { Haptics.tap(); this.answer(true); })
        Button(TG('↺ 逆时针'))
          .fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.violet)).backgroundColor(Palette.violet)
          .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(48))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L342'; })
          .onBlur(() => { if (this.tvFocus === 'L342') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L342'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(false); }); })
          .onClick(() => { Haptics.tap(); this.answer(false); })
      }.width('100%')
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
        .fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.primaryDeep)).backgroundColor(Palette.primaryDeep)
        .borderRadius(Radius.md).width('100%').height(Cell.tap(44))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L350'; })
        .onBlur(() => { if (this.tvFocus === 'L350') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L350'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => { Haptics.tap(); this.reset(); })
      Text(TG('口诀：啮合反向 · 皮带同向'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }
}
