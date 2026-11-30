/**
 * 填字游戏 —— 5×5 迷你填字：按线索从词库里挑词，逐行填满
 * 秘密：前五个词横竖皆成词（词方阵 HEART / EMBER / ABUSE / RESIN / TREND）
 *       困难档要多填两行（STONE / FLAME）⇒ 词库共 7 个词，七行都填得满
 * 胜负：行数全填对通关；挑错 3 次即失败　进度：已填行数 / 失误 / 得分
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
const SIZE: number = 5; const MAX_MISS: number = 3;
/**
 * ★ 2026-10-29 修「困难档 7 行填不满」：
 *   行数 = GameDiff.sizeNow(5) = 4 / 5 / 7，但原来答案词只有 5 个 ⇒ 第 6、7 行没有正解
 *   （WORDS[cur] === undefined，点什么都算失误）⇒ 困难档**必输**。
 *   把原来只当干扰项的两个词 STONE / FLAME 提为第 6、7 个答案并补上线索
 *   ⇒ 词库 7 个词，4 / 5 / 7 行全填得满；简单、普通只用前 4 / 5 行，没轮到的词照旧当干扰项。
 *   ⚠️ 填字池 UI 只有 7 个格子 ⇒ 词库不能再多，EXTRA 已并入 WORDS（保留 concat 结构不动）。
 */
const WORDS: string[] = ['HEART', 'EMBER', 'ABUSE', 'RESIN', 'TREND', 'STONE', 'FLAME'];
const CLUES: string[] = [
  TG('1 行：胸腔里日夜跳动的器官（5 字母）'),
  TG('2 行：炭火里将熄未熄的红光（5 字母）'),
  TG('3 行：错误地、过度地使用权力或药物（5 字母）'),
  TG('4 行：松柏伤口渗出的黏稠物（5 字母）'),
  TG('5 行：风向；潮流所向（5 字母）'),
  TG('6 行：地上坚硬的矿物块（5 字母）'),
  TG('7 行：燃烧时窜起的光（5 字母）')
];
const EXTRA: string[] = [];
/** 列数固定 = 词长 5（★ 原来列数跟着行数走，简单档 4 列会把 5 字母词截成 4 个字母） */
const COLS: number[] = [0, 1, 2, 3, 4];
@Component
export struct GCrossword {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：**行数**（原 SIZE=5；简单 ×0.7 / 普通 ×1 / 困难 ×1.3 ⇒ 4 / 5 / 7 行）
  //   列数固定 = 词长 5（COLS）—— 词都是 5 字母，列数跟着行数变只会把词截短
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
  /** 行数 = min(难度值, 答案词数)：词库几个词就只能填几行，多出来的行必输 */
  @State private diffTotal: number = Math.min(GameDiff.sizeNow(5), WORDS.length);

  /** 0..diffTotal-1（读 @State 建依赖，ArkUI 才追踪得到） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};
  @State rows: string[] = []; @State bank: string[] = []; @State used: string[] = [];
  @State cur: number = 0; @State miss: number = 0; @State score: number = 0;
  @State over: boolean = false; @State won: boolean = false; @State msg: string = '';
  private startAt: number = 0; private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GCrossword')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = Math.min(GameDiff.sizeNow(5), WORDS.length);
     this.reset(); }
  private isUsed(i: number): boolean {
    return i < this.bank.length && this.used.indexOf(this.bank[i]) >= 0;
  }
  private reset(): void {
    this.rows = new Array<string>(this.diffTotal).fill(''); this.used = [];
    this.cur = 0; this.miss = 0; this.score = 0;
    this.over = false; this.won = false; this.done = false;
    this.msg = TG('从词库里挑一个词，填进这一行'); this.startAt = Date.now();
    const arr: string[] = WORDS.concat(EXTRA);
    for (let i = arr.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: string = arr[i]; arr[i] = arr[j]; arr[j] = t;
    }
    this.bank = arr;
    this.keepAnswerVisible();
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
    if (this.cur >= WORDS.length) {
      return false;
    }
    const i: number = this.bank.indexOf(WORDS[this.cur]);
    if (i < 0) {
      return false;
    }
    this.place(i);
    return !this.over;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.cur >= WORDS.length) {
      return Hint.none('none');
    }
    const w: string = WORDS[this.cur];
    return Hint.make([],
      TG2('第 {0} 行该填 {1}（线索：{2}）', this.cur + 1, w, CLUES[this.cur]),
      TG2('Row {0} takes {1}', this.cur + 1, w), t0);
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

  private place(i: number): void {
    if (this.over || i >= this.bank.length || this.isUsed(i)) { return; }
    const w: string = this.bank[i];
    if (w !== WORDS[this.cur]) {
      this.miss = this.miss + 1;
      this.msg = TG2('❌ 「{0}」对不上线索，失误 {1} / {2}', w, this.miss, MAX_MISS);
      if (this.miss >= MAX_MISS) { this.end(false); }
      return;
    }
    const next: string[] = this.rows.slice();
    next[this.cur] = w; this.rows = next;
    this.used = this.used.concat([w]);
    this.score = this.score + 100;
    this.cur = this.cur + 1;
    this.keepAnswerVisible();
    if (this.cur >= this.diffTotal) { this.end(true); return; }
    this.msg = TG2("✅ 第 {0} 行填好了，接着下一行", this.cur);
  }
  /** ★ 2026-11-17（判据 2860）：矮屏只显示前 4 个词（第二行整个在屏外）
   *   ⇒ 保证当前行的正确答案一定在可见的前 4 个里，否则这一局无解。
   *   只换位置、不增删（`used` 按词面字符串记，不受影响）。 */
  private keepAnswerVisible(): void {
    if (this.cur >= WORDS.length) { return; }
    const want: string = WORDS[this.cur];
    const wi: number = this.bank.indexOf(want);
    if (wi < 0 || wi < 4) { return; }
    const si: number = Math.floor(Math.random() * 4);
    const arr: string[] = this.bank.slice();
    const t: string = arr[si]; arr[si] = arr[wi]; arr[wi] = t;
    this.bank = arr;
  }

