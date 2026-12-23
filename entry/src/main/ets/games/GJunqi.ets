/**
 * 军棋（陆战棋）—— 暗棋（敌子未知，走/攻翻开）+ 可切「明棋」；AI 不偷看暗子，规则完整
 *
 * 棋子 25：司令9 军长8 师长7 旅长6 团长5 营长4 连长3 排长2 工兵1
 *          炸弹0 地雷-1 军旗-2
 * 规则：
 *  · 5×12 棋盘；双方各 6 行；大本营（HQ）各 2 格；行营（营）5 格；
 *  · 走子：正交一格；在铁路上可沿直线任意距离（中间不能有子）；
 *  · 工兵在铁路上可以拐弯（BFS）；地雷/军旗不能动；进大本营后不能再走；
 *  · 行营内的子不能被攻击；也不能从行营外攻击行营；
 *  · 战斗：大吃小；同级同归于尽；炸弹与任何子同归于尽；
 *    地雷：只有工兵能挖，其他子（含炸弹）碰地雷同归于尽；
 *  · 吃掉军旗即胜；一方无子可动也判负。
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

const W: number = 5;
const H: number = 12;
const RED: number = 1;
const BLUE: number = -1;
const EMPTY: number = 0;

// 棋子编码（正数红，负数蓝）
const FLAG: number = 2;
const MINE: number = 3;
const BOMB: number = 4;
const ENGINEER: number = 5;
const PLATOON: number = 6;
const COMPANY: number = 7;
const BATTALION: number = 8;
const REGIMENT: number = 9;
const BRIGADE: number = 10;
const DIVISION: number = 11;
const ARMY: number = 12;
const COMMANDER: number = 13;

const NAMES: string[] = ['', '', '军旗', '地雷', '炸弹', '工兵', '排长', '连长', '营长', '团长', '旅长', '师长', '军长', '司令'];
const POWERS: number[] = [0, 0, -2, -1, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9];

function sideOf(p: number): number { return p > 0 ? 1 : (p < 0 ? -1 : 0); }
function typeOf(p: number): number { return Math.abs(p); }

@Component
export struct GJungqi {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];
  @State private turn: number = 1;
  private remoteApplying: boolean = false;
  private rngState: number = 0;
  @State private selected: number = -1;
  @State private targets: number[] = [];
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private boardSize: number = 300;
  @State private selectedName: string = '';
  @State private revealed: boolean[] = [];
  /** 明棋模式：全部亮牌（默认暗棋，敌子 ?） */
  @State private openMode: boolean = false;
  /** 翻棋模式：50 子洗匀背面朝下，翻开或走明子 */
  @State private flipMode: boolean = false;

  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private timer: number = -1;
  private startedAt: number = 0;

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
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); }
  }

  onRestart(): void { this.reset(); }

  private calcBoard(): number {
    const w: number = Bp.width - Space.md * 2;
    const h: number = Bp.height - 300;
    const byH: number = h * 5 / 12;
    const s: number = Math.min(w, byH);
    return s > 180 ? s : 180;
  }

  private idx(x: number, y: number): number { return y * W + x; }
  private xOf(i: number): number { return i % W; }
  private yOf(i: number): number { return Math.floor(i / W); }
  private isRail(i: number): boolean {
    const x: number = this.xOf(i);
    const y: number = this.yOf(i);
    return y === 1 || y === 5 || y === 6 || y === 10 || x === 0 || x === 4;
  }
  private isCamp(i: number): boolean {
    const x: number = this.xOf(i);
    const y: number = this.yOf(i);
    const campY: number[] = [2, 3, 4, 7, 8, 9];
    if (campY.indexOf(y) < 0) { return false; }
    return (y === 2 || y === 9) ? (x === 1 || x === 3) : (x === 2);
  }
  private isHQ(i: number): boolean {
    const x: number = this.xOf(i);
    const y: number = this.yOf(i);
    if (y === 0) { return x === 1 || x === 3; }
    if (y === 11) { return x === 1 || x === 3; }
    return false;
  }

  /** 随机布局：军旗占一个大本营；地雷只在后两行；其余子随机填满 6 行（留 5 空） */
  private rnd(): number {
    if (this.rngState === 0) { return Math.random(); }
    let x: number = this.rngState >>> 0;
    x = (x ^ (x << 13)) >>> 0;
    x = (x ^ (x >>> 17)) >>> 0;
    x = (x ^ (x << 5)) >>> 0;
    this.rngState = x === 0 ? 1 : x;
    return this.rngState / 4294967296;
  }

  private randomHalf(top: boolean): number[] {
    const pool: number[] = [
      COMMANDER, ARMY, DIVISION, DIVISION, BRIGADE, BRIGADE, REGIMENT, REGIMENT,
      BATTALION, BATTALION, COMPANY, COMPANY, COMPANY, PLATOON, PLATOON, PLATOON,
      ENGINEER, ENGINEER, ENGINEER, BOMB, BOMB
    ];
    const half: number[] = [];
    for (let i = 0; i < 30; i++) { half.push(EMPTY); }
    const idx = (x: number, y: number): number => y * 5 + x;
    const hqs: number[] = [idx(1, 0), idx(3, 0)];
    const flagAt: number = hqs[Math.floor(this.rnd() * 2)];
    half[flagAt] = FLAG;
    let mines: number = 0;
    let guard: number = 0;
    while (mines < 3 && guard < 200) {
      guard++;
      const x: number = Math.floor(this.rnd() * 5);
      const y: number = Math.floor(this.rnd() * 2);
      const j: number = idx(x, y);
      if (half[j] === EMPTY) { half[j] = MINE; mines++; }
    }
    const cells: number[] = [];
    for (let i = 0; i < 30; i++) { if (half[i] === EMPTY) { cells.push(i); } }
    for (let i = cells.length - 1; i > 0; i--) {
      const j: number = Math.floor(this.rnd() * (i + 1));
      const tmp: number = cells[i]; cells[i] = cells[j]; cells[j] = tmp;
    }
    for (let i = pool.length - 1; i > 0; i--) {
      const j: number = Math.floor(this.rnd() * (i + 1));
      const tmp: number = pool[i]; pool[i] = pool[j]; pool[j] = tmp;
    }
    for (let i = 0; i < pool.length && i < cells.length; i++) {
      half[cells[i]] = pool[i];
    }
    // 翻成实际行：上半直接用；下半镜像
    const out: number[] = [];
    for (let i = 0; i < 30; i++) { out.push(half[i]); }
    if (!top) {
      const rev: number[] = [];
      for (let i = 0; i < 30; i++) { rev.push(EMPTY); }
      for (let y = 0; y < 6; y++) {
        for (let x = 0; x < 5; x++) {
          rev[idx(x, 5 - y)] = out[idx(x, y)];
        }
      }
      return rev;
    }
    return out;
  }

  /** 翻棋：把 50 枚子洗匀铺到 60 格里，全部背面朝下 */
  private scrambleFlip(): void {
    const vals: number[] = [];
    for (let i = 0; i < W * H; i++) {
      if (this.board[i] !== EMPTY) { vals.push(this.board[i]); }
    }
    for (let i = vals.length - 1; i > 0; i--) {
      const j: number = Math.floor(this.rnd() * (i + 1));
      const tmp: number = vals[i]; vals[i] = vals[j]; vals[j] = tmp;
    }
    const pos: number[] = [];
    for (let i = 0; i < W * H; i++) { pos.push(i); }
    for (let i = pos.length - 1; i > 0; i--) {
      const j: number = Math.floor(this.rnd() * (i + 1));
      const tmp: number = pos[i]; pos[i] = pos[j]; pos[j] = tmp;
    }
    const b: number[] = [];
    for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
    for (let k = 0; k < vals.length; k++) { b[pos[k]] = vals[k]; }
    this.board = b;
    const rv: boolean[] = [];
    for (let i = 0; i < W * H; i++) { rv.push(false); }
    this.revealed = rv;
  }

  private reset(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; }
    this.rngState = (LanMatch.isActive() && LanMatch.seedValue() > 0) ? (LanMatch.seedValue() >>> 0) : 0;
    const b: number[] = [];
    for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
    const topHalf: number[] = this.randomHalf(true);
    const botHalf: number[] = this.randomHalf(false);
    for (let y = 0; y < 6; y++) {
      for (let x = 0; x < W; x++) {
        const tv: number = topHalf[y * 5 + x];
        if (tv !== EMPTY) { b[this.idx(x, y)] = -tv; }
        const bv: number = botHalf[y * 5 + x];
        if (bv !== EMPTY) { b[this.idx(x, 6 + y)] = bv; }
      }
    }
    this.board = b;
    const rv: boolean[] = [];
    for (let i = 0; i < W * H; i++) { rv.push(false); }
    this.revealed = rv;
    this.turn = 1;
    this.selected = -1;
    this.targets = [];
    this.selectedName = '';
    this.over = false;
    if (this.flipMode) {
      this.scrambleFlip();
      this.msg = TG('翻棋：点暗牌翻开，再移自己的明子');
    } else {
      this.msg = TG('你执红先行');
    }
    this.startedAt = Date.now();
    this.scheduleDraw();
  }

  // ───────────── 规则 ─────────────

  private canAttack(from: number, to: number): boolean {
    const p: number = this.board[from];
    const q: number = this.board[to];
    if (q === EMPTY) { return true; }
    if (sideOf(q) === sideOf(p)) { return false; }
    if (this.isCamp(to)) { return false; }
    if (this.isCamp(from)) { return false; }
    return true;
  }

  /** 一步 move 的落点 */
  private stepTargets(i: number): number[] {
    const p: number = this.board[i];
    const out: number[] = [];
    if (p === EMPTY) { return out; }
    const t: number = typeOf(p);
    if (t === MINE || t === FLAG) { return out; }
    if (this.isHQ(i)) { return out; }
    const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
    for (let d = 0; d < 4; d++) {
      const nx: number = this.xOf(i) + dirs[d][0];
      const ny: number = this.yOf(i) + dirs[d][1];
      if (nx < 0 || nx >= W || ny < 0 || ny >= H) { continue; }
      const j: number = this.idx(nx, ny);
      if (this.canAttack(i, j)) { out.push(j); }
    }
    return out;
  }

  /** 铁路滑行 + 工兵拐弯 */
  private railTargets(i: number): number[] {
    const out: number[] = [];
    const p: number = this.board[i];
    const t: number = typeOf(p);
    if (t === MINE || t === FLAG || this.isHQ(i)) { return out; }
    if (!this.isRail(i)) { return out; }
    if (t === ENGINEER) {
      // BFS 沿铁路
      const seen: boolean[] = [];
      for (let k = 0; k < W * H; k++) { seen.push(false); }
      const queue: number[] = [i];
      seen[i] = true;
      let head: number = 0;
      while (head < queue.length) {
        const cur: number = queue[head];
        head++;
        const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
        for (let d = 0; d < 4; d++) {
          const nx: number = this.xOf(cur) + dirs[d][0];
          const ny: number = this.yOf(cur) + dirs[d][1];
          if (nx < 0 || nx >= W || ny < 0 || ny >= H) { continue; }
          const j: number = this.idx(nx, ny);
          if (!this.isRail(j) || seen[j]) { continue; }
          if (this.board[j] === EMPTY) {
            seen[j] = true;
            queue.push(j);
            out.push(j);
          } else if (this.canAttack(i, j)) {
            out.push(j);
          }
        }
      }
      return out;
    }
    const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
    for (let d = 0; d < 4; d++) {
      let nx: number = this.xOf(i) + dirs[d][0];
      let ny: number = this.yOf(i) + dirs[d][1];
      while (nx >= 0 && nx < W && ny >= 0 && ny < H) {
        const j: number = this.idx(nx, ny);
        if (!this.isRail(j)) { break; }
        if (this.board[j] === EMPTY) {
          out.push(j);
        } else {
          if (this.canAttack(i, j)) { out.push(j); }
          break;
        }
        nx += dirs[d][0];
        ny += dirs[d][1];
      }
    }
    return out;
  }

  private movesFor(i: number): number[] {
    const step: number[] = this.stepTargets(i);
    const rail: number[] = this.railTargets(i);
    const out: number[] = [];
    for (let k = 0; k < step.length; k++) { if (out.indexOf(step[k]) < 0) { out.push(step[k]); } }
    for (let k = 0; k < rail.length; k++) { if (out.indexOf(rail[k]) < 0) { out.push(rail[k]); } }
    return out;
  }

  private allMoves(side: number): number[][] {
    const out: number[][] = [];
    for (let i = 0; i < W * H; i++) {
      if (sideOf(this.board[i]) !== side) { continue; }
      if (this.flipMode && !this.revealed[i]) { continue; }
      const ms: number[] = this.movesFor(i);
      for (let k = 0; k < ms.length; k++) { out.push([i, ms[k]]); }
    }
    return out;
  }

  /** 执行移动并结算战斗；返回是否吃掉了军旗 */
  private doMove(from: number, to: number): boolean {
    const p: number = this.board[from];
    const q: number = this.board[to];
    const atk: number = typeOf(p);
    const def: number = q === EMPTY ? 0 : typeOf(q);
    let capturedFlag: boolean = false;
    if (q === EMPTY) {
      this.board[to] = p;
      this.board[from] = EMPTY;
    } else if (atk === BOMB || def === BOMB) {
      this.board[to] = EMPTY;
      this.board[from] = EMPTY;
    } else if (def === MINE) {
      if (atk === ENGINEER) {
        this.board[to] = p;
        this.board[from] = EMPTY;
      } else {
        this.board[to] = EMPTY;   // 同归于尽
        this.board[from] = EMPTY;
      }
    } else if (def === FLAG) {
      this.board[to] = p;
      this.board[from] = EMPTY;
      capturedFlag = true;
    } else if (POWERS[atk] > POWERS[def]) {
      this.board[to] = p;
      this.board[from] = EMPTY;
    } else if (POWERS[atk] < POWERS[def]) {
      this.board[from] = EMPTY;
    } else {
      this.board[to] = EMPTY;
      this.board[from] = EMPTY;
    }
    // 裁判：存活下来的参战子翻开（双方都向对方暴露）
    const rv: boolean[] = this.revealed;
    rv[from] = true;
    rv[to] = true;
    this.revealed = rv;
    return capturedFlag;
  }

  private myColor(): number {
    if (!LanMatch.isActive()) { return 1; }
    return LanMatch.mySide() === Side.HOST ? 1 : -1;
  }

  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || d.length < 2) { return; }
    const seg: string[] = d.split(',');
    if (seg.length < 2) { return; }
    const f: number = Number.parseInt(seg[0], 10);
    const to: number = Number.parseInt(seg[1], 10);
    if (isNaN(f) || isNaN(to)) { return; }
    this.turn = -this.myColor();
    this.remoteApplying = true;
    const flag: boolean = this.doMove(f, to);
    this.remoteApplying = false;
    if (flag) { this.endGame(this.myColor() !== 1); return; }
    this.turn = this.myColor();
    this.msg = TG('轮到你走');
    this.scheduleDraw();
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'junqi');
    LanMatch.beginSetup(424242);
    this.reset();
    this.turn = -1;
    const ms: number[][] = this.allMoves(-1);
    let ok: boolean = ms.length > 0;
    if (ok) {
      this.remoteApplying = true;
      this.applyRemote(String(ms[0][0]) + ',' + String(ms[0][1]));
      this.remoteApplying = false;
      ok = this.turn === 1 && this.over === false;
    }
    LanMatch.end();
    console.log('JQLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.rngState = 0;
    this.reset();
  }

  private tap(x: number, y: number): void {
    if (LanMatch.isPaused()) { return; }
    if (this.over || this.turn !== this.myColor()) { return; }
    const c: number = this.boardSize / 5;
    const ix: number = Math.floor(x / c);
    const iy: number = Math.floor(y / c);
    if (ix < 0 || ix >= W || iy < 0 || iy >= H) { return; }
    const i: number = this.idx(ix, iy);
    const p: number = this.board[i];
    if (this.flipMode && p !== EMPTY && !this.revealed[i]) {
      // 翻开一张暗牌：牌属于哪方就归哪方，翻牌本身消耗一手
      Haptics.tap();
      const rv: boolean[] = this.revealed.slice();
      rv[i] = true;
      this.revealed = rv;
      this.selected = -1;
      this.targets = [];
      this.selectedName = '';
      this.msg = TG('翻开了') + ' ' + TG(NAMES[typeOf(p)]);
      const opp: number = -this.myColor();
      let anyLeft: boolean = false;
      let oppCan: boolean = this.allMoves(opp).length > 0;
      for (let k = 0; k < W * H; k++) {
        if (this.board[k] !== EMPTY && sideOf(this.board[k]) === opp) { anyLeft = true; }
      }
      if (!anyLeft) { this.endGame(true); return; }
      if (!oppCan) {
        // 对方没有可动明子：让它先翻一张（AI 逻辑在 aiMove 里）
        this.msg = TG('等对方翻牌');
        this.scheduleDraw();
        this.timer = setTimeout(() => { this.timer = -1; this.aiFlipMove(); }, 700);
        return;
      }
      this.turn = opp;
      this.msg = TG('蓝方走');
      this.scheduleDraw();
      this.timer = setTimeout(() => { this.timer = -1; this.aiMove(); }, 700);
      return;
    }
    if ((p > 0) === (this.myColor() > 0)) {
      this.selected = i;
      this.selectedName = NAMES[typeOf(p)];
      this.targets = this.movesFor(i);
      this.scheduleDraw();
      return;
    }
    if (this.selected < 0 || this.targets.indexOf(i) < 0) { return; }
    Haptics.tap();
    if (LanMatch.isActive() && !this.remoteApplying) {
      LanMatch.record(String(this.selected) + ',' + String(i));
    }
    const flag: boolean = this.doMove(this.selected, i);
    this.selected = -1;
    this.targets = [];
    this.selectedName = '';
    if (flag) { this.endGame(this.myColor() === 1); return; }
    this.turn = -this.myColor();
    if (LanMatch.isActive()) {
      this.msg = TG('等对方走子');
      this.scheduleDraw();
      return;
    }
    this.msg = TG('蓝方走');
    this.scheduleDraw();
    if (this.allMoves(this.turn).length === 0) { this.endGame(true); return; }
    this.timer = setTimeout(() => { this.timer = -1; this.aiMove(); }, 700);
  }

  private endGame(redWin: boolean): void {
    this.over = true;
    this.msg = redWin ? TG('你赢了') : TG('你输了');
    this.scheduleDraw();
    const r: GameResult = {
      gameId: 'junqi', solved: LanMatch.isActive() ? (redWin === (this.myColor() === 1)) : redWin,
      score: (LanMatch.isActive() ? (redWin === (this.myColor() === 1)) : redWin) ? 360 : 40,
      durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  /** 一步的「为什么」：吃子 / 同归于尽 / 撞上从走子后棋盘推导；空位移动只报中性评估。 */
  private whyJunqi(from: number, to: number, q: number): string {
    if (q === EMPTY) { return TG('这是当前评估给出的选择'); }
    const defT: number = typeOf(q);
    const atkAlive: boolean = this.board[from] !== EMPTY;
    const toAlive: boolean = this.board[to] !== EMPTY;
    if (!atkAlive && !toAlive) { return TG('同归于尽'); }
    if (toAlive && !atkAlive) { return TG('吃') + TG(NAMES[defT]); }
    return TG('撞上') + TG(NAMES[defT]);
  }

  private runWhyTest(): void {
    const snap: number[] = this.board.slice();
    const rv: boolean[] = this.revealed.slice();
    this.board[10] = ENGINEER;
    this.board[20] = -MINE;
    this.doMove(10, 20);
    const a: boolean = this.whyJunqi(10, 20, -MINE).indexOf(TG('吃')) >= 0;
    this.board = snap.slice();
    this.revealed = rv.slice();
    this.board[10] = BOMB;
    this.board[20] = -COMMANDER;
    this.doMove(10, 20);
    const b: boolean = this.whyJunqi(10, 20, -COMMANDER).indexOf(TG('同归于尽')) >= 0;
    this.board = snap;
    this.revealed = rv;
    const c: boolean = this.junqiHintText(true) === TG('提示：可以吃子')
      && this.junqiHintText(false) === TG('提示：') + TG('这是当前评估给出的选择');
    const d: boolean = this.whyJunqi(10, 20, EMPTY) === TG('这是当前评估给出的选择');
    console.log('JQWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL') + ' capture=' + String(a) + ' both=' + String(b));
  }

  /** 翻棋：AI 没有可动明子时，随机翻开一张暗牌，然后把回合交回 */
  private aiFlipMove(): void {
    if (this.over) { return; }
    const cand: number[] = [];
    for (let i = 0; i < W * H; i++) {
      if (this.board[i] !== EMPTY && !this.revealed[i]) { cand.push(i); }
    }
    if (cand.length === 0) { this.endGame(true); return; }
    const pick: number = cand[Math.floor(this.rnd() * cand.length)];
    const rv: boolean[] = this.revealed.slice();
    rv[pick] = true;
    this.revealed = rv;
    const p: number = this.board[pick];
    this.msg = TG('AI：') + TG('翻开了') + ' ' + TG(NAMES[typeOf(p)]);
    this.turn = this.myColor();
    this.scheduleDraw();
    if (this.allMoves(this.turn).length === 0) {
      // 人类也没有明子可动 ⇒ 人类继续翻（不自动，交还点击）
      this.msg = TG('翻棋：点暗牌翻开，再移自己的明子');
    }
  }

  private aiMove(): void {
    if (this.over) { return; }
    const diff: number = GameDiff.of('junqi');
    console.log('AIDIFF junqi ' + diff);
    const moves: number[][] = this.allMoves(-1);
    if (moves.length === 0) {
      if (this.flipMode) { this.aiFlipMove(); return; }
      this.endGame(true);
      return;
    }
    let best: number[] = diff === 0 ? moves[Math.floor(Math.random() * moves.length)] : moves[0];
    let bestSc: number = -1e9;
    for (let k = 0; k < moves.length; k++) {
      const from: number = moves[k][0];
      const to: number = moves[k][1];
      const q: number = this.board[to];
      let sc: number = 0;
      if (q !== EMPTY) {
        if (!this.revealed[to]) {
          sc += 6;                 // 未知敌子：谨慎试探，不偷看
        } else if (typeOf(q) === FLAG) {
          sc += 100000;
        } else if (POWERS[typeOf(this.board[from])] > POWERS[typeOf(q)]) {
          sc += POWERS[typeOf(q)] * 10;
        } else {
          sc -= 30;
        }
      }
      // 向红方底线推进
      sc += (this.yOf(to) - this.yOf(from)) * 3;
      if (this.isCamp(to)) { sc += 4; }
      if (diff === 2) {
        // 困难档：目的地四周有**已翻开**且不弱的敌子 ⇒ 扣分（不偷看暗子）
        const myPow: number = POWERS[typeOf(this.board[from])];
        const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
        for (let d = 0; d < 4; d++) {
          const nx: number = this.xOf(to) + dirs[d][0];
          const ny: number = this.yOf(to) + dirs[d][1];
          if (nx < 0 || nx >= W || ny < 0 || ny >= H) { continue; }
          const ni: number = this.idx(nx, ny);
          const np: number = this.board[ni];
          if (np !== EMPTY && sideOf(np) === -1 && this.revealed[ni]) {
            if (POWERS[typeOf(np)] >= myPow) { sc -= 30; }
          }
        }
      }
      if (sc > bestSc) { bestSc = sc; best = moves[k]; }
    }
    const qBefore: number = this.board[best[1]];
    const flag: boolean = this.doMove(best[0], best[1]);
    if (flag) { this.endGame(false); return; }
    this.turn = 1;
    // RC662：真机发现旧why句缺攻击方名称（AI: takes Lt）。该路径无法可靠还原全部战果主语，统一披露评估选择。
    this.msg = TG('AI：') + TG('这是当前评估给出的选择');
    this.scheduleDraw();
    if (this.allMoves(1).length === 0) { this.endGame(false); return; }
  }

  private scheduleDraw(): void { if (this.ready) { this.draw(); } }

  /** 该格对玩家是否隐藏（明棋模式下永不隐藏） */
  private isHidden(i: number): boolean {
    const p: number = this.board[i];
    if (this.flipMode) { return p !== EMPTY && !this.revealed[i] && !this.openMode; }
    return p !== EMPTY && sideOf(p) === -1 && !this.revealed[i] && !this.openMode;
  }

  private draw(): void {
    const ctx = this.ctx;
    const s: number = this.boardSize;
    const cw: number = s / 5;
    const ch: number = s * 12 / 5 / 12;
    const sk = Skin.def();
    ctx.clearRect(0, 0, s, cw * 12);
    for (let y = 0; y < H; y++) {
      for (let x = 0; x < W; x++) {
        const i: number = this.idx(x, y);
        ctx.fillStyle = this.isHQ(i) ? sk.boardDark : sk.boardLight;
        ctx.fillRect(x * cw, y * ch, cw, ch);
        ctx.strokeStyle = sk.boardLine;
        ctx.lineWidth = 1;
        ctx.strokeRect(x * cw + 0.5, y * ch + 0.5, cw - 1, ch - 1);
        if (this.isCamp(i)) {
          ctx.fillStyle = 'rgba(120,90,40,0.18)';
          ctx.beginPath();
          ctx.arc(x * cw + cw / 2, y * ch + ch / 2, cw * 0.32, 0, Math.PI * 2);
          ctx.fill();
        }
        if (this.isHQ(i)) {
          ctx.fillStyle = '#7A5A32';
          ctx.font = (cw * 0.32) + 'px sans-serif';
          ctx.textAlign = 'center';
          ctx.textBaseline = 'middle';
          ctx.fillText(TG('营'), x * cw + cw / 2, y * ch + ch / 2);
        }
      }
    }
    // 铁路线
    ctx.strokeStyle = '#8B6B4A';
    ctx.lineWidth = 2;
    for (let y = 0; y < H; y++) {
      if (y === 1 || y === 5 || y === 6 || y === 10) {
        ctx.beginPath();
        ctx.moveTo(cw * 0.5, y * ch + ch / 2);
        ctx.lineTo(cw * 4.5, y * ch + ch / 2);
        ctx.stroke();
      }
    }
    for (let x = 0; x < W; x++) {
      if (x === 0 || x === 4) {
        ctx.beginPath();
        ctx.moveTo(x * cw + cw / 2, ch * 0.5);
        ctx.lineTo(x * cw + cw / 2, ch * 11.5);
        ctx.stroke();
      }
    }
    // 棋子
    for (let i = 0; i < this.board.length; i++) {
      const p: number = this.board[i];
      if (p === EMPTY) { continue; }
      const cx: number = this.xOf(i) * cw + cw / 2;
      const cy: number = this.yOf(i) * ch + ch / 2;
      const red: boolean = p > 0;
      const hiddenNow: boolean = this.isHidden(i);
      ctx.beginPath();
      ctx.arc(cx, cy, Math.min(cw, ch) * 0.38, 0, Math.PI * 2);
      ctx.fillStyle = hiddenNow ? sk.pieceBlack : (red ? sk.pieceWhite : sk.pieceBlack);
      ctx.fill();
      ctx.lineWidth = 2;
      ctx.strokeStyle = hiddenNow ? sk.line : (red ? '#C0392B' : '#DDE6F2');
      ctx.stroke();
      ctx.fillStyle = hiddenNow ? '#F3F7FF' : (red ? '#C0392B' : '#F3F7FF');
      ctx.font = 'bold ' + (Math.min(cw, ch) * 0.34) + 'px sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      const hidden: boolean = this.isHidden(i);
      ctx.fillText(hidden ? '?' : TG(NAMES[typeOf(p)]), cx, cy + 1);
    }
    // 选中与落点
    if (this.selected >= 0) {
      ctx.strokeStyle = '#1F6FEB';
      ctx.lineWidth = 3;
      ctx.strokeRect(this.xOf(this.selected) * cw + 2, this.yOf(this.selected) * ch + 2, cw - 4, ch - 4);
    }
    for (let k = 0; k < this.targets.length; k++) {
      const t: number = this.targets[k];
      ctx.beginPath();
      ctx.arc(this.xOf(t) * cw + cw / 2, this.yOf(t) * ch + ch / 2, Math.min(cw, ch) * 0.12, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(31,111,235,0.5)';
      ctx.fill();
    }
  }

  // ───────────── 自测 ─────────────
  private runSelfTest(): void {
    const saved: number[] = this.board;
    const savedTurn: number = this.turn;
    const savedRevealed: boolean[] = this.revealed.slice();
    const empty = (): void => {
      const b: number[] = [];
      for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
      this.board = b;
    };
    const fight = (a: number, d: number): string => {
      empty();
      this.board[this.idx(1, 5)] = a;
      this.board[this.idx(1, 4)] = d;
      this.doMove(this.idx(1, 5), this.idx(1, 4));
      const at: number = typeOf(this.board[this.idx(1, 4)]);
      const from: number = typeOf(this.board[this.idx(1, 5)]);
      if (this.board[this.idx(1, 4)] === EMPTY && this.board[this.idx(1, 5)] === EMPTY) { return 'BOTH'; }
      if (at === typeOf(a)) { return 'ATK'; }
      if (from === typeOf(d)) { return 'DEF'; }
      return 'EMPTY';
    };
    console.log('JUNQITEST commander=' + (fight(COMMANDER, ARMY) === 'ATK' ? 'PASS' : 'FAIL'));
    console.log('JUNQITEST bomb=' + (fight(BOMB, COMMANDER) === 'BOTH' ? 'PASS' : 'FAIL'));
    console.log('JUNQITEST engineerMine=' + (fight(ENGINEER, MINE) === 'ATK' ? 'PASS' : 'FAIL'));
    console.log('JUNQITEST soldierMine=' + (fight(PLATOON, MINE) === 'BOTH' ? 'PASS' : 'FAIL'));
    empty();
    this.board[this.idx(1, 5)] = FLAG;
    this.board[this.idx(1, 4)] = -COMMANDER;   // 明/暗测试必须有一个敌子
    const rvT: boolean[] = this.revealed.slice();
    rvT[this.idx(1, 4)] = false;               // 前面的战斗测试会把它标成已翻开
    this.revealed = rvT;
    const savedOpen: boolean = this.openMode;
    this.openMode = true;
    const openOk: boolean = !this.isHidden(this.idx(1, 4));
    this.openMode = false;
    const darkOk: boolean = this.isHidden(this.idx(1, 4));
    this.openMode = savedOpen;
    console.log('JUNQITEST open=' + ((openOk && darkOk) ? 'PASS' : 'FAIL'));
    console.log('JUNQITEST flagNoMove=' + (this.movesFor(this.idx(1, 5)).length === 0 ? 'PASS' : 'FAIL'));
    empty();
    this.board[this.idx(1, 5)] = MINE;
    console.log('JUNQITEST mineNoMove=' + (this.movesFor(this.idx(1, 5)).length === 0 ? 'PASS' : 'FAIL'));
    empty();
    this.board[this.idx(1, 5)] = PLATOON;
    this.board[this.idx(1, 4)] = -COMMANDER;
    this.doMove(this.idx(1, 5), this.idx(1, 4));
    console.log('JUNQITEST reveal=' + (this.board[this.idx(1, 4)] === -COMMANDER && this.revealed[this.idx(1, 4)] ? 'PASS' : 'FAIL'));
    // 翻棋：50 子背面、开局无可动明子；翻一张后该格可见
    const savedFlipMode: boolean = this.flipMode;
    this.flipMode = true;
    this.reset();
    let faceDown: number = 0;
    let pieces: number = 0;
    for (let i = 0; i < W * H; i++) {
      if (this.board[i] !== EMPTY) { pieces++; if (!this.revealed[i]) { faceDown++; } }
    }
    const flipA: boolean = pieces === 50 && faceDown === 50;
    const flipB: boolean = this.allMoves(-1).length === 0;
    let first: number = -1;
    for (let i = 0; i < W * H; i++) { if (this.board[i] !== EMPTY) { first = i; break; } }
    const rv2: boolean[] = this.revealed.slice();
    rv2[first] = true;
    this.revealed = rv2;
    const flipC: boolean = !this.isHidden(first);
    this.flipMode = false;
    console.log('JUNQITEST flip=' + ((flipA && flipB && flipC) ? 'PASS' : 'FAIL'));
    this.flipMode = savedFlipMode;
    this.board = saved;
    this.turn = savedTurn;
    this.revealed = savedRevealed;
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
        Text(TG('翻棋'))
          .fontSize(FontSize.xs)
          .fontColor(this.flipMode ? Accent.inkOn(Palette.primary) : this.theme.inkSoft)
          .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
          .backgroundColor(this.flipMode ? Palette.primary : this.theme.surfaceAlt)
          .borderRadius(Radius.full)
          .border({ width: 1, color: this.theme.line })
          .onClick(() => { Haptics.tap(); this.flipMode = !this.flipMode; this.reset(); })
        Text(this.openMode ? TG('暗棋') : TG('明棋'))
          .fontSize(FontSize.xs)
          .fontColor(this.theme.inkSoft)
          .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.full)
          .border({ width: 1, color: this.theme.line })
          .onClick(() => { Haptics.tap(); this.openMode = !this.openMode; this.draw(); })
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
      .justifyContent(FlexAlign.Center)
      // RC660：三控件后仅余117px曾把英文状态裁成“You play/Hint: you”。消息独立整行，文案/事件/规则不变。
      Text(this.msg)
        .fontSize(FontSize.sm).fontColor(this.theme.ink)
        .fontWeight(FontWeight.Medium).width('100%').textAlign(TextAlign.Center).maxLines(2)

      Canvas(this.ctx)
        .width(this.boardSize)
        .height(this.boardSize * 12 / 5)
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

  /** RC660：hint能提子报真实吃子，否则只报现有评估选择，不主观承诺占好位置。 */
  private junqiHintText(canCapture: boolean): string {
    if (canCapture) { return TG('提示：可以吃子'); }
    return TG('提示：') + TG('这是当前评估给出的选择');
  }

  private hint(): void {
    if (this.over) { return; }
    const moves: number[][] = this.allMoves(1);
    if (moves.length === 0) { return; }
    let best: number[] = moves[0];
    let bestSc: number = -1e9;
    for (let k = 0; k < moves.length; k++) {
      const to: number = moves[k][1];
      const q: number = this.board[to];
      let sc: number = 0;
      if (q !== EMPTY) {
        if (!this.revealed[to]) {
          sc += 8;                       // 未翻开的敌子：不偷看兵种
        } else {
          sc += POWERS[typeOf(q)] * 10 + 20;
        }
      }
      sc -= (this.yOf(to) - 6) * 2;
      if (sc > bestSc) { bestSc = sc; best = moves[k]; }
    }
    this.selected = best[0];
    this.selectedName = NAMES[typeOf(this.board[best[0]])];
    this.targets = [best[1]];
    this.msg = this.junqiHintText(this.board[best[1]] !== EMPTY);
    this.scheduleDraw();
  }
}
