/** 句子重组 —— 把打乱的 6 个单词按正确语序点回去｜胜负：5 句答对 ≥4 通关，错 3 次失败 */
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

const ROUNDS: number = 5; const PASS: number = 4; const LIVES: number = 3; const GAP_MS: number = 900;

/** 全部是 6 词句，正好铺成 3×2 的格子 */
const SENTS: string[] = [
  'THE CAT SLEEPS ON THE MAT', 'SHE READS A BOOK EVERY NIGHT',
  'THE OLD MAN DREAMS ABOUT LIONS', 'RAIN FALLS SOFTLY ON THE ROOF',
  'HE KEEPS A SMALL BLUE NOTEBOOK', 'TIME FLIES WHEN WE ARE READING',
  'THE SEA RETURNS WHAT IT TAKES', 'A SMALL BOAT CROSSES THE BAY',
  'WE WALK TO SCHOOL EVERY MORNING', 'THE LAMP GLOWS IN THE DARK',
  'HIS NOTEBOOK HOLDS MANY SECRET WORDS', 'SHE SINGS A QUIET SONG TONIGHT'
];

function shufStr(src: string[]): string[] {
  const out: string[] = src.slice();
  for (let i = out.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: string = out[i]; out[i] = out[j]; out[j] = t;
  }
  return out;
}

@Component
export struct GSentenceUnscramble {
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
  @State private diffTotal: number = GameDiff.sizeNow(ROUNDS);
  onFinish: (r: GameResult) => void = () => {};

  @State plan: string[] = []; @State tiles: string[] = []; @State pickedIdx: number[] = [];
  @State qi: number = 0; @State right: number = 0; @State lives: number = LIVES;
  @State score: number = 0; @State msg: string = ''; @State over: boolean = false;
  // ★ 2026-11-08 常驻结果行：反馈不再依赖显示的几秒，随时能回看上一题的对错
  @State private lastFb: string = '';
  @State private lastOk: boolean = true;
  @State won: boolean = false;
  /**
   * ★★★ 2026-11-07（判据 1782 家族 · 渲染路径）：**用状态字段记「上一步错了」**，
   *   不要用 `this.msg.indexOf('❌') === 0` 去嗅译文。
   *   原来那样写是赌「❌ 一定在译文开头」：zh 原词带、英文入参带，但 10 语言字典里
   *   任何一处去掉 emoji（或改成别的叉号），该语言下**答错后不会锁输入**（可连点）——
   *   行为差异且没有任何测试会报。
   */
  @State private lastWrong: boolean = false;
  private startAt: number = 0; private feed: number = -1; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GSentenceUnscramble')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  aboutToDisappear(): void { this.stop(); }
  private stop(): void { if (this.feed >= 0) { clearTimeout(this.feed); this.feed = -1; } }

  private reset(): void {
    this.lastFb = ''; this.lastOk = true;   // ★ 重开清常驻结果行
    this.stop();
    this.plan = shufStr(SENTS).slice(0, this.diffTotal);
    this.qi = 0; this.right = 0; this.lives = LIVES; this.score = 0;
    this.over = false; this.won = false; this.done = false; this.startAt = Date.now(); this.next();
  }

  private next(): void {
    // ★ 2026-11-08 常驻结果行：在加载下一题之前，把上一题的反馈存下来（窗口再短也能回看）
      const fbV: string = this.msg;
      if (fbV.indexOf('✅') >= 0 || fbV.indexOf('🎉') >= 0) { this.lastFb = fbV; this.lastOk = true; }
      else if (fbV.indexOf('❌') >= 0 || fbV.indexOf('💤') >= 0 || fbV.indexOf('😵') >= 0 || fbV.indexOf('⏰') >= 0 || fbV.indexOf('⌛') >= 0) { this.lastFb = fbV; this.lastOk = false; }

    this.lastWrong = false;                     // 新一句 ⇒ 解锁输入（不再靠 msg 首字符）
    const sent: string = this.plan[this.qi];
    const words: string[] = sent.split(' ');
    let mixed: string[] = shufStr(words);
    if (mixed.join(' ') === sent) { mixed = mixed.slice(1).concat(mixed.slice(0, 1)); }
    this.tiles = mixed; this.pickedIdx = [];
    this.msg = TG2('按正确语序点词 —— 第 {0} 句', (this.qi + 1));
  }