  private end(solved: boolean): void {
    this.over = true; this.won = solved;
    this.msg = solved ? TG("🎉 通关！5 个词横竖同词")
      : TG2('💤 失误 {0} 次，这一局结束', MAX_MISS);
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'crossword', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.cur };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  build() {
    Column({ space: Space.sm }) {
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
        Text((TG('已填'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.cur + '/' + this.diffTotal)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('失误'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.miss + '/' + MAX_MISS)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
      }
      .width('100%')
      Column({ space: Space.xs }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: Space.xs }) {
            ForEach(COLS, (c: number) => {
              Stack() {
              Text(this.rows[(r)].length > (c) ? this.rows[(r)].charAt((c)) : '')
              .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
              .fontColor((r) === this.cur && !this.over ? Accent.inkOn((r) === this.cur && !this.over ? Palette.amber : this.theme.surface) : this.theme.ink)
              }
              .layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
              .backgroundColor((r) === this.cur && !this.over ? Palette.amber : this.theme.surface)
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              // ★ 2026-10-15 补动画：ForEach 重建的元素加 transition（否则是硬切）
              .transition(TransitionEffect.OPACITY.animation({ duration: Motion.fast, curve: Motion.snap() })
                .combine(TransitionEffect.scale({ x: 0.85, y: 0.85 })))
            }, (c: number) => 'c' + c)
          }
          .width('100%')
        }, (r: number) => 'r' + r)
      }
      // ★ 2026-11-15（判据 2759/2762）：格子是 `layoutWeight(1)+aspectRatio(1)`、容器 `.width('100%')`
      //   ⇒ 五列各 ~480px、五行需 ~2400px ≫ 屏高 ⇒ **只显示第一行五个巨大橙块、线索与输入区全被挤出屏外**（截图实证）。
      //   ⇒ 按可用高度限宽（aspectRatio 会让格子高度跟着降）。
      // ★ 2026-11-19（判据 3053）：**下限又吃掉了算式** —— 横屏 `Math.max(200, 533−360=173)` 取到 `200vp`，
      //   比算式想给的 `173vp` 大 ⇒ 网格偏宽 ⇒ 底部仍贴屏（`blk=24px`，作者 `2911/2926` 当时接受的那个）。
      //   奥森要求全修 ⇒ 下限降到 `150` 让 `173vp` 生效。
      //   竖屏 `Math.max(150, 832−500=332) = 332vp` ⇒ **与改前完全一致 ⇒ 竖屏不受影响**。
      .width(Math.min(Bp.width - 2 * Space.lg,
        // ★ 2026-11-19（判据 3054/3058）：**下限第三次吃掉算式** —— `533−395=138vp` 被 `Math.max(150, …)`
        //   抬到 `150`。上一次测到网格 `469px`、按钮行可见 `75/130px`（还差约 `55px`）。
        //   下限降到 `130` 让 `138vp` 生效 ⇒ 网格再省约 `55px` ⇒ 两行选项应全部进屏。
        //   竖屏 `832−500=332vp > 130` ⇒ **下限本来没生效 ⇒ 竖屏不受影响**。
        Math.max(130, Bp.height - (Bp.isShort() ? 400 : 500))))
      // ★ 2026-11-18（判据 2911/2926）：折叠屏上 `-360` 不够 ⇒ 下方两行选项被切（截图实证）。
      //   矮屏（手机 533）保持 `-360`（它已经 blk=24 勉强通过、不动它）；
      //   非矮屏（折叠屏 832）用 `-500` ⇒ 网格窄一点、给下方两行选项让出空间。.padding(Space.sm).backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.lg)
      Text(this.over ? this.msg : CLUES[this.cur]).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
        .width('100%').textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.ink)
      Text(this.msg).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%')
        .textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.xs }) {
        Text((0) < this.bank.length ? this.bank[(0)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
        .fontColor(this.isUsed((0)) ? this.theme.inkFaint : Accent.inkOn(this.isUsed((0)) ? this.theme.surfaceAlt : Palette.primary))
        .layoutWeight(1).height(Cell.of(42)).borderRadius(Radius.sm).shadow(Shadow.card)
        .backgroundColor(this.isUsed((0)) ? this.theme.surfaceAlt : Palette.primary)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L327'; })
        .onBlur(() => { if (this.tvFocus === 'L327') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L327', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.place((0)); }); })
        .onClick(() => { Haptics.tick(); this.place((0)); })
        Text((1) < this.bank.length ? this.bank[(1)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
        .fontColor(this.isUsed((1)) ? this.theme.inkFaint : Accent.inkOn(this.isUsed((1)) ? this.theme.surfaceAlt : Palette.primary))
        .layoutWeight(1).height(Cell.of(42)).borderRadius(Radius.sm).shadow(Shadow.card)
        .backgroundColor(this.isUsed((1)) ? this.theme.surfaceAlt : Palette.primary)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L336'; })
        .onBlur(() => { if (this.tvFocus === 'L336') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L336', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.place((1)); }); })
        .onClick(() => { Haptics.tick(); this.place((1)); })
        Text((2) < this.bank.length ? this.bank[(2)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
        .fontColor(this.isUsed((2)) ? this.theme.inkFaint : Accent.inkOn(this.isUsed((2)) ? this.theme.surfaceAlt : Palette.primary))
        .layoutWeight(1).height(Cell.of(42)).borderRadius(Radius.sm).shadow(Shadow.card)
        .backgroundColor(this.isUsed((2)) ? this.theme.surfaceAlt : Palette.primary)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L345'; })
        .onBlur(() => { if (this.tvFocus === 'L345') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L345', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.place((2)); }); })
        .onClick(() => { Haptics.tick(); this.place((2)); })
        Text((3) < this.bank.length ? this.bank[(3)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
        .fontColor(this.isUsed((3)) ? this.theme.inkFaint : Accent.inkOn(this.isUsed((3)) ? this.theme.surfaceAlt : Palette.primary))
        .layoutWeight(1).height(Cell.of(42)).borderRadius(Radius.sm).shadow(Shadow.card)
        .backgroundColor(this.isUsed((3)) ? this.theme.surfaceAlt : Palette.primary)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L354'; })
        .onBlur(() => { if (this.tvFocus === 'L354') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L354', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.place((3)); }); })
        .onClick(() => { Haptics.tick(); this.place((3)); })
      }
      .width('100%')
      Row({ space: Space.xs }) {
        Text((4) < this.bank.length ? this.bank[(4)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
        .fontColor(this.isUsed((4)) ? this.theme.inkFaint : Accent.inkOn(this.isUsed((4)) ? this.theme.surfaceAlt : Palette.primary))
        .layoutWeight(1).height(Cell.of(42)).borderRadius(Radius.sm).shadow(Shadow.card)
        .backgroundColor(this.isUsed((4)) ? this.theme.surfaceAlt : Palette.primary)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L366'; })
        .onBlur(() => { if (this.tvFocus === 'L366') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L366', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.place((4)); }); })
        .onClick(() => { Haptics.tick(); this.place((4)); })
        Text((5) < this.bank.length ? this.bank[(5)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
        .fontColor(this.isUsed((5)) ? this.theme.inkFaint : Accent.inkOn(this.isUsed((5)) ? this.theme.surfaceAlt : Palette.primary))
        .layoutWeight(1).height(Cell.of(42)).borderRadius(Radius.sm).shadow(Shadow.card)
        .backgroundColor(this.isUsed((5)) ? this.theme.surfaceAlt : Palette.primary)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L375'; })
        .onBlur(() => { if (this.tvFocus === 'L375') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L375', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.place((5)); }); })
        .onClick(() => { Haptics.tick(); this.place((5)); })
        Text((6) < this.bank.length ? this.bank[(6)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
        .fontColor(this.isUsed((6)) ? this.theme.inkFaint : Accent.inkOn(this.isUsed((6)) ? this.theme.surfaceAlt : Palette.primary))
        .layoutWeight(1).height(Cell.of(42)).borderRadius(Radius.sm).shadow(Shadow.card)
        .backgroundColor(this.isUsed((6)) ? this.theme.surfaceAlt : Palette.primary)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L384'; })
        .onBlur(() => { if (this.tvFocus === 'L384') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L384', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.place((6)); }); })
        .onClick(() => { Haptics.tick(); this.place((6)); })
      }
      .width('100%')
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L391'; })
        .onBlur(() => { if (this.tvFocus === 'L391') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L391')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }



}
