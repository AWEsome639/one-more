/**
 * 斗兽棋（Jungle Chess / 野兽棋）—— 人执红（下方）先手，AI 执蓝
 *
 * 规则：
 *  · 7×9 棋盘；中央两片河（x1-2、x4-5，y3-5）；兽穴 (3,0)/(3,8)；陷阱 (2,0)(4,0)(3,1)/(2,8)(4,8)(3,7)；
 *  · 8 子：象8 狮7 虎6 豹5 狼4 狗3 猫2 鼠1；
 *  · 大吃小、同级可互吃；**鼠可吃象**，象不能吃鼠；
 *  · 只有鼠能下水；鼠在水里不能吃岸上的子、岸上的子也不能吃水里的鼠（鼠对鼠除外）；
 *  · 狮/虎可横竖跳过河：河中有鼠则不能跳；落点必须是岸上格，可顺带吃子；
 *  · 陷阱：对方棋子进入我方陷阱后战力为 0（任何子可吃）；
 *  · 进入对方兽穴即胜；吃光对方或对方无子可动亦胜。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const W: number = 7;
const H: number = 9;
const RED: number = 1;
const BLACK: number = -1;
const EMPTY: number = 0;

const RAT: number = 1;
const CAT: number = 2;
const DOG: number = 3;
const WOLF: number = 4;
const LEOPARD: number = 5;
const TIGER: number = 6;
const LION: number = 7;
const ELEPHANT: number = 8;

const EMOJI_JUNGLE: string[] = ['', '🐁', '🐈', '🐕', '🐺', '🐆', '🐯', '🦁', '🐘'];
const CH_RED: string[] = ['', '鼠', '猫', '狗', '狼', '豹', '虎', '狮', '大象'];
const CH_BLACK: string[] = ['', '鼠', '猫', '狗', '狼', '豹', '虎', '狮', '大象'];

const WATER: boolean[] = (() => {
  const a: boolean[] = [];
  for (let i = 0; i < W * H; i++) { a.push(false); }
  const ys: number[] = [3, 4, 5];
  const xs: number[] = [1, 2, 4, 5];
  for (let i = 0; i < ys.length; i++) {
    for (let j = 0; j < xs.length; j++) { a[ys[i] * W + xs[j]] = true; }
  }
  return a;
})();

@Component
export struct GJungle {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];
  @State private turn: number = RED;
  private remoteApplying: boolean = false;
  @State private selected: number = -1;
  @State private targets: number[] = [];
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private boardSize: number = 300;
  @State private lastFrom: number = -1;
  @State private lastTo: number = -1;

  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private timer: number = -1;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.boardSize = this.calcBoard();
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    if (LanMatch.isActive()) {
      this.turn = RED;
      this.msg = this.myColor() === RED ? TG('红方走') : TG('等红方开局');
    }
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); }
  }

  onRestart(): void {
    this.reset();
  }

  private calcBoard(): number {
    const w: number = Bp.width - Space.md * 2;
    const h: number = Bp.height - 340;
    const byH: number = h * 7 / 9;
    const s: number = Math.min(w, byH);
    return s > 200 ? s : 200;
  }

  /** 纯规则自测：结果打 hilog（JUNGLETEST） */
  private runSelfTest(): void {
    this.runWhyTest();
    const saved: number[] = this.board;
    const empty = (): void => {
      const b: number[] = [];
      for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
      this.board = b;
    };
    const has = (ms: number[], j: number): boolean => ms.indexOf(j) >= 0;
    // ① 鼠吃象
    empty();
    this.board[this.idx(0, 5)] = RAT;
    this.board[this.idx(0, 4)] = -ELEPHANT;
    console.log('JUNGLETEST ratEatsElephant=' + (has(this.movesFor(this.idx(0, 5)), this.idx(0, 4)) ? 'PASS' : 'FAIL'));
    // ② 象不能吃鼠
    empty();
    this.board[this.idx(0, 5)] = ELEPHANT;
    this.board[this.idx(0, 4)] = -RAT;
    console.log('JUNGLETEST elephantNoRat=' + (!has(this.movesFor(this.idx(0, 5)), this.idx(0, 4)) ? 'PASS' : 'FAIL'));
    // ③ 只有鼠能下水
    empty();
    this.board[this.idx(0, 3)] = LION;
    console.log('JUNGLETEST lionNoWater=' + (!has(this.movesFor(this.idx(0, 3)), this.idx(1, 3)) ? 'PASS' : 'FAIL'));
    // ④ 水里的鼠不能咬岸
    empty();
    this.board[this.idx(1, 4)] = RAT;
    this.board[this.idx(0, 4)] = -DOG;
    console.log('JUNGLETEST ratWaterNoLand=' + (!has(this.movesFor(this.idx(1, 4)), this.idx(0, 4)) ? 'PASS' : 'FAIL'));
    // ⑤ 狮跳河
    empty();
    this.board[this.idx(0, 3)] = LION;
    console.log('JUNGLETEST lionJump=' + (has(this.movesFor(this.idx(0, 3)), this.idx(3, 3)) ? 'PASS' : 'FAIL'));
    // ⑥ 河里有鼠，狮不能跳
    empty();
    this.board[this.idx(0, 3)] = LION;
    this.board[this.idx(1, 3)] = -RAT;
    console.log('JUNGLETEST jumpBlocked=' + (!has(this.movesFor(this.idx(0, 3)), this.idx(3, 3)) ? 'PASS' : 'FAIL'));
    // ⑦ 陷阱里的敌子可被小吃
    empty();
    this.board[this.idx(3, 7)] = -LION;   // 红方陷阱
    this.board[this.idx(3, 6)] = DOG;
    console.log('JUNGLETEST trap=' + (has(this.movesFor(this.idx(3, 6)), this.idx(3, 7)) ? 'PASS' : 'FAIL'));
    this.board = saved;
  }

  private reset(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; }
    const b: number[] = [];
    for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
    // 黑方（上）
    b[0] = -LION;
    b[6] = -TIGER;
    b[1 * W + 1] = -DOG;
    b[1 * W + 5] = -CAT;
    b[2 * W + 0] = -RAT;
    b[2 * W + 2] = -LEOPARD;
    b[2 * W + 4] = -WOLF;
    b[2 * W + 6] = -ELEPHANT;
    // 红方（下）
    b[8 * W + 0] = LION;
    b[8 * W + 6] = TIGER;
    b[7 * W + 1] = DOG;
    b[7 * W + 5] = CAT;
    b[6 * W + 0] = RAT;
    b[6 * W + 2] = LEOPARD;
    b[6 * W + 4] = WOLF;
    b[6 * W + 6] = ELEPHANT;
    this.board = b;
    this.turn = RED;
    this.selected = -1;
    this.targets = [];
    this.over = false;
    this.lastFrom = -1;
    this.lastTo = -1;
    this.msg = TG('你执红先行');
    this.startedAt = Date.now();
    this.scheduleDraw();
  }

  private xOf(i: number): number { return i % W; }
  private yOf(i: number): number { return Math.floor(i / W); }
  private idx(x: number, y: number): number { return y * W + x; }
  private sideOf(p: number): number { return p > 0 ? RED : (p < 0 ? BLACK : 0); }
  private rankOf(p: number): number { return p > 0 ? p : -p; }

  private isDen(i: number, side: number): boolean {
    return i === (side === RED ? 0 : 0) ? false : (i === this.idx(3, side === RED ? 8 : 0));
  }

  private inTrap(i: number, owner: number): boolean {
    const x: number = this.xOf(i);
    const y: number = this.yOf(i);
    if (owner === RED) { return (y === 8 && (x === 2 || x === 4)) || (y === 7 && x === 3); }
    return (y === 0 && (x === 2 || x === 4)) || (y === 1 && x === 3);
  }

  private inDen(i: number, side: number): boolean {
    return i === this.idx(3, side === RED ? 8 : 0);
  }

  /** 某方某子的有效战力（含陷阱归零） */
  private power(p: number, at: number): number {
    const side: number = this.sideOf(p);
    if (this.inTrap(at, -side)) { return 0; }
    return this.rankOf(p);
  }

  /** 攻击方能否吃目标（target 格） */
  private canCapture(attacker: number, from: number, target: number): boolean {
    const t: number = this.board[target];
    if (t === EMPTY) { return true; }
    if (this.sideOf(t) === this.sideOf(attacker)) { return false; }
    const atkWater: boolean = WATER[from];
    const tgtWater: boolean = WATER[target];
    if (atkWater && !tgtWater) { return false; }
    if (!atkWater && tgtWater) { return false; }
    const a: number = this.power(attacker, from);
    const d: number = this.power(t, target);
    const ra: number = this.rankOf(attacker);
    const rd: number = this.rankOf(t);
    if (ra === RAT && rd === ELEPHANT) { return true; }
    if (ra === ELEPHANT && rd === RAT) { return false; }
    return a >= d;
  }

  /** 伪合法着法 */
  private movesFor(i: number): number[] {
    const p: number = this.board[i];
    const out: number[] = [];
    if (p === EMPTY) { return out; }
    const side: number = this.sideOf(p);
    const x: number = this.xOf(i);
    const y: number = this.yOf(i);
    const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
    for (let k = 0; k < 4; k++) {
      let nx: number = x + dirs[k][0];
      let ny: number = y + dirs[k][1];
      if (nx < 0 || nx >= W || ny < 0 || ny >= H) { continue; }
      let j: number = this.idx(nx, ny);
      if (this.inDen(j, side)) { continue; }
      // 狮虎跳河
      if (WATER[j] && (this.rankOf(p) === LION || this.rankOf(p) === TIGER)) {
        let blocked: boolean = false;
        let sx: number = nx;
        let sy: number = ny;
        while (sx >= 0 && sx < W && sy >= 0 && sy < H && WATER[this.idx(sx, sy)]) {
          const q: number = this.board[this.idx(sx, sy)];
          if (q !== EMPTY && this.rankOf(q) === RAT) { blocked = true; }
          sx += dirs[k][0];
          sy += dirs[k][1];
        }
        if (blocked || sx < 0 || sx >= W || sy < 0 || sy >= H) { continue; }
        j = this.idx(sx, sy);
        if (this.inDen(j, side)) { continue; }
        if (this.canCapture(p, i, j)) { out.push(j); }
        continue;
      }
      if (WATER[j] && this.rankOf(p) !== RAT) { continue; }
      if (this.canCapture(p, i, j)) { out.push(j); }
    }
    return out;
  }

  private allMoves(side: number): number[][] {
    const out: number[][] = [];
    for (let i = 0; i < this.board.length; i++) {
      if (this.sideOf(this.board[i]) !== side) { continue; }
      const ms: number[] = this.movesFor(i);
      for (let k = 0; k < ms.length; k++) { out.push([i, ms[k]]); }
    }
    return out;
  }

  private doMove(from: number, to: number): void {
    if (LanMatch.isPaused()) { return; }
    if (LanMatch.isActive() && !this.remoteApplying && this.turn === this.myColor()) {
      LanMatch.record(String(from) + ',' + String(to));
    }
    const p: number = this.board[from];
    const cap: number = this.board[to];
    this.board[to] = p;
    this.board[from] = EMPTY;
    this.lastFrom = from;
    this.lastTo = to;
    // 进对方兽穴即胜
    if (this.inDen(to, -this.sideOf(p))) {
      this.endGame(this.sideOf(p) === RED);
      return;
    }
    this.turn = -this.turn;
    this.selected = -1;
    this.targets = [];
    // 对方无子 / 无着法
    let alive: number = 0;
    for (let i = 0; i < this.board.length; i++) {
      if (this.sideOf(this.board[i]) === this.turn) { alive++; }
    }
    if (alive === 0) { this.endGame(this.sideOf(p) === RED); return; }
    if (this.allMoves(this.turn).length === 0) { this.endGame(this.sideOf(p) === RED); return; }
    this.msg = this.turn === RED ? TG('红方走') : TG('蓝方走');
    this.scheduleDraw();
    if (this.turn === BLACK && !LanMatch.isActive()) {
      this.timer = setTimeout(() => { this.timer = -1; this.aiMove(); }, 900);
    }
  }

  private endGame(redWin: boolean): void {
    this.over = true;
    this.msg = (LanMatch.isActive() ? (redWin === (this.myColor() === RED)) : redWin) ? TG('你赢了') : TG('你输了');
    this.scheduleDraw();
    const r: GameResult = {
      gameId: 'jungle',
      solved: LanMatch.isActive() ? (redWin === (this.myColor() === RED)) : redWin,
      score: (LanMatch.isActive() ? (redWin === (this.myColor() === RED)) : redWin) ? 320 : 30,
      durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  /** 提示：红方最优一步（吃子优先 + 逼近黑穴） */
  private hint(): void {
    if (this.over) { return; }
    const moves: number[][] = this.allMoves(1);
    if (moves.length === 0) { return; }
    let best: number[] = moves[0];
    let bestSc: number = -1e9;
    for (let k = 0; k < moves.length; k++) {
      const to: number = moves[k][1];
      const cap: number = this.board[to];
      let sc: number = 0;
      if (cap !== EMPTY) { sc += this.rankOf(cap) * 10; }
      const dx: number = Math.abs(this.xOf(to) - 3);
      const dy: number = Math.abs(this.yOf(to) - 0);
      sc -= (dx + dy) * 2;
      if (sc > bestSc) { bestSc = sc; best = moves[k]; }
    }
    const cap: number = this.board[best[1]];
    this.selected = best[0];
    this.targets = [best[1]];
    this.lastFrom = best[0];
    this.lastTo = best[1];
    this.msg = this.jungleHintText(cap !== EMPTY);
    this.scheduleDraw();
  }

  /** 困难档：两层（黑走→红最佳应手），用棋盘副本，无 undo */
  private search2(moves: number[][]): number[] {
    const start: number = Date.now();
    let best: number[] = moves[0];
    let bestSc: number = -1000000;
    for (let k = 0; k < moves.length; k++) {
      const saved: number[] = this.board.slice();
      const pc: number = this.board[moves[k][0]];
      this.board[moves[k][1]] = pc;
      this.board[moves[k][0]] = EMPTY;
      const reps: number[][] = this.allMoves(1);
      let worst: number = 1000000;
      if (reps.length === 0) {
        worst = 500000;
      } else {
        for (let q = 0; q < reps.length; q++) {
          const s2: number[] = this.board.slice();
          const qc: number = this.board[reps[q][0]];
          this.board[reps[q][1]] = qc;
          this.board[reps[q][0]] = EMPTY;
          let sc: number = 0;
          for (let i2 = 0; i2 < this.board.length; i2++) {
            const p2: number = this.board[i2];
            if (p2 === EMPTY) { continue; }
            sc += p2 > 0 ? -this.rankOf(p2) : this.rankOf(p2);
          }
          if (reps[q][1] === this.idx(3, 0)) { sc = -500000; }
          this.board = s2;
          if (sc < worst) { worst = sc; }
        }
      }
      this.board = saved;
      const myRank: number = this.rankOf(pc);
      worst += myRank * 0.01;
      if (worst > bestSc) { bestSc = worst; best = moves[k]; }
    }
    console.log('AISEARCH jungle depth=2 ms=' + (Date.now() - start) + ' score=' + bestSc);
    return best;
  }

  /** RC658：hint能提子报真实吃子；否则只报当前评估选择，不再主观承诺“占好位置”。 */
  private jungleHintText(canCapture: boolean): string {
    if (canCapture) { return TG('提示：可以吃子'); }
    return TG('提示：') + TG('这是当前评估给出的选择');
  }

  /** 这一步的「为什么」：入穴 / 鼠吃象 / 吃子 / 跳河 / 逼近 / 调整 */
  private whyJungle(code: number): string {
    if (code === 1) { return TG('进入兽穴获胜'); }
    if (code === 2) { return TG('鼠吃象'); }
    if (code === 3) { return TG('吃子'); }
    if (code === 4) { return TG('跳过河'); }
    if (code === 5) { return TG('逼近兽穴'); }
    return TG('调整位置');
  }

  private whyCode(from: number, to: number): number {
    if (this.inDen(to, RED)) { return 1; }
    const cap: number = this.board[to];
    const pc: number = this.board[from];
    if (cap !== EMPTY) {
      if (this.rankOf(pc) === 1 && this.rankOf(cap) === 8) { return 2; }
      return 3;
    }
    if (Math.abs(this.xOf(from) - this.xOf(to)) > 1 || Math.abs(this.yOf(from) - this.yOf(to)) > 1) { return 4; }
    const before: number = Math.abs(this.xOf(from) - 3) + Math.abs(this.yOf(from) - 8);
    const after: number = Math.abs(this.xOf(to) - 3) + Math.abs(this.yOf(to) - 8);
    return after < before ? 5 : 6;
  }

  private aiDo(from: number, to: number): void {
    const code: number = this.whyCode(from, to);
    this.doMove(from, to);
    if (!this.over) { this.msg = TG('AI：') + this.whyJungle(code); }
  }

  private runWhyTest(): void {
    const a: boolean = this.whyJungle(1) === TG('进入兽穴获胜');
    const b: boolean = this.whyJungle(2) === TG('鼠吃象');
    const c: boolean = this.whyJungle(3) === TG('吃子');
    const d: boolean = this.whyJungle(4) === TG('跳过河');
    const e: boolean = this.whyJungle(5) === TG('逼近兽穴');
    const f: boolean = this.whyJungle(6) === TG('调整位置');
    const g: boolean = this.jungleHintText(true) === TG('提示：可以吃子')
      && this.jungleHintText(false) === TG('提示：') + TG('这是当前评估给出的选择');
    console.info('JUNGLEWHYTEST self=' + ((a&&b&&c&&d&&e&&f&&g) ? 'PASS' : 'FAIL'));
  }

  private aiMove(): void {
    if (this.over) { return; }
    const diff: number = GameDiff.of('jungle');
    console.log('AIDIFF jungle ' + diff);
    const moves: number[][] = this.allMoves(BLACK);
    if (moves.length === 0) { this.endGame(true); return; }
    if (diff === 2) {
      const b2: number[] = this.search2(moves);
      this.aiDo(b2[0], b2[1]);
      return;
    }
    let best: number[] = diff === 0 ? moves[Math.floor(Math.random() * moves.length)] : moves[0];
    let bestSc: number = -1e9;
    for (let k = 0; k < moves.length; k++) {
      if (diff === 2) {
        const saved: number[] = this.board.slice();
        const pc: number = this.board[moves[k][0]];
        this.board[moves[k][1]] = pc;
        this.board[moves[k][0]] = EMPTY;
        const opp: number[][] = this.allMoves(1);
        let risk: number = 0;
        for (let q = 0; q < opp.length; q++) {
          const tgt: number = this.board[opp[q][1]];
          if (tgt !== EMPTY && this.rankOf(tgt) > risk) { risk = this.rankOf(tgt); }
        }
        this.board = saved;
        let sc2: number = -risk * 8;
        const cap2: number = this.board[moves[k][1]];
        if (cap2 !== EMPTY) { sc2 += this.rankOf(cap2) * 10; }
        if (sc2 > bestSc) { bestSc = sc2; best = moves[k]; }
        continue;
      }
      const to: number = moves[k][1];
      const cap: number = this.board[to];
      let sc: number = 0;
      if (cap !== EMPTY) { sc += this.rankOf(cap) * 10; }
      // 靠近红方兽穴（3,8）
      const dx: number = Math.abs(this.xOf(to) - 3);
      const dy: number = Math.abs(this.yOf(to) - 8);
      sc -= (dx + dy) * 2;
      if (this.inDen(to, RED)) { sc += 10000; }
      if (sc > bestSc) { bestSc = sc; best = moves[k]; }
    }
    this.aiDo(best[0], best[1]);
  }

  /** 我执哪色：单机恒红；联机房主红、加入方蓝 */
  private myColor(): number {
    if (!LanMatch.isActive()) { return RED; }
    return LanMatch.mySide() === Side.HOST ? RED : BLACK;
  }

  /** 收到对方走子：from,to */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || d.length < 2) { return; }
    const parts: string[] = d.split(',');
    if (parts.length < 2) { return; }
    const f: number = Number.parseInt(parts[0], 10);
    const to: number = Number.parseInt(parts[1], 10);
    if (isNaN(f) || isNaN(to) || f < 0 || f >= W * H || to < 0 || to >= W * H) { return; }
    this.remoteApplying = true;
    this.doMove(f, to);
    this.remoteApplying = false;
  }

  /** 联机自测：房主收到蓝方一手 */
  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'jungle');
    this.reset();
    this.turn = BLACK;
    const ms: number[][] = this.allMoves(BLACK);
    let ok: boolean = ms.length > 0;
    if (ok) {
      this.remoteApplying = true;
      this.applyRemote(String(ms[0][0]) + ',' + String(ms[0][1]));
      this.remoteApplying = false;
      ok = this.turn === RED && this.over === false;
    }
    LanMatch.end();
    console.log('JGLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private tap(x: number, y: number): void {
    if (this.over || this.turn !== this.myColor()) { return; }
    const c: number = this.boardSize * Bp.scale() / 7;
    const ix: number = Math.floor(x / c);
    const iy: number = Math.floor(y / c);
    if (ix < 0 || ix >= W || iy < 0 || iy >= H) { return; }
    const i: number = this.idx(ix, iy);
    const p: number = this.board[i];
    if (p !== EMPTY && this.sideOf(p) === this.myColor()) {
      this.selected = i;
      this.targets = this.movesFor(i);
      this.scheduleDraw();
      return;
    }
    if (this.selected >= 0 && this.targets.indexOf(i) >= 0) {
      Haptics.tap();
      this.doMove(this.selected, i);
    }
  }

  private scheduleDraw(): void {
    if (this.ready) { this.draw(); }
  }

  private draw(): void {
    const ctx = this.ctx;
    const s: number = this.boardSize;
    const c: number = s / 7;
    const sk = Skin.def();
    ctx.clearRect(0, 0, s, s);
    for (let y = 0; y < H; y++) {
      for (let x = 0; x < W; x++) {
        const i: number = this.idx(x, y);
        const water: boolean = WATER[i];
        ctx.fillStyle = water ? '#CFE6F3' : sk.boardLight;
        ctx.fillRect(x * c, y * c, c, c);
        ctx.strokeStyle = sk.boardLine;
        ctx.lineWidth = 1;
        ctx.strokeRect(x * c + 0.5, y * c + 0.5, c - 1, c - 1);
        // 兽穴
        if (i === this.idx(3, 0) || i === this.idx(3, 8)) {
          ctx.fillStyle = 'rgba(60,60,60,0.18)';
          ctx.fillRect(x * c + c * 0.2, y * c + c * 0.2, c * 0.6, c * 0.6);
          ctx.fillStyle = '#3A3F4A';
          ctx.font = (c * 0.4) + 'px sans-serif';
          ctx.textAlign = 'center';
          ctx.textBaseline = 'middle';
          ctx.fillText(TG('穴'), x * c + c / 2, y * c + c / 2);
        }
        // 陷阱
        if (this.inTrap(i, RED) || this.inTrap(i, BLACK)) {
          ctx.strokeStyle = 'rgba(200,80,60,0.5)';
          ctx.lineWidth = 2;
          ctx.strokeRect(x * c + c * 0.15, y * c + c * 0.15, c * 0.7, c * 0.7);
        }
      }
    }
    // 最后一步
    if (this.lastFrom >= 0) {
      ctx.fillStyle = 'rgba(255,215,0,0.3)';
      ctx.fillRect((this.lastFrom % W) * c, Math.floor(this.lastFrom / W) * c, c, c);
      ctx.fillRect((this.lastTo % W) * c, Math.floor(this.lastTo / W) * c, c, c);
    }
    // 棋子
    for (let i = 0; i < this.board.length; i++) {
      const p: number = this.board[i];
      if (p === EMPTY) { continue; }
      const x: number = (i % W) * c + c / 2;
      const y: number = Math.floor(i / W) * c + c / 2;
      const red: boolean = p > 0;
      ctx.beginPath();
      ctx.arc(x, y, c * 0.40, 0, Math.PI * 2);
      ctx.fillStyle = red ? sk.pieceWhite : sk.pieceBlack;
      ctx.fill();
      ctx.lineWidth = i === this.selected ? 3 : 2;
      ctx.strokeStyle = i === this.selected ? '#1F6FEB' : (red ? '#C0392B' : '#DDE6F2');
      ctx.stroke();
      ctx.fillStyle = red ? '#C0392B' : '#F3F7FF';
      ctx.font = 'bold ' + (c * 0.44) + 'px sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(EMOJI_JUNGLE[Math.abs(p)], x, y + 1);
    }
    // 可走点
    for (let k = 0; k < this.targets.length; k++) {
      const t: number = this.targets[k];
      ctx.beginPath();
      ctx.arc((t % W) * c + c / 2, Math.floor(t / W) * c + c / 2, c * 0.12, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(31,111,235,0.45)';
      ctx.fill();
    }
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        if (!this.over) {
          Text(TG('提示'))
            .fontSize(FontSize.xs)
            .fontColor(Accent.inkOn(Palette.primary))
            .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
            .backgroundColor(Palette.primary)
            .borderRadius(Radius.full)
            .onClick(() => { Haptics.tap(); this.hint(); })
        }

        Text(this.msg)
          .fontSize(FontSize.sm).fontColor(this.theme.ink)
          .fontWeight(FontWeight.Medium).layoutWeight(1).maxLines(2)
        if (this.over) {
          Text(TG('再来一局'))
            .fontSize(FontSize.xs)
            .fontColor(Accent.inkOn(Palette.primary))
            .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
            .backgroundColor(Palette.primary).borderRadius(Radius.full)
            .onClick(() => { Haptics.tap(); this.reset(); })
        }
      }
      .width('100%')
      Canvas(this.ctx)
        .width(this.boardSize)
        .height(this.boardSize * 9 / 7)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.sm)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up && e.changedTouches.length > 0) {
            this.tap(e.changedTouches[0].x, e.changedTouches[0].y);
          }
        })
      Text(this.over ? this.msg : TG('点自己的棋子，再点蓝点落子'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .width('100%').textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
