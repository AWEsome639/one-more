/**
 * 记忆翻牌 —— 成对翻出
 * 规则：翻两张，相同则保留，不同则翻回；全部配对即通关
 * 用 emoji 做牌面（零美术依赖）
 * RC544 风格包竖切片（第三款）：standard 原版保留；非标准包整套换展示层（标题/标语/三胶囊/状态消息/卡背与配对配色/重启按钮/规则脚注/底部入口/选择器），
 * 玩法、AI（仅凭记忆 aiKnown）、演示、计分、日志仍完全走原逻辑，不读取风格表。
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
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';
import { Skin } from '../core/Skin';
import { GameStyle } from '../core/GameStyle';
import { BaghStyle } from '../core/BaghStyle';
import { MemoryStyle } from '../core/MemoryStyle';

const FACES: string[] = ['🍎', '🍇', '🍋', '🍒', '🥝', '🍑', '🌰', '🫐'];

interface Card {
  face: string;
  open: boolean;
  matched: boolean;
}

/**
 * RC712：公平记忆提示规划。只接收「哪些牌还扣着」「玩家已经见过的牌面」「本回合已翻开的下标」，
 * 刻意不接收 cards/背面真值：提示和自动代打一样，只能利用公开观察到的记忆。
 *  - 空手回合：先找两张仍扣着且都已记住的同面牌；没有确定配对就翻第一张未见牌收集信息。
 *  - 已翻第一张：若记得其配对且仍扣着，直接指向那张；否则翻一张未见牌，不猜未知背面。
 *  - 已翻两张等待翻回或没有可行动牌：不提示。
 */
function memoryHintPlan(closed: boolean[], known: string[], picked: number[]): number[] {
  const n: number = closed.length;
  if (known.length !== n || picked.length >= 2) {
    return [];
  }
  if (picked.length === 1) {
    const first: number = picked[0];
    if (first < 0 || first >= n) {
      return [];
    }
    const want: string = known[first];
    if (want.length > 0) {
      for (let i = 0; i < n; i++) {
        if (i !== first && closed[i] && known[i] === want) {
          return [i];
        }
      }
    }
    for (let i = 0; i < n; i++) {
      if (closed[i] && known[i].length === 0) {
        return [i];
      }
    }
    return [];
  }
  for (let i = 0; i < n; i++) {
    if (!closed[i] || known[i].length === 0) {
      continue;
    }
    for (let j = i + 1; j < n; j++) {
      if (closed[j] && known[j] === known[i]) {
        return [i, j];
      }
    }
  }
  for (let i = 0; i < n; i++) {
    if (closed[i] && known[i].length === 0) {
      return [i];
    }
  }
  return [];
}

@Component
export struct GMemory {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @StorageProp('style_memory') private styleRaw: string = 'standard';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  // ★ 难度作用到玩法：对数（简单 4 对 / 普通 6 对 / 困难 8 对）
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
  @State private pairCount: number = GameDiff.pick(4, 6, 8);

  @State private cards: Card[] = [];
  @State private picked: number[] = [];
  @State private tries: number = 0;
  @State private done: boolean = false;
  @State private lock: boolean = false;
  @State private pickerOpen: boolean = false;
  /** RC715：游戏页默认专注模式。仅控制长说明/风格标语/规则是否展示，不参与翻牌、AI、计分、日志或存档。 */
  @State private showHelp: boolean = false;

  private startAt: number = 0;