  private usedAt(i: number): boolean { return this.pickedIdx.indexOf(i) >= 0; }
  private placed(): string {
    const out: string[] = [];
    for (let i = 0; i < this.pickedIdx.length; i++) { out.push(this.tiles[this.pickedIdx[i]]); }
    return out.join(' ');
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
    if (this.feed >= 0 || this.pickedIdx.length >= this.tiles.length) {
      return true;
    }
    this.pick(this.tiles.map((w: string, i: number) => (!this.usedAt(i) && w === this.plan[this.qi].split(' ')[this.pickedIdx.length]) ? i : -1).filter((v: number) => v >= 0)[0]);
    return !this.over;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const words: string[] = this.plan[this.qi].split(' ');
    const p: number = this.pickedIdx.length;
    if (p >= words.length) {
      return Hint.none('none');
    }
    return Hint.make([],
      TG2('下一个词是「{0}」（第 {1} 个）', words[p], String(p + 1)),
      TG2('Next word: "{0}" (number {1})', words[p], String(p + 1)), t0);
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

  private pick(i: number): void {
    if (this.over || this.usedAt(i) || this.lastWrong) { return; }
    const sel: number[] = this.pickedIdx.slice();
    sel.push(i); this.pickedIdx = sel;
    if (sel.length < this.tiles.length) { return; }
    if (this.placed() === this.plan[this.qi]) {
      this.lastWrong = false;
      this.right = this.right + 1; this.score = this.score + 120; this.msg = TG('✅ 语序正确！');
    } else {
      this.lastWrong = true;
      this.lives = this.lives - 1; this.msg = TG2('❌ 正确语序：{0}', this.plan[this.qi]);
    }
    if (this.qi + 1 >= this.diffTotal) {
      // ★ 2026-11-27（第三批）：简单 4 题要 4 对（100%）；按题数缩放。
    this.over = true; this.won = this.right >= Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS));
      this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("答对 {0} / {1}", this.right, this.diffTotal);
      this.finish(this.won); return;
    }
    if (this.lives <= 0) {
      this.over = true; this.won = false;
      this.msg = TG2('💤 机会用尽 —— 答对 {0} / {1}', this.right, this.diffTotal);
      this.finish(false); return;
    }
    this.qi = this.qi + 1;
    this.feed = setTimeout(() => { this.feed = -1; this.next(); }, GAP_MS);
  }

  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'sentence_unscramble', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.right };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  build() {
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
      Row({ space: Space.sm }) {
        Column({ space: Space.xs }) {
        Text((TG('句号'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(((this.qi + 1) + '/' + this.diffTotal)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).textOverflow({ overflow: TextOverflow.Ellipsis }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.right + '/' + Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS)))).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor((Palette.sky))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('生命'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.lives + '/' + LIVES)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).textOverflow({ overflow: TextOverflow.Ellipsis }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')

      Column({ space: Space.xs }) {
        Text(TG('📖 已拼')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(this.pickedIdx.length === 0 ? '_ _ _ _ _ _' : this.placed())
          .fontSize(FontSize.md).fontWeight(FontWeight.Bold)
          .fontColor(this.pickedIdx.length === 0 ? this.theme.inkFaint : this.theme.ink)
      }.width('100%').padding(Space.md).backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })

      Row({ space: Space.sm }) {
        Text(this.tiles.length > (0) ? this.tiles[(0)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
        .fontColor(this.usedAt((0)) ? this.theme.inkFaint : Accent.inkOn(this.usedAt((0)) ? this.theme.lineSoft : Palette.emerald))
        .backgroundColor(this.usedAt((0)) ? this.theme.lineSoft : Palette.emerald)
        .borderRadius(Radius.sm).layoutWeight(1).height(Cell.tap(38))
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((0)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L315'; })
        .onBlur(() => { if (this.tvFocus === 'L315') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L315', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((0)); }); })
        Text(this.tiles.length > (1) ? this.tiles[(1)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
        .fontColor(this.usedAt((1)) ? this.theme.inkFaint : Accent.inkOn(this.usedAt((1)) ? this.theme.lineSoft : Palette.emerald))
        .backgroundColor(this.usedAt((1)) ? this.theme.lineSoft : Palette.emerald)
        .borderRadius(Radius.sm).layoutWeight(1).height(Cell.tap(38))
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((1)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L325'; })
        .onBlur(() => { if (this.tvFocus === 'L325') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L325', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((1)); }); })
        Text(this.tiles.length > (2) ? this.tiles[(2)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
        .fontColor(this.usedAt((2)) ? this.theme.inkFaint : Accent.inkOn(this.usedAt((2)) ? this.theme.lineSoft : Palette.emerald))
        .backgroundColor(this.usedAt((2)) ? this.theme.lineSoft : Palette.emerald)
        .borderRadius(Radius.sm).layoutWeight(1).height(Cell.tap(38))
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((2)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L335'; })
        .onBlur(() => { if (this.tvFocus === 'L335') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L335', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((2)); }); })
      }.width('100%')
      Text(this.msg).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      // ★ 常驻结果行：答过之后固定显示上一次对错（用全角空格占位，避免布局跳动）
      Text(this.lastFb.length > 0 && this.lastFb !== this.msg ? this.lastFb : '　')
        .fontSize(FontSize.xxs).fontColor(this.lastOk ? Palette.emerald : Palette.rose)
        .width('100%').textAlign(TextAlign.Center)
      Row({ space: Space.sm }) {
        Text(this.tiles.length > (3) ? this.tiles[(3)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
        .fontColor(this.usedAt((3)) ? this.theme.inkFaint : Accent.inkOn(this.usedAt((3)) ? this.theme.lineSoft : Palette.emerald))
        .backgroundColor(this.usedAt((3)) ? this.theme.lineSoft : Palette.emerald)
        .borderRadius(Radius.sm).layoutWeight(1).height(Cell.tap(38))
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((3)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L347'; })
        .onBlur(() => { if (this.tvFocus === 'L347') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L347', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((3)); }); })
        Text(this.tiles.length > (4) ? this.tiles[(4)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
        .fontColor(this.usedAt((4)) ? this.theme.inkFaint : Accent.inkOn(this.usedAt((4)) ? this.theme.lineSoft : Palette.emerald))
        .backgroundColor(this.usedAt((4)) ? this.theme.lineSoft : Palette.emerald)
        .borderRadius(Radius.sm).layoutWeight(1).height(Cell.tap(38))
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((4)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L357'; })
        .onBlur(() => { if (this.tvFocus === 'L357') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L357', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((4)); }); })
        Text(this.tiles.length > (5) ? this.tiles[(5)] : '')
        .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).textAlign(TextAlign.Center)
        .fontColor(this.usedAt((5)) ? this.theme.inkFaint : Accent.inkOn(this.usedAt((5)) ? this.theme.lineSoft : Palette.emerald))
        .backgroundColor(this.usedAt((5)) ? this.theme.lineSoft : Palette.emerald)
        .borderRadius(Radius.sm).layoutWeight(1).height(Cell.tap(38))
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => { Haptics.tick(); this.pick((5)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L367'; })
        .onBlur(() => { if (this.tvFocus === 'L367') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L367', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.pick((5)); }); })
      }.width('100%')

      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L377'; })
        .onBlur(() => { if (this.tvFocus === 'L377') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L377'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      Text(TG2("{0} 句，答对 ≥{1} 通关",Digits(String(this.diffTotal), this.langCode), PASS)).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


}
