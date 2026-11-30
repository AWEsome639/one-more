/**
 * 人名配对 —— 先记 6 张脸的名字，再逐一配对
 * 胜负：6 题答对 ≥ 5 ⇒ 通关；进度：记脸倒计时 / 题号 / 答对数
 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Accent } from '../core/Design';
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
import { AppClock } from '../core/AppClock';
import { Tv } from '../core/Tv';

interface FaceItem { icon: string; name: string; }
interface NameChoice { label: string; ok: boolean; }

const POOL: FaceItem[] = [
  { icon: '🧑‍🚀', name: TG('阿航') }, { icon: '👩‍🍳', name: TG('苏眉') }, { icon: '🧑‍🎨', name: TG('林拓') },
  { icon: '👨‍🔬', name: TG('周原') }, { icon: '🧝', name: TG('白芨') }, { icon: '🧛', name: TG('黎夜') },
  { icon: '👩‍🌾', name: TG('陶然') }, { icon: '🧑‍✈️', name: TG('陈风') }, { icon: '🤠', name: TG('韦岚') },
  { icon: '🧜', name: TG('海玥') }, { icon: '👨‍🚒', name: TG('石敢') }, { icon: '👩‍⚕️', name: TG('温言') }
];
const ROUNDS: number = 6;
const SHOW_SEC: number = 5;
const NEED: number = 5;

@Component
export struct GFaceNameAssociation {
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
  @State private faces: FaceItem[] = [];
  /** ★ 2026-11-08 代打的记忆：记忆阶段看过的脸+名字 */
  private aiFaces: FaceItem[] = [];

  /** ★ 2026-11-08 从自己的记忆里查这张脸的名字 */
  private aiNameOf(icon: string): string {
    for (let i = 0; i < this.aiFaces.length; i++) {
      if (this.aiFaces[i].icon === icon) {
        return this.aiFaces[i].name;
      }
    }
    return '';
  }

  @State private opts: NameChoice[] = [];
  @State private phase: number = 0;      // 0 记脸 1 作答 2 结束
  @State private askNo: number = 1;
  @State private rightN: number = 0;
  @State private pick: number = -1;
  // ★ 难度作用到玩法：本局时限 = 基础 × 难度倍率（简单 1.5× / 普通 1× / 困难 0.7×）
  // ★ 2026-11-28（第六批·中）：timeNow 有 10 秒下限，timeNow(5) 三档都变成 10 ⇒ 改成直接按 timeScale 算（15/10/7）。
  /** ★ 2026-11-29（回归审查）：GameDiff.time 有 10 秒地板，timeNow(10) 困难档仍是 10；
   *  直接用 timeScale 算并保底 7 秒 ⇒ 15 / 10 / 7。 */
  private total: number = Math.max(7, Math.round((SHOW_SEC * 2) * GameDiff.timeScale('face_name_association')));
  @State private secLeft: number = 0;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private won: boolean = false;

  private startAt: number = 0;
  private timer: number = -1;
  private nextTo: number = -1;
  private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.startAt = Date.now(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GFaceNameAssociation')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.total = Math.max(7, Math.round((SHOW_SEC * 2) * GameDiff.timeScale('face_name_association')));   // 难度可能刚变过，必须重算
     this.reset(); }
  aboutToDisappear(): void { this.clearAll(); }

  private clearAll(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    if (this.nextTo >= 0) { clearTimeout(this.nextTo); this.nextTo = -1; }
  }

  private reset(): void {
    this.clearAll();
    const bag: FaceItem[] = [];
    while (bag.length < ROUNDS) {
      const cand: FaceItem = POOL[Math.floor(Math.random() * POOL.length)];
      let dup: boolean = false;
      for (let i = 0; i < bag.length; i++) { if (bag[i].name === cand.name) { dup = true; } }
      if (!dup) { bag.push(cand); }
    }
    this.faces = bag;                      // 顺序本身随机，直接当出题顺序
    this.phase = 0; this.askNo = 1; this.rightN = 0; this.pick = -1; this.secLeft = this.total;
    this.over = false; this.won = false; this.done = false;
    this.msg = TG('记住每张脸对应的人名');
    this.startAt = Date.now();
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      if (this.phase !== 0) { return; }
      this.secLeft = this.secLeft - 1;
      if (this.secLeft <= 0) { this.startQuiz(); }
    }, 1000);
  }

  private startQuiz(): void {
    // ★ 2026-11-08（ai-fixer-a）代打「记住」刚看过的脸+名字
    this.aiFaces = this.faces.slice();
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
    this.phase = 1;
    this.msg = TG('从下面选一个名字');
    this.loadQuestion();
  }

  private loadQuestion(): void {
    const target: FaceItem = this.faces[this.askNo - 1];
    const pool: NameChoice[] = [{ label: target.name, ok: true }];
    while (pool.length < 4) {
      const cand: FaceItem = POOL[Math.floor(Math.random() * POOL.length)];
      if (cand.name === target.name) { continue; }
      let dup: boolean = false;
      for (let i = 0; i < pool.length; i++) { if (pool[i].label === cand.name) { dup = true; } }
      if (!dup) { pool.push({ label: cand.name, ok: false }); }
    }
    const mixed: NameChoice[] = [];
    while (pool.length > 0) { mixed.push(pool.splice(Math.floor(Math.random() * pool.length), 1)[0]); }
    this.opts = mixed;
    this.pick = -1;
  }

  /** 提示：哪个选项是对的（代打就是找 opts[i].ok） */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    for (let i = 0; i < this.opts.length; i++) {
      if (this.opts[i].ok) {
        return Hint.make([i],
          TG2('选「{0}」', this.opts[i].label),
          TG2('Pick "{0}"', this.opts[i].label), t0);
      }
    }
    // ★ 找不到 ok ⇒ 不是"算不出"，是"还没出题"：明确告诉玩家等一等
    return Hint.make([],
      TG('还没出题，等一下再点'),
      TG('Not dealt yet — try again in a moment'), t0);
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 选项对象自带对错：opts[i].ok ｜ 守卫取自它自己的第一道 if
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
    if (this.phase !== 1 || this.pick >= 0) {
      return true;
    }
    // ★ 2026-11-08（ai-fixer-a）**不再读 opts[i].ok（答案标记）**：
    //   记忆阶段把「脸→名字」抄进 aiFaces，作答时拿屏幕上的那张脸去自己记忆里查名字，
    //   再在选项里找同名的那一条。
    const hint: string = this.aiNameOf(this.faces[this.askNo - 1].icon);
    if (hint.length === 0) {
      return false;
    }
    for (let i = 0; i < this.opts.length; i++) {
      if (this.opts[i].label === hint) {
        this.answer(i);
        return true;
      }
    }
    return false;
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

  private answer(i: number): void {
    if (this.phase !== 1 || this.pick >= 0) { return; }
    this.pick = i;
    if (this.opts[i].ok) { this.rightN = this.rightN + 1; this.msg = TG('✅ 配对成功'); }
    else { this.msg = TG2('❌ 他叫 {0}', this.faces[this.askNo - 1].name); }
    this.nextTo = setTimeout(() => {
      this.nextTo = -1;
      if (this.askNo >= ROUNDS) { this.judge(); return; }
      this.askNo = this.askNo + 1;
      this.msg = TG('从下面选一个名字');
      this.loadQuestion();
    }, 760);
  }

  private judge(): void {
    this.phase = 2; this.over = true; this.won = this.rightN >= NEED;
    this.msg = TG2(this.won ? '🎉 通关！答对 {0}/{1}' : '💤 结束，答对 {0}/{1}',Digits(String(this.rightN), this.langCode),Digits(String(ROUNDS), this.langCode));
    if (!this.done) {
      this.done = true;
      const r: GameResult = {
        gameId: 'face_name_association', solved: this.won, score: this.rightN * 100,
        durationMs: Date.now() - this.startAt, levelReached: this.rightN
      };
      LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
      this.onFinish(r);
    }
  }

  build() {
    Column({ space: Space.xxs }) {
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
        Text((TG('阶段'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((this.phase === 0 ? TG('记脸') : (this.over ? TG('结束') : TG('作答')))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).maxLines(1).minFontSize(10).maxFontSize(FontSize.lg).textOverflow({ overflow: TextOverflow.Ellipsis })
        }.layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('题号'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text((String(this.over ? ROUNDS : this.askNo) + '/' + String(ROUNDS))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: Space.xs }) {
        Text((TG('答对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text(Digits(String(this.rightN), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')

      if (this.phase === 0) {
        Column({ space: Space.sm }) {
          Text(TG2('⏳ {0} 秒后开始提问',Digits(String(this.secLeft), this.langCode)))
            .fontSize(FontSize.sm).fontColor(Accent.textOn(this.theme.isDark, Palette.amber)).width('100%').textAlign(TextAlign.Center)
          ForEach([0, 1], (row: number) => {
            Row({ space: Space.sm }) {
              ForEach([0, 1, 2], (col: number) => {
                Column({ space: Space.xs }) {
                  Text(this.faces[row * 3 + col].icon).fontSize(FontSize.xxl)
                  Text(this.faces[row * 3 + col].name).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
                }.layoutWeight(1).padding(Space.sm)
                .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
              }, (col: number) => 'c' + col + this.faces[row * 3 + col].name)
            }.width('100%')
          }, (row: number) => 'r' + row)
        }.width('100%').padding(Space.md)
        .backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
      } else if (this.phase === 1) {
        Column({ space: Space.xs }) {
          Text(this.faces[this.askNo - 1].icon).fontSize(FontSize.hero)
          Text(TG('这张脸叫什么？')).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        }.width('100%').padding(Space.lg)
        .backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
        Column({ space: Space.sm }) { Text(this.opts[(0)].label)
        .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (0) ? Accent.inkOn(this.pick === (0) ? (this.opts[(0)].ok ? Palette.emerald : Palette.rose) : this.theme.surfaceAlt) : this.theme.ink)
        .textAlign(TextAlign.Center).width('100%').height(Space.xxxl)
        .backgroundColor(this.pick === (0) ? (this.opts[(0)].ok ? Palette.emerald : Palette.rose) : this.theme.surfaceAlt)
        .borderRadius(Radius.md).shadow(Shadow.card)
        .scale({ x: this.pick === (0) ? Motion.pressScale : 1, y: this.pick === (0) ? Motion.pressScale : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L370'; })
        .onBlur(() => { if (this.tvFocus === 'L370') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L370'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((0)); }); })
        .onClick(() => { Haptics.tick(); this.answer((0)); }); Text(this.opts[(1)].label)
        .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (1) ? Accent.inkOn(this.pick === (1) ? (this.opts[(1)].ok ? Palette.emerald : Palette.rose) : this.theme.surfaceAlt) : this.theme.ink)
        .textAlign(TextAlign.Center).width('100%').height(Space.xxxl)
        .backgroundColor(this.pick === (1) ? (this.opts[(1)].ok ? Palette.emerald : Palette.rose) : this.theme.surfaceAlt)
        .borderRadius(Radius.md).shadow(Shadow.card)
        .scale({ x: this.pick === (1) ? Motion.pressScale : 1, y: this.pick === (1) ? Motion.pressScale : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L381'; })
        .onBlur(() => { if (this.tvFocus === 'L381') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L381'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((1)); }); })
        .onClick(() => { Haptics.tick(); this.answer((1)); }); Text(this.opts[(2)].label)
        .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (2) ? Accent.inkOn(this.pick === (2) ? (this.opts[(2)].ok ? Palette.emerald : Palette.rose) : this.theme.surfaceAlt) : this.theme.ink)
        .textAlign(TextAlign.Center).width('100%').height(Space.xxxl)
        .backgroundColor(this.pick === (2) ? (this.opts[(2)].ok ? Palette.emerald : Palette.rose) : this.theme.surfaceAlt)
        .borderRadius(Radius.md).shadow(Shadow.card)
        .scale({ x: this.pick === (2) ? Motion.pressScale : 1, y: this.pick === (2) ? Motion.pressScale : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L392'; })
        .onBlur(() => { if (this.tvFocus === 'L392') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L392'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((2)); }); })
        .onClick(() => { Haptics.tick(); this.answer((2)); }); Text(this.opts[(3)].label)
        .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(this.pick === (3) ? Accent.inkOn(this.pick === (3) ? (this.opts[(3)].ok ? Palette.emerald : Palette.rose) : this.theme.surfaceAlt) : this.theme.ink)
        .textAlign(TextAlign.Center).width('100%').height(Space.xxxl)
        .backgroundColor(this.pick === (3) ? (this.opts[(3)].ok ? Palette.emerald : Palette.rose) : this.theme.surfaceAlt)
        .borderRadius(Radius.md).shadow(Shadow.card)
        .scale({ x: this.pick === (3) ? Motion.pressScale : 1, y: this.pick === (3) ? Motion.pressScale : 1 })
        .animation({ duration: Motion.fast, curve: Motion.snap() })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L403'; })
        .onBlur(() => { if (this.tvFocus === 'L403') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L403'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.answer((3)); }); })
        .onClick(() => { Haptics.tick(); this.answer((3)); }) }.width('100%')
      } else {
        Column({ space: Space.xs }) {
          Text(this.won ? '🎉' : '💤').fontSize(FontSize.hero)
          Text(this.msg).fontSize(FontSize.md).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        }.width('100%').padding(Space.lg)
        .backgroundColor(this.theme.surface).borderRadius(Radius.lg).shadow(Shadow.card)
      }

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
        .width('100%').textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })


      Button(this.over ? TG('再来一局') : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.over && !this.won ? Palette.rose : Palette.emerald))
        .backgroundColor(this.over && !this.won ? Palette.rose : Palette.emerald)
        .borderRadius(Radius.md).width('100%').height(Space.xxxl)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L424'; })
        .onBlur(() => { if (this.tvFocus === 'L424') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L424'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => { Haptics.tap(); this.reset(); })

      Text(TG2('判定：6 题答对 ≥ {0} 即通关。人名皆为虚构。',Digits(String(NEED), this.langCode)))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).width('100%').textAlign(TextAlign.Center)
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }




}
