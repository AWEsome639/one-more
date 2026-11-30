/**
 * 类别流畅 —— 限时列举同类词：打字回车提交，重复与词库外的都不算分
 * 胜负：4 个类别共列出 ≥8 个有效词 ⇒ 通关｜进度：类别 / 已列 / 剩余秒数
 */
import { FontSize, Space, Radius, Palette, Theme, Shadow, Cell, Accent } from '../core/Design';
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
import { Digits, Sec, I18n } from '../core/I18n';
import { Tv } from '../core/Tv';
import { AppClock } from '../core/AppClock';

const CAT_N: number = 4; const PASS: number = 8;
const LIMIT_S: number = 25; const TICK_MS: number = 1000;

interface Cat { name: string; words: string[] }

/**
 * ★ 2026-11-26（内容本地化）：中文词表 + 英文词表分开，非中文统一走英文。
 *   为什么不用 TG() 包每个词：这些是**题目内容**（要能被英文玩家拼写），
 *   不是界面文案；且 TG 走字典只保证 10 种语言的译文，英文拼写需要的是单词本身。
 *   中文路径仍是 call-time 求值，切换语言即时生效。
 */
function catsZh(): Cat[] {
  return [
    { name: TG('水果'), words: [TG('苹果'), TG('香蕉'), TG('橙子'), TG('葡萄'), TG('西瓜'), TG('草莓'), TG('梨'), TG('桃子'),
      TG('芒果'), TG('菠萝'), TG('柚子'), TG('蓝莓'), TG('樱桃'), TG('柠檬'), TG('石榴'), TG('火龙果')] },
    { name: TG('动物'), words: [TG('老虎'), TG('大象'), TG('熊猫'), TG('猴子'), TG('兔子'), TG('狮子'), TG('长颈鹿'), TG('斑马'),
      TG('企鹅'), TG('鲸鱼'), TG('海豚'), TG('狐狸'), TG('骆驼'), TG('松鼠'), TG('乌龟'), TG('孔雀')] },
    { name: TG('颜色'), words: [TG('红色'), TG('蓝色'), TG('绿色'), TG('黄色'), TG('紫色'), TG('橙色'), TG('黑色'), TG('白色'),
      TG('灰色'), TG('粉色'), TG('棕色'), TG('青色'), TG('金色'), TG('银色'), TG('米色'), TG('靛蓝')] },
    { name: TG('交通工具'), words: [TG('汽车'), TG('火车'), TG('飞机'), TG('轮船'), TG('自行车'), TG('地铁'), TG('公交车'), TG('摩托车'),
      TG('直升机'), TG('热气球'), TG('卡车'), TG('帆船'), TG('潜艇'), TG('电车'), TG('三轮车'), TG('滑板')] }
  ];
}

const CATS_EN: Cat[] = [
  { name: 'Fruit', words: ['apple', 'banana', 'orange', 'grape', 'watermelon', 'strawberry', 'pear', 'peach',
    'mango', 'pineapple', 'pomelo', 'blueberry', 'cherry', 'lemon', 'pomegranate', 'dragon fruit'] },
  { name: 'Animal', words: ['tiger', 'elephant', 'panda', 'monkey', 'rabbit', 'lion', 'giraffe', 'zebra',
    'penguin', 'whale', 'dolphin', 'fox', 'camel', 'squirrel', 'tortoise', 'peacock'] },
  { name: 'Colour', words: ['red', 'blue', 'green', 'yellow', 'purple', 'orange', 'black', 'white',
    'grey', 'pink', 'brown', 'cyan', 'gold', 'silver', 'beige', 'indigo'] },
  { name: 'Vehicle', words: ['car', 'train', 'plane', 'ship', 'bicycle', 'subway', 'bus', 'motorbike',
    'helicopter', 'hot-air balloon', 'truck', 'sailboat', 'submarine', 'tram', 'tricycle', 'skateboard'] }
];

function isZhUi(): boolean {
  const l: string = I18n.current();
  return l === 'zh' || l === 'zh-Hant';
}

function cats(): Cat[] {
  return isZhUi() ? catsZh() : CATS_EN;
}

@Component
export struct GCategoryFluency {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（time）：LIMIT_S 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.timeNow(LIMIT_S);
  onFinish: (r: GameResult) => void = () => {};

