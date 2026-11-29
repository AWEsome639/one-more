/**
 * 词源探源 —— 看英语单词猜它借自哪门语言
 * 胜负：60 秒内答对 ≥8 通关｜答错扣 3 秒，错满 4 次判负　｜　进度：答对 / 失误 / 倒计时
 */
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits, Sec, I18n } from '../core/I18n';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const LIMIT_MS: number = 60000; const TICK_MS: number = 100;
const MAX_WRONG: number = 4; const PASS: number = 8; const PENALTY_MS: number = 3000;

interface EtyQ { word: string; cn: string; lang: string; opts: string[] }

/**
 * ★ 2026-11-26（内容本地化）：英文界面原来出的是「英文词 + 中文释义 + 中文语言名」，
 *   非中文玩家看不懂。英文表里 cn 承担「释义」、opts 是英文语言名。
 *   中文路径 call-time 求值；非中文走英文。bank() 带按语言缓存，避免每帧重建 15 个对象。
 */
function bankZh(): EtyQ[] {
  return [
    { word: 'ALGEBRA', cn: TG('代数'), lang: TG('阿拉伯语'), opts: [TG('阿拉伯语'), TG('希腊语'), TG('拉丁语'), TG('法语')] },
    { word: 'SAUNA', cn: TG('桑拿浴'), lang: TG('芬兰语'), opts: [TG('芬兰语'), TG('瑞典语'), TG('俄语'), TG('德语')] },
    { word: 'TSAR', cn: TG('沙皇'), lang: TG('俄语'), opts: [TG('俄语'), TG('拉丁语'), TG('德语'), TG('波兰语')] },
    { word: 'TYCOON', cn: TG('企业大亨'), lang: TG('日语'), opts: [TG('日语'), TG('汉语'), TG('韩语'), TG('英语')] },
    { word: 'PYJAMAS', cn: TG('睡衣裤'), lang: TG('印地语'), opts: [TG('印地语'), TG('波斯语'), TG('阿拉伯语'), TG('梵语')] },
    { word: 'COFFEE', cn: TG('咖啡'), lang: TG('阿拉伯语'), opts: [TG('阿拉伯语'), TG('法语'), TG('拉丁语'), TG('土耳其语')] },
    { word: 'TYPHOON', cn: TG('台风'), lang: TG('希腊语'), opts: [TG('希腊语'), TG('汉语'), TG('阿拉伯语'), TG('马来语')] },
    { word: 'KETCHUP', cn: TG('番茄酱'), lang: TG('汉语'), opts: [TG('汉语'), TG('马来语'), TG('英语'), TG('荷兰语')] },
    { word: 'SHAMPOO', cn: TG('洗发水'), lang: TG('印地语'), opts: [TG('印地语'), TG('阿拉伯语'), TG('梵语'), TG('波斯语')] },
    { word: 'KARAOKE', cn: TG('卡拉OK'), lang: TG('日语'), opts: [TG('日语'), TG('汉语'), TG('韩语'), TG('英语')] },
    { word: 'PIANO', cn: TG('钢琴'), lang: TG('意大利语'), opts: [TG('意大利语'), TG('法语'), TG('拉丁语'), TG('西班牙语')] },
    { word: 'ROBOT', cn: TG('机器人'), lang: TG('捷克语'), opts: [TG('捷克语'), TG('德语'), TG('英语'), TG('波兰语')] },
    { word: 'SAFARI', cn: TG('野外游猎'), lang: TG('斯瓦希里语'), opts: [TG('斯瓦希里语'), TG('阿拉伯语'), TG('葡萄牙语'), TG('印地语')] },
    { word: 'CHOCOLATE', cn: TG('巧克力'), lang: TG('纳瓦特尔语'), opts: [TG('纳瓦特尔语'), TG('西班牙语'), TG('法语'), TG('玛雅语')] },
    { word: 'YOGURT', cn: TG('酸奶'), lang: TG('土耳其语'), opts: [TG('土耳其语'), TG('希腊语'), TG('阿拉伯语'), TG('保加利亚语')] }
  ];
}

