/**
 * 时间线记忆 —— 事件按顺序逐个登场，打乱后照原顺序点回来
 *
 * 胜负：3 轮答对 2 轮以上 ⇒ 通关（一轮 4 个事件全对才算对）
 * 进度：轮次 / 答对轮数 / 本轮已点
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
const ROUNDS: number = 3; const NEED: number = 2; const LEN: number = 4; const REVEAL: number = 900;
interface Ev {
  k: number;
  icon: string;
  label: string;
}
const POOL: Ev[] = [
  { k: 0, icon: '🌅', label: TG('起床') }, { k: 1, icon: '☕', label: TG('早餐') },
  { k: 2, icon: '🚌', label: TG('通勤') }, { k: 3, icon: '💻', label: TG('工作') },
  { k: 4, icon: '🍜', label: TG('午餐') }, { k: 5, icon: '📞', label: TG('开会') },
  { k: 6, icon: '🏃', label: TG('运动') }, { k: 7, icon: '🍽️', label: TG('晚餐') },
  { k: 8, icon: '📖', label: TG('阅读') }, { k: 9, icon: '🌙', label: TG('睡觉') }
];
@Component
export struct GEventTimelineMemory {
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
  @State private evs: Ev[] = [];        // 真实顺序
  /** ★ 2026-11-08 代打的记忆：登场顺序（边看边记） */
  private aiOrder: number[] = [];
  @State private cards: Ev[] = [];      // 打乱后的牌面
  @State private shown: number = 0;     // 已登场几个
  @State private picks: number[] = [];
  @State private phase: number = 0;     // 0 登场 1 作答
  @State private roundNo: number = 1;
  @State private right: number = 0;
  @State private totalHit: number = 0;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private won: boolean = false;
  private startAt: number = 0;
  private to1: number = -1;
  private done: boolean = false;
  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GEventTimelineMemory')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  aboutToDisappear(): void {
    if (this.to1 >= 0) { clearTimeout(this.to1); this.to1 = -1; }
  }
  private reset(): void {
    if (this.to1 >= 0) { clearTimeout(this.to1); this.to1 = -1; }
    this.roundNo = 1; this.right = 0; this.totalHit = 0; this.over = false; this.won = false;
    this.done = false; this.startAt = Date.now(); this.newRound();
  }
  private newRound(): void {
    const bag: Ev[] = POOL.slice(); const picked: Ev[] = [];
    while (picked.length < LEN) {
      picked.push(bag.splice(Math.floor(Math.random() * bag.length), 1)[0]);
    }
    this.evs = picked; this.cards = []; this.picks = []; this.shown = 0; this.phase = 0;
    this.aiOrder = [];   // ★ 新一轮：清空代打记忆
    this.msg = TG2("第 {0} 轮：记住登场顺序", String(this.roundNo)); this.reveal(0);
  }
  private reveal(k: number): void {
    if (k >= LEN) {
      this.msg = TG('记住顺序了？点「打乱作答」');
      return;
    }
    // ★ 2026-11-08（ai-fixer-a）代打「记住」第 k 个登场的事件
    if (this.aiOrder.length === k) {
      this.aiOrder = this.aiOrder.concat([this.evs[k].k]);
    }
    this.shown = k + 1; this.to1 = setTimeout(() => { this.to1 = -1; this.reveal(k + 1); }, REVEAL);
  }
  private shuffleIn(): void {
    if (this.phase !== 0 || this.over) { return; }
    const bag: Ev[] = this.evs.slice(); const mixed: Ev[] = [];
    while (bag.length > 0) {
      mixed.push(bag.splice(Math.floor(Math.random() * bag.length), 1)[0]);
    }
    this.cards = mixed; this.picks = []; this.phase = 1; this.msg = TG('按刚才的顺序依次点这 4 张牌');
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
    if (this.phase === 0) {
      if (this.to1 >= 0) {
        return true;             // 还在逐个登场，等它演完
      }
      this.shuffleIn();          // 演完了 ⇒ 替玩家按「打乱作答」
      return true;
    }
    if (this.phase !== 1) {
      return true;               // 2 = 结算中，等 1300ms 换下一轮
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 evs[].k（答案顺序）**：
    //   登场阶段一个个抄进 aiOrder（见 reveal），作答按自己记的顺序来。
    if (this.aiOrder.length === 0) {
      return false;
    }
    const want: number = this.aiOrder[this.picks.length];
    for (let i = 0; i < this.cards.length; i++) {
      if (this.cards[i].k === want) {
        this.tapCard(i);
        return !this.over;
      }
    }
    return false;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    if (this.phase === 0) {
      const seq: string[] = [];
      for (let i = 0; i < this.evs.length; i++) {
        seq.push(this.evs[i].icon + this.evs[i].label);
      }
      return Hint.make([],
        TG2('登场顺序：{0}', seq.join(' → ')),
        TG2('The order was: {0}', seq.join(' -> ')), t0);
    }
    if (this.phase !== 1) {
      return Hint.none('none');
    }
    const want: Ev = this.evs[this.picks.length];
    return Hint.make([],
      TG2('下一个点「{0}」', want.icon + want.label),
      TG2('Tap {0} next', want.icon + want.label), t0);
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

  private tapCard(i: number): void {
    if (this.over || this.phase !== 1 || this.picks.indexOf(i) >= 0) { return; }
    const next: number[] = this.picks.slice();
    next.push(i);
    this.picks = next;
    if (next.length < LEN) { return; }
    let hit: number = 0;
    for (let j = 0; j < LEN; j++) {
      if (this.cards[next[j]].k === this.evs[j].k) { hit = hit + 1; }
    }
    this.totalHit = this.totalHit + hit;
    if (hit === LEN) {
      this.right = this.right + 1; this.msg = TG('✅ 完全正确！');
    } else {
      this.msg = TG2('❌ 顺序对了 {0}/{1}：', String(hit), String(LEN))
        + this.evs[0].icon + this.evs[1].icon + this.evs[2].icon + this.evs[3].icon;
    }
    this.phase = 2; this.to1 = setTimeout(() => {
      this.to1 = -1;
      if (this.roundNo >= this.diffTotal) {
        this.finish();
        return;
      }
      this.roundNo = this.roundNo + 1; this.newRound();
    }, 1300);
  }
  private finish(): void {
    if (this.done) { return; }
    // ★ 第九批：简单 2 轮要 2 对（100%），按轮数缩放。
    this.done = true; this.over = true; this.won = this.right >= Math.max(1, Math.round(NEED * this.diffTotal / ROUNDS));
    this.msg = (this.won ? TG('🎉 通关！') : TG('💤 本局结束：'))
      + TG2('全对 {0}/{1} 轮', String(this.right), String(this.diffTotal));
    const r: GameResult = {
      gameId: 'event_timeline_memory', solved: this.won,
      score: this.totalHit * 60, durationMs: Date.now() - this.startAt,
      levelReached: this.right
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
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
        Text((TG('轮次'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.roundNo) + '/' + String(this.diffTotal))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('全对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.right), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('已点'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.picks.length) + '/' + String(LEN))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      if (this.phase === 0) {
        Column({ space: Space.xs }) {
          ForEach([0, 1, 2, 3], (i: number) => {
            Row({ space: Space.sm }) {
            Text(this.evs.length > (i) ? this.evs[(i)].icon : '·').fontSize(FontSize.xl)
            Text(this.evs.length > (i) ? this.evs[(i)].label : '').fontSize(FontSize.sm).fontColor(this.theme.inkSoft).layoutWeight(1)
            Text((i) < this.shown ? '✔' : '…').fontSize(FontSize.sm).fontColor((i) < this.shown ? Palette.success : this.theme.inkFaint)
            }.width('100%').padding(Space.sm).backgroundColor((i) < this.shown ? this.theme.surfaceAlt : this.theme.surface).borderRadius(Radius.md)
            .opacity((i) < this.shown ? 1 : 0.4).animation({ duration: Motion.fast, curve: Motion.snap() })
          }, (i: number) => 'ev' + i)
        }.width('100%')
      } else {
        Column({ space: Space.sm }) {
          ForEach([0, 1], (r: number) => {
            Row({ space: Space.sm }) {
              ForEach([0, 1], (c: number) => {
                Column({ space: 2 }) {
                Text(this.cards.length > (r * 2 + c) ? this.cards[(r * 2 + c)].icon : '·').fontSize(FontSize.xxl)
                Text(this.cards.length > (r * 2 + c) ? this.cards[(r * 2 + c)].label : '').fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
                Text(this.picks.indexOf((r * 2 + c)) >= 0 ? TG2('第 {0} 位', this.picks.indexOf((r * 2 + c)) + 1) : ' ')
                .fontSize(FontSize.xxs).fontColor(this.picks.indexOf((r * 2 + c)) >= 0 ? Palette.berry : this.theme.inkFaint)
                }.layoutWeight(1).padding(Space.sm).backgroundColor(this.picks.indexOf((r * 2 + c)) >= 0 ? '#22EC4899' : this.theme.surfaceAlt)
                .borderRadius(Radius.md).borderWidth(2).borderColor(this.picks.indexOf((r * 2 + c)) >= 0 ? Palette.berry : this.theme.line)
                .scale({ x: this.picks.indexOf((r * 2 + c)) >= 0 ? Motion.pressScale : 1, y: this.picks.indexOf((r * 2 + c)) >= 0 ? Motion.pressScale : 1 })
                .animation({ duration: Motion.fast, curve: Motion.snap() }).focusable(Tv.on())
                .onFocus(() => { this.tvFocus = 'L350'; })
                .onBlur(() => { if (this.tvFocus === 'L350') { this.tvFocus = ''; } })
                .outline(Tv.focusOutline(this.tvFocus === 'L350')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tapCard((r * 2 + c)); }); }).onClick(() => { Haptics.tick(); this.tapCard((r * 2 + c)); })
              }, (c: number) => 'cc' + c)
            }.width('100%')
          }, (r: number) => 'cr' + r)
        }.width('100%')
      }
      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      if (this.phase === 0) {
        Button(TG('打乱作答 ▶'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.berry)).backgroundColor(Palette.berry)
          .borderRadius(Radius.md).width('100%').height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).enabled(this.shown >= LEN)
          .opacity(this.shown >= LEN ? 1 : 0.5).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L361'; })
          .onBlur(() => { if (this.tvFocus === 'L361') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L361')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.shuffleIn(); }); }).onClick(() => { Haptics.tap(); this.shuffleIn(); })
      }
      Button(this.over ? TG('再来一局') : TG('重开'))
      // ★ 2026-11-09：矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(this.phase === 0 ? Accent.inkOn(this.phase === 0 ? Palette.primary : this.theme.surfaceAlt) : this.theme.ink)
        .backgroundColor(this.phase === 0 ? Palette.primary : this.theme.surfaceAlt)
        .borderRadius(Radius.md).width('100%').height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L366'; })
        .onBlur(() => { if (this.tvFocus === 'L366') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L366')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }



}
