/**
 * 卡拉哈 / Kalah（第 400 款）—— 经典播棋（Mancala 家族）
 *
 * 规则（标准 6 坑 + 1 仓 / 每人，初始每坑 4 子）：
 *  · 棋盘 14 格：0..5 玩家六坑、**6 玩家仓**；7..12 对手六坑、**13 对手仓**；
 *  · 轮到你：选自己一个**非空**坑，抓起全部石子，沿序号递增方向**每坑播 1 子**（跳过对方仓，经过自己仓要落子）；
 *  · 最后一子落进**自己仓** ⇒ 同回合再走一次；
 *  · 最后一子落进**自己空坑**、且正对面的对方坑非空 ⇒ **收成**：自己最后一子 + 对面全部石子进自己仓；
 *  · 一方六坑全空即结束：双方剩余石子归各自仓，仓多者胜（相等和棋）。
 *
 * 玩家先手（下方 0..5，按左→右点击）；AI 执上方 7..12。
 * 自测：KALAHTEST（初始 12×4 / 播种 / 进仓连走 / 对面收成 / 终局清盘与胜负 / 确定性）。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const PIT_COUNT: number = 6;
const P_START: number = 0;
const P_STORE: number = 6;
const A_START: number = 7;
const A_STORE: number = 13;
const CELLS: number = 14;

@Component
export struct GKalah {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private pits: number[] = [];
  @State private turn: number = 0;            // 0 玩家 / 1 AI
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private lastFrom: number = -1;
  @State private lastTo: number = -1;
  @State private tickN: number = 0;

  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private extraTurn: boolean = false;
  private snaps: number[][] = [];

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.startedAt = Date.now();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.cancelAi(); this.reset(); this.startedAt = Date.now(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  // ───────── 规则 ─────────

  private initPits(): number[] {
    const p: number[] = [];
    for (let i = 0; i < CELLS; i++) {
      p.push((i === P_STORE || i === A_STORE) ? 0 : 4);
    }
    return p;
  }

  private sumPits(p: number[], from: number, to: number): number {
    let s: number = 0;
    for (let i = from; i <= to; i++) { s += p[i]; }
    return s;
  }

  private ownStore(turn: number): number { return turn === 0 ? P_STORE : A_STORE; }
  private oppStore(turn: number): number { return turn === 0 ? A_STORE : P_STORE; }

  /** 在棋盘 p 上执行一次播种；返回 {extra, captured, endIdx} 用数组编码：[extra(0/1), captured, lastIdx] */
  private sow(p: number[], from: number, turn: number): number[] {
    let n: number = p[from];
    p[from] = 0;
    let idx: number = from;
    const skip: number = this.oppStore(turn);
    while (n > 0) {
      idx = (idx + 1) % CELLS;
      if (idx === skip) { continue; }
      p[idx] = p[idx] + 1;
      n = n - 1;
    }
    let extra: number = 0;
    let captured: number = 0;
    const store: number = this.ownStore(turn);
    const lo: number = turn === 0 ? P_START : A_START;
    const hi: number = turn === 0 ? P_START + PIT_COUNT - 1 : A_START + PIT_COUNT - 1;
    if (idx === store) {
      extra = 1;
    } else if (idx >= lo && idx <= hi && p[idx] === 1) {
      const opp: number = CELLS - 2 - idx;   // 0↔12, 1↔11, ... 5↔7
      if (opp >= 0 && opp < CELLS && opp !== store && opp !== idx && p[opp] > 0) {
        captured = p[opp] + 1;
        p[store] = p[store] + captured;
        p[idx] = 0;
        p[opp] = 0;
      }
    }
    return [extra, captured, idx];
  }

  private sideEmpty(p: number[], turn: number): boolean {
    const lo: number = turn === 0 ? P_START : A_START;
    return this.sumPits(p, lo, lo + PIT_COUNT - 1) === 0;
  }

  private sweep(p: number[]): void {
    for (let i = 0; i < PIT_COUNT; i++) {
      p[P_STORE] = p[P_STORE] + p[P_START + i];
      p[P_START + i] = 0;
      p[A_STORE] = p[A_STORE] + p[A_START + i];
      p[A_START + i] = 0;
    }
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cancelAi();
    this.pits = this.initPits();
    this.turn = 0;
    this.over = false;
    this.lastFrom = -1;
    this.lastTo = -1;
    this.snaps = [];
    this.msg = TG('你先走：点下方任意一个坑');
    this.tickN++;
  }

  private mySide(): number {
    if (!LanMatch.isActive()) { return 0; }
    return LanMatch.mySide() === Side.HOST ? 0 : 1;
  }

  private canTap(): boolean {
    if (this.over) { return false; }
    if (LanMatch.isActive()) { return LanMatch.myTurn() && this.turn === this.mySide(); }
    return this.turn === 0;
  }

  private tapPit(i: number): void {
    if (!this.canTap()) { return; }
    const side: number = this.mySide();
    const lo: number = side === 0 ? P_START : A_START;
    if (i < lo || i > lo + PIT_COUNT - 1) { return; }
    if (this.pits[i] === 0) { this.msg = TG('这个坑是空的'); this.tickN++; return; }
    this.snaps.push(this.pits.slice());
    const p: number[] = this.pits.slice();
    const r: number[] = this.sow(p, i, side);
    this.pits = p;
    this.lastFrom = i;
    this.lastTo = r[2];
    if (LanMatch.isActive()) {
      if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
      console.info('KALAHNET send=m' + String(i));
      LanMatch.record('m' + String(i));
    }
    Haptics.tap();
    if (r[1] > 0) { this.msg = TG('收成！') + ' +' + String(r[1]); }
    else if (r[0] === 1) { this.msg = TG('落进自己的仓，再走一次'); }
    else { this.msg = TG('轮到对手'); }
    this.turn = side;
    this.tickN++;
    this.afterMove(side, r[0] === 1);
  }

  /** 联机：应用对方的一手 m<坑号> */
  private applyRemote(d: string): void {
    console.info('KALAHNET recv=' + d);
    if (this.over || !LanMatch.isActive()) { return; }
    const body: string = d.startsWith('m') ? d.substring(1) : d;
    const from: number = Number.parseInt(body, 10);
    if (isNaN(from)) { return; }
    const mover: number = this.turn;
    const lo: number = mover === 0 ? P_START : A_START;
    if (from < lo || from > lo + PIT_COUNT - 1 || this.pits[from] === 0) { return; }
    const p: number[] = this.pits.slice();
    const r: number[] = this.sow(p, from, mover);
    this.pits = p;
    this.lastFrom = from;
    this.lastTo = r[2];
    this.tickN++;
    this.afterMove(mover, r[0] === 1);
  }

  private afterMove(mover: number, extra: boolean): void {
    // 终局判定
    if (this.sideEmpty(this.pits, 0) || this.sideEmpty(this.pits, 1)) {
      const p: number[] = this.pits.slice();
      this.sweep(p);
      this.pits = p;
      this.finish();
      return;
    }
    if (extra) {
      this.turn = mover;
      if (mover === 1 && !LanMatch.isActive()) { this.scheduleAi(320); }
      else if (mover === this.mySide()) { this.msg = TG('再走一次：选一个坑'); }
      else { this.msg = TG('轮到对手'); }
      return;
    }
    this.turn = mover === 0 ? 1 : 0;
    if (LanMatch.isActive()) {
      this.msg = this.turn === this.mySide() ? TG('轮到你了') : TG('轮到对手');
      return;
    }
    if (this.turn === 1) { this.scheduleAi(320); }
    else { this.msg = TG('轮到你了'); }
  }

  private finish(): void {
    this.over = true;
    const ps: number = this.pits[P_STORE];
    const as: number = this.pits[A_STORE];
    this.msg = ps > as ? TG('你赢了！') : (ps === as ? TG('和棋') : TG('对手赢了'));
    this.tickN++;
    if (this.testing) { return; }
    const res: GameResult = {
      gameId: 'kalah', solved: ps > as, score: ps * 10, durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  // ───────── AI ─────────

  private scheduleAi(delay: number): void {
    if (this.testing || this.over || LanMatch.isActive()) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  /** 在给定棋盘上评估「走坑 from」对当前行动方的收益（仓差变化 + 连走奖励） */
  private evalMove(p0: number[], from: number, turn: number): number {
    const p: number[] = p0.slice();
    const before: number = p[this.ownStore(turn)] - p[this.oppStore(turn)];
    const r: number[] = this.sow(p, from, turn);
    const after: number = p[this.ownStore(turn)] - p[this.oppStore(turn)];
    return (after - before) * 10 + r[0] * 6;
  }

  private bestFor(p0: number[], turn: number, diff: number): number {
    const lo: number = turn === 0 ? P_START : A_START;
    let best: number = -1;
    let bestScore: number = -1e9;
    for (let i = lo; i < lo + PIT_COUNT; i++) {
      if (p0[i] === 0) { continue; }
      let sc: number = this.evalMove(p0, i, turn);
      if (diff === 2) {
        // 困难：再看对手最佳应手（扣分）
        const p: number[] = p0.slice();
        const r: number[] = this.sow(p, i, turn);
        if (r[0] === 0) {
          let oppBest: number = 0;
          const olo: number = turn === 0 ? A_START : P_START;
          for (let j = olo; j < olo + PIT_COUNT; j++) {
            if (p[j] === 0) { continue; }
            const v: number = this.evalMove(p, j, turn === 0 ? 1 : 0);
            if (v > oppBest) { oppBest = v; }
          }
          sc = sc - oppBest * 0.8;
        }
      } else if (diff === 0) {
        // 简单：在前 2 个可走坑里轮流
        if (best < 0) { best = i; bestScore = sc; continue; }
        if (sc > bestScore) { best = i; bestScore = sc; }
        if (i - lo >= 1 && best >= lo) { return best; }
      }
      if (sc > bestScore) { bestScore = sc; best = i; }
    }
    return best;
  }

  private aiStep(): void {
    if (this.over || this.turn !== 1) { return; }
    const diff: number = GameDiff.of('kalah');
    const t0: number = Date.now();
    const from: number = this.bestFor(this.pits, 1, diff);
    if (from < 0) { this.afterMove(0, false); return; }
    const p: number[] = this.pits.slice();
    const r: number[] = this.sow(p, from, 1);
    console.info('KALAHAI diff=' + String(diff) + ' from=' + String(from)
      + ' cap=' + String(r[1]) + ' extra=' + String(r[0]) + ' ms=' + String(Date.now() - t0));
    this.pits = p;
    this.lastFrom = from;
    this.lastTo = r[2];
    this.tickN++;
    if (r[1] > 0) { this.msg = TG('对手收成') + ' +' + String(r[1]); }
    else { this.msg = TG('轮到你了'); }
    Haptics.tap();
    this.afterMove(1, r[0] === 1);
  }

  // ───────── 提示/自测 ─────────

  /** 本地悔棋：回到自己上一手之前（含 AI 的应手） */
  private undoMove(): void {
    if (this.snaps.length === 0) {
      this.msg = TG('还没有可悔的棋');
      this.tickN++;
      return;
    }
    this.cancelAi();
    const last: number[] = this.snaps.pop() as number[];
    this.pits = last.slice();
    this.turn = 0;
    this.over = false;
    this.lastFrom = -1;
    this.lastTo = -1;
    this.msg = TG('已悔棋，回到你走之前');
    this.tickN++;
  }

  private hint(): void {
    if (this.over || this.turn !== this.mySide()) { return; }
    const side: number = this.mySide();
    const diff: number = GameDiff.of('kalah');
    const from: number = this.bestFor(this.pits, side, diff);
    if (from < 0) { return; }
    this.lastFrom = from;
    this.msg = TG('建议：') + this.whyText(from, side);
    this.tickN++;
  }

  private whyText(from: number, side: number): string {
    const p: number[] = this.pits.slice();
    const r: number[] = this.sow(p, from, side);
    return this.kalahWhyText(r[0], r[1]);
  }

  /** RC654：只报sow可验证的连走/收成；其他走法不再承诺多进仓，统一中性评估句。 */
  private kalahWhyText(extra: number, captured: number): string {
    if (captured > 0) { return TG('这一手能收成对方的石子'); }
    if (extra === 1) { return TG('这一手落进自己的仓，可以连走'); }
    return TG('这是当前评估给出的选择');
  }

  private runSelfTest(): void {
    this.testing = true;
    // 1) 初始：12 坑各 4，两仓 0
    const p0: number[] = this.initPits();
    let ok1: boolean = p0[P_STORE] === 0 && p0[A_STORE] === 0;
    for (let i = 0; i < CELLS; i++) {
      if (i === P_STORE || i === A_STORE) { continue; }
      if (p0[i] !== 4) { ok1 = false; }
    }
    const t1: boolean = ok1;

    // 2) 播种：玩家坑 0 的 4 子 → 坑 1..4 各 +1，坑 0 归零，最后一子落坑 4（不连走、不收成）
    const p1: number[] = this.initPits();
    const r1: number[] = this.sow(p1, 0, 0);
    const t2: boolean = p1[0] === 0 && p1[1] === 5 && p1[2] === 5 && p1[3] === 5 && p1[4] === 5
      && p1[5] === 4 && r1[0] === 0 && r1[2] === 4 && r1[1] === 0;

    // 3) 落进自己的仓 ⇒ 连走：玩家坑 5 放 2 子 → 第 1 子进仓(6)、第 2 子进对手坑 7
    const p2: number[] = this.initPits();
    p2[5] = 1;
    const r2: number[] = this.sow(p2, 5, 0);
    const t3: boolean = r2[0] === 1 && r2[2] === P_STORE && p2[P_STORE] === 1;

    // 4) 对面收成：玩家坑 3 只有 1 子，坑 4 空，对面坑 8 有 5 子
    const p3: number[] = [];
    for (let i = 0; i < CELLS; i++) { p3.push(0); }
    p3[3] = 1; p3[8] = 5; p3[6] = 2; p3[13] = 1;
    const r3: number[] = this.sow(p3, 3, 0);
    const t4: boolean = r3[2] === 4 && r3[1] === 6 && p3[P_STORE] === 8 && p3[4] === 0 && p3[8] === 0;

    // 5) 终局清盘：玩家只剩坑 5 一子，这一子直接落进自己的仓（6）⇒ 玩家六坑全空 ⇒ 清盘
    //    （原先误设坑 0=1：播完石子停在坑 1，六坑并不空 —— 真机 t5=false 抓到的用例错）
    const p4: number[] = [];
    for (let i = 0; i < CELLS; i++) { p4.push(0); }
    p4[5] = 1; p4[7] = 3; p4[A_STORE] = 2;
    const r5: number[] = this.sow(p4, 5, 0);
    const emptyP: boolean = this.sumPits(p4, P_START, P_START + PIT_COUNT - 1) === 0;
    this.sweep(p4);
    const t5: boolean = r5[0] === 1 && emptyP && p4[P_STORE] === 1 && p4[A_STORE] === 5 && p4[7] === 0
      && (p4[P_STORE] + p4[A_STORE] === 6);

    // 6) 确定性：同一局面、同一走法，两次播种结果逐格一致
    const a: number[] = this.initPits();
    const b: number[] = this.initPits();
    this.sow(a, 2, 0); this.sow(b, 2, 0);
    let same: boolean = true;
    for (let i = 0; i < CELLS; i++) { if (a[i] !== b[i]) { same = false; break; } }
    const t6: boolean = same;

    // 7) 悔棋快照：存盘 → 改盘 → 还原逐格一致
    const keep3: number[] = this.pits.slice();
    const snap: number[] = this.pits.slice();
    this.pits[0] = 99;
    this.pits = snap.slice();
    let back: boolean = true;
    for (let i = 0; i < CELLS; i++) { if (this.pits[i] !== keep3[i]) { back = false; break; } }
    const t7: boolean = back;

    // 8) 难度路由
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('kalah') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('kalah') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t8: boolean = hardOk && easyOk;
    const t9: boolean = this.kalahWhyText(0, 0) === TG('这是当前评估给出的选择')
      && this.kalahWhyText(1, 0) === TG('这一手落进自己的仓，可以连走')
      && this.kalahWhyText(0, 3) === TG('这一手能收成对方的石子')
      && this.kalahWhyText(1, 3) === TG('这一手能收成对方的石子');

    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9;
    console.info('KALAHTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3)
      + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6)
      + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t9=' + String(t9));
  }

  private hintLines(): string[] {
    const full: string = TG('上排：对手六坑（左为对手仓）　下排：你的六坑（右为你的仓）');
    const parts: string[] = full.split('　');
    if (parts.length >= 2) { return [parts[0], parts[1]]; }
    return [full, ''];
  }

  // ───────── 界面 ─────────

  @Builder
  private pitButton(i: number, mine: boolean) {
    Button() {
      // RC654：带标签Button的默认标签样式会把小坑数字4裁成三角；改自定义Text子项，只修渲染。
      Text(String(this.pits[i]))
        .fontSize(FontSize.md).fontWeight(FontWeight.Bold)
        .fontColor(mine && this.turn === 0 && !this.over && this.pits[i] > 0
          ? '#FFFFFF' : this.theme.ink)
        .textAlign(TextAlign.Center)
    }
      .backgroundColor(mine && this.turn === 0 && !this.over && this.pits[i] > 0
        ? Palette.violet : Skin.surfaceBg(this.theme.surfaceAlt))
      .borderRadius(Radius.md)
      .height(52)
      .layoutWeight(1)
      .opacity(this.pits[i] === 0 ? 0.45 : 1)
      .onClick(() => {
        if (mine) { this.tapPit(i); }
      })
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(TG('卡拉哈')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('你') + ' ' + String(this.pits[P_STORE]) + ' : ' + String(this.pits[A_STORE]) + ' ' + TG('对手'))
          .fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm)
        .fontColor(this.theme.inkSoft)
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      // 对手行：仓(13) + 坑 7..12
      Row({ space: Space.xs }) {
        Text(String(this.pits[A_STORE]))
          .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(Palette.amber).width(42).textAlign(TextAlign.Center)
        ForEach([7, 8, 9, 10, 11, 12], (i: number) => {
          this.pitButton(i, false)
        }, (i: number) => 'a' + String(i))
      }
      .width('100%')

      // 玩家行：坑 0..5 + 仓(6)
      Row({ space: Space.xs }) {
        ForEach([0, 1, 2, 3, 4, 5], (i: number) => {
          this.pitButton(i, true)
        }, (i: number) => 'p' + String(i))
        Text(String(this.pits[P_STORE]))
          .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(Palette.amber).width(42).textAlign(TextAlign.Center)
      }
      .width('100%')

      // 说明文案拆两行显示（原先一行在手机上把「仓）」单独甩到第二行，§979）
      Text(this.hintLines()[0])
        .fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
        .width('100%').textAlign(TextAlign.Center)
      Text(this.hintLines()[1])
        .fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
        .width('100%').textAlign(TextAlign.Center)
        .visibility(this.hintLines()[1].length > 0 ? Visibility.Visible : Visibility.None)

      Row({ space: Space.sm }) {
        Button(TG('提示')).fontSize(FontSize.sm)
          .backgroundColor(Palette.violet).fontColor('#FFFFFF')
          .height(34).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('悔棋')).fontSize(FontSize.sm)
          .visibility(LanMatch.isActive() ? Visibility.None : Visibility.Visible)
          .backgroundColor(Skin.surfaceBg(this.theme.surfaceAlt))
          .fontColor(Skin.inkColor(this.theme.ink))
          .height(34).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.undoMove(); })
        Button(TG('重开')).fontSize(FontSize.sm)
          .backgroundColor(Skin.surfaceBg(this.theme.surfaceAlt))
          .fontColor(Skin.inkColor(this.theme.ink))
          .height(34).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
