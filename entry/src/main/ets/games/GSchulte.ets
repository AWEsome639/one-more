/**
 * 舒尔特方格 —— 专注力训练
 * 规则：按 1→25 顺序点数字，计时；点错会闪红
 * 通关：点完最后一个数
 */

import { Hint, HintResult } from '../ai/Hint';
import { Bp } from '../core/Bp';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell } from '../core/Design';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits, Sec } from '../core/I18n';
import { Tv } from '../core/Tv';

const SIZE: number = 5;

@Component
export struct GSchulte {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：棋盘边长（原 SIZE=5；简单 ×0.7 / 普通 ×1 / 困难 ×1.3）
  //   ⚠️ 光改常量没用 —— 渲染原本用的是写死的 [0, 1, 2, 3, 4]，上面已一并改成按尺寸生成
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
  @State private diffTotal: number = GameDiff.sizeNow(5);

  /** 0..diffTotal-1（读 @State 建依赖，ArkUI 才追踪得到） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};

  @State private nums: number[] = [];
  @State private next: number = 1;
  @State private elapsed: number = 0;
  @State private wrongIdx: number = -1;
  @State private done: boolean = false;

  private startAt: number = 0;
  private timer: number = -1;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GSchulte')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  /** 宿主点了「换一局」 */
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(5);
    this.reset();
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
    }
  }

  private reset(): void {
    const a: number[] = [];
    for (let i = 1; i <= this.diffTotal * this.diffTotal; i++) {
      a.push(i);
    }
    // Fisher–Yates 洗牌
    for (let i = a.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = a[i];
      a[i] = a[j];
      a[j] = t;
    }
    this.nums = a;
    this.next = 1;
    this.elapsed = 0;
    this.wrongIdx = -1;
    this.done = false;
    this.startAt = Date.now();
    if (this.timer >= 0) {
      clearInterval(this.timer);
    }
    this.timer = setInterval(() => {
      if (!this.done) {
        this.elapsed = Date.now() - this.startAt;
      }
    }, 100);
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
    if (this.done) {
      return false;
    }
    const p: number = this.nums.indexOf(this.next);
    if (p < 0) {
      return false;
    }
    this.tap(this.next, p);
    return !this.done;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.done) {
      return Hint.none('none');
    }
    const p: number = this.nums.indexOf(this.next);
    if (p < 0) {
      return Hint.none('none');
    }
    const r: number = Math.floor(p / this.diffTotal) + 1;
    const c: number = p % this.diffTotal + 1;
    return Hint.make([p],
      TG2('下一个该点 {0}：在第 {1} 行第 {2} 列', this.next, r, c),
      TG2('Next is {0} — row {1}, column {2}', this.next, r, c), t0);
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

  private tap(v: number, i: number): void {
    if (this.done) {
      return;
    }
    if (v === this.next) {
      this.next++;
      this.wrongIdx = -1;
      if (this.next > this.diffTotal * this.diffTotal) {
        this.done = true;
        if (this.timer >= 0) {
          clearInterval(this.timer);
        }
        this.elapsed = Date.now() - this.startAt;
        const sec: number = this.elapsed / 1000;
        // 越快分越高：20 秒满分 1000，线性递减，下限 100
        const sc: number = Math.max(100, Math.round(1000 - (sec - 20) * 20));
        const r: GameResult = {
          gameId: 'schulte',
          solved: true,
          score: sc,
          durationMs: this.elapsed
        };
        LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
        this.onFinish(r);
      }
    } else {
      this.wrongIdx = i;
    }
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
      Row({ space: Space.md }) {
        Column({ space: 2 }) {
        Text((TG('目标'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.next), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.xs)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('用时'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(((this.elapsed / 1000).toFixed(1) + Sec())).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.xs)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('进度'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((this.next - 1 + '/' + this.diffTotal * this.diffTotal)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.xs)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }
      .width('100%')

      Column({ space: Space.sm }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: Space.sm }) {
            ForEach(this.rowIdx(), (c: number) => {
              Stack() {
              Text((this.nums[r * this.diffTotal + c]) === undefined ? '' : String((this.nums[r * this.diffTotal + c])))
              .fontSize(FontSize.xl)
              .fontWeight(FontWeight.Bold)
              .fontColor((this.nums[r * this.diffTotal + c]) < this.next ? Palette.emerald : this.theme.ink)
              }
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.wrongIdx === (r * this.diffTotal + c) ? '#33EF4444' : this.theme.surface)
              .borderRadius(Radius.md)
              .shadow(Shadow.card)
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              .onClick(() => {
              Haptics.tick();
              this.tap((this.nums[r * this.diffTotal + c]), (r * this.diffTotal + c));
              })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L329'; })
              .onBlur(() => { if (this.tvFocus === 'L329') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L329'))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((this.nums[r * this.diffTotal + c]), (r * this.diffTotal + c)); }); })
            }, (c: number) => 'c' + c)
          }
      // 2026-11-14 真机截图：**5×5 格子只有 2 行可见**，`重新开始` 和提示浮在格子上
      //   格子 aspectRatio(1) ⇒ 5 列 × ~500px ⇒ 5 行 = 2500px ≫ 可用（判据 1966：限宽即限高）
      .width(Math.min(Bp.width - 2 * Space.lg, Math.max(240, Bp.height - 360)))
        }, (r: number) => 'r' + r)
      }
      // ★ 2026-11-22（判据 3126）：**横屏**「重新开始」按钮压在数字格上，最后两排点不到
      //   （onemore7 真机截屏铁证）。根因：这行的 `.width('100%')` 把上面 :341 的限宽**覆盖**了
      //   ⇒ 网格撑满 853vp 宽 ⇒ 5 列每格 ~426/5，5 行高 ≈ 426 ≫ 可用高度 ⇒ 后面的按钮被挤上来盖住。
      //   与判据 3110（Cube_Net_Fold）同一类：限宽被外层 width 覆盖。
      //   ⇒ 横屏改为走限宽；竖屏（798.7 高，空间充足）保持原样逐字不变。
      .width(Bp.isShort()
        // ★ 2026-11-22（判据 3126 第二版）：第一版把外层 `100%` 换成限宽后，网格确实从 426 收到 240，
        //   但**还是盖住最后两排** —— 因为 `max(240, 173)` 的**下限 240** 把算出来的 173 抬回去了，
        //   而上方 chrome 已占约 380vp ⇒ 380 + 240 = 620 > 533。
        //   ⇒ 横屏下限降到 120、reserve 加到 400（=133vp）⇒ 380 + 133 = 513 ≤ 533。
        ? Math.min(Bp.width - 2 * Space.lg, Math.max(120, Bp.height - 400))
        : '100%')
      // ★ 2026-11-22（判据 3126 第三版）：**光改 width 没用** —— 紧跟着的 `layoutWeight(1)`
      //   会把宽度盖掉（`layoutWeight` 优先于 `width`）。前两版都栽在这里：
      //   第一版把外层 `100%` 换限宽（无效）、第二版把下限 240 降到 120（仍无效），
      //   两次量出来的网格宽度都没变 ⇒ 说明改的不是真正生效的那一处。
      //   ⇒ 横屏同时把 `layoutWeight` 归零，宽度才真正生效；竖屏保持 `1` 逐字不变。
      .layoutWeight(Bp.isShort() ? 0 : 1)

      Text(this.done ? TG('🎉 完成！') : TG2('按顺序点：{0}', this.next))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.done ? Palette.emerald : Palette.primary)

      Button(TG('重新开始'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Palette.primaryInk)
        .backgroundColor(Palette.primary).borderRadius(Radius.md)
        .width('100%').height(Cell.of(46))
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L354'; })
        .onBlur(() => { if (this.tvFocus === 'L354') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L354'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%')
  }




}
