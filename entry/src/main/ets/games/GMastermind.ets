/**
 * 珠玑妙算（Mastermind）—— 猜颜色组合 🎨
 *
 * 规则：4 个位置、6 种颜色（可重复）。每次提交后给反馈：
 *      ● 位置和颜色都对，○ 颜色对但位置不对。
 * 胜负：10 次之内猜中 = 通关；10 次用完还没中 = 失败
 */

import { A11y } from '../core/A11y';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';

const SLOTS: number = 4;
const COLORS: number = 6;
const MAX_TRIES: number = 10;

const HUES: string[] = [
  Palette.danger, Palette.amber, Palette.emerald,
  Palette.sky, Palette.violet, Palette.berry
];

interface GuessRow {
  guess: number[];
  exact: number;
  partial: number;
}

interface Fb {
  exact: number;
  partial: number;
}

@Component
export struct GMastermind {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：原 SLOTS=4，按难度换算
  /** 代打计时器（-1 = 未运行）。必须 @State */
  /** ★ 第 1161 轮：焦点框自绘用的当前聚焦元素 id
   *   （`.focusBox()` 从不渲染 ⇒ 改用 `.outline()` 自己画）*/
  @State private msg: string = '';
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
  @State private diffTotal: number = GameDiff.sizeNow(4);
  onFinish: (r: GameResult) => void = () => {};

  @State private secret: number[] = [];
  @State private cur: number[] = [];
  @State private rows: GuessRow[] = [];
  @State private sel: number = 0;
  @State private tries: number = 0;
  @State private best: number = 0;
  @State private over: boolean = false;
  @State private won: boolean = false;

  private startAt: number = 0;

  aboutToAppear(): void {
    console.info('LANGBG game=mastermind lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    this.runWhyTest();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GMastermind')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(4);
    this.reset();
  }

  private reset(): void {
    const s: number[] = [];
    for (let i = 0; i < this.diffTotal; i++) {
      s.push(Math.floor(Math.random() * COLORS));
    }
    this.secret = s;
    this.cur = [-1, -1, -1, -1];
    this.rows = [];
    this.sel = 0;
    this.tries = 0;
    this.best = 0;
    this.over = false;
    this.won = false;
    this.startAt = Date.now();
  }

  /** ★ 2026-11-08 候选反查：枚举全部码，保留与历史反馈全一致的第一个 */
  /** 一步的「为什么」：排除法 / 试探（纯函数） */
  private whyMastermind(code: number): string {
    if (code === 1) { return TG('排除法'); }
    return TG('试探');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyMastermind(1) === TG('排除法');
    const b: boolean = this.whyMastermind(2) === TG('试探');
    console.info('MASTERMINDWHYTEST self=' + ((a && b) ? 'PASS' : 'FAIL'));
  }

  private aiCode(): number[] {
    const len: number = this.diffTotal;
    let total: number = 1;
    for (let i = 0; i < len; i++) {
      total = total * COLORS;
    }
    for (let code = 0; code < total; code++) {
      const cand: number[] = [];
      let x: number = code;
      for (let i = 0; i < len; i++) {
        cand.push(x % COLORS);
        x = Math.floor(x / COLORS);
      }
      let good: boolean = true;
      for (let r = 0; r < this.rows.length; r++) {
        const row: GuessRow = this.rows[r];
        const fb: Fb = this.aiFb(cand, row.guess);
        if (fb.exact !== row.exact || fb.partial !== row.partial) {
          good = false;
          break;
        }
      }
      if (good) {
        return cand;
      }
    }
    return [];
  }

  /** 与 feedback() 同规则，但目标是任意码（不读 secret） */
  private aiFb(g: number[], s: number[]): Fb {
    const len: number = this.diffTotal;
    let exact: number = 0;
    for (let i = 0; i < len; i++) {
      if (g[i] === s[i]) {
        exact = exact + 1;
      }
    }
    let partial: number = 0;
    for (let c = 0; c < COLORS; c++) {
      let inG: number = 0;
      let inS: number = 0;
      for (let i = 0; i < len; i++) {
        if (g[i] === c) {
          inG = inG + 1;
        }
        if (s[i] === c) {
          inS = inS + 1;
        }
      }
      partial = partial + Math.min(inG, inS);
    }
    return { exact: exact, partial: partial - exact };
  }

