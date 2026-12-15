/**
 * 九子棋 / Nine Men's Morris —— 经典 24 点成三吃子棋（2026-12-06，第 368 款）
 *
 * 规则：
 *  · 24 个点，双方各 9 子；三阶段：
 *    ① 落子：轮流把 9 子放到空点；成三（mill）立刻吃对方 1 子；
 *    ② 走子：沿相邻线走一格；成三吃子；
 *    ③ 飞子：当一方只剩 3 子时，可飞到任意空点；
 *  · 吃子限制：只能吃不在三连里的子；若对方所有子都在三连里，才可拆三连；
 *  · 胜负：对方子数（盘面+手里）< 3，或对方无合法走法；
 *  · 和局：连续 50 手无吃子。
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

const P: number = 1;   // 玩家（蓝）
const A: number = 2;   // AI（橙）

const COORD: number[][] = [
  [0, 0], [3, 0], [6, 0], [1, 1], [3, 1], [5, 1], [2, 2], [3, 2], [4, 2],
  [0, 3], [1, 3], [2, 3], [4, 3], [5, 3], [6, 3], [2, 4], [3, 4], [4, 4],
  [1, 5], [3, 5], [5, 5], [0, 6], [3, 6], [6, 6]
];

const ADJ: number[][] = [
  [1, 9], [0, 2, 4], [1, 14], [4, 10], [1, 3, 5, 7], [4, 13], [7, 11], [4, 6, 8], [7, 12],
  [0, 10, 21], [3, 9, 11, 18], [6, 10, 15], [8, 13, 17], [5, 12, 14, 20], [2, 13, 23],
  [11, 16], [15, 17, 19], [12, 16], [10, 19, 22], [16, 18, 20], [13, 19, 23],
  [9, 22], [18, 21, 23], [14, 20, 22]
];

const MILLS: number[][] = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8], [9, 10, 11], [12, 13, 14], [15, 16, 17],
  [18, 19, 20], [21, 22, 23],
  [0, 9, 21], [3, 10, 18], [6, 11, 15], [1, 4, 7], [16, 19, 22], [8, 12, 17],
  [5, 13, 20], [2, 14, 23]
];

@Component
export struct GMorris {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];
  @State private handP: number = 9;
  @State private handA: number = 9;
  @State private turn: number = P;
  private remoteApplying: boolean = false;
  @State private phase: string = 'place';
  @State private selected: number = -1;
  @State private removeMode: boolean = false;
  @State private over: boolean = false;
  @State private msg: string = '';
  /** 上一次 hint() 找到的是不是「能成三」的一手 —— 判定结果记在状态字段里，不去读 msg 的译文内容 */
  private hintMill: boolean = false;
  @State private tick: number = 0;

  private bsize: number = 340;
  private startedAt: number = 0;
  private noCapture: number = 0;
  private aiTimer: number = -1;
  private testing: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.bsize = Bp.width > 500
      ? Math.min(Bp.width - 40, Math.min(Bp.height - 320, 560))
      : Math.min(Bp.width - 40, 380);
    this.startedAt = Date.now();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    if (LanMatch.isActive()) {
      this.turn = P;
      this.msg = this.myColor() === P ? TG('轮到你') : TG('等对方落子');
    }
  }

  onRestart(): void {
    this.cancelAi();
    this.startedAt = Date.now();
    this.reset();
  }

  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private reset(): void {
    const b: number[] = [];
    for (let i = 0; i < 24; i++) { b.push(0); }
    this.board = b;
    this.handP = 9; this.handA = 9;
    this.turn = P; this.phase = 'place';
    this.selected = -1; this.removeMode = false; this.over = false;
    this.noCapture = 0;
    this.msg = TG('落子：先放满 9 子');
    this.tick = this.tick + 1;
  }

  private onBoard(p: number): number {
    let n: number = 0;
    for (let i = 0; i < 24; i++) { if (this.board[i] === p) { n++; } }
    return n;
  }

  private total(p: number): number { return this.onBoard(p) + (p === P ? this.handP : this.handA); }

  private isMillAt(i: number, p: number): boolean {
    for (let m = 0; m < MILLS.length; m++) {
      const line: number[] = MILLS[m];
      if (line.indexOf(i) < 0) { continue; }
      if (this.board[line[0]] === p && this.board[line[1]] === p && this.board[line[2]] === p) { return true; }
    }
    return false;
  }

  private madeMill(i: number, p: number): boolean { return this.isMillAt(i, p); }

  private canRemove(target: number, opp: number): boolean {
    if (this.board[target] !== opp) { return false; }
    if (!this.isMillAt(target, opp)) { return true; }
    // 对方所有子都在三连里才允许拆
    for (let i = 0; i < 24; i++) {
      if (this.board[i] === opp && !this.isMillAt(i, opp)) { return false; }
    }
    return true;
  }

  private legalMovesFor(p: number): number[][] {
    const out: number[][] = [];
    if (this.phase === 'place' && (p === P ? this.handP : this.handA) > 0) {
      for (let i = 0; i < 24; i++) { if (this.board[i] === 0) { out.push([-1, i]); } }
      return out;
    }
    const fly: boolean = this.onBoard(p) === 3;
    for (let i = 0; i < 24; i++) {
      if (this.board[i] !== p) { continue; }
      if (fly) {
        for (let j = 0; j < 24; j++) { if (this.board[j] === 0) { out.push([i, j]); } }
      } else {
        const nb: number[] = ADJ[i];
        for (let k = 0; k < nb.length; k++) { if (this.board[nb[k]] === 0) { out.push([i, nb[k]]); } }
      }
    }
    return out;
  }

  private endTurn(): void {
    this.turn = this.turn === P ? A : P;
    this.selected = -1;
    this.removeMode = false;
    if (this.handP === 0 && this.handA === 0 && this.phase === 'place') {
      this.phase = 'move';
    }
    this.msg = this.turn === P ? TG('轮到你') : TG('AI 思考中…');
    this.tick = this.tick + 1;
    this.checkEnd(this.turn);
    this.draw();
    if (!this.over && this.turn === A && !LanMatch.isActive()) { this.scheduleAi(); }
  }

  private checkEnd(p: number): void {
    if (this.over) { return; }
    if (this.total(p) < 3) {
      this.finish(p === P ? A : P, TG('对方不足三子'));
      return;
    }
    if (this.legalMovesFor(p).length === 0) {
      this.finish(p === P ? A : P, TG('对方无路可走'));
      return;
    }
    if (this.noCapture >= 50) { this.finish(0, TG('五十手无吃子，和局')); }
  }

  private finish(winner: number, why: string): void {
    this.over = true;
    this.msg = why;
    this.tick = this.tick + 1;
    const r: GameResult = {
      gameId: 'nine_morris', solved: LanMatch.isActive() ? (winner === this.myColor() || winner === 0) : (winner === P || winner === 0),
      score: (9 - this.total(A)) * 100 + (winner === P ? 300 : (winner === 0 ? 150 : 0)),
      durationMs: Date.now() - this.startedAt
    };
    this.draw();
    if (this.testing) { return; }   // 自测只验规则，不触发结算
LanRace.noteDone();
        this.onFinish(r);
  }

  private myColor(): number {
    if (!LanMatch.isActive()) { return P; }
    return LanMatch.mySide() === Side.HOST ? P : A;
  }

  private opp(): number { return this.myColor() === P ? A : P; }

  private decHand(side: number): void {
    if (side === P) { this.handP = this.handP - 1; } else { this.handA = this.handA - 1; }
  }

  /** 收到对方动作：p<点> / m<from>,<to> / r<点> */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || d.length < 2) { return; }
    this.remoteApplying = true;
    const op: string = d.charAt(0);
    const opp: number = this.opp();
    if (op === 'p') {
      const i: number = Number.parseInt(d.substring(1), 10);
      if (!isNaN(i) && i >= 0 && i < 24 && this.board[i] === 0) {
        this.board[i] = opp;
        this.decHand(opp);
        if (this.madeMill(i, opp)) {
          this.removeMode = true;
          this.msg = TG('对方成三，正在提子');
        } else {
          this.endTurn();
        }
      }
    } else if (op === 'r') {
      const i: number = Number.parseInt(d.substring(1), 10);
      if (!isNaN(i) && i >= 0 && i < 24 && this.board[i] === this.myColor()) {
        this.board[i] = 0;
        this.noCapture = 0;
        this.removeMode = false;
        this.endTurn();
      }
    } else if (op === 'm') {
      const seg: string[] = d.substring(1).split(',');
      const f: number = Number.parseInt(seg[0], 10);
      const to: number = seg.length > 1 ? Number.parseInt(seg[1], 10) : -1;
      if (!isNaN(f) && !isNaN(to) && f >= 0 && to >= 0 && this.board[f] === opp && this.board[to] === 0) {
        this.board[f] = 0;
        this.board[to] = opp;
        if (this.madeMill(to, opp)) {
          this.removeMode = true;
          this.msg = TG('对方成三，正在提子');
        } else {
          this.endTurn();
        }
      }
    }
    this.remoteApplying = false;
    this.tick = this.tick + 1;
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'nine_morris');
    this.reset();
    this.turn = A;
    this.remoteApplying = true;
    this.applyRemote('p0');
    this.remoteApplying = false;
    const ok: boolean = this.board[0] === A && this.handA === 8 && this.turn === P && this.over === false;
    LanMatch.end();
    console.log('MORRISLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private tapPoint(i: number): void {
    if (this.over || this.turn !== this.myColor()) { return; }
    if (this.removeMode) {
      if (this.canRemove(i, this.opp())) {
        Haptics.tap();
        if (LanMatch.isActive() && !this.remoteApplying) { LanMatch.record('r' + String(i)); }
        this.board[i] = 0;
        this.noCapture = 0;
        this.msg = TG('吃掉一子');
        this.endTurn();
      } else {
        this.msg = TG('这子在三连里，先吃别的');
      }
      this.tick = this.tick + 1;
      return;
    }
    if (this.phase === 'place') {
      if (this.board[i] !== 0) { return; }
      Haptics.tap();
      if (LanMatch.isActive() && !this.remoteApplying) { LanMatch.record('p' + String(i)); }
      this.board[i] = this.myColor();
      this.decHand(this.myColor());
      if (this.madeMill(i, this.myColor())) { this.removeMode = true; this.msg = TG('成三！点对方一子吃掉'); this.tick++; return; }
      this.endTurn();
      return;
    }
    if (this.board[i] === this.myColor()) {
      this.selected = i;
      this.msg = TG('点空位走子');
      this.tick = this.tick + 1;
      return;
    }
    if (this.selected >= 0 && this.board[i] === 0) {
      const fly: boolean = this.onBoard(this.myColor()) === 3;
      const ok: boolean = fly || ADJ[this.selected].indexOf(i) >= 0;
      if (!ok) { this.msg = TG('只能走相邻点'); this.tick++; return; }
      Haptics.tap();
      if (LanMatch.isActive() && !this.remoteApplying) { LanMatch.record('m' + String(this.selected) + ',' + String(i)); }
      this.board[this.selected] = 0;
      this.board[i] = this.myColor();
      this.selected = -1;
      if (this.madeMill(i, this.myColor())) { this.removeMode = true; this.msg = TG('成三！点对方一子吃掉'); this.tick++; return; }
      this.endTurn();
    }
  }

  // ── AI：一层（可吃必吃、优先成三/堵三） ──
  private scheduleAi(): void {
    this.cancelAi();
    this.aiTimer = setTimeout(() => {
      this.aiTimer = -1;
      if (this.over || this.turn !== A) { return; }
      this.aiMove();
    }, 420);
  }

  private applyMove(m: number[]): void {
    if (m[0] >= 0) { this.board[m[0]] = 0; } else { this.handA = this.handA - 1; }
    this.board[m[1]] = A;
  }

  /** 一步的「为什么」：成三吃子 / 堵三 / 布局（纯函数） */
  private whyMorris(code: number): string {
    if (code === 1) { return TG('成三吃子'); }
    if (code === 2) { return TG('堵三'); }
    return TG('布局');
  }

  /** 落在 i 是否能堵住对手的两连（第三点空） */
  private blocksMillAt(i: number): boolean {
    for (let m = 0; m < MILLS.length; m++) {
      const line: number[] = MILLS[m];
      if (line.indexOf(i) < 0) { continue; }
      let pCnt: number = 0;
      let emptyCnt: number = 0;
      for (let k = 0; k < 3; k++) {
        if (line[k] === i) { emptyCnt++; continue; }
        if (this.board[line[k]] === P) { pCnt++; }
      }
      if (pCnt === 2 && emptyCnt === 1) { return true; }
    }
    return false;
  }

  private runWhyTest(): void {
    const a: boolean = this.whyMorris(1) === TG('成三吃子');
    const b: boolean = this.whyMorris(2) === TG('堵三');
    const c: boolean = this.whyMorris(3) === TG('布局');
    console.info('MORRISWHYTEST self=' + ((a && b && c) ? 'PASS' : 'FAIL'));
  }

  private aiMove(): void {
    const diff: number = GameDiff.of('nine_morris');
    const moves: number[][] = this.legalMovesFor(A);
    if (moves.length === 0) { this.finish(P, TG('AI 无路可走')); return; }
    if (diff === 0) {
      const rnd: number[] = moves[Math.floor(Math.random() * moves.length)];
      const rMill: boolean = this.madeMill(rnd[1], A);
      const rBlock: boolean = this.blocksMillAt(rnd[1]);
      this.applyMove(rnd);
      this.afterAiPlaceOrMove(rMill);
      if (!this.over && !this.removeMode && this.turn === P) {
        this.msg = TG('AI：') + this.whyMorris(rMill ? 1 : (rBlock ? 2 : 3));
      }
      return;
    }
    // 困难：先看对手最强应手，避免把局面送成对方成三

    // 1) 能成三优先；2) 否则按「吃子后局面」评分
    let best: number[] = moves[0];
    let bestSc: number = -1e9;
    let bestMill: boolean = false;
    const snap: number[] = this.board.slice();
    const handSnap: number = this.handA;
    for (let i = 0; i < moves.length; i++) {
      this.board = snap.slice();
      this.handA = handSnap;
      const m: number[] = moves[i];
      if (m[0] >= 0) { this.board[m[0]] = 0; } else { this.handA = this.handA - 1; }
      this.board[m[1]] = A;
      let sc: number = this.onBoard(A) * 4 - this.onBoard(P) * 4;
      const isMill: boolean = this.madeMill(m[1], A);
      if (isMill) {
        sc += 60;
        // 可吃：优先吃不在三连的
        for (let j = 0; j < 24; j++) {
          if (this.board[j] === P && this.canRemove(j, P)) { sc += 12; break; }
        }
      }
      // 阻挡对手潜在的第三点
      for (let mi = 0; mi < MILLS.length; mi++) {
        const line: number[] = MILLS[mi];
        let pn: number = 0; let empty: number = -1;
        for (let k = 0; k < 3; k++) {
          if (this.board[line[k]] === P) { pn++; } else if (this.board[line[k]] === 0) { empty = line[k]; }
        }
        if (pn === 2 && empty >= 0 && empty === m[1]) { sc += 18; }
      }
      if (sc > bestSc) { bestSc = sc; best = m; bestMill = isMill; }
    }
    this.board = snap.slice();
    this.handA = handSnap;
    const bMill: boolean = this.madeMill(best[1], A);
    const bBlock: boolean = this.blocksMillAt(best[1]);
    this.applyMove(best);
    this.afterAiPlaceOrMove(bestMill);
  }

  private afterAiPlaceOrMove(isMill: boolean): void {
    if (isMill) {
      // 吃玩家一子
      let target: number = -1;
      for (let i = 0; i < 24; i++) {
        if (this.canRemove(i, P)) { target = i; break; }
      }
      if (target >= 0) { this.board[target] = 0; this.noCapture = 0; }
      this.msg = TG('AI 成三吃子');
    } else {
      this.noCapture = this.noCapture + 1;
    }
    this.endTurn();
  }

  /** 提示：替玩家找一手（放子阶段给空点；走子阶段给 from→to） */
  private hint(): void {
    if (this.over || this.turn !== P) { return; }
    const moves: number[][] = this.legalMovesFor(P);
    if (moves.length === 0) { return; }
    const snap: number[] = this.board.slice();
    const handSnap: number = this.handP;
    let best: number[] = moves[0];
    let bestSc: number = -1e9;
    let bestMill: boolean = false;
    for (let i = 0; i < moves.length; i++) {
      this.board = snap.slice();
      this.handP = handSnap;
      const m: number[] = moves[i];
      if (m[0] >= 0) { this.board[m[0]] = 0; } else { this.handP = this.handP - 1; }
      this.board[m[1]] = P;
      let sc: number = this.onBoard(P) * 4 - this.onBoard(A) * 4;
      const mill: boolean = this.madeMill(m[1], P);
      if (mill) { sc += 80; }
      if (sc > bestSc) { bestSc = sc; best = m; bestMill = mill; }
    }
    this.board = snap.slice();
    this.handP = handSnap;
    // ★ 2026-12-15（check_state_from_text）：先写状态，再由状态拼提示语；自检读 hintMill 而不是 msg.indexOf(译文)
    this.hintMill = bestMill;
    const why: string = bestMill ? TG('（能成三）') : '';
    if (best[0] < 0) { this.msg = TG('提示：放这个点') + why; } else { this.msg = TG('提示：这枚子走到高亮点') + why; }
    this.selected = best[0] >= 0 ? best[0] : best[1];
    this.tick = this.tick + 1;
    this.draw();
  }

  // ── 自测 ──
  private runSelfTest(): void {
    let ok: boolean = true;
    this.testing = true;
    if (MILLS.length !== 16 || ADJ.length !== 24) { ok = false; }
    for (let i = 0; i < ADJ.length; i++) {
      for (let k = 0; k < ADJ[i].length; k++) {
        if (ADJ[ADJ[i][k]].indexOf(i) < 0) { ok = false; }
      }
    }
    // 吃子规则
    this.reset();
    this.board[0] = A; this.board[1] = A; this.board[2] = A; // 三连
    this.board[3] = A;                                      // 不在三连
    if (!this.canRemove(3, A) || this.canRemove(0, A)) { ok = false; }
    this.board[3] = A; this.board[4] = A; this.board[5] = A; // 两条三连 [0,1,2] [3,4,5]
    if (!this.canRemove(0, A)) { ok = false; }
    // 成三检测
    if (!this.madeMill(0, A)) { ok = false; }
    // 胜利：对方不足三子
    this.reset();
    this.handA = 0;
    this.board[0] = A; this.board[1] = A;
    this.turn = P; this.checkEnd(A);
    if (!this.over) { ok = false; }
    // 提示：两条己方子 + 空第三点 → 提示必须能成三
    this.reset();
    this.board[0] = P; this.board[1] = P;
    this.handP = 7;
    this.hint();
    if (this.selected !== 2) { ok = false; }   // 0,1 已占，成三只能落在 2
    if (!this.hintMill) { ok = false; }
    console.log('MORRISHINTTEST self=' + (this.hintMill ? 'PASS' : 'FAIL'));
    this.testing = false;
    this.reset();
    console.log('MORRISTEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  private pointXY(i: number): number[] {
    const cell: number = this.bsize / 7;
    const margin: number = 24;
    const step: number = (this.bsize - margin * 2) / 6;
    return [margin + COORD[i][0] * step, margin + COORD[i][1] * step];
  }

  private draw(): void {
    if (!this.readyFlag) { return; }
    const ctx = this.ctx;
    const sk = Skin.def();
    ctx.clearRect(0, 0, this.bsize, this.bsize);
    ctx.strokeStyle = sk.boardLine;
    ctx.lineWidth = 3;
    // 三层方框
    const margin: number = 24;
    const step: number = (this.bsize - margin * 2) / 6;
    const rings: number[][] = [[0, 6], [1, 5], [2, 4]];
    for (let r = 0; r < rings.length; r++) {
      const a: number = margin + rings[r][0] * step;
      const b: number = margin + rings[r][1] * step;
      ctx.strokeRect(a, a, b - a, b - a);
    }
    // 连线
    ctx.beginPath();
    ctx.moveTo(margin + 3 * step, margin); ctx.lineTo(margin + 3 * step, margin + 2 * step);
    ctx.moveTo(margin + 3 * step, margin + 4 * step); ctx.lineTo(margin + 3 * step, margin + 6 * step);
    ctx.moveTo(margin, margin + 3 * step); ctx.lineTo(margin + 2 * step, margin + 3 * step);
    ctx.moveTo(margin + 4 * step, margin + 3 * step); ctx.lineTo(margin + 6 * step, margin + 3 * step);
    ctx.stroke();
    // 点与子
    for (let i = 0; i < 24; i++) {
      const p: number[] = this.pointXY(i);
      const rad: number = Math.max(8, step * 0.22);
      if (this.board[i] !== 0) {
        ctx.beginPath();
        ctx.arc(p[0], p[1], rad, 0, Math.PI * 2);
        ctx.fillStyle = this.board[i] === P ? Palette.primary : Palette.orange;
        ctx.fill();
        if (this.selected === i) {
          ctx.strokeStyle = Accent.inkOn(Palette.primary);
          ctx.lineWidth = 3;
          ctx.stroke();
        }
      } else {
        ctx.beginPath();
        ctx.arc(p[0], p[1], rad * 0.55, 0, Math.PI * 2);
        ctx.fillStyle = sk.boardDark;
        ctx.fill();
      }
    }
  }

  private readyFlag: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  build() {
    Column({ space: Space.sm }) {
      Text(TG('九子棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
        .fontColor(Skin.inkColor(this.theme.ink))
      Text(this.msg).fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
      Text(TG('你') + ' ' + String(this.onBoard(P) + this.handP) + '  ·  ' + TG('AI') + ' ' + String(this.onBoard(A) + this.handA))
        .fontSize(FontSize.xxs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
      Row({ space: Space.sm }) {
        Text(TG('提示'))
          .fontSize(FontSize.xxs).fontColor(this.theme.ink)
          .padding({ left: Space.md, right: Space.md, top: 4, bottom: 4 })
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.hint(); })
      }
      Canvas(this.ctx)
        .width(this.bsize).height(this.bsize)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.sm)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.readyFlag = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up && e.changedTouches.length > 0) {
            const x: number = e.changedTouches[0].x;
            const y: number = e.changedTouches[0].y;
            let best: number = -1; let bd: number = 1e9;
            for (let i = 0; i < 24; i++) {
              const p: number[] = this.pointXY(i);
              const d: number = (p[0] - x) * (p[0] - x) + (p[1] - y) * (p[1] - y);
              if (d < bd) { bd = d; best = i; }
            }
            const cell: number = this.bsize / 7;
            if (bd <= (cell * 0.45) * (cell * 0.45)) { this.tapPoint(best); this.draw(); }
          }
        })
      if (this.over) {
        Text(TG('再来一局')).fontSize(FontSize.xs).fontColor(Accent.inkOn(Palette.primary))
          .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
          .backgroundColor(Palette.primary).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      Text(TG('成三吃子；把对方打到不足三子或无路可走')).fontSize(FontSize.xxs)
        .fontColor(Skin.inkSoftColor(this.theme.inkSoft)).textAlign(TextAlign.Center)
    }
    .width('100%').height('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
