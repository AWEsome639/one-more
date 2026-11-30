/**
 * 同源词 —— 给一对词，判断它们是否同源（同一古词根演化而来）
 * 胜负：12 题答对 ≥8 题通关；每题答完给一句词源小注
 * 进度：题号 / 答对数 / 得分
 */
import { FontSize, Space, Radius, Palette, Theme, Shadow, Motion, Cell, Accent } from '../core/Design';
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
import { Digits, I18n } from '../core/I18n';
import { Tv } from '../core/Tv';
const ROUNDS: number = 12; const PASS: number = 8; const SAME_N: number = 8;
interface Pair { a: string; b: string; same: boolean; note: string }
/** 前 8 条真同源，后 8 条形似而实不同源 */
/**
 * ★ 2026-11-26（内容本地化）：中文表 + 英文表分开（题目内容，不是界面文案）。
 *   中文路径 call-time 求值（切语言即时生效）；非中文走英文；按语言缓存，避免每帧重建。
 */
function zhAll(): Pair[] {
  return [
  { a: 'night', b: TG('Nacht（德语）'), same: true, note: TG('同出古日耳曼 *nahts：夜') },
  { a: 'father', b: TG('Vater（德语）'), same: true, note: TG('同出原始印欧 *ph₂tḗr：父') },
  { a: 'three', b: TG('trois（法语）'), same: true, note: TG('同出 *tréyes：三') },
  { a: 'heart', b: TG('Herz（德语）'), same: true, note: TG('同出 *ḱerd-：心') },
  { a: 'water', b: TG('Wasser（德语）'), same: true, note: TG('同出 *wódr̥：水') },
  { a: 'star', b: TG('Stern（德语）'), same: true, note: TG('同出 *h₂stḗr：星') },
  { a: 'tooth', b: TG('Zahn（德语）'), same: true, note: TG('同出 *h₃dónts：齿') },
  { a: 'milk', b: TG('Milch（德语）'), same: true, note: TG('同出 *melg-：挤奶') },
  { a: 'much（多）', b: 'mucho（西语：多）', same: false, note: 'much 出 *meg-，mucho 出拉丁 multus' },
  { a: 'pain（疼痛）', b: 'pan（西语：面包）', same: false, note: 'pain 出拉丁 poena，pan 出拉丁 panis' },
  { a: 'red（红）', b: 'Rede（德语：演讲）', same: false, note: 'red 出 *raudaz，Rede 出 *raþjō' },
  { a: 'tree（树）', b: 'drei（德语：三）', same: false, note: 'tree 出 *dóru，drei 出 *tréyes' },
  { a: 'grass（草）', b: 'gris（西语：灰）', same: false, note: TG('grass 出 *gʰreh₁-，gris 出 *grēwaz') },
  { a: TG('son（儿子）'), b: TG('Sonne（德语：太阳）'), same: false, note: TG('son 出 *suHnus，Sonne 出 *sóh₂wl̥') },
  { a: TG('sun（太阳）'), b: TG('Sohn（德语：儿子）'), same: false, note: TG('sun 出 *sóh₂wl̥，Sohn 出 *suHnus') },
  { a: TG('cold（冷）'), b: TG('Gold（德语：金子）'), same: false, note: TG('cold 出 *gel-，Gold 出 *ǵʰelh₃-') }
];
}

