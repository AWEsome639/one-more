/**
 * 立方体展开 📐 —— 六个面两两成对，展开图上只有同字母才能折到同一个棱边
 * 玩法：点格子选面（A/B/C 循环），把配对的字母放进正确的格；全部正确即通关
 * 胜负：6 关过 ≥4 关通关　进度：关号 / 过关数 / 错放次数
 */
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

const TOTAL: number = 6;
const PASS: number = 4;
const SLOTS: number = 6;
const PICK: string[] = ['A', 'B', 'C'];

/** 六个面在展开图上的位置：3 列 × 4 行，-1 = 不占格 */
const LAYOUT: number[] = [1, 2, 3, -1, 4, 5, -1, 6, -1, -1, -1, -1];
const LETTERS: string[] = ['A', 'B', 'C', 'A', 'B', 'C'];

function shuffleLetters(): string[] {
  const out: string[] = LETTERS.slice();
  for (let i = out.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: string = out[i]; out[i] = out[j]; out[j] = t;
  }
  return out;
}

@Component
export struct GCubeNetFold {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：TOTAL 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(TOTAL);
  onFinish: (r: GameResult) => void = () => {};

  @State private slots: string[] = [];       // 每格当前填的字母，'' = 空
  @State private answer: string[] = [];      // 正确答案
  @State private round: number = 0;
  @State private wins: number = 0;
  @State private wrong: number = 0;
  @State private note: string = '';
  @State private over: boolean = false;
  private startAt: number = 0;
  private locked: boolean = false;
  private timer: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GCubeNetFold')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(TOTAL);
     this.reset(); }

  private reset(): void {
    this.round = 0; this.wins = 0; this.wrong = 0; this.over = false;
    this.load(); this.startAt = Date.now();
  }

  private load(): void {
    const ans: string[] = shuffleLetters();
    this.answer = ans;
    this.slots = new Array<string>(SLOTS).fill('');
    this.note = TG(TG(TG('点格子循环选 A / B / C —— 只有折到同一棱边的两个面才成对')));
    this.locked = false;
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // 答案就在 this.answer（每格该是 A/B/C）；tap 是循环换字母 ⇒ 一格一格换过去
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
    if (this.locked) {
      return true;              // 过关过渡里，等下一关加载
    }
    for (let i = 0; i < SLOTS; i++) {
      if (this.slots[i] !== this.answer[i]) {
        // ★ 判据 1715：AI **直接填对**，不再走 tap() 的循环换字母（理由见 putCell）
        this.putCell(i);
        return !this.over;
      }
    }
    return false;
  }

  /** 提示：报「第几格该填哪个字母」 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over || this.locked) {
      return Hint.none('none');
    }
    for (let i = 0; i < SLOTS; i++) {
      if (this.slots[i] !== this.answer[i]) {
        return Hint.make([i], TG2('第 {0} 格填 {1}', i + 1, this.answer[i]),
          TG2('Cell {0} should be {1}', i + 1, this.answer[i]), t0);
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

  private tap(i: number): void {
    if (this.locked || this.over) { return; }
    const cur: string = this.slots[i];
    const nextIdx: number = cur.length === 0 ? 0 : (PICK.indexOf(cur) + 1) % PICK.length;
    const next: string[] = this.slots.slice();
    next[i] = PICK[nextIdx];
    this.slots = next;
    this.afterFill();
  }

  /** 填完一格后的判定（★ 判据 1709：玩家走 tap()、AI 走 putCell()，
   *  **两个入口都必须过这道判定**，否则 AI 那条路就绕开了胜负与配错计数）。
   *  只有六格都非空才判：对了进下一关；错了计一次配错并清盘。 */
  private afterFill(): void {
    for (let k = 0; k < SLOTS; k++) {
      if (this.slots[k].length === 0) { return; }   // 没填完不判
    }
    const same: number = this.slots.join('') === this.answer.join('') ? 1 : 0;
    if (same !== 1) {
      this.wrong++;
      this.note = TG(TG(TG('配错了 ❌ —— 上下相邻的面折到同一条棱，左右相邻则不是')));
      this.slots = new Array<string>(SLOTS).fill('');
      return;
    }
    this.wins++; this.note = TG(TG(TG('这一关折对了 ✅')));
    if (this.round + 1 >= this.diffTotal) {
      // ★ 2026-11-27：关卡数随难度（4/6/8），通关线按关卡数缩放。
    this.finish(this.wins >= Math.max(1, Math.round(PASS * this.diffTotal / TOTAL)));
      return;
    }
    this.locked = true;
    this.timer = setTimeout(() => { this.round++; this.load(); }, 900);
  }

  /** ★★★ 判据 1715（2026-11-06）：AI 专用 —— 一锤把这一格填成 answer[i]。
   *
   *  为什么不能用 tap()：`tap()` 是**循环换字母**，空格的第一击永远是 `PICK[0] = 'A'`；
   *  而 `afterFill()` 的判据是「**六格都非空就判**」—— 它会在**最后一格刚拿到第一个字母**
   *  那一刻触发。AI 按 0→5 顺序逐格填，最后一格固定是第 6 格，于是满盘那一刻必然是
   *  `answer[0..4]` 全对 + 第 6 格 = 'A'：
   *    · `answer[5] === 'A'`（AABBCC 的排列里占 2/6）⇒ 通关；
   *    · 否则 ⇒ wrong++ 并清盘，而 **answer 只在 load() 里重抽**、清盘不重抽
   *      ⇒ 同一盘面重试结果**完全确定** ⇒ `answer[5] !== 'A'` 的 60/90 种排列**永远通不了关**，
   *      配错每 ~11 次点击涨 1（真机「配错 28 / 38」是这个死循环的圈数，不是真配错 28 次）。
   *  ⇒ 改成一步到位：轮到最后一格时满盘**就是答案**，判定必对。
   *  （玩家侧同一处隐患仍然存在 —— 最后被填满的那一格只能取到 'A'；
   *    那属于**玩法规则**要不要改，由人定，本条只修 AI 入口。） */
  private putCell(i: number): void {
    if (this.locked || this.over) { return; }
    if (this.slots[i] === this.answer[i]) { return; }
    const next: string[] = this.slots.slice();
    next[i] = this.answer[i];
    this.slots = next;
    this.afterFill();
  }

  private finish(solved: boolean): void {
    if (this.over) {
      return;
    }
    this.over = true;
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish({
      gameId: 'cube_net_fold', solved: solved,
      score: Math.max(0, this.wins * 120 - this.wrong * 20),
      durationMs: Date.now() - this.startAt, levelReached: this.wins
    });
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); }
  }

  @Builder
  cubeCell(i: number) {
    Stack() {
      Text(this.slots[i].length === 0 ? '·' : this.slots[i])
        .fontSize(this.slots[i].length === 0 ? FontSize.lg : FontSize.xxl)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.slots[i].length === 0 ? this.theme.inkFaint : '#FFFFFF')
    }
    // ★ 2026-11-21（判据 3110）：原来这里是 `.layoutWeight(1).aspectRatio(1)` —— 但
    //   `layoutWeight` 只对 Row/Column/Flex 的**直接子节点**生效，而本 Stack 的父是外层 Stack
    //   ⇒ layoutWeight 完全失效，内层按内容（一个 `·`，FontSize.lg=18）收缩成 ~24vp 小点；
    //   外层透明 Stack 仍被撑成 128.9×128.9 ⇒ 真机表现为「展开图几乎不可见、只剩几个 `.`」。
    //   对照：GMemoryMatrix:413 / GMagicSquares:444 都是**单层格子直接挂 Row**，没有这个问题。
    //   修法：内层改为填满父容器（全库填充 Stack 父容器的惯用写法）。
    .width('100%').height('100%')
    .backgroundColor(this.slots[i].length === 0 ? this.theme.surface : Palette.sky).animation({ duration: Motion.fast, curve: Motion.snap() })
    .borderRadius(Radius.sm)
    .shadow(Shadow.card)
    .animation({ duration: Motion.fast, curve: Motion.snap() })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'L286'; })
    .onBlur(() => { if (this.tvFocus === 'L286') { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'L286', Radius.sm))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap(i); }); })
    .onClick(() => { Haptics.tick(); this.tap(i); })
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
      Row({ space: Space.md }) {
        Text(TG2("第 {0}/{1}", Math.min(this.round + 1, this.diffTotal), this.diffTotal)).fontSize(FontSize.md).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG2('过关 {0}',Digits(String(this.wins), this.langCode))).fontSize(FontSize.md).fontColor(Accent.textOn(this.theme.isDark, Palette.emerald)).layoutWeight(1)
        Text(TG2('配错 {0}', this.wrong)).fontSize(FontSize.md).fontColor(Palette.rose).layoutWeight(1)
      }.width('100%')

      Text(TG('📐 展开图 ↔ 立方体：把 6 个面填成 3 对，配对正确的字母才算折得起来'))
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%')

      Column({ space: Space.xs }) {
        ForEach([0, 1, 2, 3], (r: number) => {
          Row({ space: Space.xs }) {
            ForEach([0, 1, 2], (c: number) => {
              Stack() {
                if (LAYOUT[r * 3 + c] > 0) {
                  this.cubeCell(LAYOUT[r * 3 + c] - 1)
                }
              }
              .layoutWeight(1).aspectRatio(1)
            }, (c: number) => 'c' + c)
          }// 2026-11-13 真机截图：底部「可填 A/B/C」三个按钮被切掉一半（`blk=1/24px`）
      //   ⇒ 盘面再让 40vp 出来（`-360` → `-400`），按钮就完整了
      .width(Math.min(Bp.width - 2 * Space.lg, Math.max(120, Bp.height - (Bp.isShort() ? 400 : 486))))
        }, (r: number) => 'r' + r)
      }.width('100%')

      Text(this.note).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center)

      Row({ space: Space.sm }) {
        ForEach([0, 1, 2], (i: number) => {
          Text(TG2('可填 {0}', PICK[i])).fontSize(FontSize.sm).fontColor(this.theme.ink).textAlign(TextAlign.Center).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1).height(Cell.of(34)).backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.sm)
        }, (i: number) => 'k' + i)
      }.width('100%')

      Button(this.over ? (this.wins >= Math.max(1, Math.round(PASS * this.diffTotal / TOTAL)) ? TG('通关 🎉') : TG('结束')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .height(Cell.tap(44)).fontSize(FontSize.md).fontColor(Palette.primaryInk)
        .backgroundColor(Palette.primary).borderRadius(Radius.md).width('100%')
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L341'; })
        .onBlur(() => { if (this.tvFocus === 'L341') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L341'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => { Haptics.tap(); this.reset(); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }
}