  /** ★ 2026-11-08 重入闩锁（结算函数可能被多路径调用；over 由调用方先置，不能当守卫） */
  private settled: boolean = false;
  aboutToAppear(): void {
    console.info('LANGBG game=memory lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    // RC716：首次进入先自动展开说明并立即持久记为已读；以后进入自动收起，按钮随时可手动再开。
    // introSeen 同时兼容老玩家历史完成局：已有完成记录直接视为读过，升级后不会突然弹长文。
    const introSeen: boolean = ProgressStore.introSeen('memory');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('memory');
    console.info('RULESINTRO game=memory plays=' + String(ProgressStore.playsOf('memory')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.runWhyTest();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GMemory')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  /** 宿主点了「换一局」 */
  onRestart(): void {
    this.pairCount = GameDiff.pick(4, 6, 8);
    this.reset();
  }

  /** 本局牌数对应的行号（每行 4 张；牌数 8/12/16 ⇒ 2/3/4 行） */
  private rowArr(): number[] {
    const rows: number = Math.ceil(this.cards.length / 4);
    const a: number[] = [];
    for (let i = 0; i < rows; i++) { a.push(i); }
    return a;
  }

  private reset(): void {
    this.settled = false;
    this.aiKnown = [];
    const deck: string[] = FACES.slice(0, this.pairCount).concat(FACES.slice(0, this.pairCount));   // 8 对 = 16 张
    for (let i = deck.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: string = deck[i];
      deck[i] = deck[j];
      deck[j] = t;
    }
    const cs: Card[] = deck.map((f: string) => {
      const c: Card = { face: f, open: false, matched: false };
      return c;
    });
    this.cards = cs;
    this.aiKnown = new Array<string>(cs.length).fill('');   // ★ 记忆表：'' = 这张还没见过
    this.picked = [];
    this.tries = 0;
    this.done = false;
    this.lock = false;
    this.startAt = Date.now();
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

  /**
   * ★ 2026-11-08 代打挑牌：**只用自己记住的牌面**（`aiKnown`），不读背面真值。
   *   第一张：优先「记得、且记得它的另一张也还在」的牌；否则翻没见过的（收集信息）。
   *   第二张：从**记得的**牌里找配对；记不到就随便翻一张（和人类一样靠猜）。
   */
  private aiPick(): number {
    const n: number = this.cards.length;
    const closed: boolean[] = [];
    for (let i = 0; i < n; i++) {
      const c: Card = this.cards[i];
      closed.push(!c.matched && !c.open);
    }
    if (this.picked.length === 0) {
      for (let i = 0; i < n; i++) {
        if (!closed[i] || this.aiKnown[i].length === 0) {
          continue;
        }
        for (let j = 0; j < n; j++) {
          if (j !== i && closed[j] && this.aiKnown[j] === this.aiKnown[i]) {
            return i;                 // 记得配对 ⇒ 先翻它
          }
        }
      }
      for (let i = 0; i < n; i++) {
        if (closed[i] && this.aiKnown[i].length === 0) {
          return i;                   // 没见过 ⇒ 翻一张探路
        }
      }
      for (let i = 0; i < n; i++) {
        if (closed[i]) {
          return i;
        }
      }
      return -1;
    }
    const first: number = this.picked[0];
    const want: string = first >= 0 && first < n ? this.aiKnown[first] : '';
    if (want.length > 0) {
      for (let i = 0; i < n; i++) {
        if (i !== first && closed[i] && this.aiKnown[i] === want) {
          return i;                   // 记住了配对 ⇒ 直接翻
        }
      }
    }
    for (let i = 0; i < n; i++) {
      if (i !== first && closed[i]) {
        return i;                     // 记不到 ⇒ 猜一张
      }
    }
    return -1;
  }

  private autoStep(): boolean {
    if (this.done) {
      return false;
    }
    if (this.lock || this.done) {
      return true;
    }
    const pick: number = this.aiPick();
    if (pick < 0) {
      return false;
    }
    this.tap(pick);
    return !this.done;
  }

  /**
   * RC714：仅展示层。非标准风格包用其已带全18语的既有 msg_go（继续翻牌语气）作引导，再接中性真实理由；
   * 标准包或未知包没有引导时原样返回。玩法/AI/计分/日志/持久化不读取这段文本。
   */
  private hintVoice(reason: string): string {
    const lead: string = MemoryStyle.line(this.pack(), 'msg_go');
    if (lead.length === 0) {
      return reason;
    }
    return lead + ' ' + reason;
  }

  /** RC712：讲解只引用公开记忆 known；已记住配对给具体位置与牌面，否则诚实建议探一张未知牌。 */
  private whyMemory(plan: number[], picked: number[], known: string[], t0: number): HintResult {
    if (plan.length === 2) {
      const a: number = plan[0];
      const b: number = plan[1];
      const face: string = known[a];
      const zhPair: string = TG2('翻第 {0} 张和第 {1} 张，都是 {2}', String(a + 1), String(b + 1), face);
      return Hint.make(plan, this.hintVoice(zhPair),
        TG2('Flip cards {0} and {1} — both are {2}', String(a + 1), String(b + 1), face), t0);
    }
    if (plan.length === 1) {
      const at: number = plan[0];
      if (picked.length === 1 && picked[0] >= 0 && picked[0] < known.length) {
        const first: number = picked[0];
        const face: string = known[at];
        if (at !== first && face.length > 0 && known[first] === face) {
          const zhMate: string = TG2('翻第 {0} 张和第 {1} 张，都是 {2}', String(first + 1), String(at + 1), face);
          return Hint.make([at], this.hintVoice(zhMate),
            TG2('Flip cards {0} and {1} — both are {2}', String(first + 1), String(at + 1), face), t0);
        }
      }
      return Hint.make([at],
        this.hintVoice(TG('先翻一张还没见过的牌，记住它的位置')),
        'Flip a card you have not seen yet and remember where it is', t0);
    }
    return Hint.none('none');
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.done || this.lock) {
      return Hint.none('none');
    }
    const closed: boolean[] = this.cards.map((c: Card) => !c.matched && !c.open);
    const plan: number[] = memoryHintPlan(closed, this.aiKnown, this.picked);
    return this.whyMemory(plan, this.picked, this.aiKnown, t0);
  }

  /** RC712 固定夹具：验证提示计划只依赖公开记忆，并覆盖已知配对/探索/跟牌/锁定边界。 */
  private runWhyTest(): void {
    const t0: number = Date.now();
    const pKnownPair: number[] = memoryHintPlan([true, true, true, true], ['🍎', '🍇', '🍇', ''], []);
    const pExplore: number[] = memoryHintPlan([true, true, true, true], ['', '', '', ''], []);
    const pNoPair: number[] = memoryHintPlan([true, true, true], ['🍎', '', '🍇'], []);
    const pSkipMatched: number[] = memoryHintPlan([false, true, true], ['🍎', '🍎', '🍎'], []);
    const pFollowKnown: number[] = memoryHintPlan([true, false, true, true], ['🍎', '🍇', '🍇', ''], [1]);
    const pFollowUnknown: number[] = memoryHintPlan([false, true, true], ['🍎', '', '🍇'], [0]);
    const pLocked: number[] = memoryHintPlan([false, false, true], ['🍎', '🍎', ''], [0, 1]);
    const same = (got: number[], want: number[]): boolean => {
      if (got.length !== want.length) { return false; }
      for (let i = 0; i < want.length; i++) {
        if (got[i] !== want[i]) { return false; }
      }
      return true;
    };
    const t1: boolean = same(pKnownPair, [1, 2]);
    const t2: boolean = same(pExplore, [0]);
    const t3: boolean = same(pNoPair, [1]);
    const t4: boolean = same(pSkipMatched, [1, 2]);
    const t5: boolean = same(pFollowKnown, [2]);
    const t6: boolean = same(pFollowUnknown, [1]);
    const t7: boolean = pLocked.length === 0;
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7;
    console.info('MEMORYWHYTEST self=' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) +
      ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) +
      ' t7=' + String(t7) + ' knownPair=' + pKnownPair.join(',') + ' explore=' + pExplore.join(',') +
      ' followKnown=' + pFollowKnown.join(',') + ' locked=' + String(pLocked.length) + ' ms=' + String(Date.now() - t0));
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

  /**
   * ★★★ 2026-11-08 代打「不抄答案」：
   *   原来第二张牌直接比 `c.face === this.cards[picked[0]].face` —— 读的是**牌面真值**
   *   （闭着的牌玩家根本看不见）⇒ 等于透视。
   *   ⇒ 改成 AI 只记「自己翻看过的牌面」(`aiKnown[i]`)：翻开时记一笔，配对时只从**记住的**里找。
   *   记不到就退化成随便翻一张（和人类一样靠猜）。
   */
  private aiKnown: string[] = [];

  private tap(i: number): void {
    if (this.settled) {
      return;
    }
    if (this.lock || this.done) {
      return;
    }
    // ★ 2026-11-27（第四批）：牌数随难度 8/12/16，棋盘固定 4×4 会产生 8 个"幻影格"，
    //   点到盘外下标时 cur[i] 是 undefined（越界/崩溃风险）。先挡掉非法下标。
    if (i < 0 || i >= this.cards.length) {
      return;
    }
    const cur: Card[] = this.cards.map((c: Card) => {
      const n: Card = { face: c.face, open: c.open, matched: c.matched };
      return n;
    });
    if (cur[i].open || cur[i].matched) {
      return;
    }
    cur[i].open = true;
    this.cards = cur;
    if (i >= 0 && i < this.aiKnown.length) {
      this.aiKnown[i] = cur[i].face;      // ★ 它被翻开了 ⇒ AI 记住了这一张
    }
    const p: number[] = this.picked.concat([i]);
    this.picked = p;

    if (p.length === 2) {
      this.tries++;
      const a: number = p[0];
      const b: number = p[1];
      if (cur[a].face === cur[b].face) {
        const c2: Card[] = this.cards.map((c: Card) => {
          const n: Card = { face: c.face, open: c.open, matched: c.matched };
          return n;
        });
        c2[a].matched = true;
        c2[b].matched = true;
        c2[a].open = false;
        c2[b].open = false;
        this.cards = c2;
        this.picked = [];
        if (c2.every((c: Card) => c.matched)) {
          this.done = true;
          const r: GameResult = {
            gameId: 'memory',
            solved: true,
            score: Math.max(100, 1000 - (this.tries - 8) * 60),
            durationMs: Date.now() - this.startAt,
            levelReached: this.tries
          };
          LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
          this.settled = true;
          this.onFinish(r);
        }
      } else {
        this.lock = true;
        setTimeout(() => {
          const c3: Card[] = this.cards.map((c: Card) => {
            const n: Card = { face: c.face, open: c.open, matched: c.matched };
            return n;
          });
          c3[a].open = false;
          c3[b].open = false;
          this.cards = c3;
          this.picked = [];
          this.lock = false;
        }, 700);
      }
    }
  }

  // ───────── RC544 风格包（第三款游戏竖切片；仅展示层，不改玩法/AI/计分/日志）─────────
  // 非标准包按 done/lock/picked/tries 实时渲染语气与卡片配色；切换风格不重置牌局、不触发任何玩法状态变化；standard 走原版 build 分支。

  private pack(): string { return GameStyle.normalize('memory', this.styleRaw); }
  private isStd(): boolean { return this.pack() === 'standard'; }
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private skPanel(): string {
    if (this.pack() === 'steel') { return this.cardsDark() ? '#1B2630' : '#FFF6E3'; }
    if (this.pack() === 'anime') { return this.cardsDark() ? '#162B42' : '#FFF1F8'; }
    if (this.pack() === 'pixel') { return this.cardsDark() ? '#17112E' : '#F3E8FF'; }
    if (this.pack() === 'abyss') { return this.cardsDark() ? '#2A1550' : '#FEF3C7'; }
    if (this.pack() === 'detective') { return this.cardsDark() ? '#18352E' : '#F3E7CF'; }
    if (this.pack() === 'bauhaus') { return this.cardsDark() ? '#1E3A8A' : '#F4EFE6'; }
    if (this.pack() === 'starship') { return this.cardsDark() ? '#10233F' : '#E8F4F8'; }
    if (this.pack() === 'fairytale') { return this.cardsDark() ? '#33204F' : '#FFF3D9'; }
    if (this.pack() === 'steampunk') { return this.cardsDark() ? '#143C3A' : '#F1E3C8'; }
    if (this.pack() === 'origami') { return this.cardsDark() ? '#172A46' : '#FBF1DB'; }
    if (this.pack() === 'inkwash') { return this.cardsDark() ? '#1C2323' : '#F5EEDD'; }
    if (this.pack() === 'diner') { return this.cardsDark() ? '#2A1C16' : '#FFF3D0'; }
    if (this.pack() === 'jungle') { return this.cardsDark() ? '#13271F' : '#F8F3D4'; }
    if (this.pack() === 'tide') { return this.cardsDark() ? '#0D2530' : '#E4F5F2'; }
    return Skin.altBg(this.theme.surfaceAlt);
  }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  private accentFor(p: string): string {
    if (p === 'brat') { return this.cardsDark() ? '#F9A8D4' : '#BE185D'; }
    if (p === 'nonsense') { return this.cardsDark() ? '#C7D2FE' : '#3730A3'; }
    if (p === 'chibi') { return this.cardsDark() ? '#5EEAD4' : '#0F766E'; }
    if (p === 'bulletin') { return this.cardsDark() ? '#FDA4AF' : '#9F1239'; }
    if (p === 'steel') { return this.cardsDark() ? '#FF9E7A' : '#B42318'; }
    if (p === 'anime') { return this.cardsDark() ? '#FFE066' : '#0A66C2'; }
    if (p === 'pixel') { return this.cardsDark() ? '#8AFF6B' : '#6D28D9'; }
    if (p === 'abyss') { return this.cardsDark() ? '#FBBF24' : '#B45309'; }
    if (p === 'detective') { return this.cardsDark() ? '#EDBE63' : '#0F5E4F'; }
    if (p === 'bauhaus') { return this.cardsDark() ? '#F4C430' : '#C4202C'; }
    if (p === 'starship') { return this.cardsDark() ? '#FF9F43' : '#0B6E8A'; }
    if (p === 'fairytale') { return this.cardsDark() ? '#FFD166' : '#7B3FA0'; }
    if (p === 'steampunk') { return this.cardsDark() ? '#F6B55C' : '#A84618'; }
    if (p === 'origami') { return this.cardsDark() ? '#FF8A75' : '#1F4E79'; }
    if (p === 'inkwash') { return this.cardsDark() ? '#F2EADB' : '#232B2B'; }
    if (p === 'diner') { return this.cardsDark() ? '#FFD166' : '#8A4B2A'; }
    if (p === 'jungle') { return this.cardsDark() ? '#D9E86B' : '#176B4D'; }
    if (p === 'tide') { return this.cardsDark() ? '#FFD27A' : '#0B5F73'; }
    return this.cardsDark() ? '#C4B5FD' : '#6D28D9';
  }
  private styAccent(): string { return this.accentFor(this.pack()); }
  private onAccent(): string {
    if (!this.cardsDark()) { return '#FFFFFF'; }
    const p: string = this.pack();
    if (p === 'brat') { return '#3B0A1E'; }
    if (p === 'nonsense') { return '#1E1B4B'; }
    if (p === 'chibi') { return '#053B37'; }
    if (p === 'bulletin') { return '#3B0713'; }
    if (p === 'steel') { return '#2B0B06'; }
    if (p === 'anime') { return '#2A2238'; }
    if (p === 'pixel') { return '#07160A'; }
    if (p === 'abyss') { return '#24123D'; }
    if (p === 'detective') { return '#14241C'; }
    if (p === 'bauhaus') { return '#141414'; }
    if (p === 'starship') { return '#0A1633'; }
    if (p === 'fairytale') { return '#2B1B3D'; }
    if (p === 'steampunk') { return '#2A160B'; }
    if (p === 'origami') { return '#14213D'; }
    if (p === 'inkwash') { return '#1A1E1E'; }
    if (p === 'diner') { return '#2B1B12'; }
    if (p === 'jungle') { return '#142B1E'; }
    if (p === 'tide') { return '#10242C'; }
    return '#1E1B4B';
  }
  private badgeOf(pid: string): Resource {
    if (pid === 'brat') { return $r('app.media.sbagh_brat'); }
    if (pid === 'nonsense') { return $r('app.media.sbagh_nonsense'); }
    if (pid === 'chibi') { return $r('app.media.sbagh_chibi'); }
    if (pid === 'bulletin') { return $r('app.media.sbagh_bulletin'); }
    if (pid === 'steel') { return $r('app.media.sbagh_steel'); }
    if (pid === 'anime') { return $r('app.media.sbagh_anime'); }
    if (pid === 'pixel') { return $r('app.media.sbagh_pixel'); }
    if (pid === 'abyss') { return $r('app.media.sbagh_abyss'); }
    if (pid === 'detective') { return $r('app.media.sbagh_detective'); }
    if (pid === 'bauhaus') { return $r('app.media.sbagh_bauhaus'); }
    if (pid === 'starship') { return $r('app.media.sbagh_starship'); }
    if (pid === 'fairytale') { return $r('app.media.sbagh_fairytale'); }
    if (pid === 'steampunk') { return $r('app.media.sbagh_steampunk'); }
    if (pid === 'origami') { return $r('app.media.sbagh_origami'); }
    if (pid === 'inkwash') { return $r('app.media.sbagh_inkwash'); }
    if (pid === 'diner') { return $r('app.media.sbagh_diner'); }
    if (pid === 'jungle') { return $r('app.media.sbagh_jungle'); }
    if (pid === 'tide') { return $r('app.media.sbagh_tide'); }
    return $r('app.media.sbagh_standard');
  }
  private titleText(): string { return MemoryStyle.tpl(this.pack(), 'title'); }
  private tagText(): string { return MemoryStyle.tpl(this.pack(), 'tagline'); }
  private restartText(): string { return MemoryStyle.tpl(this.pack(), 'btn_restart'); }
  private ruleText(): string { return MemoryStyle.line(this.pack(), 'msg_rule', this.pairCount); }
  private msgText(): string {
    const p: string = this.pack();
    if (this.done) { return MemoryStyle.line(p, 'msg_win', this.tries, this.pairCount); }
    if (this.lock) { return MemoryStyle.tpl(p, 'msg_mismatch'); }
    if (this.picked.length === 1) { return MemoryStyle.tpl(p, 'msg_first'); }
    if (this.tries === 0) { return MemoryStyle.line(p, 'msg_idle', this.pairCount); }
    return MemoryStyle.tpl(p, 'msg_go');
  }
  private titleSize(): number { const p: string = this.pack(); if (p === 'brat' || p === 'chibi' || p === 'steel' || p === 'pixel' || p === 'abyss' || p === 'detective' || p === 'bauhaus' || p === 'starship' || p === 'fairytale' || p === 'steampunk' || p === 'origami' || p === 'inkwash' || p === 'diner' || p === 'jungle' || p === 'tide') { return FontSize.lg; } return FontSize.md; }
  private titleItalic(): boolean { const p: string = this.pack(); return p === 'brat' || p === 'nonsense' || p === 'abyss'; }
  private tagItalic(): boolean { const p: string = this.pack(); return p === 'brat' || p === 'nonsense' || p === 'abyss'; }
  private msgItalic(): boolean { return this.pack() === 'nonsense'; }
  private msgSize(): number { return this.pack() === 'nonsense' ? FontSize.xs : FontSize.sm; }
  /** RC715：收起时长规则/标语/解释性状态默认不占屏；只保留操作后的即时反馈与终局消息。 */
  private showMemoryStatus(): boolean {
    return this.showHelp || this.done || this.lock || this.picked.length > 0 || this.tries > 0;
  }
  private titleSpacing(): number { const p: string = this.pack(); if (p === 'detective' || p === 'starship') { return 1.6; } if (p === 'bauhaus') { return 1.4; } if (p === 'inkwash') { return 1.3; } if (p === 'steel') { return 1.2; } if (p === 'pixel' || p === 'bulletin' || p === 'steampunk') { return 1.0; } if (p === 'abyss') { return 0.9; } if (p === 'nonsense' || p === 'fairytale' || p === 'origami' || p === 'diner' || p === 'jungle' || p === 'tide') { return 0.8; } if (p === 'anime') { return 0.6; } return 0.4; }
  private pillRadius(): number { const p: string = this.pack(); if (p === 'pixel' || p === 'bauhaus') { return 0; } if (p === 'steel') { return 2; } if (p === 'detective') { return 4; } if (p === 'abyss' || p === 'origami') { return 6; } if (p === 'steampunk') { return 8; } if (p === 'starship') { return 10; } if (p === 'anime') { return 16; } if (p === 'brat') { return 14; } if (p === 'nonsense') { return 3; } if (p === 'chibi') { return 22; } if (p === 'bulletin') { return 4; } if (p === 'fairytale') { return 20; } if (p === 'diner') { return 18; } if (p === 'inkwash') { return 12; } if (p === 'jungle' || p === 'tide') { return 20; } return 12; }
  private pillBorderW(): number { const p: string = this.pack(); if (p === 'steampunk') { return 2.2; } if (p === 'pixel' || p === 'abyss' || p === 'bauhaus' || p === 'diner' || p === 'jungle' || p === 'tide') { return 2.0; } if (p === 'steel' || p === 'detective' || p === 'fairytale' || p === 'origami') { return 1.8; } if (p === 'brat' || p === 'starship' || p === 'inkwash') { return 1.6; } if (p === 'chibi' || p === 'anime') { return 1.5; } return 1.4; }
  private btnRadius(): number { const p: string = this.pack(); if (p === 'pixel' || p === 'bauhaus') { return 0; } if (p === 'abyss') { return 26; } if (p === 'steel') { return 2; } if (p === 'detective' || p === 'origami') { return 6; } if (p === 'steampunk') { return 8; } if (p === 'starship' || p === 'inkwash') { return 10; } if (p === 'anime') { return 16; } if (p === 'fairytale') { return 18; } if (p === 'brat' || p === 'diner') { return 14; } if (p === 'nonsense') { return 4; } if (p === 'chibi') { return 22; } if (p === 'bulletin') { return 4; } if (p === 'jungle' || p === 'tide') { return 20; } return 12; }
  private cardRadius(): number { const p: string = this.pack(); if (p === 'bauhaus') { return 0; } if (p === 'pixel') { return 2; } if (p === 'abyss') { return 10; } if (p === 'steel') { return 2; } if (p === 'detective') { return 6; } if (p === 'starship' || p === 'inkwash') { return 8; } if (p === 'anime') { return 18; } if (p === 'fairytale') { return 16; } if (p === 'steampunk') { return 10; } if (p === 'origami') { return 4; } if (p === 'brat') { return 14; } if (p === 'nonsense') { return 4; } if (p === 'chibi') { return 24; } if (p === 'bulletin') { return 4; } if (p === 'diner') { return 12; } if (p === 'jungle' || p === 'tide') { return 20; } return 12; }
  private cardBorder(): string { const p: string = this.pack(); if (p === 'abyss') { return this.cardsDark() ? '#FBBF24' : '#B8860B'; } if (p === 'detective') { return this.cardsDark() ? '#EDBE63' : '#C89B3C'; } if (p === 'bauhaus') { return '#F4EFE6'; } if (p === 'starship') { return '#5CE1E6'; } if (p === 'fairytale') { return '#FFF0C2'; } if (p === 'steampunk') { return '#FFE3A8'; } if (p === 'origami') { return '#FFF3D6'; } if (p === 'inkwash') { return '#F2E8D5'; } if (p === 'diner') { return '#FFF6DA'; } if (p === 'jungle') { return '#FFF3C4'; } if (p === 'tide') { return '#FFE7A6'; } return this.styAccent(); }
  private cardMark(): string { const p: string = this.pack(); if (p === 'abyss') { return '#FFD857'; } if (p === 'detective') { return '#FFE08A'; } if (p === 'bauhaus') { return this.cardsDark() ? '#FFF3D1' : '#FFE066'; } if (p === 'starship') { return this.cardsDark() ? '#5CE1E6' : '#FFB45C'; } if (p === 'fairytale') { return this.cardsDark() ? '#FFD166' : '#FFDA7A'; } if (p === 'steampunk') { return this.cardsDark() ? '#FFC978' : '#FFE08F'; } if (p === 'origami') { return this.cardsDark() ? '#FFE08A' : '#FFF3D6'; } if (p === 'inkwash') { return '#F5EEDD'; } if (p === 'diner') { return this.cardsDark() ? '#FFE08A' : '#FFF6DA'; } if (p === 'jungle') { return '#FFF3C4'; } if (p === 'tide') { return this.cardsDark() ? '#FFE7A6' : '#FFF2C2'; } return this.styAccent(); }
  private cardBack(): string {
    const p: string = this.pack();
    if (this.cardsDark()) {
      if (p === 'brat') { return '#3B0A23'; }
      if (p === 'nonsense') { return '#1E1B4B'; }
      if (p === 'chibi') { return '#0F2E2B'; }
    if (p === 'bulletin') { return '#3B0713'; }
    if (p === 'steel') { return '#1B2630'; }
    if (p === 'anime') { return '#1A2D4A'; }
    if (p === 'pixel') { return '#1D1540'; }
    if (p === 'abyss') { return '#140B28'; }
    if (p === 'detective') { return '#122922'; }
    if (p === 'bauhaus') { return '#C4202C'; }
    if (p === 'starship') { return '#0F1B36'; }
    if (p === 'fairytale') { return '#3D2A63'; }
    if (p === 'steampunk') { return '#123F3D'; }
    if (p === 'origami') { return '#2F5D50'; }
    if (p === 'inkwash') { return '#2A3030'; }
    if (p === 'diner') { return '#1B5E55'; }
    if (p === 'jungle') { return '#B64F1B'; }
    if (p === 'tide') { return '#0C3B4A'; }
    return this.skPanel();
    }
    if (p === 'brat') { return '#FCE7F3'; }
    if (p === 'nonsense') { return '#EEF2FF'; }
    if (p === 'chibi') { return '#E6FFFA'; }
    if (p === 'bulletin') { return '#FFF1F2'; }
    if (p === 'steel') { return '#EFE3C8'; }
    if (p === 'anime') { return '#FFDFED'; }
    if (p === 'pixel') { return '#E9DDFF'; }
    if (p === 'abyss') { return '#24123D'; }
    if (p === 'detective') { return '#123B34'; }
    if (p === 'bauhaus') { return '#1D4ED8'; }
    if (p === 'starship') { return '#14224D'; }
    if (p === 'fairytale') { return '#6D4C9F'; }
    if (p === 'steampunk') { return '#0F6B66'; }
    if (p === 'origami') { return '#C43B2F'; }
    if (p === 'inkwash') { return '#202625'; }
    if (p === 'diner') { return '#1E7A6C'; }
    if (p === 'jungle') { return '#AE4817'; }
    if (p === 'tide') { return '#0C6075'; }
    return this.skPanel();
  }
  private cardMatched(): string {
    const p: string = this.pack();
    if (this.cardsDark()) {
      if (p === 'brat') { return '#561335'; }
      if (p === 'nonsense') { return '#2B2870'; }
      if (p === 'chibi') { return '#134E4A'; }
    if (p === 'bulletin') { return '#5B0D1E'; }
    if (p === 'steel') { return '#2C3B33'; }
    if (p === 'anime') { return '#3B2A4F'; }
    if (p === 'pixel') { return '#233D2D'; }
    if (p === 'abyss') { return '#5B1A3A'; }
    if (p === 'detective') { return '#5E2030'; }
    if (p === 'bauhaus') { return '#1D4ED8'; }
    if (p === 'starship') { return '#123A4A'; }
    if (p === 'fairytale') { return '#7A3F6B'; }
    if (p === 'steampunk') { return '#6B3A22'; }
    if (p === 'origami') { return '#B94537'; }
    if (p === 'inkwash') { return '#B83A2E'; }
    if (p === 'diner') { return '#B23B30'; }
    if (p === 'jungle') { return '#B23A52'; }
    if (p === 'tide') { return '#8C3B4B'; }
    return this.skPanel();
    }
    if (p === 'brat') { return '#FBCFE8'; }
    if (p === 'nonsense') { return '#E0E7FF'; }
    if (p === 'chibi') { return '#CCFBF1'; }
    if (p === 'bulletin') { return '#FFE4E6'; }
    if (p === 'steel') { return '#D9E2CC'; }
    if (p === 'anime') { return '#FFF1B8'; }
    if (p === 'pixel') { return '#D9FFD0'; }
    if (p === 'abyss') { return '#6D1B4E'; }
    if (p === 'detective') { return '#7A2235'; }
    if (p === 'bauhaus') { return '#C4202C'; }
    if (p === 'starship') { return '#0F4C5C'; }
    if (p === 'fairytale') { return '#A8477F'; }
    if (p === 'steampunk') { return '#9C4A24'; }
    if (p === 'origami') { return '#1F4E79'; }
    if (p === 'inkwash') { return '#B83A2E'; }
    if (p === 'diner') { return '#B63E33'; }
    if (p === 'jungle') { return '#B8324C'; }
    if (p === 'tide') { return '#A63C2B'; }
    return this.skPanel();
  }
  private chooseStyle(pid: string): void {
    if (pid !== this.pack()) { Haptics.tap(); }
    GameStyle.set('memory', pid);
    this.pickerOpen = false;
  }

  @Builder styView() {
    Stack() {
      // RC753：语言文化背景推广批次3——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC748：奥森反馈「底部小插画构图太丑」——原底部粉彩风格小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；仅 3 种柔和粉彩风格、已读紧凑态、非演示/自动代打时显示，不参与玩法/判定/计分）。
      // RC717：已读后的紧凑态用原创记忆花园双伙伴插画填充原留白，纯装饰、无文字/交互/判定。
      // 仅在柔和粉彩风格（brat/chibi/fairytale）显示，避免强风格冲突；展开说明或首次教学时不挤布局。
      if (!this.showHelp && (this.pack() === 'brat' || this.pack() === 'chibi' || this.pack() === 'fairytale') && this.demoId < 0 && this.autoId < 0) {
        Image(LangCultureBg.art($r('app.media.memory_buddy_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
        Column({ space: Space.xs }) {
          DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
          HintBar({
            showHint: true,
            onHintTap: () => { this.askHint(); },
            onAutoTap: () => { this.askAuto(); },
            demoOn: false,
            disabled: this.demoId >= 0,
            autoOn: this.autoId >= 0
          })
          // RC715：默认专注模式只留紧凑计数 + 一个帮助按钮；原有风格标题/标语/长胶囊/长解释/规则收进这里按需展开。
          // RC715 真机全18语实拍修正：等宽 layoutWeight 会截断德语/俄语等长计数词；改按文本自然宽度布局，
          // 一行放不下时由 Flex 自动换行居中，按钮与两个计数都保持完整可读。
          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
            if (!this.showHelp) {
              Text(TG('翻牌次数') + ' ' + Digits(String(this.tries), this.langCode))
                .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk())
                .textAlign(TextAlign.Center).maxLines(1).padding({ top: 5, bottom: 5, left: 8, right: 8 })
                .margin({ left: 3, right: 3, top: 2, bottom: 2 })
                .backgroundColor(this.skPanel()).border({ width: this.pillBorderW(), color: this.styAccent() }).borderRadius(this.pillRadius())
              Text(TG('已配对') + ' ' + String(this.matchedCount()) + '/' + String(this.pairCount))
                .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk())
                .textAlign(TextAlign.Center).maxLines(1).padding({ top: 5, bottom: 5, left: 8, right: 8 })
                .margin({ left: 3, right: 3, top: 2, bottom: 2 })
                .backgroundColor(this.skPanel()).border({ width: this.pillBorderW(), color: this.styAccent() }).borderRadius(this.pillRadius())
            }
            Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾'))
              .fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
              .fontColor(this.onAccent()).backgroundColor(this.styAccent()).borderRadius(this.btnRadius())
              .height(Cell.of(34)).padding({ left: 12, right: 12 }).margin({ left: 3, right: 3, top: 2, bottom: 2 })
              .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
              .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
          }
          .width('100%')

          if (this.showHelp) {
          Row({ space: 6 }) {
            Image(this.badgeOf(this.pack())).width(30).height(30).objectFit(ImageFit.Contain).borderRadius(8)
            Text(this.titleText()).fontSize(this.titleSize()).fontWeight(FontWeight.Bold)
              .fontStyle(this.titleItalic() ? FontStyle.Italic : FontStyle.Normal).letterSpacing(this.titleSpacing())
.fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(4).constraintSize({ maxWidth: '86%' })
          }
          .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(this.tagText()).fontSize(FontSize.xs)
            .fontStyle(this.tagItalic() ? FontStyle.Italic : FontStyle.Normal)
.fontColor(this.styAccent()).textAlign(TextAlign.Center).width('100%').maxLines(4)

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
            Text(MemoryStyle.line(this.pack(), 'pill_try', this.tries))
              .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(2).constraintSize({ maxWidth: '100%' })
              .padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 })
              .backgroundColor(this.skPanel()).border({ width: this.pillBorderW(), color: this.styAccent() }).borderRadius(this.pillRadius())
            Text(MemoryStyle.line(this.pack(), 'pill_pair', this.matchedCount(), this.pairCount))
              .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(2).constraintSize({ maxWidth: '100%' })
              .padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 })
              .backgroundColor(this.skPanel()).border({ width: this.pillBorderW(), color: this.styAccent() }).borderRadius(this.pillRadius())
            Text(MemoryStyle.line(this.pack(), 'pill_left', this.pairCount - this.matchedCount()))
              .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(2).constraintSize({ maxWidth: '100%' })
              .padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 })
              .backgroundColor(this.skPanel()).border({ width: this.pillBorderW(), color: this.styAccent() }).borderRadius(this.pillRadius())
          }
          .width('100%')

          }
          if (this.showMemoryStatus()) {
          Text(this.msgText()).fontSize(this.msgSize()).fontStyle(this.msgItalic() ? FontStyle.Italic : FontStyle.Normal)
            .fontColor(this.skInk()).textAlign(TextAlign.Center).width('100%').maxLines(8)
          }