const ALL_EN: Pair[] = [
  { a: 'night', b: 'Nacht (German)', same: true, note: 'both from Proto-Germanic *nahts, night' },
  { a: 'father', b: 'Vater (German)', same: true, note: 'both from PIE *ph₂tḗr, father' },
  { a: 'three', b: 'trois (French)', same: true, note: 'both from PIE *tréyes, three' },
  { a: 'heart', b: 'Herz (German)', same: true, note: 'both from PIE *ḱerd-, heart' },
  { a: 'water', b: 'Wasser (German)', same: true, note: 'both from PIE *wódr̥, water' },
  { a: 'star', b: 'Stern (German)', same: true, note: 'both from PIE *h₂stḗr, star' },
  { a: 'tooth', b: 'Zahn (German)', same: true, note: 'both from PIE *h₃dónts, tooth' },
  { a: 'milk', b: 'Milch (German)', same: true, note: 'both from *melg-, to milk' },
  { a: 'much', b: 'mucho (Spanish: much)', same: false, note: 'much from *meg-, mucho from Latin multus' },
  { a: 'pain', b: 'pan (Spanish: bread)', same: false, note: 'pain from Latin poena, pan from Latin panis' },
  { a: 'red', b: 'Rede (German: speech)', same: false, note: 'red from *raudaz, Rede from *raþjō' },
  { a: 'tree', b: 'drei (German: three)', same: false, note: 'tree from *dóru, drei from *tréyes' },
  { a: 'grass', b: 'gris (Spanish: grey)', same: false, note: 'grass from *gʰreh₁-, gris from *grēwaz' },
  { a: 'son', b: 'Sonne (German: sun)', same: false, note: 'son from *suHnus, Sonne from *sóh₂wl̥' },
  { a: 'sun', b: 'Sohn (German: son)', same: false, note: 'sun from *sóh₂wl̥, Sohn from *suHnus' },
  { a: 'cold', b: 'Gold (German: gold)', same: false, note: 'cold from *gel-, Gold from *ǵʰelh₃-' }
];

let allDataLang: string = '';
let allDataCache: Pair[] = [];

function allData(): Pair[] {
  const l: string = I18n.current();
  if (allDataLang !== l) {
    allDataLang = l;
    allDataCache = (l === 'zh' || l === 'zh-Hant') ? zhAll() : ALL_EN;
  }
  return allDataCache;
}
@Component
export struct GCognateCatch {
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
  @State order: number[] = []; @State qi: number = 0; @State correct: number = 0;
  @State score: number = 0; @State answered: boolean = false; @State lastOk: boolean = false;
  @State over: boolean = false; /** ★ 动效：进度数字弹动 */ @State bump: number = 1; @State won: boolean = false; @State msg: string = '';
  private startAt: number = 0; private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GCognateCatch')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  private cur(): Pair { return allData()[this.order[this.qi]]; }
  /** 从 from 里随机取 k 个不重复的 */
  private pick(from: number[], k: number): number[] {
    const out: number[] = []; const copy: number[] = from.slice();
    for (let i = 0; i < k; i++) {
      const p: number = Math.floor(Math.random() * copy.length);
      out.push(copy[p]); copy.splice(p, 1);
    }
    return out;
  }
  private reset(): void {
    this.qi = 0; this.correct = 0; this.score = 0; this.answered = false;
    this.over = false; this.won = false; this.done = false;
    this.msg = TG('这一对是同源词吗？'); this.startAt = Date.now();
    const ia: number[] = []; const ib: number[] = [];
    for (let i = 0; i < SAME_N; i++) { ia.push(i); }
    for (let i = SAME_N; i < allData().length; i++) { ib.push(i); }
    const all: number[] = this.pick(ia, this.diffTotal / 2).concat(this.pick(ib, this.diffTotal / 2));
    for (let i = all.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = all[i]; all[i] = all[j]; all[j] = t;
    }
    this.order = all;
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
    if (this.answered) {
      this.nextQ();
      return !this.over;
    }
    this.answer(this.cur().same);
    return !this.over;
  }

  // ═══════════ AI 代打（2026-10-28 第七批）═══════════
  // 答案就在题目对象里（Pair.same）—— 直接照真值走
  /** 提示：报这一对到底同不同源，并给词源小注（报内容，不报下标） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const p: Pair = this.cur();
    return Hint.make([p.same ? 1 : 0],
      TG2('{0} —— {1}', p.same ? '这两个是同源词' : '这两个不同源', p.note),
      TG2('{0} — {1}', p.same ? 'Cognates' : 'Not cognates', p.note), t0);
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

  private answer(said: boolean): void {
    if (this.over || this.answered) { return; }
    const p: Pair = this.cur();
    const ok: boolean = said === p.same;
    this.answered = true; this.lastOk = ok;
    if (ok) { this.correct = this.correct + 1; this.score = this.score + 100; }
    this.msg = TG2(ok ? '✅ 答对了 —— {0}' : '❌ 答错了 —— {0}', p.note);
  }
  /** ★ 弹一下 */
  private doBump(): void {
    this.bump = 1.14;
    setTimeout(() => { this.bump = 1; }, 150);
  }