const BANK_EN: EtyQ[] = [
  { word: 'ALGEBRA', cn: 'branch of maths', lang: 'Arabic', opts: ['Arabic', 'Greek', 'Latin', 'French'] },
  { word: 'SAUNA', cn: 'steam bath', lang: 'Finnish', opts: ['Finnish', 'Swedish', 'Russian', 'German'] },
  { word: 'TSAR', cn: 'Russian emperor', lang: 'Russian', opts: ['Russian', 'Latin', 'German', 'Polish'] },
  { word: 'TYCOON', cn: 'business magnate', lang: 'Japanese', opts: ['Japanese', 'Chinese', 'Korean', 'English'] },
  { word: 'PYJAMAS', cn: 'night clothes', lang: 'Hindi', opts: ['Hindi', 'Persian', 'Arabic', 'Sanskrit'] },
  { word: 'COFFEE', cn: 'the morning drink', lang: 'Arabic', opts: ['Arabic', 'French', 'Latin', 'Turkish'] },
  { word: 'TYPHOON', cn: 'tropical storm', lang: 'Greek', opts: ['Greek', 'Chinese', 'Arabic', 'Malay'] },
  { word: 'KETCHUP', cn: 'tomato sauce', lang: 'Chinese', opts: ['Chinese', 'Malay', 'English', 'Dutch'] },
  { word: 'SHAMPOO', cn: 'hair wash', lang: 'Hindi', opts: ['Hindi', 'Arabic', 'Sanskrit', 'Persian'] },
  { word: 'KARAOKE', cn: 'sing-along machine', lang: 'Japanese', opts: ['Japanese', 'Chinese', 'Korean', 'English'] },
  { word: 'PIANO', cn: 'keyboard instrument', lang: 'Italian', opts: ['Italian', 'French', 'Latin', 'Spanish'] },
  { word: 'ROBOT', cn: 'machine person', lang: 'Czech', opts: ['Czech', 'German', 'English', 'Polish'] },
  { word: 'SAFARI', cn: 'wildlife trip', lang: 'Swahili', opts: ['Swahili', 'Arabic', 'Portuguese', 'Hindi'] },
  { word: 'CHOCOLATE', cn: 'cocoa sweet', lang: 'Nahuatl', opts: ['Nahuatl', 'Spanish', 'French', 'Mayan'] },
  { word: 'YOGURT', cn: 'fermented milk', lang: 'Turkish', opts: ['Turkish', 'Greek', 'Arabic', 'Bulgarian'] }
];

let bankLang: string = '';
let bankCache: EtyQ[] = [];

function bank(): EtyQ[] {
  const l: string = I18n.current();
  if (bankLang !== l) {
    bankLang = l;
    bankCache = (l === 'zh' || l === 'zh-Hant') ? bankZh() : BANK_EN;
  }
  return bankCache;
}

function shuffleStr(arr: string[]): string[] {
  const out: string[] = arr.slice();
  for (let i = out.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: string = out[i]; out[i] = out[j]; out[j] = t;
  }
  return out;
}

@Component
export struct GEtymologyOrigin {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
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
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  onFinish: (r: GameResult) => void = () => {};