  @State catIdx: number = 0; @State input: string = ''; @State used: string[] = [];
  @State total: number = 0; @State score: number = 0; @State leftS: number = this.diffTotal;
  @State msg: string = ''; @State over: boolean = false; @State won: boolean = false;
  @State private k: number = 1;
  private startAt: number = 0; private timer: number = -1; private done: boolean = false;
  private lastCatAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GCategoryFluency')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.timeNow(LIMIT_S);
     this.reset(); }
  aboutToDisappear(): void { this.stop(); }
  private stop(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
  }
  /** ★ 2026-10-14 动画补齐：进度/得分脉冲（本款原来一处 .animation() 都没有） */
  private bumpK(): void {
    this.k = 1.16;
    animateTo({ duration: 180, curve: Curve.EaseOut }, () => { this.k = 1; });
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
    if (this.over) {
      return true;
    }
    this.aiWord(0);
    return !this.over;
  }

  /** 提示：本类还没列过的一个词 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const ws: string[] = this.cat().words;
    for (let i = 0; i < ws.length; i++) {
      if (this.used.indexOf(ws[i]) < 0) {
        return Hint.make([i], TG2('「{0}」是这一类里的词', ws[i]),
          TG2('"{0}" belongs to this category', ws[i]), t0);
      }
    }
    return Hint.none('none');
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

  private reset(): void {
    this.stop();
    this.catIdx = 0; this.input = ''; this.used = []; this.total = 0; this.score = 0;
    this.leftS = this.diffTotal; this.over = false; this.won = false; this.done = false;
    this.msg = TG2('第一类：{0} —— 越快越多越好', cats()[0].name);
    this.startAt = Date.now();
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      this.tick();
    }, TICK_MS);
  }
  private cat(): Cat { return cats()[this.catIdx < CAT_N ? this.catIdx : CAT_N - 1]; }
  private tick(): void {
    if (this.over) { return; }
    this.leftS = this.leftS - 1;
    if (this.leftS <= 0) { this.nextCat(); }
  }
  private submit(): void {
    if (this.over) { return; }
    const raw: string = this.input.trim();
    this.input = '';
    if (raw.length === 0) { return; }
    // ★ 英文词表全是小写；用户打 "Apple" 也必须算对
    const w: string = isZhUi() ? raw : raw.toLowerCase();
    if (this.used.indexOf(w) >= 0) { this.msg = TG2('🔁 「{0}」已经列过啦', w); return; }
    if (this.cat().words.indexOf(w) < 0) { this.msg = TG2('🤔 词库里没有「{0}」，换一个', w); return; }
    this.used = this.used.concat([w]);
    this.total = this.total + 1; this.score = this.score + 60;
    this.bumpK();
    this.msg = TG2("✅ {0} —— 本类已列 {1} 个", w, this.used.length);
  }
  private nextCat(): void {
    if (Date.now() - this.lastCatAt < 500) { return; }
    this.lastCatAt = Date.now();
    this.catIdx = this.catIdx + 1; this.used = [];
    if (this.catIdx >= CAT_N) { this.end(); return; }
    this.leftS = this.diffTotal; this.msg = TG2('下一类：{0}', this.cat().name);
  }
  private end(): void {
    this.stop();
    this.over = true; this.won = this.total >= PASS;
    this.msg = TG2("{0}共列出 {1} 个有效词", (this.won ? TG('🎉 通关：') : TG('💤 结束：')), this.total);
    this.finish(this.won);
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true;
    const r: GameResult = { gameId: 'category_fluency', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.total };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  /** AI 用：把本类还没列过的一个词填进输入框并提交 */
  private aiWord(_d: number): void {
    const ws: string[] = this.cat().words;
    for (let i = 0; i < ws.length; i++) {
      if (this.used.indexOf(ws[i]) < 0) {
        this.input = ws[i];
        this.submit();
        return;
      }
    }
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
        Column({ space: Space.xs }) {
        Text((TG('类别'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((Math.min(this.catIdx + 1, CAT_N) + '/' + CAT_N)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.lime))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('已列'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.total), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.emerald))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('得分'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).textOverflow({ overflow: TextOverflow.Ellipsis }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.score), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.amber))
        .scale({ x: this.k, y: this.k })
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('剩余'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.leftS + Sec())).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor((Palette.rose))
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Column({ space: Space.xs }) {
        Text(this.over ? TG('本轮结束') : this.cat().name).fontSize(FontSize.xxl).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink)
        Text(TG('严格属于这一类的词，打出来按回车')).fontSize(FontSize.xs).fontColor(this.theme.inkFaint).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      }.width('100%').padding(Space.md).backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
      Row({ space: Space.sm }) {
        TextInput({ text: this.input, placeholder: TG2('输入「{0}」类的一个词', this.cat().name)})
          .placeholderFont({ size: FontSize.sm }).placeholderColor(this.theme.inkFaint)
          .fontSize(FontSize.md).fontColor(this.theme.ink)
          .backgroundColor(this.theme.surface).borderRadius(Radius.md)
          .layoutWeight(1).height(Cell.of(40)).padding({ left: Space.sm, right: Space.sm })
          .onChange((v: string) => { this.input = v; })
          .onSubmit(() => { this.submit(); })
        Button(TG('提交'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.lime)).backgroundColor(Palette.lime)
          .borderRadius(Radius.md).width(84).height(Bp.isShort() ? Cell.of(40) : Cell.tap(40))
          .enabled(!this.over).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L323'; })
          .onBlur(() => { if (this.tvFocus === 'L323') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L323')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.submit(); }); }).onClick(() => { Haptics.tap(); this.submit(); })
      }.width('100%')
      Text(this.used.length > 0 ? this.used.join(' · ') : TG('（还没列出来）'))
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%')
        .maxLines(3).textOverflow({ overflow: TextOverflow.Ellipsis })
      Text(this.msg).fontSize(FontSize.md).fontWeight(FontWeight.Bold).width('100%').textAlign(TextAlign.Center)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
      Row({ space: Space.sm }) {
        Button(TG('换下一类'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(this.theme.ink).backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).enabled(!this.over)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L335'; })
          .onBlur(() => { if (this.tvFocus === 'L335') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L335'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.nextCat(); }); })
          .onClick(() => { Haptics.tap(); this.nextCat(); })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md).fontColor(Palette.primaryInk).backgroundColor(Palette.primary)
          .borderRadius(Radius.md).layoutWeight(1).height(Bp.isShort() ? Cell.of(40) : Cell.tap(40)).focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L340'; })
          .onBlur(() => { if (this.tvFocus === 'L340') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L340')).onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); }).onClick(() => { Haptics.tap(); this.reset(); })
      }.width('100%')
      Text(TG2('提示：每类 {0} 秒，共列 {1} 个有效词即通关（词库有限，常见词优先）',Digits(String(this.diffTotal), this.langCode), PASS))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }

}
