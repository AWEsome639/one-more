/** 移一字母 —— 两个词只差一个字母：限时点出要换掉的那一位
 *  胜负：8 题答对 ≥5 ⇒ 通关 ｜ 进度：题号 / 答对 / 每题倒计时 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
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
import { Digits, Sec } from '../core/I18n';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const QN: number = 8; const PASS: number = 5; const FEED_MS: number = 800;
const LIMIT_MS: number = 5000; const TICK_MS: number = 100;
interface WordPair { a: string; b: string; da: string; db: string }
const PAIRS: WordPair[] = [
  { a: 'MILK', b: 'SILK', da: '牛奶', db: '丝绸' }, { a: 'CAT', b: 'HAT', da: TG('猫'), db: '帽子' },
  { a: 'HOUSE', b: 'MOUSE', da: '房子', db: '老鼠' }, { a: 'LIGHT', b: 'NIGHT', da: TG('光'), db: '夜晚' },
  { a: 'TRAIN', b: 'BRAIN', da: TG('火车'), db: '大脑' }, { a: 'SHEEP', b: 'SHEET', da: '绵羊', db: '床单' },
  { a: 'CLOUD', b: 'ALOUD', da: TG('云'), db: '出声的' }, { a: 'PLANT', b: 'PLANE', da: '植物', db: '飞机' },
  { a: 'SNAKE', b: 'SHAKE', da: '蛇', db: '摇动' }, { a: 'HORSE', b: 'HOUSE', da: '马', db: TG('房子') },
  { a: 'WATER', b: 'WAFER', da: TG('水'), db: TG('威化饼干') }, { a: 'TABLE', b: 'CABLE', da: TG('桌子'), db: '电缆' },
  { a: 'GRAPE', b: 'DRAPE', da: TG('葡萄'), db: '窗帘' }, { a: 'PEACH', b: 'PEACE', da: '桃子', db: '和平' },
  { a: 'CHAIR', b: 'CHAIN', da: TG('椅子'), db: TG('链条') }, { a: 'HONEY', b: 'MONEY', da: TG('蜂蜜'), db: TG('钱') },
  { a: 'TIGER', b: 'TIMER', da: TG('老虎'), db: '计时器' }, { a: 'STONE', b: 'STORE', da: '石头', db: '商店' },
  { a: 'BEACH', b: 'REACH', da: TG('海滩'), db: TG('到达') }, { a: 'CANDY', b: 'HANDY', da: TG('糖果'), db: TG('方便的') },
  { a: 'MOON', b: 'SOON', da: TG('月亮'), db: '很快' }
];

@Component
export struct GOneLetterShift {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（time）：LIMIT_MS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.timeNow(LIMIT_MS);
  onFinish: (r: GameResult) => void = () => {};
  @State q: WordPair = PAIRS[0]; @State qIndex: number = 0; @State right: number = 0;
  @State score: number = 0; @State leftMs: number = this.diffTotal; @State msg: string = '';
  @State over: boolean = false; @State won: boolean = false; @State pressed: number = -1;
  private startAt: number = 0; private roundAt: number = 0; private timer: number = -1;
  private feed: number = -1; private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = AppClock.netNow(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GOneLetterShift')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.timeNow(LIMIT_MS);
     this.reset(); }
  aboutToDisappear(): void { this.stop(); }
  private stop(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    if (this.feed >= 0) { clearTimeout(this.feed); this.feed = -1; }
  }
  private reset(): void {
    this.stop();
    this.qIndex = 0; this.right = 0; this.score = 0; this.over = false; this.won = false;
    this.done = false; this.pressed = -1; this.nextQ(); this.startAt = AppClock.netNow();
    this.timer = setInterval(() => { this.tick(); }, TICK_MS);
  }
  private nextQ(): void {
    this.q = PAIRS[Math.floor(Math.random() * PAIRS.length)];
    this.leftMs = this.diffTotal; this.roundAt = AppClock.netNow(); this.msg = TG('点出左边要换掉的那个字母');
  }
  private range(n: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < n; i++) { out.push(i); }
    return out;
  }
  private diffAt(): number {
    const a: string = this.q.a; const b: string = this.q.b;
    for (let i = 0; i < a.length; i++) { if (a.charAt(i) !== b.charAt(i)) { return i; } }
    return 0;
  }
  private tick(): void {
    if (AppClock.isPaused() || this.over || this.feed >= 0) { return; }
    const gap: number = AppClock.netNow() - this.roundAt;
    this.leftMs = gap >= this.diffTotal ? 0 : this.diffTotal - gap;
    if (gap >= this.diffTotal) { this.msg = TG2('⌛ 超时：第 {0} 位要换', String(this.diffAt() + 1)); this.advance(); }
  }
  /** 提示：直接报答案（移一字母，下标） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const k: number = this.diffAt();
    return Hint.make([k],
      TG2('答案是第 {0} 个', String(k + 1)),
      TG2('The answer is option {0}', String(k + 1)), t0);
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 判定式：i === this.diffAt  ｜ 守卫取自它自己的 if (...) { return; }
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
    if (this.over || this.feed >= 0) {
      return true;
    }
    this.pick(this.diffAt());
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

  private pick(i: number): void {
    if (this.over || this.feed >= 0) { return; }
    if (i === this.diffAt()) {
      const gain: number = 100 + Math.floor(this.leftMs / 25);
      this.right = this.right + 1; this.score = this.score + gain;
      this.msg = '✅ ' + this.q.a + ' → ' + this.q.b + '　+' + String(gain);
    } else { this.msg = TG2('❌ 差在第 {0} 位：{1} → {2}', String(this.diffAt() + 1), this.q.a, this.q.b); }
    this.advance();
  }
  private advance(): void {
    this.qIndex = this.qIndex + 1;
    if (this.qIndex >= QN) {
      this.over = true; this.won = this.right >= PASS;
      this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("答对 {0}/{1}", String(this.right), String(QN));
      this.finish(this.won);
      return;
    }
    this.feed = setTimeout(() => { this.feed = -1; this.nextQ(); }, FEED_MS);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'one_letter_shift', solved: solved, score: this.score,
      durationMs: AppClock.netNow() - this.startAt, levelReached: this.right };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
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
      Row({ space: Space.sm }) {
        Column({ space: Space.xs }) {
        Text((TG('题'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((Math.min(this.qIndex + 1, QN) + '/' + QN)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.violet))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.right), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('剩余'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(((this.leftMs / 1000).toFixed(1) + Sec())).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Column({ space: Space.xs }) {
        Row({ space: Space.xs }) {
          ForEach(this.range(this.q.a.length), (i: number) => {
            Text((this.q.a).charAt((i))).fontSize(FontSize.xl).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
            .fontColor((true) ? this.theme.ink : this.theme.inkFaint).layoutWeight(1).height(Cell.of(52))
            .backgroundColor((true) ? this.theme.surface : this.theme.surfaceAlt).borderRadius(Radius.sm)
            .scale({ x: (true) && this.pressed === (i) ? Motion.pressScale : 1, y: (true) && this.pressed === (i) ? Motion.pressScale : 1 })
            .animation({ duration: Motion.fast, curve: Motion.snap() })
            .onTouch((e: TouchEvent) => {
            if (!(true)) { return; } else if (e.type === TouchType.Down) { this.pressed = (i); } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) { this.pressed = -1; }
            })
            .onClick(() => { Haptics.tick(); if ((true)) { this.pick((i)); } })
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L300'; })
            .onBlur(() => { if (this.tvFocus === 'L300') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L300', Radius.sm))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); if ((true)) { this.pick((i)); } }); })
          }, (i: number) => 'a' + i)
        }.width('100%')
        Text(this.q.da).fontSize(FontSize.xs).fontColor(this.theme.inkFaint)
        Row({ space: Space.xs }) {
          ForEach(this.range(this.q.b.length), (i: number) => {
            Text((this.q.b).charAt((i))).fontSize(FontSize.xl).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
            .fontColor((false) ? this.theme.ink : this.theme.inkFaint).layoutWeight(1).height(Cell.of(52))
            .backgroundColor((false) ? this.theme.surface : this.theme.surfaceAlt).borderRadius(Radius.sm)
            .scale({ x: (false) && this.pressed === (i) ? Motion.pressScale : 1, y: (false) && this.pressed === (i) ? Motion.pressScale : 1 })
            .animation({ duration: Motion.fast, curve: Motion.snap() })
            .onTouch((e: TouchEvent) => {
            if (!(false)) { return; } else if (e.type === TouchType.Down) { this.pressed = (i); } else if (e.type === TouchType.Up || e.type === TouchType.Cancel) { this.pressed = -1; }
            })
            .onClick(() => { Haptics.tick(); if ((false)) { this.pick((i)); } })
            .focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L317'; })
            .onBlur(() => { if (this.tvFocus === 'L317') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L317', Radius.sm))
            .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); if ((false)) { this.pick((i)); } }); })
          }, (i: number) => 'b' + i)
        }.width('100%')
        Text(this.q.db).fontSize(FontSize.xs).fontColor(this.theme.inkFaint)
      }.width('100%').padding(Space.md).backgroundColor(this.theme.surface)
        .borderRadius(Radius.lg).shadow(Shadow.card)
      Text(this.msg).fontSize(FontSize.md).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46))
        .onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L331'; })
        .onBlur(() => { if (this.tvFocus === 'L331') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L331'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      Text(TG('提示：换掉一个字母就变成另一个词，位置就是两词不一样的地方'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


}