  private feedback(g: number[]): Fb {
    let exact: number = 0;
    for (let i = 0; i < this.diffTotal; i++) {
      if (g[i] === this.secret[i]) {
        exact++;
      }
    }
    let partial: number = 0;
    for (let c = 0; c < COLORS; c++) {
      let inG: number = 0;
      let inS: number = 0;
      for (let i = 0; i < this.diffTotal; i++) {
        if (g[i] === c) {
          inG++;
        }
        if (this.secret[i] === c) {
          inS++;
        }
      }
      partial += Math.min(inG, inS);
    }
    const out: Fb = { exact: exact, partial: partial - exact };
    return out;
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
    let i: number = -1;
    for (let k = 0; k < this.diffTotal; k++) {
      if (this.cur[k] < 0) {
        i = k;
        break;
      }
    }
    if (i < 0) {
      this.msg = TG('AI：') + this.whyMastermind(this.rows.length > 0 ? 1 : 2);
      this.submit();
      return !this.over;
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 this.secret（答案）**：
    //   枚举全部 COLORS^diffTotal 种码，用历史每行的 (exact, partial) 反馈筛掉，
    //   剩下的第一个候选就是这一猜（纯约束反查，不碰答案）。
    const code: number[] = this.aiCode();
    if (code.length !== this.diffTotal) {
      return false;
    }
    this.sel = code[i];
    this.tapSlot(i);
    return true;
  }

  /** 提示：答案就在 this.secret 里 —— 直接报颜色序列 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const names: string[] = ['红', '黄', '绿', '蓝', '紫', '莓'];
    let s: string = '';
    for (let i = 0; i < this.secret.length; i++) {
      if (i > 0) {
        s = s + ' · ';
      }
      s = s + names[this.secret[i]];
    }
    return Hint.make([],
      TG2('答案是「{0}」（从左到右）', s),
      TG2('The code is {0} (left to right)', s), t0);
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

  private tapSlot(i: number): void {
    if (this.over || this.sel < 0) {
      return;
    }
    const n: number[] = this.cur.slice();
    n[i] = this.sel;
    this.cur = n;
  }

  private clearCur(): void {
    if (this.over) {
      return;
    }
    this.cur = [-1, -1, -1, -1];
  }

  private submit(): void {
    if (this.over) {
      return;
    }
    for (let i = 0; i < this.diffTotal; i++) {
      if (this.cur[i] < 0) {
        return;
      }
    }
    const fb: Fb = this.feedback(this.cur);
    const row: GuessRow = { guess: this.cur.slice(), exact: fb.exact, partial: fb.partial };
    const nr: GuessRow[] = this.rows.slice();
    nr.push(row);
    this.rows = nr;
    this.tries = this.tries + 1;
    if (fb.exact > this.best) {
      this.best = fb.exact;
    }
    this.cur = [-1, -1, -1, -1];
    if (fb.exact === this.diffTotal) {
      this.over = true;
      this.won = true;
      this.finish(true);
      return;
    }
    if (this.tries >= MAX_TRIES) {
      this.over = true; this.won = false;
      this.finish(false);
    }
  }

  private finish(solved: boolean): void {
    const r: GameResult = {
      gameId: 'mastermind',
      solved: solved,
      score: solved ? 1000 + (MAX_TRIES - this.tries) * 100 : this.best * 120,
      durationMs: Date.now() - this.startAt,
      levelReached: solved ? this.tries : this.best
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC753：语言文化背景推广批次3——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC747：奥森反馈「底部小插画构图太丑」——原记录滚动区内小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；不随记录滚动）；演示/自动代打时隐藏，不参与判分。
      // RC729：豆包CLI原生原创水粉插画《小象的彩色圆珠盘》。放在记录滚动区；无猜测时作无字纯装饰，猜测记录增多时可随区滚动，不挤固定操作区、不参与判分。
      if (this.demoId < 0 && this.autoId < 0) {
        Image(LangCultureBg.art($r('app.media.mastermind_elephants_color_pegs_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
    Column({ space: Space.xxs }) {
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
      Row({ space: Space.md }) {
        Column({ space: 2 }) {
        Text((TG('第几次'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.tries) + '/' + String(MAX_TRIES))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('最佳命中'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.best) + '/' + String(this.diffTotal))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }
      .width('100%')

      // 答案（结束后揭晓）
      Row({ space: Space.sm }) {
        Text(TG('答案')).fontSize(FontSize.xs).fontColor(this.theme.inkFaint)
        ForEach([0, 1, 2, 3], (i: number) => {
          Stack() {
            // ★ 色盲辅助（项目 D ③）：色球上叠颜色字母 A~F
            //   Mastermind 的整条推理链都建立在「这是哪个颜色」上，
            //   看不见颜色 ⇒ 只能瞎猜 ⇒ 加字母后可以用字母记与推，玩法等价。
            if (this.over && this.secret.length > i) {
              Text(A11y.glyph(this.secret[i]))
                .fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
                .fontColor(A11y.glyphInk(this.secret[i])).textShadow(A11y.glyphShadow())
            }
          }
            .layoutWeight(1)
            .aspectRatio(1)
            .backgroundColor(this.over && this.secret.length > i ? HUES[this.secret[i]] : this.theme.surfaceAlt)
            .borderRadius(Radius.full)
            .border({ width: 1, color: this.theme.line })
        }, (i: number) => 'sec' + i)
      }
      .width(Math.min(Bp.width - 2 * Space.lg, Math.max(200, Bp.height - 260)))

      // 调色盘
      Row({ space: Space.sm }) {
        ForEach([0, 1, 2, 3, 4, 5], (c: number) => {
          Stack() {
            // ★ 色盲辅助（项目 D ③）：色球上叠颜色字母 A~F
            //   Mastermind 的整条推理链都建立在「这是哪个颜色」上，
            //   看不见颜色 ⇒ 只能瞎猜 ⇒ 加字母后可以用字母记与推，玩法等价。
            Text(A11y.glyph(c))
              .fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
              .fontColor(A11y.glyphInk(c)).textShadow(A11y.glyphShadow())
          }
            .layoutWeight(1)
            .aspectRatio(1)
            .backgroundColor(HUES[c])
            .borderRadius(Radius.full)
            .border({ width: this.sel === c ? 3 : 1, color: this.sel === c ? this.theme.ink : this.theme.line })
            .animation({ duration: Motion.fast, curve: Motion.snap() })
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L400'; })
            .onBlur(() => { if (this.tvFocus === 'L400') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L400', Radius.full))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.sel = c; }); })
            .onClick(() => {
              Haptics.tick();
              this.sel = c;
            })
        }, (c: number) => 'hue' + c)
      }
      .width(Math.min(Bp.width - 2 * Space.lg, Math.max(200, Bp.height - 260)))

      // 这一行猜的
      Row({ space: Space.sm }) {
        ForEach([0, 1, 2, 3], (i: number) => {
          Stack() {
            // ★ 色盲辅助（项目 D ③）：色球上叠颜色字母 A~F
            //   Mastermind 的整条推理链都建立在「这是哪个颜色」上，
            //   看不见颜色 ⇒ 只能瞎猜 ⇒ 加字母后可以用字母记与推，玩法等价。
            if (this.cur.length > i && this.cur[i] >= 0) {
              Text(A11y.glyph(this.cur[i]))
                .fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
                .fontColor(A11y.glyphInk(this.cur[i])).textShadow(A11y.glyphShadow())
            }
          }
            .layoutWeight(1)
            .aspectRatio(1)
            .backgroundColor(this.cur.length > i && this.cur[i] >= 0 ? HUES[this.cur[i]] : this.theme.surface)
            .borderRadius(Radius.full)
            .border({ width: 1, color: this.theme.line })
            .animation({ duration: Motion.fast, curve: Motion.snap() })
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L430'; })
            .onBlur(() => { if (this.tvFocus === 'L430') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L430', Radius.full))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tapSlot(i); }); })
            .onClick(() => {
              Haptics.tick();
              this.tapSlot(i);
            })
        }, (i: number) => 'cur' + i)
      }
      .width(Math.min(Bp.width - 2 * Space.lg, Math.max(200, Bp.height - 260)))
      .padding(Space.xs)

      // RC732：全18语实拍发现底部三按钮用md字号/默认内边距时，英语等重开、法语等清空、俄语连提交也被省略号截短。改为等宽三列并统一略收字号与水平内边距，完整显示各语种既有译文；不改文案、按钮高度、颜色、焦点或任何操作。
      Row({ space: Space.xs }) {
        Button(TG('提交'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.xs).padding({ left: 2, right: 2 }).fontColor(Accent.inkOn(Palette.cyan))
          .backgroundColor(Palette.cyan).borderRadius(Radius.md)
          .layoutWeight(1).height(Cell.tap(38))
          .enabled(!this.over)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L449'; })
          .onBlur(() => { if (this.tvFocus === 'L449') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L449'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.submit(); }); })
          .onClick(() => {
            Haptics.tap();
            this.submit();
          })
        Button(TG('清空'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.xs).padding({ left: 2, right: 2 }).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
          .layoutWeight(1).height(Cell.tap(38))
          .enabled(!this.over)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L462'; })
          .onBlur(() => { if (this.tvFocus === 'L462') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L462'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.clearCur(); }); })
          .onClick(() => {
            Haptics.tap();
            this.clearCur();
          })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.xs).padding({ left: 2, right: 2 }).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
          .layoutWeight(1).height(Cell.tap(38))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L474'; })
          .onBlur(() => { if (this.tvFocus === 'L474') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L474'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
          .onClick(() => {
            Haptics.tap();
            this.reset();
          })
      }
      .width('100%')

      Scroll() {
        Column({ space: Space.xs }) {
          ForEach(this.rows, (r: GuessRow, i: number) => {
            Row({ space: Space.sm }) {
              Text(String(i + 1)).fontSize(FontSize.xs).fontColor(this.theme.inkFaint).width(20)
              ForEach([0, 1, 2, 3], (k: number) => {
                Row()
                  .width(22).height(22)
                  .backgroundColor(HUES[r.guess[k]])
                  .borderRadius(Radius.full)
              }, (k: number) => 'g' + i + '-' + k)
              Text('● ' + String(r.exact) + '   ○ ' + String(r.partial))
                .fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
            }
            .width('100%')
            .padding(Space.xs)
            .backgroundColor(this.theme.surface)
            .borderRadius(Radius.sm)
          }, (r: GuessRow, i: number) => 'row' + i)

        }
        .width('100%')
      }
      .layoutWeight(1)
      .width('100%')
      .scrollBar(BarState.Off)

      Text(this.msg.length > 0 ? this.msg : (this.over ? (this.won ? TG('🎉 猜中！') : TG('没猜中，答案是上面那四个颜色')) :
        TG('先点调色盘选颜色，再点上面的圈放进去')))
        .fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
    }
    .width('100%').height('100%')
  }
}