          Column({ space: Space.sm }) {
            ForEach(this.rowArr(), (r: number) => {
              Row({ space: Space.sm }) {
                ForEach([0, 1, 2, 3], (c: number) => {
                  Stack() {
                    if ((this.cards[r * 4 + c]) !== undefined && ((this.cards[r * 4 + c]).open || (this.cards[r * 4 + c]).matched)) {
                      Text((this.cards[r * 4 + c]).face).fontSize(FontSize.xxl)
                    } else {
                      Text('?').accessibilityText(TG('待求')).fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
                        .fontStyle(this.msgItalic() ? FontStyle.Italic : FontStyle.Normal)
                        .fontColor(this.cardMark()).accessibilityLevel('no')
                    }
                  }
                  .layoutWeight(1)
                  .aspectRatio(0.82)
                  .backgroundColor(
                    ((this.cards[r * 4 + c]) !== undefined && ((this.cards[r * 4 + c]).open || (this.cards[r * 4 + c]).matched))
                      ? ((this.cards[r * 4 + c]).matched ? this.cardMatched() : this.skSurface())
                      : this.cardBack()
                  )
                  .border({ width: this.pillBorderW(), color: this.cardBorder() })
                  .borderRadius(this.cardRadius())
                  .shadow(Shadow.card)
                  .rotate({ angle: ((this.cards[r * 4 + c]) !== undefined && (this.cards[r * 4 + c]).open) ? 0 : 180 })
                  .animation({ duration: Motion.base, curve: Motion.snap() })
                  .focusable(Tv.on())
                  .onFocus(() => { this.tvFocus = 'M' + String(r * 4 + c); })
                  .onBlur(() => { if (this.tvFocus === 'M' + String(r * 4 + c)) { this.tvFocus = ''; } })
                  .outline(Tv.focusOutline(this.tvFocus === 'M' + String(r * 4 + c)))
                  .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((r * 4 + c)); }); })
                  .onClick(() => {
                    Haptics.tick();
                    this.tap((r * 4 + c));
                  })
                }, (c: number) => 'mc' + c)
              }
              .width('100%')
            }, (r: number) => 'mr' + r)
          }
          .width('100%')

          Button(this.restartText()).fontSize(FontSize.md).fontWeight(FontWeight.Bold)
            .fontColor(this.onAccent()).backgroundColor(this.styAccent()).borderRadius(this.btnRadius())
            .width('100%').height(Cell.of(46)).margin({ top: 4 })
            .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
            .onClick(() => { Haptics.tap(); this.reset(); })

          if (this.showHelp) {
            Text(this.ruleText()).fontSize(FontSize.xs).fontColor(this.skSoft()).textAlign(TextAlign.Center).width('100%').maxLines(7)
          }

          Text(BaghStyle.pickerTitle() + ' · ' + BaghStyle.packName(this.pack()) + ' ▾')
            .fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(2).textAlign(TextAlign.Center)
            .padding({ top: 8, bottom: 8, left: 14, right: 14 }).margin({ top: 4 })
            .backgroundColor(this.skPanel()).borderRadius(14)
            .onClick(() => { Haptics.tick(); this.pickerOpen = true; })

        }
        .width('100%').padding({ left: Space.lg, right: Space.lg, bottom: Space.lg })
      }
      .width('100%').height('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring)
      // RC715 真机实拍修正：Scroll 默认会把小于视口的 Column 垂直居中，导致收起后顶部空约311px；
      // 明确顶部对齐，让紧凑 HUD/棋盘紧接操作入口，展开态仍由 Scroll 滚动。
      .align(Alignment.Top)

      if (this.pickerOpen) { this.pickerLayer() }
    }
    .width('100%').height('100%').alignContent(Alignment.Top)
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（与 standard 分支一致；不吞事件）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
  }

  @Builder pickerLayer() {
        Column() {
          Column({ space: 6 }) {
            Row({ space: 6 }) {
              Text(BaghStyle.pickerTitle()).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1)
              Button('✕').fontSize(FontSize.xs).fontColor(this.skInk()).backgroundColor(this.skPanel()).width(32).height(32).padding(0).borderRadius(16)
                .onClick(() => { this.pickerOpen = false; })
            }
            .width('100%').alignItems(VerticalAlign.Center)
            Text(BaghStyle.pickerDesc()).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(4).width('100%')
            Scroll() {
              Column({ space: 6 }) {
                ForEach(MemoryStyle.IDS, (pid: string) => {
                  Row({ space: 8 }) {
                    if (pid === 'standard') {
                      Text('🧠').fontSize(22).width(32).height(32).lineHeight(32).textAlign(TextAlign.Center)
                    } else {
                      Image(this.badgeOf(pid)).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    }
                    Column({ space: 2 }) {
                      Text(BaghStyle.packName(pid)).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(2).width('100%')
    Text(MemoryStyle.packDesc(pid)).fontSize(FontSize.xxs).fontColor(this.skSoft()).width('100%')
                    }
                    .layoutWeight(1).alignItems(HorizontalAlign.Start)
                    Text(this.pack() === pid ? '✓' : '').fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.accentFor(pid)).width(20).textAlign(TextAlign.End)
                  }
                  .width('100%').padding({ left: 9, right: 9, top: 6, bottom: 6 }).borderRadius(11)
                  .backgroundColor(this.pack() === pid ? this.skPanel() : this.skSurface())
                  .border({ width: 1, color: this.pack() === pid ? this.accentFor(pid) : Skin.def().line })
                  .onClick(() => { this.chooseStyle(pid); })
                }, (pid: string) => pid)
              }
              .width('100%')
            }
            .width('100%')
            .constraintSize({ maxHeight: 360 })
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
          }
          .width('90%').constraintSize({ maxWidth: 380 }).padding(12)
          .backgroundColor(this.skSurface()).borderRadius(18).border({ width: 1, color: Skin.def().line })
        }
        .width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        .backgroundColor('#99000000')
        .onClick(() => { this.pickerOpen = false; })
  }

  build() {
    Stack() {
    if (this.isStd()) {
      Column({ space: Space.lg }) {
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
        Text((TG('翻牌次数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.tries), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('已配对'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((this.matchedCount() + '/' + String(this.pairCount))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1).padding(Space.sm)
        .backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }
      .width('100%')

      Column({ space: Space.sm }) {
        ForEach(this.rowArr(), (r: number) => {
          Row({ space: Space.sm }) {
            ForEach([0, 1, 2, 3], (c: number) => {
              Stack() {
              if ((this.cards[r * 4 + c]) !== undefined && ((this.cards[r * 4 + c]).open || (this.cards[r * 4 + c]).matched)) {
              Text((this.cards[r * 4 + c]).face).fontSize(FontSize.xxl)
              } else {
              Text('?').accessibilityText(TG('待求')).fontSize(FontSize.xl).fontColor('#66FFFFFF')
                .accessibilityLevel('no')
              }
              }
              .layoutWeight(1)
              .aspectRatio(0.82)
              .backgroundColor(
              ((this.cards[r * 4 + c]) !== undefined && ((this.cards[r * 4 + c]).open || (this.cards[r * 4 + c]).matched))
              ? ((this.cards[r * 4 + c]).matched ? '#1A10B981' : this.theme.surface)
              : Palette.violet
              )
              .borderRadius(Radius.md)
              .shadow(Shadow.card)
              .rotate({ angle: ((this.cards[r * 4 + c]) !== undefined && (this.cards[r * 4 + c]).open) ? 0 : 180 })
              .animation({ duration: Motion.base, curve: Motion.snap() })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L341'; })
              .onBlur(() => { if (this.tvFocus === 'L341') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L341'))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((r * 4 + c)); }); })
              .onClick(() => {
              Haptics.tick();
              this.tap((r * 4 + c));
              })
            }, (c: number) => 'c' + c)
          }
          .width('100%')
        }, (r: number) => 'r' + r)
      }
      // 2026-11-14 真机截图：**翻牌格子巨大（~550px），「重新开始」浮在牌面上，底部整排被切**
      //   卡片 layoutWeight(1).aspectRatio(0.82) ⇒ 4 列 × ~625px 宽 ⇒ 每张高 ~762px ⇒ 4 行 = 3048px
      //   ⇒ 限容器宽度（判据 1966：限宽即限高）
      // ★ 2026-11-19（判据 3053/3054/3058）：**下限 `240` 把算式吃掉了** —— 横屏应得 `533−360=173vp`，
      //   却被 `Math.max(240, …)` 抬到 `240vp` ⇒ 网格偏宽 ⇒ 4 行 `192px` 共 `858px` > 可用 `730px`
      //   ⇒ 最后一行只剩 `88px`（被切 `104px` = 54%）。降到 `160` 让 `173vp` 生效。
      //   竖屏 `832−360=472vp > 160` ⇒ 下限本来没生效 ⇒ **竖屏不受影响**。
      .width(Math.min(Bp.width - 2 * Space.lg, Math.max(160, Bp.height - (Bp.isShort() ? 360 : 420))))
      .layoutWeight(1)

      Text(this.done ? TG('🎉 全部配对！') : (this.tries >= 20 ? TG('有点多哦，沉住气') : TG('每次翻两张，找相同的')))
        .fontSize(FontSize.sm)
        .fontColor(this.done ? Palette.emerald : this.theme.inkFaint)
        // ★ 2026-11-19（判据 3058）：网格是 `layoutWeight(1)`，它的内容比分配空间高 `152px`
        //   ⇒ 溢出到这行文字上（截图实证）。矮屏这行**不渲染** —— 页头副标题「成对翻出，考的就是记性」
        //   已经把这句话说完了。竖屏照常渲染。
        .visibility(Visibility.None)

      Button(TG('重新开始'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Palette.primaryInk)
        .backgroundColor(Palette.primary).borderRadius(Radius.md)
        .width('100%').height(Cell.of(46))
        // ★ 2026-11-19（判据 3058）：**矮屏不渲染这个按钮** —— 页头的 ↻ 是同一个动作
        //   （`Shadow Pivot:405` 已有先例：「矮屏不渲染『重开』（页头 ↻ 同动作）」）。
        //   两种改法各失败一次：只缩宽 ⇒ 按钮压在卡片上；去掉 `layoutWeight` ⇒ 按钮掉出裁剪区。
        //   ⇒ 第三条路：**让按钮不占正文空间**。横屏省 `133px`+间距 ⇒ 网格 4 行装得下。
        //   竖屏（`Bp.isShort()` 为假）**照常渲染** ⇒ 不受影响。
        .visibility(Visibility.None)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L365'; })
        .onBlur(() => { if (this.tvFocus === 'L365') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L365'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })
      // RC544：standard 原版也保留底部风格包入口（默认永远标准；点击打开同一选择器浮层，随时可换风格）。
      Text(BaghStyle.pickerTitle() + ' · ' + BaghStyle.packName(this.pack()) + ' ▾')
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(2).textAlign(TextAlign.Center)
        .padding({ top: 8, bottom: 8, left: 14, right: 14 }).margin({ top: 4 })
        .backgroundColor(this.theme.surface).borderRadius(14)
        .onClick(() => { Haptics.tick(); this.pickerOpen = true; })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%')
    } else {
      this.styView()
    }
    if (this.isStd() && this.pickerOpen) { this.pickerLayer() }
    }
    .width('100%').height('100%')
  }

  private matchedCount(): number {
    let n: number = 0;
    this.cards.forEach((c: Card) => {
      if (c.matched) {
        n++;
      }
    });
    return n / 2;
  }




}
