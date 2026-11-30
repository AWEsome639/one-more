/** 单位换算 —— 各种单位转换
 *  玩法：给一个带单位的数值，从 4 个选项里选出换算后的正确结果
 *  胜负：10 题答对 ≥8 ⇒ 通关；否则失败 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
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
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';
const ROUNDS: number = 10; const PASS: number = 8; const NEXT_MS: number = 800;
const VALS: number[] = [1, 2, 3, 4, 5, 8, 10, 12, 20, 25, 30, 50, 60, 100, 120, 250, 500, 1000];
interface Unit { n: string; f: number }
interface Scale { g: string; us: Unit[] }
const SCALES: Scale[] = [
  { g: TG('长度'), us: [{ n: 'mm', f: 0.001 }, { n: 'cm', f: 0.01 }, { n: 'm', f: 1 }, { n: 'km', f: 1000 }] },
  { g: TG('质量'), us: [{ n: 'g', f: 1 }, { n: 'kg', f: 1000 }, { n: 't', f: 1000000 }] },
  { g: TG('时间'), us: [{ n: 's', f: 1 }, { n: 'min', f: 60 }, { n: 'h', f: 3600 }] },  // ★ 2026-11-26：时间单位用符号 —— 字典里 '分' 的英文是 ' pts'，会让分钟显示成 pts
  { g: TG('容量'), us: [{ n: 'mL', f: 1 }, { n: 'L', f: 1000 }] },
  { g: TG('数据'), us: [{ n: 'KB', f: 1 }, { n: 'MB', f: 1024 }] }
];
/** 最多 4 位小数，去掉末尾多余的 0 */
function fmt(v: number): string {
  const r: number = Math.round(v * 10000) / 10000; const i: number = Math.floor(r);
  if (Math.abs(r - i) < 0.0000001) { return String(i); }
  let s: string = r.toFixed(4);
  while (s.length > 0 && s.charAt(s.length - 1) === '0') { s = s.substring(0, s.length - 1); }
  if (s.length > 0 && s.charAt(s.length - 1) === '.') { s = s.substring(0, s.length - 1); }
  return s;
}
function perm(n: number): number[] {
  const out: number[] = [];
  for (let i = 0; i < n; i++) { out.push(i); }
  for (let i = n - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1)); const t: number = out[i]; out[i] = out[j]; out[j] = t;
  }
  return out;
}
@Component
export struct GUnitConverterPro {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light(); @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：原 ROUNDS=10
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
  @State private diffTotal: number = GameDiff.sizeNow(10);
  onFinish: (r: GameResult) => void = () => {};
  @State private q: string = ''; @State private group: string = ''; @State private opts: string[] = [];
  @State private ansIdx: number = 0; @State private round: number = 1; @State private right: number = 0;
  @State private score: number = 0; @State private pick: number = -1; @State private answered: boolean = false;
  /** ★ 2026-10-15 得分跳动 */
  @State private scorePulse: number = 1;
  @State private msg: string = ''; @State private over: boolean = false; @State private won: boolean = false;
  private startAt: number = 0; private nextTo: number = -1; private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GUnitConverterPro')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(10);
     this.reset(); }
  aboutToDisappear(): void { if (this.nextTo >= 0) { clearTimeout(this.nextTo); this.nextTo = -1; } }
  private reset(): void {
    if (this.nextTo >= 0) { clearTimeout(this.nextTo); this.nextTo = -1; }
    this.startAt = Date.now(); this.done = false; this.round = 1; this.right = 0; this.score = 0; this.over = false;
    this.won = false; this.ask(); this.msg = TG('选出换算后的正确结果');
  }
  private ask(): void {
    let ready: boolean = false; let tries: number = 0; let qTxt: string = ''; let grp: string = '';
    let texts: string[] = []; let pos: number = 0;
    while (!ready && tries < 60) {
      tries++; const sc: Scale = SCALES[Math.floor(Math.random() * SCALES.length)];
      const i: number = Math.floor(Math.random() * sc.us.length);
      let j: number = Math.floor(Math.random() * sc.us.length);
      if (j === i) { j = (j + 1) % sc.us.length; }
      const uFrom: Unit = sc.us[i]; const uTo: Unit = sc.us[j];
      const v: number = VALS[Math.floor(Math.random() * VALS.length)]; const ans: number = v * uFrom.f / uTo.f;
      if (ans < 0.5 || ans > 200000) { continue; }
      const ansTxt: string = fmt(ans);
      const raw: string[] = [fmt(ans * 10), fmt(ans / 10), fmt(ans * 100), fmt(ans / 100), fmt(ans * 1000)];
      const pool: string[] = [ansTxt];
      for (let k = 0; k < raw.length && pool.length < 4; k++) {
        if (raw[k] !== ansTxt && pool.indexOf(raw[k]) < 0) { pool.push(raw[k]); }
      }
      if (pool.length < 4) { continue; }
      const order: number[] = perm(4); let spot: number = 0; const list: string[] = [];
      for (let k = 0; k < 4; k++) {
        const s: string = pool[order[k]];
        if (s === ansTxt) { spot = k; }
        list.push(s);
      }
      qTxt = String(v) + ' ' + uFrom.n + ' = ? ' + uTo.n; grp = sc.g; texts = list; pos = spot; ready = true;
    }
    if (!ready) { qTxt = '1 m = ? cm'; grp = TG('长度'); texts = ['100', '10', '1000', '0.1']; pos = 0; }
    this.q = qTxt; this.group = grp; this.opts = texts; this.ansIdx = pos; this.pick = -1; this.answered = false;
  }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 判定式直取：单位换算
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
    if (this.answered || this.over) {
      return true;
    }
    // ★ 2026-11-09（ai-fixer-a）**不再读 ansIdx（答案下标）**：
    //   屏幕上是「12 km = ? m」⇒ 从单位表里取两个换算系数，自己算 v×fFrom/fTo，
    //   再和选项里的数字比（用同一个 fmt 格式化）。
    const want: string = this.aiConvert();
    if (want.length === 0) {
      return false;
    }
    for (let i = 0; i < this.opts.length; i++) {
      if (this.opts[i] === want) {
        this.submit(i);
        return !this.over;
      }
    }
    return false;
    return !this.over;
  }

  /** 提示：直接报正确选项 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    return Hint.make([this.ansIdx],
      TG2('答案是第 {0} 个', String(this.ansIdx + 1)),
      TG2('The answer is option {0}', String(this.ansIdx + 1)), t0);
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

  /** ★ 2026-11-09 按单位表自己换算（不读 ansIdx） */
  private aiConvert(): string {
    const parts: string[] = this.q.split(' ');
    if (parts.length < 5) {
      return '';
    }
    const v: number = Number(parts[0]);
    const from: string = parts[1];
    const to: string = parts[4];
    if (v !== v) {
      return '';
    }
    let ff: number = -1;
    let ft: number = -1;
    for (let i = 0; i < SCALES.length; i++) {
      const us: Unit[] = SCALES[i].us;
      for (let k = 0; k < us.length; k++) {
        if (us[k].n === from) {
          ff = us[k].f;
        }
        if (us[k].n === to) {
          ft = us[k].f;
        }
      }
    }
    if (ff <= 0 || ft <= 0) {
      return '';
    }
    return fmt(v * ff / ft);
  }

  private submit(k: number): void {
    if (this.answered || this.over) { return; }
    this.answered = true; this.pick = k;
    if (k === this.ansIdx) {
      this.right = this.right + 1; this.score = this.score + 130; this.msg = '✅ ' + this.q.replace('?', this.opts[k]); this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
    } else {
      this.score = Math.max(0, this.score - 25); this.msg = TG('❌ 应该是 ') + this.q.replace('?', this.opts[this.ansIdx]); this.scorePulse = 1.3; setTimeout(() => { this.scorePulse = 1; }, 140);
    }
    if (this.nextTo >= 0) { clearTimeout(this.nextTo); }
    this.nextTo = setTimeout(() => {
      this.nextTo = -1; this.next();
    }, NEXT_MS);
  }
  private next(): void {
    if (this.over) { return; }
    if (this.round >= this.diffTotal) {
      // ★ 2026-11-27（全库扫描）：简单档 7 题 < PASS 8 ⇒ 必败；按题数比例缩放。
    this.over = true; this.won = this.right >= Math.max(1, Math.round(PASS * this.diffTotal / 10));
      this.msg = this.won
        ? TG2('🎉 答对 {0}/{1}，通关！', String(this.right), String(this.diffTotal))
        : TG2('😵 只答对 {0}/{1}，差 {2} 题', String(this.right), String(this.diffTotal), String(Math.max(1, Math.round(PASS * this.diffTotal / 10)) - this.right));
      this.finish(this.won); return;
    }
    this.round = this.round + 1; this.ask(); this.msg = TG('选出换算后的正确结果');
  }
  private finish(solved: boolean): void { if (this.done) { return; } this.done = true;
    const r: GameResult = { gameId: 'unit_converter_pro', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.right };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r); }

  build() {
    Column({ space: Space.xs }) {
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
        Text((String(this.round) + '/' + String(this.diffTotal))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.right) + '/' + String(Math.max(1, Math.round(PASS * this.diffTotal / ROUNDS))))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg)
        // ★ 得分跳动
        .scale({ x: this.scorePulse, y: this.scorePulse })
        .animation({ duration: Motion.fast, curve: Motion.spring() }).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md)
        .shadow(Shadow.card)
      }.width('100%')
      Column({ space: Space.sm }) {
        Text('📏 ' + this.group).fontSize(FontSize.sm).fontColor(Accent.textOn(this.theme.isDark, Palette.primaryDeep))
        Text(this.q).fontSize(FontSize.xxxl).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        Text(TG('1 个『大单位』= 若干『小单位』；大换小乘，小换大除')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
      }.width('100%').padding(Space.lg).backgroundColor(this.theme.surface).borderRadius(Radius.lg)
      .shadow(Shadow.card).animation({ duration: Motion.fast, curve: Motion.snap() })
      Text(this.msg).fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).width('100%').maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.sm }) {
        Button(this.opts.length > (0) ? this.opts[(0)] : '—')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (0) ? '#FFFFFF' : this.theme.ink).backgroundColor(this.pick === (0)
        ? ((0) === this.ansIdx ? Palette.emerald : Palette.rose)
        : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(54)).animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => {
        Haptics.tap();
        this.submit((0));
        })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L329'; })
        .onBlur(() => { if (this.tvFocus === 'L329') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L329'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.submit((0)); }); })
        Button(this.opts.length > (1) ? this.opts[(1)] : '—')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (1) ? '#FFFFFF' : this.theme.ink).backgroundColor(this.pick === (1)
        ? ((1) === this.ansIdx ? Palette.emerald : Palette.rose)
        : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(54)).animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => {
        Haptics.tap();
        this.submit((1));
        })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L342'; })
        .onBlur(() => { if (this.tvFocus === 'L342') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L342'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.submit((1)); }); })
      }.width('100%')
      Row({ space: Space.sm }) {
        Button(this.opts.length > (2) ? this.opts[(2)] : '—')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (2) ? '#FFFFFF' : this.theme.ink).backgroundColor(this.pick === (2)
        ? ((2) === this.ansIdx ? Palette.emerald : Palette.rose)
        : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(54)).animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => {
        Haptics.tap();
        this.submit((2));
        })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L357'; })
        .onBlur(() => { if (this.tvFocus === 'L357') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L357'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.submit((2)); }); })
        Button(this.opts.length > (3) ? this.opts[(3)] : '—')
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (3) ? '#FFFFFF' : this.theme.ink).backgroundColor(this.pick === (3)
        ? ((3) === this.ansIdx ? Palette.emerald : Palette.rose)
        : this.theme.surfaceAlt)
        .borderRadius(Radius.md).layoutWeight(1).height(Cell.of(54)).animation({ duration: Motion.fast, curve: Motion.snap() })
        .onClick(() => {
        Haptics.tap();
        this.submit((3));
        })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L370'; })
        .onBlur(() => { if (this.tvFocus === 'L370') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L370'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.submit((3)); }); })
      }.width('100%')
      Button(this.over ? (this.won ? TG('已通关 🎉') : TG('再来一局')) : TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859）——`Visibility.None` 不占布局
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.primary))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.primary).borderRadius(Radius.md)
        .width('100%').height(Cell.of(46)).onClick(() => {
          Haptics.tap();
          this.reset();
        })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L381'; })
        .onBlur(() => { if (this.tvFocus === 'L381') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L381'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      Text(TG('提示：长度 10 进、数据 1024 进、时间 60 进')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%')
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }


}