  private nextQ(): void {
    if (this.over) { return; }
    if (this.qi + 1 >= this.diffTotal) { this.end(); return; }
    this.qi = this.qi + 1;
    // ★ 2026-10-28 修：原来这两句被写进上一行的行尾注释里（`// ★ 弹一下 this.answered = false; …`）
    //   ⇒ answered 永远回不到 false：第一题答完就只剩"下一题"按钮，
    //     answer() 被守卫挡掉，一路点到最后一题 = 必输。代打也被这一条卡死。
    this.doBump();     // ★ 弹一下
    this.answered = false;
    this.msg = TG('这一对是同源词吗？');
  }
  private end(): void {
    // ★ 第八批：简单 8 题要 8 对（满分），按题数缩放。
    this.over = true; this.won = this.correct >= Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS));
    this.msg = (this.won ? TG('🎉 通关：') : TG('💤 结束：')) +TG2("答对 {0} / {1}", this.correct, this.diffTotal);
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'cognate_catch', solved: this.won, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.correct };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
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
        Text((TG('题号'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((Math.min(this.qi + 1, this.diffTotal) + '/' + this.diffTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.sky))
// ★ 动效：进度一变就弹一下
.scale({ x: this.bump, y: this.bump })
.animation({ duration: Motion.fast, curve: Motion.spring() })
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.correct + '/' + Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS)))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        }
        .layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface)
        .borderRadius(Radius.md).shadow(Shadow.card)
      }
      .width('100%')
      Column({ space: Space.sm }) {
        Text(this.cur().a).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        Text('↔').accessibilityText(TG('对应')).fontSize(FontSize.xl).fontColor(this.theme.inkFaint)
          .accessibilityLevel('no')
        Text(this.cur().b).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold).fontColor(Accent.textOn(this.theme.isDark, Palette.primary))
      }
      .width('100%').padding(Space.lg).backgroundColor(this.theme.surface)
      .borderRadius(Radius.lg).shadow(Shadow.card)
      Text(this.msg).fontSize(FontSize.sm).width('100%').textAlign(TextAlign.Center)
        .fontColor(this.answered ? (this.lastOk ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      if (this.answered) {
        Button(this.over ? TG('看结果') : TG('下一题 →'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk)
          .backgroundColor(Palette.primary).borderRadius(Radius.md).width('100%').height(Cell.of(46))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L316'; })
          .onBlur(() => { if (this.tvFocus === 'L316') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L316'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.nextQ(); }); })
          .onClick(() => { Haptics.tap(); this.nextQ(); })
      } else {
        Row({ space: Space.md }) {
          Button(TG('同源 ✅'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.emerald)).backgroundColor(Palette.emerald)
            .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(46)).focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L323'; })
            .onBlur(() => { if (this.tvFocus === 'L323') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L323')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(true); }); }).onClick(() => { Haptics.tap(); this.answer(true); })
          Button(TG('非同源 ❌'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.rose)).backgroundColor(Palette.rose)
            .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(46)).focusable(Tv.on())
            .onFocus(() => { this.tvFocus = 'L326'; })
            .onBlur(() => { if (this.tvFocus === 'L326') { this.tvFocus = ''; } })
            .outline(Tv.focusOutline(this.tvFocus === 'L326')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.answer(false); }); }).onClick(() => { Haptics.tap(); this.answer(false); })
        }
        .width('100%')
      }
            Button(TG('重开'))
            // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
            .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.primaryDeep)).backgroundColor(Palette.primaryDeep)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L332'; })
        .onBlur(() => { if (this.tvFocus === 'L332') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L332')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      Text(TG('提示：词形像不等于同源 —— 要看它们能不能追到同一个古词根'))
        // ★ 2026-11-09：矮屏不渲染说明行（A1 可删，判据 1853/1867）
        .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

}