  @State qIdx: number = 0; @State opts: string[] = [];
  @State right: number = 0; @State wrong: number = 0; @State score: number = 0;
  @State leftMs: number = this.diffTotal; @State msg: string = ''; @State over: boolean = false; @State won: boolean = false;
  private startAt: number = 0; private roundAt: number = 0;
  private timer: number = -1; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = AppClock.netNow(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GEtymologyOrigin')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.timeNow(LIMIT_MS);
     this.reset(); }
  aboutToDisappear(): void { this.stop(); }
  private stop(): void { if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; } }
  private reset(): void {
    this.stop();
    this.qIdx = Math.floor(Math.random() * bank().length);
    this.right = 0; this.wrong = 0; this.score = 0; this.leftMs = this.diffTotal;
    this.over = false; this.won = false; this.done = false;
    this.msg = TG('这个单词是从哪门语言借来的？'); this.startAt = AppClock.netNow(); this.roundAt = AppClock.netNow();
    this.load();
    this.timer = setInterval(() => { this.tick(); }, TICK_MS);
  }
  private load(): void { this.opts = shuffleStr(bank()[this.qIdx].opts); }
  private tick(): void {
    if (AppClock.isPaused() || this.over) { return; }
    const gap: number = AppClock.netNow() - this.roundAt;
    this.leftMs = gap >= this.diffTotal ? 0 : this.diffTotal - gap;
    if (gap >= this.diffTotal) {
      this.over = true; this.won = false; this.msg = TG2("⌛ 时间到 —— 共答对 {0} 个", this.right);
      this.finish(false);
    }
  }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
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
    this.answer(bank()[this.qIdx].lang);
    return !this.over;
  }

  /** 提示：直接报语源 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const a: string = bank()[this.qIdx].lang;
    return Hint.make([], TG2('语源是「{0}」', a),
      TG2('The origin is {0}', a), t0);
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

  private answer(sel: string): void {
    if (this.over) { return; }
    if (sel === bank()[this.qIdx].lang) {
      this.right = this.right + 1; this.score = this.score + 120; this.msg = '✅ ' + bank()[this.qIdx].word + ' ← ' + sel;
      if (this.right >= PASS) {
        this.over = true; this.won = true;
        this.msg = TG2("🎉 通关：答对 {0} 个",Digits(String(this.right), this.langCode));
        this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true);
        return;
      }
    } else {
      this.wrong = this.wrong + 1; this.msg = TG2('❌ 它其实来自 {0}', bank()[this.qIdx].lang);
      const keep: number = this.leftMs - PENALTY_MS > 800 ? this.leftMs - PENALTY_MS : 800;
      this.leftMs = keep; this.roundAt = AppClock.netNow() - (this.diffTotal - keep);
      if (this.wrong >= MAX_WRONG) {
        this.over = true; this.won = false;
        this.finish(false);
        return;
      }
    }
    this.qIdx = (this.qIdx + 1) % bank().length;
    this.load();
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'etymology_origin', solved: solved, score: this.score,
      durationMs: AppClock.netNow() - this.startAt, levelReached: this.right };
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
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((this.right + ' / ' + PASS)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('失误'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((this.wrong + ' / ' + MAX_WRONG)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('剩余'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(((this.leftMs / 1000).toFixed(1) + Sec())).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.sky))
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')

      Column({ space: Space.xs }) {
        Text(TG('这个词借自？')).fontSize(FontSize.xs).fontColor(this.theme.inkFaint)
        Text(bank()[this.qIdx].word).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        Text(bank()[this.qIdx].cn).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
      }.width('100%').padding(Space.md).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })

      Column({ space: Space.sm }) {
        Row({ space: Space.sm }) {
          Button((0) < this.opts.length ? this.opts[(0)] : '')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(42) : Cell.tap(42)).enabled(!this.over).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L308'; })
      .onBlur(() => { if (this.tvFocus === 'L308') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L308')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(this.opts[(0)]); }); }).onClick(() => { Haptics.tap(); this.answer(this.opts[(0)]); })
          Button((1) < this.opts.length ? this.opts[(1)] : '')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(42) : Cell.tap(42)).enabled(!this.over).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L310'; })
      .onBlur(() => { if (this.tvFocus === 'L310') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L310')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(this.opts[(1)]); }); }).onClick(() => { Haptics.tap(); this.answer(this.opts[(1)]); })
        }.width('100%')
        Row({ space: Space.sm }) {
          Button((2) < this.opts.length ? this.opts[(2)] : '')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(42) : Cell.tap(42)).enabled(!this.over).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L314'; })
      .onBlur(() => { if (this.tvFocus === 'L314') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L314')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(this.opts[(2)]); }); }).onClick(() => { Haptics.tap(); this.answer(this.opts[(2)]); })
          Button((3) < this.opts.length ? this.opts[(3)] : '')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(42) : Cell.tap(42)).enabled(!this.over).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L316'; })
      .onBlur(() => { if (this.tvFocus === 'L316') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L316')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(this.opts[(3)]); }); }).onClick(() => { Haptics.tap(); this.answer(this.opts[(3)]); })
        }.width('100%')
      }.width('100%')

      Text(this.msg).fontSize(FontSize.sm)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() }).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center).fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary).borderRadius(Radius.md).width('100%').height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L326'; })
      .onBlur(() => { if (this.tvFocus === 'L326') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L326')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })

      Text(TG2("答对 {0} 个通关；答错扣 3 秒，错满 {1} 次结束", PASS,Digits(String(MAX_WRONG), this.langCode))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }




}
