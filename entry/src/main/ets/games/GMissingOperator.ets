/**
 * 缺运算符 —— 填入正确运算符
 * 玩法：等式里缺一个 + − × ÷，选出能让等式成立的那一个。
 * 胜负：60 秒内答对 10 题 ⇒ 通关；时间归零 ⇒ 失败。
 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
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
import { Bp } from '../core/Bp';
import { AppClock } from '../core/AppClock';

const GOAL: number = 10; const LIMIT: number = 60; const TICK_MS: number = 1000;
const PENALTY: number = 3; const NEXT_MS: number = 900;
const OPS: string[] = ['＋', '−', '×', '÷'];
const OPT_IDX: number[] = [0, 1, 2, 3];

function ri(lo: number, hi: number): number {
  return lo + Math.floor(Math.random() * (hi - lo + 1));
}

@Component
export struct GMissingOperator {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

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
  @State private a: number = 0;
  @State private b: number = 0;
  @State private c: number = 0;
  @State private ansKind: number = 0;
  @State private picked: number = -1;
  @State private right: number = 0;
  @State private combo: number = 0;
  @State private score: number = 0;
  /** ★ 2026-10-15 得分跳动 */
  @State private scorePulse: number = 1;
  // ★ 难度作用到玩法：本局时限 = 基础 × 难度倍率（简单 1.5× / 普通 1× / 困难 0.7×）
  private total: number = GameDiff.timeNow(LIMIT);
  @State private left: number = 0;
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private press: number = -1;
  @State private msg: string = '';
  // ★ 2026-11-08 常驻结果行：反馈不再依赖显示的几秒，随时能回看上一题的对错
  @State private lastFb: string = '';
  @State private lastOk: boolean = true;
  private startAt: number = 0; private timer: number = -1;
  private nextTo: number = -1; private finished: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GMissingOperator')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.total = GameDiff.timeNow(LIMIT);   // 难度可能刚变过，必须重算
     this.reset(); }
  aboutToDisappear(): void { this.stop(); }

  private stop(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    if (this.nextTo >= 0) { clearTimeout(this.nextTo); this.nextTo = -1; }
  }

  private reset(): void {
    this.lastFb = ''; this.lastOk = true;   // ★ 重开清常驻结果行
    this.stop();
    this.right = 0; this.combo = 0; this.score = 0; this.left = this.total;
    this.over = false; this.won = false; this.finished = false; this.startAt = Date.now();
    this.ask();
    this.msg = TG('把问号换成一个运算符，让等式成立');
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      this.tick();
    }, TICK_MS);
  }

  private tick(): void {
    if (this.over) { return; }
    this.left = this.left - 1;
    if (this.left <= 0) { this.left = 0; this.end(false, TG2('⏰ 时间到，答对 {0} 题', String(this.right)) + TG(' 题')); }
  }

  private ask(): void {
    const kind: number = ri(0, 3);
    let a: number = 0;
    let b: number = 0;
    let c: number = 0;
    if (kind === 0) {
      a = ri(11, 89); b = ri(11, 89); c = a + b;
    } else if (kind === 1) {
      a = ri(40, 99); b = ri(11, a - 11); c = a - b;
    } else if (kind === 2) {
      a = ri(3, 12); b = ri(3, 12); c = a * b;
    } else {
      b = ri(3, 12); c = ri(3, 12); a = b * c;
    }
    this.a = a; this.b = b; this.c = c; this.ansKind = kind; this.picked = -1;
  }

  /** 提示：直接报答案（代打用的就是这个字段） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    return Hint.make([this.ansKind],
      TG2('答案是第 {0} 个', String(this.ansKind + 1)),
      TG2('The answer is option {0}', String(this.ansKind + 1)), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 字段直取：缺失运算符，答案就在 this.ansKind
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
    if (this.picked >= 0 || this.over) {
      return true;
    }
    this.pick(this.ansKind);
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

  private pick(kind: number): void {
    if (this.picked >= 0 || this.over) { return; }
    this.picked = kind;
    if (kind === this.ansKind) {
      this.right = this.right + 1; this.combo = this.combo + 1;
      this.score = this.score + 50 + this.combo * 10; this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
      this.msg = TG("✅ 答对！") + String(this.a) + ' ' + OPS[this.ansKind] + ' ' + String(this.b) + ' = ' + String(this.c);
    } else {
      this.combo = 0; this.score = Math.max(0, this.score - 15); this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
      this.left = Math.max(0, this.left - PENALTY);
      this.msg = TG2("❌ 错了，扣 {0} 秒 —— 应该是 {1}",Digits(String(PENALTY), this.langCode), OPS[this.ansKind]);
    }
    if (this.nextTo >= 0) { clearTimeout(this.nextTo); }
    this.nextTo = setTimeout(() => { this.nextTo = -1; this.advance(); }, NEXT_MS);
  }

  private advance(): void {
    // ★ 2026-11-08 常驻结果行：在加载下一题之前，把上一题的反馈存下来（窗口再短也能回看）
      const fbV: string = this.msg;
      if (fbV.indexOf('✅') >= 0 || fbV.indexOf('🎉') >= 0) { this.lastFb = fbV; this.lastOk = true; }
      else if (fbV.indexOf('❌') >= 0 || fbV.indexOf('💤') >= 0 || fbV.indexOf('😵') >= 0 || fbV.indexOf('⏰') >= 0 || fbV.indexOf('⌛') >= 0) { this.lastFb = fbV; this.lastOk = false; }

    if (this.over) { return; }
    if (this.right >= GOAL) { this.end(true, TG2('🎉 答对 {0} 题，通关！剩 {1} 秒', String(GOAL), String(this.left))); return; }
    if (this.left <= 0) { this.end(false, TG2('⏰ 时间到，答对 {0} 题', String(this.right)) + TG(' 题')); return; }
    this.ask();
  }

  private end(solved: boolean, why: string): void {
    if (this.finished) { return; }
    this.finished = true;
    this.over = true; this.won = solved; this.msg = why;
    this.stop();
    const r: GameResult = {
      gameId: 'missing_operator', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.right
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  build() {
    // ★★ 2026-11-01 真机（手表 195×195）：内容总高远超 195vp，
    //   而原 build 没套 Scroll ⇒ 棋盘与操作区完全不可见（截图拍到只剩演示条）。
    Scroll() {
      Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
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
          Column({ space: 2 }) {
          Text((TG('剩余'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          // ★ 2026-11-02（第 847 轮）**233 手表真机抓到**：这个 HUD 的「0/10」被折成两行
          //   （实测 bounds 88×126，高是宽的 1.43 倍）。
          //   ⇒ maxLines(1) 强制单行；极小屏缩一档（lg→md）。
          Text((String(this.left) + Sec()))
          .fontSize(Bp.tinyScreen() ? FontSize.md : FontSize.lg).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          }
          .layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
          .borderRadius(Radius.md).shadow(Shadow.card)
          Column({ space: 2 }) {
          Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
          Text((String(this.right) + '/' + String(GOAL)))
          .fontSize(Bp.tinyScreen() ? FontSize.md : FontSize.lg).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          }
          .layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
          .borderRadius(Radius.md).shadow(Shadow.card)
          Column({ space: 2 }) {
          Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(Digits(String(this.score), this.langCode))
          .fontSize(Bp.tinyScreen() ? FontSize.md : FontSize.lg).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
          // ★ 得分跳动
          .scale({ x: this.scorePulse, y: this.scorePulse })
          .animation({ duration: Motion.fast, curve: Motion.spring() }).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          }
          .layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
          .borderRadius(Radius.md).shadow(Shadow.card)
        }.width('100%')

        Column({ space: Space.sm }) {
          Text(String(this.a) + '  ' + (this.picked < 0 ? '?' : OPS[this.picked]) + '  ' +
            String(this.b) + ' = ' + String(this.c))
            .fontSize(FontSize.hero).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center).width('100%')
            .fontColor(this.picked < 0 ? Palette.primary
              : (this.picked === this.ansKind ? Palette.emerald : Palette.rose))
            .animation({ duration: Motion.fast, curve: Motion.snap() })
          Text(TG2("第 {0} 题 · 连击 ×{1}", String(this.right + 1), String(this.combo)))
            .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        }
        .width('100%').padding(Space.lg).backgroundColor(this.theme.surface)
        .borderRadius(Radius.lg).shadow(Shadow.card)

        Text(this.msg).fontSize(FontSize.sm).width('100%')
          .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        // ★ 常驻结果行：答过之后固定显示上一次对错（用全角空格占位，避免布局跳动）
        Text(this.lastFb.length > 0 && this.lastFb !== this.msg ? this.lastFb : '　')
          .fontSize(FontSize.xxs).fontColor(this.lastOk ? Palette.emerald : Palette.rose)
          .width('100%').textAlign(TextAlign.Center)
        Row({ space: Space.sm }) {
          ForEach(OPT_IDX, (kind: number) => {
            Text(OPS[kind])
              .fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
              .fontColor(this.picked < 0 ? this.theme.ink
                : (kind === this.ansKind ? Accent.inkOn(this.picked < 0 ? this.theme.surface : (kind === this.ansKind ? Palette.emerald : (kind === this.picked ? Palette.rose : this.theme.surface))) : (kind === this.picked ? '#FFFFFF' : this.theme.inkFaint)))
              .layoutWeight(1).height(Cell.of(64)).borderRadius(Radius.md).shadow(Shadow.card)
              .backgroundColor(this.picked < 0 ? this.theme.surface
                : (kind === this.ansKind ? Palette.emerald : (kind === this.picked ? Palette.rose : this.theme.surface)))
              .scale({
                x: this.press === kind ? Motion.pressScale : 1,
                y: this.press === kind ? Motion.pressScale : 1
              })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              .onTouch((e: TouchEvent) => { this.press = e.type === TouchType.Down ? kind : -1; })
              .onClick(() => { Haptics.tick(); this.pick(kind); })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L363'; })
              .onBlur(() => { if (this.tvFocus === 'L363') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L363'))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick(kind); }); })
          }, (kind: number) => 'op' + kind)
        }.width('100%')


        // ★ 演示条（共用组件；未演示时高度为 0，不占位）


        Button(this.over ? (this.won ? TG('已通关 🎉') : TG('再来一局')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
        .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.primary)).borderRadius(Radius.md).width('100%').height(Cell.of(46))
          .backgroundColor(this.over && !this.won ? Palette.rose : Palette.primary)
          .onClick(() => { Haptics.tap(); this.reset(); })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L380'; })
          .onBlur(() => { if (this.tvFocus === 'L380') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L380'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })

        Text(TG('提示：先估大小 —— 比两个数都大很多，多半是乘'))
          .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      }
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
  }


}
