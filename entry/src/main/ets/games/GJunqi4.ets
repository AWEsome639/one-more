/**
 * 四国军棋（Four-Player Junqi）—— 4 人两队（0&2 vs 1&3），热座 + 空位 AI
 *
 * 棋盘：十字形 17×17 —— 四个 5×6 大本营（各 30 格）+ 中央 5×5 枢纽；
 * 每方 25 子：司令1/军长1/师长2/旅长2/团长2/营长2/连长3/排长3/工兵3/地雷3/炸弹2/军旗1；
 * 每方 2 个大本营（军旗必在其中一个）、5 个行营（营内不可被吃）；
 * 走子：相邻一格；铁路（枢纽 + 各臂中线）可直线滑行；工兵可沿空格任意拐弯；
 * 地雷/军旗不可动；大本营内棋子不可动；
 * 战斗：大吃小，同级同归于尽；炸弹同归于尽；地雷吃一切（工兵除外）；夺旗则该方出局；
 * 胜负：先让敌方两队都出局的一方获胜。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { I18n, Lang } from '../core/I18n';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const W: number = 17;
const H: number = 17;
const EMPTY: number = 0;

const T_CMD: number = 1;
const T_GEN: number = 2;
const T_DIV: number = 3;
const T_BRI: number = 4;
const T_REG: number = 5;
const T_BAT: number = 6;
const T_COMP: number = 7;
const T_PLA: number = 8;
const T_ENG: number = 9;
const T_MINE: number = 10;
const T_BOMB: number = 11;
const T_FLAG: number = 12;

const J4_NAMES: string[] = ['', '司令', '军长', '师长', '旅长', '团长', '营长', '连长', '排长', '工兵', '地雷', '炸弹', '军旗'];
const J4_POW: number[] = [0, 9, 8, 7, 6, 5, 4, 3, 2, 1, 0, 0, 0];
const J4_COUNT: number[] = [0, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 2, 1];
const J4_COLORS: string[] = ['#D73753', '#027CBB', '#65A30D', '#B26205'];
const CAMP_LOCAL: number[][] = [[1, 1], [1, 3], [2, 2], [3, 1], [3, 3]];

function jOwner(p: number): number { return Math.floor(p / 16) - 1; }
function jType(p: number): number { return p % 16; }
function jPiece(seat: number, t: number): number { return (seat + 1) * 16 + t; }

@Component
export struct GJunqi4 {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private boardSize: number = 300;
  private board: number[] = [];
  private revealed: boolean[] = [];
  private out: boolean[] = [false, false, false, false];
  private armCells: number[][] = [];
  private playable: boolean[] = [];
  private hub: boolean[] = [];
  private camp: boolean[] = [];
  private hq: boolean[] = [];
  private rail: boolean[] = [];
  private selected: number = -1;
  private targets: number[] = [];
  private timer: number = -1;
  private ready: boolean = false;
  private startedAt: number = 0;

  @State private rev: number = 0;
  @State private cur: number = 0;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private uiTick: number = 0;
  @State private hotSeat: boolean = false;
  private remoteApplying: boolean = false;
  private rngState: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    LanMatch.setSetupHandler((_s: number) => { this.reset(); });
    this.boardSize = this.calcBoard();
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    if (LanMatch.isActive()) {
      if (LanMatch.mySide() === Side.HOST) {
        LanMatch.beginSetup(Date.now() % 900000 + 1000);
        this.reset();
      } else {
        LanMatch.requestSetup();
        this.msg = TG('等房主发牌…');
      }
    }
    this.msg = TG('你执红先行');
    this.cur = 0;
    this.scheduleDraw();
  }

  onRestart(): void { this.reset(); }
  private scheduleDraw(): void { if (this.ready) { this.draw(); } }

  private calcBoard(): number {
    const w: number = Bp.width - Space.md * 2;
    const h: number = Bp.height - 300;
    const s: number = Math.min(w, h);
    return s > 200 ? s : 200;
  }

  private idx(x: number, y: number): number { return y * W + x; }
  private xOf(i: number): number { return i % W; }
  private yOf(i: number): number { return Math.floor(i / W); }

  private isTop(x: number, y: number): boolean { return y <= 5 && x >= 6 && x <= 10; }
  private isBottom(x: number, y: number): boolean { return y >= 11 && x >= 6 && x <= 10; }
  private isLeft(x: number, y: number): boolean { return x <= 5 && y >= 6 && y <= 10; }
  private isRight(x: number, y: number): boolean { return x >= 11 && y >= 6 && y <= 10; }
  private isHub(x: number, y: number): boolean { return x >= 6 && x <= 10 && y >= 6 && y <= 10; }

  private localCell(seat: number, r: number, c: number): number {
    let x: number = 0;
    let y: number = 0;
    if (seat === 0) { x = 6 + c; y = 16 - r; }
    else if (seat === 1) { x = r; y = 6 + c; }
    else if (seat === 2) { x = 6 + c; y = r; }
    else { x = 16 - r; y = 6 + c; }
    return this.idx(x, y);
  }

  private seatOfCell(i: number): number {
    const x: number = this.xOf(i);
    const y: number = this.yOf(i);
    if (this.isBottom(x, y)) { return 0; }
    if (this.isLeft(x, y)) { return 1; }
    if (this.isTop(x, y)) { return 2; }
    if (this.isRight(x, y)) { return 3; }
    return -1;
  }

  private buildLayout(): void {
    const pl: boolean[] = [];
    const hb: boolean[] = [];
    const cp: boolean[] = [];
    const hq: boolean[] = [];
    const rl: boolean[] = [];
    for (let i = 0; i < W * H; i++) { pl.push(false); hb.push(false); cp.push(false); hq.push(false); rl.push(false); }
    for (let y = 0; y < H; y++) {
      for (let x = 0; x < W; x++) {
        const i: number = this.idx(x, y);
        const hub: boolean = this.isHub(x, y);
        const arm: boolean = this.isTop(x, y) || this.isBottom(x, y) || this.isLeft(x, y) || this.isRight(x, y);
        if (hub || arm) { pl[i] = true; }
        if (hub) { hb[i] = true; rl[i] = true; }
        if (arm) {
          if ((x === 8 && (this.isTop(x, y) || this.isBottom(x, y))) ||
              (y === 8 && (this.isLeft(x, y) || this.isRight(x, y)))) { rl[i] = true; }
        }
      }
    }
    const arms: number[][] = [];
    for (let s = 0; s < 4; s++) {
      const list: number[] = [];
      for (let r = 0; r < 6; r++) {
        for (let c = 0; c < 5; c++) { list.push(this.localCell(s, r, c)); }
      }
      arms.push(list);
      for (let k = 0; k < CAMP_LOCAL.length; k++) { cp[this.localCell(s, CAMP_LOCAL[k][0], CAMP_LOCAL[k][1])] = true; }
      hq[this.localCell(s, 0, 1)] = true;
      hq[this.localCell(s, 0, 3)] = true;
    }
    this.playable = pl; this.hub = hb; this.camp = cp; this.hq = hq; this.rail = rl; this.armCells = arms;
  }

  private isPlayable(i: number): boolean { return i >= 0 && i < W * H && this.playable[i]; }

  private rnd(): number {
    if (this.rngState === 0) { return Math.random(); }
    let x: number = this.rngState >>> 0;
    x = (x ^ (x << 13)) >>> 0;
    x = (x ^ (x >>> 17)) >>> 0;
    x = (x ^ (x << 5)) >>> 0;
    this.rngState = x === 0 ? 1 : x;
    return this.rngState / 4294967296;
  }

  private reset(): void {
    this.rngState = (LanMatch.isActive() && LanMatch.seedValue() > 0) ? (LanMatch.seedValue() >>> 0) : 0;
    if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; }
    this.buildLayout();
    const b: number[] = this.generateBoard();
    const rv: boolean[] = [];
    for (let i = 0; i < W * H; i++) { rv.push(false); }
    this.board = b;
    this.revealed = rv;
    this.out = [false, false, false, false];
    this.cur = 0;
    this.selected = -1;
    this.targets = [];
    this.over = false;
    this.msg = TG('你执红先行');
    this.startedAt = Date.now();
    this.uiTick = this.uiTick + 1;
    this.scheduleDraw();
  }

  /** 每方 25 子：军旗在随机大本营、地雷靠后、其余随机；30 格留 5 空 */
  /** 纯生成（不碰 UI/计时器）：同一 rngState 必得同一副牌 */
  private generateBoard(): number[] {
    const b: number[] = [];
    for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
    for (let s = 0; s < 4; s++) { this.placeSeat(b, s); }
    return b;
  }

  private placeSeat(b: number[], seat: number): void {
    const cells: number[] = this.armCells[seat];
    const hqCells: number[] = [cells[1], cells[3]];
    const flagAt: number = hqCells[Math.floor(this.rnd() * 2)];
    b[flagAt] = jPiece(seat, T_FLAG);
    // 地雷：优先放在靠后的空位（大本营下一排）
    const backCells: number[] = [];
    for (let r = 1; r <= 3; r++) {
      for (let c = 0; c < 5; c++) {
        const i: number = this.localCell(seat, r, c);
        if (b[i] === EMPTY) { backCells.push(i); }
      }
    }
    for (let k = 0; k < 3; k++) {
      if (backCells.length === 0) { break; }
      const ci: number = Math.floor(this.rnd() * backCells.length);
      const cell: number = backCells[ci];
      backCells.splice(ci, 1);
      b[cell] = jPiece(seat, T_MINE);
    }
    // 其余随机撒在剩余空格
    const emptyCells: number[] = [];
    for (let k = 0; k < cells.length; k++) {
      if (b[cells[k]] === EMPTY) { emptyCells.push(cells[k]); }
    }
    for (let t = 1; t <= 12; t++) {
      if (t === T_FLAG || t === T_MINE) { continue; }
      for (let k = 0; k < J4_COUNT[t]; k++) {
        if (emptyCells.length === 0) { break; }
        const ei: number = Math.floor(this.rnd() * emptyCells.length);
        const cell: number = emptyCells[ei];
        emptyCells.splice(ei, 1);
        b[cell] = jPiece(seat, t);
      }
    }
  }

  private canAttack(from: number, to: number): boolean {
    const p: number = this.board[from];
    if (p === EMPTY) { return false; }
    if (this.camp[from]) { return false; }
    const q: number = this.board[to];
    if (q === EMPTY) { return true; }
    if (jOwner(q) === jOwner(p)) { return false; }
    if (this.camp[to]) { return false; }
    return true;
  }

  private stepTargets(i: number): number[] {
    const out: number[] = [];
    const p: number = this.board[i];
    if (p === EMPTY) { return out; }
    const t: number = jType(p);
    if (t === T_MINE || t === T_FLAG || this.hq[i]) { return out; }
    const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
    for (let d = 0; d < 4; d++) {
      const nx: number = this.xOf(i) + dirs[d][0];
      const ny: number = this.yOf(i) + dirs[d][1];
      const j: number = this.idx(nx, ny);
      if (!this.isPlayable(j)) { continue; }
      if (this.canAttack(i, j)) { out.push(j); }
    }
    return out;
  }

  private railTargets(i: number): number[] {
    const out: number[] = [];
    if (!this.rail[i]) { return out; }
    const p: number = this.board[i];
    const t: number = jType(p);
    if (t === T_MINE || t === T_FLAG || this.hq[i]) { return out; }
    const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
    for (let d = 0; d < 4; d++) {
      let x: number = this.xOf(i) + dirs[d][0];
      let y: number = this.yOf(i) + dirs[d][1];
      while (x >= 0 && x < W && y >= 0 && y < H) {
        const j: number = this.idx(x, y);
        if (!this.isPlayable(j) || !this.rail[j]) { break; }
        if (this.board[j] === EMPTY) { out.push(j); }
        else {
          if (this.canAttack(i, j)) { out.push(j); }
          break;
        }
        x += dirs[d][0];
        y += dirs[d][1];
      }
    }
    return out;
  }

  private engineerTargets(i: number): number[] {
    const out: number[] = [];
    const seen: boolean[] = [];
    for (let k = 0; k < W * H; k++) { seen.push(false); }
    const queue: number[] = [i];
    seen[i] = true;
    const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
    let guard: number = 0;
    while (queue.length > 0 && guard < 245) {
      guard++;
      const c: number = queue[0];
      queue.shift();
      for (let d = 0; d < 4; d++) {
        const nx: number = this.xOf(c) + dirs[d][0];
        const ny: number = this.yOf(c) + dirs[d][1];
        const j: number = this.idx(nx, ny);
        if (!this.isPlayable(j) || seen[j] || !this.rail[j]) { continue; }
        seen[j] = true;
        if (this.board[j] === EMPTY) { queue.push(j); out.push(j); }
        else if (this.canAttack(i, j)) { out.push(j); }
      }
    }
    return out;
  }

  private movesFor(i: number): number[] {
    const out: number[] = this.stepTargets(i);
    const p: number = this.board[i];
    if (p === EMPTY) { return out; }
    const t: number = jType(p);
    const add = (arr: number[]): void => {
      for (let k = 0; k < arr.length; k++) {
        if (out.indexOf(arr[k]) < 0) { out.push(arr[k]); }
      }
    };
    add(this.railTargets(i));
    if (t === T_ENG) { add(this.engineerTargets(i)); }
    return out;
  }

  private allMoves(seat: number): number[][] {
    const out: number[][] = [];
    for (let i = 0; i < W * H; i++) {
      const p: number = this.board[i];
      if (p === EMPTY || jOwner(p) !== seat) { continue; }
      const ms: number[] = this.movesFor(i);
      for (let k = 0; k < ms.length; k++) { out.push([i, ms[k]]); }
    }
    return out;
  }

  /** 1=攻方胜 2=守方胜 3=同归于尽 */
  private resolve(a: number, d: number): number {
    if (d === T_FLAG) { return 1; }
    if (d === T_MINE) { return a === T_ENG ? 1 : 2; }
    if (a === T_BOMB || d === T_BOMB) { return 3; }
    if (J4_POW[a] > J4_POW[d]) { return 1; }
    if (J4_POW[a] < J4_POW[d]) { return 2; }
    return 3;
  }

  private eliminate(seat: number): void {
    if (this.out[seat]) { return; }
    this.out[seat] = true;
    for (let i = 0; i < W * H; i++) {
      const p: number = this.board[i];
      if (p !== EMPTY && jOwner(p) === seat) { this.board[i] = EMPTY; }
    }
  }

  private enemySeats(seat: number): number[] {
    return [(seat + 1) % 4, (seat + 3) % 4];
  }

  private doMove(from: number, to: number): void {
    const p: number = this.board[from];
    const q: number = this.board[to];
    const seat: number = jOwner(p);
    if (q === EMPTY) {
      this.board[to] = p;
      this.board[from] = EMPTY;
      return;
    }
    const dt: number = jType(q);
    const ds: number = jOwner(q);
    const r: number = this.resolve(jType(p), dt);
    if (r === 1) {
      this.board[to] = p;
      this.board[from] = EMPTY;
      this.revealed[to] = true;
      if (dt === T_FLAG) { this.eliminate(ds); }
    } else if (r === 2) {
      this.board[from] = EMPTY;
      this.revealed[to] = true;
    } else {
      this.board[from] = EMPTY;
      this.board[to] = EMPTY;
      if (dt === T_FLAG) { this.eliminate(ds); }
    }
    if (seat >= 0) { this.revealed[to] = this.board[to] !== EMPTY; }
  }

  private teamOut(team: number[]): boolean {
    for (let k = 0; k < team.length; k++) { if (!this.out[team[k]]) { return false; } }
    return true;
  }

  private checkOver(): boolean {
    if (this.teamOut([1, 3])) {
      this.endGame(0);
      return true;
    }
    if (this.teamOut([0, 2])) {
      this.endGame(1);
      return true;
    }
    return false;
  }

  private endGame(winnerTeam: number): void {
    this.over = true;
    const humanWin: boolean = LanMatch.isActive() ? (winnerTeam === this.mySeat() % 2) : (winnerTeam === 0);
    this.msg = humanWin ? TG('你赢了') : TG('你输了');
    this.scheduleDraw();
    const r: GameResult = {
      gameId: 'junqi4', solved: humanWin,
      score: humanWin ? 400 : 40, durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  private mySeat(): number {
    if (!LanMatch.isActive()) { return 0; }
    return LanMatch.mySide() === Side.HOST ? 0 : 2;
  }

  private oppSeat(): number { return (this.mySeat() + 2) % 4; }

  private isAiSeat(n: number): boolean {
    return n !== this.mySeat() && n !== this.oppSeat();
  }

  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || d.length < 2) { return; }
    const seg: string[] = d.split(',');
    if (seg.length < 2) { return; }
    const f: number = Number.parseInt(seg[0], 10);
    const to: number = Number.parseInt(seg[1], 10);
    if (isNaN(f) || isNaN(to)) { return; }
    this.cur = this.oppSeat();
    this.remoteApplying = true;
    this.doMove(f, to);
    this.selected = -1;
    this.targets = [];
    if (this.checkOver()) { this.remoteApplying = false; return; }
    this.advanceTurn();
    this.remoteApplying = false;
    this.scheduleDraw();
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'junqi4');
    LanMatch.beginSetup(777123);
    this.buildLayout();
    this.rngState = 777123;
    const b1: number[] = this.generateBoard();
    this.rngState = 777123;
    const b2: number[] = this.generateBoard();
    let sig1: number = 0;
    let sig2: number = 0;
    let diff: number = -1;
    for (let i = 0; i < b1.length; i++) {
      sig1 = (sig1 * 31 + b1[i] + 7) | 0;
      sig2 = (sig2 * 31 + b2[i] + 7) | 0;
      if (diff < 0 && b1[i] !== b2[i]) { diff = i; }
    }
    const ok: boolean = sig1 === sig2 && sig1 !== 0 && this.isAiSeat(1) && this.isAiSeat(3) && !this.isAiSeat(0) && !this.isAiSeat(2);
    LanMatch.end();
    console.log('J4LANTEST self=' + (ok ? 'PASS' : 'FAIL') + ' a=' + String(sig1) + ' b=' + String(sig2) + ' diff=' + String(diff));
    this.rngState = 0;
    this.reset();
  }

  private advanceTurn(): void {
    if (this.over) { return; }
    let n: number = (this.cur + 1) % 4;
    let guard: number = 0;
    while (this.out[n] && guard < 8) { n = (n + 1) % 4; guard++; }
    this.cur = n;
    this.selected = -1;
    this.targets = [];
    this.uiTick = this.uiTick + 1;
    if (LanMatch.isActive()) {
      if (n === this.mySeat()) {
        this.msg = TG('轮到你');
        this.scheduleDraw();
      } else if (this.isAiSeat(n)) {
        this.msg = TG('对方走棋');
        this.scheduleDraw();
        if (this.timer >= 0) { clearTimeout(this.timer); }
        this.timer = setTimeout(() => { this.timer = -1; this.aiTurn(); }, 450);
      } else {
        this.msg = TG('等对方走棋');
        this.scheduleDraw();
      }
      return;
    }
    if (n === 0 || this.hotSeat) {
      this.msg = TG('轮到你');
      this.scheduleDraw();
    } else {
      this.msg = TG('对方走棋');
      this.scheduleDraw();
      if (this.timer >= 0) { clearTimeout(this.timer); }
      this.timer = setTimeout(() => { this.timer = -1; this.aiTurn(); }, 450);
    }
  }

  private chooseAi(seat: number, hard: boolean): number[] {
    const ms: number[][] = this.allMoves(seat);
    if (ms.length === 0) { return [-1, -1]; }
    let best: number[] = ms[0];
    let bestSc: number = -1e9;
    for (let k = 0; k < ms.length; k++) {
      const from: number = ms[k][0];
      const to: number = ms[k][1];
      const p: number = this.board[from];
      const q: number = this.board[to];
      let sc: number = 0;
      if (q === EMPTY) {
        sc += this.advanceScore(seat, from, to) * 2;
        if (this.camp[to]) { sc += 3; }
      } else {
        const dt: number = jType(q);
        if (!this.revealed[to]) {
          sc += 1;
        } else if (dt === T_FLAG) {
          sc += 1000000;
        } else if (dt === T_MINE) {
          sc += jType(p) === T_ENG ? 30 : -20;
        } else if (dt === T_BOMB) {
          sc -= 8;
        } else {
          const r: number = this.resolve(jType(p), dt);
          sc += r === 1 ? J4_POW[dt] * 4 : (r === 2 ? -14 : -4);
        }
      }
      const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
      for (let d = 0; d < 4; d++) {
        const nx: number = this.xOf(to) + dirs[d][0];
        const ny: number = this.yOf(to) + dirs[d][1];
        const ni: number = this.idx(nx, ny);
        if (!this.isPlayable(ni)) { continue; }
        const np: number = this.board[ni];
        if (np !== EMPTY && jOwner(np) !== seat && this.revealed[ni]) {
          if (J4_POW[jType(np)] >= J4_POW[jType(p)] && jType(np) !== T_FLAG) { sc -= 8; }
        }
      }
      // 只依据「已翻开」的敌子，评估落点是否会被反吃（不偷看暗子）
      if (hard) {
      const orig: number[] = this.board;
      const sim: number[] = orig.slice();
      this.board = sim;
      const self: number = sim[from];
      sim[to] = self;
      sim[from] = EMPTY;
      let risk: number = 0;
      for (let e = 0; e < 4; e++) {
        if (e === seat) { continue; }
        for (let i2 = 0; i2 < W * H; i2++) {
          const ep: number = this.board[i2];
          if (ep === EMPTY || jOwner(ep) !== e || !this.revealed[i2]) { continue; }
          if (this.movesFor(i2).indexOf(to) < 0) { continue; }
          const rr: number = this.resolve(jType(ep), jType(self));
          if (rr === 1) { risk += J4_POW[jType(ep)]; }
          else if (rr === 3) { risk += 2; }
        }
      }
      this.board = orig;
      sc -= risk * 3;
      }
      if (sc > bestSc) { bestSc = sc; best = ms[k]; }
    }
    return best;
  }

  /** 一步的「为什么」：夺旗 / 吃子 / 同归于尽 / 撞上 / 推进 */
  private whyJunqi4(from: number, to: number, q: number): string {
    if (q === EMPTY) { return TG('推进'); }
    const defT: number = jType(q);
    if (defT === T_FLAG) { return TG('夺旗'); }
    const atkAlive: boolean = this.board[from] !== EMPTY;
    const toAlive: boolean = this.board[to] !== EMPTY;
    if (!atkAlive && !toAlive) { return TG('同归于尽'); }
    if (!atkAlive && toAlive) { return TG('吃') + TG(J4_NAMES[defT]); }
    return TG('撞上') + TG(J4_NAMES[defT]);
  }

  private runWhyTest(): void {
    const snap: number[] = this.board.slice();
    this.board[10] = jPiece(0, 9);
    this.board[20] = jPiece(1, T_MINE);
    this.doMove(10, 20);
    const a: boolean = this.whyJunqi4(10, 20, jPiece(1, T_MINE)).indexOf(TG('吃')) >= 0;
    this.board = snap.slice();
    this.board[10] = jPiece(0, 11);
    this.board[20] = jPiece(1, 1);
    this.doMove(10, 20);
    const b: boolean = this.whyJunqi4(10, 20, jPiece(1, 1)).indexOf(TG('同归于尽')) >= 0;
    this.board = snap;
    console.log('J4WHYTEST self=' + ((a && b) ? 'PASS' : 'FAIL') + ' capture=' + String(a) + ' both=' + String(b));
  }

  private aiTurn(): void {
    if (this.over || this.cur === 0) { return; }
    const diff: number = GameDiff.of('junqi4');
    console.log('AIDIFF junqi4 ' + diff);
    if (diff === 0) {
      const rms: number[][] = this.allMoves(this.cur);
      if (rms.length === 0) { this.advanceTurn(); return; }
      const rv: number[] = rms[Math.floor(this.rnd() * rms.length)];
      const qb1: number = this.board[rv[1]];
      this.doMove(rv[0], rv[1]);
      if (this.checkOver()) { return; }
      this.advanceTurn();
      if (!this.over && this.cur === this.mySeat()) {
        this.msg = TG('AI：') + this.whyJunqi4(rv[0], rv[1], qb1);
        this.scheduleDraw();
      }
      return;
    }
    const pick: number[] = this.chooseAi(this.cur, diff === 2);
    if (pick[0] < 0) { this.advanceTurn(); return; }
    const qb2: number = this.board[pick[1]];
    this.doMove(pick[0], pick[1]);
    if (this.checkOver()) { return; }
    this.advanceTurn();
    if (!this.over && this.cur === this.mySeat()) {
      this.msg = TG('AI：') + this.whyJunqi4(pick[0], pick[1], qb2);
      this.scheduleDraw();
    }
  }

  private hint(): void {
    if (this.over || this.cur !== 0) { return; }
    const pick: number[] = this.chooseAi(this.cur, true);
    if (pick[0] < 0) { this.msg = TG('没有可走的棋'); this.scheduleDraw(); return; }
    this.selected = pick[0];
    this.targets = [pick[1]];
    const tgt: number = this.board[pick[1]];
    let why: string = TG('逼近敌旗');
    if (tgt !== EMPTY && jType(tgt) === T_FLAG) { why = TG('夺旗'); }
    else if (tgt !== EMPTY) { why = TG('吃子'); }
    else if (this.camp[pick[1]]) { why = TG('进营'); }
    this.msg = TG('提示：这样走') + ' · ' + why;
    Haptics.tap();
    this.scheduleDraw();
  }

  private advanceScore(seat: number, from: number, to: number): number {
    const enemies: number[] = this.enemySeats(seat);
    let bestD: number = 10000;
    let oldD: number = 10000;
    for (let e = 0; e < enemies.length; e++) {
      const es: number = enemies[e];
      if (this.out[es]) { continue; }
      for (let k = 0; k < this.armCells[es].length; k++) {
        const hc: number = this.armCells[es][k];
        if (!this.hq[hc]) { continue; }
        const d1: number = Math.abs(this.xOf(to) - this.xOf(hc)) + Math.abs(this.yOf(to) - this.yOf(hc));
        const d0: number = Math.abs(this.xOf(from) - this.xOf(hc)) + Math.abs(this.yOf(from) - this.yOf(hc));
        if (d1 < bestD) { bestD = d1; }
        if (d0 < oldD) { oldD = d0; }
      }
    }
    return oldD - bestD;
  }

  private tap(x: number, y: number): void {
    if (LanMatch.isPaused()) { return; }
    if (this.over || this.cur !== 0) { return; }
    const s: number = this.boardSize / 17;
    const ix: number = Math.floor(x / s);
    const iy: number = Math.floor(y / s);
    if (ix < 0 || ix >= W || iy < 0 || iy >= H) { return; }
    const i: number = this.idx(ix, iy);
    if (!this.playable[i]) { return; }
    const p: number = this.board[i];
    if (this.selected >= 0 && this.targets.indexOf(i) >= 0) {
      Haptics.tap();
      if (LanMatch.isActive() && !this.remoteApplying) {
        LanMatch.record(String(this.selected) + ',' + String(i));
      }
      this.doMove(this.selected, i);
      this.selected = -1;
      this.targets = [];
      if (this.checkOver()) { return; }
      this.advanceTurn();
      this.scheduleDraw();
      return;
    }
    if (p !== EMPTY && jOwner(p) === this.cur && (this.hotSeat || this.cur === this.mySeat())) {
      this.selected = i;
      this.targets = this.movesFor(i);
      Haptics.tap();
      this.scheduleDraw();
      return;
    }
    this.selected = -1;
    this.targets = [];
    this.scheduleDraw();
  }

  // ───────────── 绘制 ─────────────

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const s: number = this.boardSize;
    const c: number = s / 17;
    const sk = Skin.def();
    ctx.clearRect(0, 0, s, s);
    ctx.fillStyle = sk.boardLight;
    ctx.fillRect(0, 0, s, s);
    for (let y = 0; y < H; y++) {
      for (let x = 0; x < W; x++) {
        const i: number = this.idx(x, y);
        if (!this.playable[i]) { continue; }
        ctx.fillStyle = this.hub[i] ? sk.boardDark : sk.boardLight;
        ctx.fillRect(x * c, y * c, c, c);
        ctx.strokeStyle = sk.boardLine;
        ctx.lineWidth = 1;
        ctx.strokeRect(x * c, y * c, c, c);
        if (this.camp[i]) {
          ctx.beginPath();
          ctx.arc(x * c + c / 2, y * c + c / 2, c * 0.34, 0, Math.PI * 2);
          ctx.strokeStyle = sk.inkSoft;
          ctx.stroke();
        }
        if (this.hq[i]) {
          ctx.beginPath();
          ctx.arc(x * c + c / 2, y * c + c / 2, c * 0.16, 0, Math.PI * 2);
          ctx.fillStyle = sk.inkSoft;
          ctx.fill();
        }
      }
    }
    if (this.selected >= 0) {
      ctx.fillStyle = 'rgba(80,140,255,0.35)';
      ctx.fillRect(this.xOf(this.selected) * c, this.yOf(this.selected) * c, c, c);
    }
    for (let k = 0; k < this.targets.length; k++) {
      const i: number = this.targets[k];
      ctx.beginPath();
      ctx.arc(this.xOf(i) * c + c / 2, this.yOf(i) * c + c / 2, c * 0.16, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(80,140,255,0.7)';
      ctx.fill();
    }
    for (let i = 0; i < W * H; i++) {
      const p: number = this.board[i];
      if (p === EMPTY) { continue; }
      const seat: number = jOwner(p);
      const t: number = jType(p);
      const cx: number = this.xOf(i) * c + c / 2;
      const cy: number = this.yOf(i) * c + c / 2;
      ctx.beginPath();
      ctx.arc(cx, cy, c * 0.40, 0, Math.PI * 2);
      ctx.fillStyle = J4_COLORS[seat];
      ctx.fill();
      ctx.strokeStyle = '#FFFFFF';
      ctx.lineWidth = 1;
      ctx.stroke();
      ctx.fillStyle = '#FFFFFF';
      ctx.font = `${Math.round(c * 0.38)}px sans-serif`;
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      const showSeat: number = this.hotSeat ? this.cur : 0;
      const hidden: boolean = seat !== showSeat && !this.revealed[i];
      ctx.fillText(hidden ? '?' : J4_NAMES[t], cx, cy);
    }
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.xs }) {
        Text(TG('1人 + AI'))
          .fontSize(FontSize.xs)
          .fontColor(this.hotSeat ? this.theme.inkSoft : Accent.inkOn(Palette.primary))
          .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
          .backgroundColor(this.hotSeat ? this.theme.surfaceAlt : Palette.primary)
          .borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.hotSeat = false; this.reset(); })
        Text(TG('4人热座'))
          .fontSize(FontSize.xs)
          .fontColor(this.hotSeat ? Accent.inkOn(Palette.primary) : this.theme.inkSoft)
          .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
          .backgroundColor(this.hotSeat ? Palette.primary : this.theme.surfaceAlt)
          .borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.hotSeat = true; this.reset(); })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Row() {
        Text(TG('提示'))
          .fontSize(FontSize.xs)
          .fontColor(this.theme.ink)
          .padding({ left: Space.md, right: Space.md, top: 4, bottom: 4 })
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.full)
          .onClick(() => { this.hint(); })
      }
      .width('100%')
      .justifyContent(FlexAlign.Center)

      Text(this.msg)
        .fontSize(FontSize.sm)
        .fontColor(Skin.inkColor(this.theme.ink))
        .width('100%')
        .textAlign(TextAlign.Center)
        .maxLines(1)
      Canvas(this.ctx)
        .width(this.boardSize)
        .height(this.boardSize)
        .onReady(() => { this.ready = true; this.draw(); })
        .onClick((e: ClickEvent) => { this.tap(e.x, e.y); })
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md })
    .backgroundColor(Skin.pageBg(this.theme.bg))
  }

  // ───────────── 自测 ─────────────

  private runSelfTest(): void {
    const oldB: number[] = this.board.slice();
    const oldR: boolean[] = this.revealed.slice();
    const oldOut: boolean[] = [this.out[0], this.out[1], this.out[2], this.out[3]];
    const oldCur: number = this.cur;
    let arms: number = 0;
    let hub: number = 0;
    for (let i = 0; i < W * H; i++) {
      if (this.playable[i]) {
        if (this.hub[i]) { hub++; } else { arms++; }
      }
    }
    console.log('J4TEST cells=' + ((arms === 120 && hub === 25) ? 'PASS' : ('FAIL(' + arms + '/' + hub + ')')));
    let cntOk: boolean = true;
    let campOk: boolean = true;
    for (let s = 0; s < 4; s++) {
      let n: number = 0;
      let flag: number = 0;
      for (let i = 0; i < W * H; i++) {
        const p: number = this.board[i];
        if (p === EMPTY || jOwner(p) !== s) { continue; }
        n++;
        if (jType(p) === T_FLAG) {
          flag++;
          if (!this.hq[i]) { cntOk = false; }
        }
      }
      if (n !== 25 || flag !== 1) { cntOk = false; }
      let camps: number = 0;
      for (let k = 0; k < this.armCells[s].length; k++) {
        if (this.camp[this.armCells[s][k]]) { camps++; }
      }
      if (camps !== 5) { campOk = false; }
    }
    console.log('J4TEST setup=' + ((cntOk && campOk) ? 'PASS' : 'FAIL'));
    const b: number[] = [];
    for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
    this.board = b;
    const c1: boolean = this.resolve(T_CMD, T_GEN) === 1;
    const c2: boolean = this.resolve(T_ENG, T_MINE) === 1;
    const c3: boolean = this.resolve(T_BOMB, T_CMD) === 3;
    const c4: boolean = this.resolve(T_GEN, T_CMD) === 2;
    console.log('J4TEST combat=' + ((c1 && c2 && c3 && c4) ? 'PASS' : 'FAIL'));
    this.out = [false, false, false, true];
    this.cur = 0;
    this.advanceTurn();
    const oldLang: string = I18n.current();
    I18n.set(Lang.EN);
    const i18nOk: boolean = TG('1人 + AI') === '1 person + AI' && TG('4人热座') === '4-player hot-seat';
    I18n.set(oldLang);
    console.log('J4TEST i18n=' + (i18nOk ? 'PASS' : 'FAIL'));
    console.log('J4TEST skip=' + (this.cur === 1 ? 'PASS' : ('FAIL(' + this.cur + ')')));
    if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; }
    this.board = oldB;
    this.revealed = oldR;
    this.out = oldOut;
    this.cur = oldCur;
    const hp: number[] = this.chooseAi(0, true);
    const hintOk: boolean = hp[0] >= 0 && hp[1] >= 0 && this.board[hp[0]] !== EMPTY;
    console.log('J4TEST hint=' + (hintOk ? 'PASS' : 'FAIL') + ' hp=' + hp[0] + '-' + hp[1] + ' mv=' + this.allMoves(0).length);
  }
}
