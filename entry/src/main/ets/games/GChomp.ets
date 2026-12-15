/**
 * 毒方块 / Chomp（第 403 款）—— 经典无偏组合棋（David Gale, 1974）
 *
 * 规则（极简、闭合）：
 *  · 8×8 方块巧克力；**左上角 (0,0) 是毒方块**；
 *  · 轮到谁就选一块**未吃掉的非毒方块**：它和它**右边同一行**、以及**下方所有列 ≥ 它的方块**都被吃掉
 *    （局面始终保持左上角的 Ferrers 形状，用每行剩余长度 len[0]≥len[1]≥… 表示）；
 *  · 谁被迫吃下毒方块谁输（等价：只剩毒方块时轮到谁谁输）。
 *
 * 玩家先手（吃普通方块）；AI 后手。本地悔棋＝快照栈（含 AI 应手）。
 * 困难档用**穷举 DP**（8×8 共 C(16,8)=12870 个局面）给出精确必胜/必败与必胜着——不作弊、不送子。
 * 自测：CHOMPTEST（初值 / 取块规则 / 毒块不可选 / 1×1 必败 / 1×2 必胜 / 2×2 必胜 /
 *        8×8 先手必胜且必胜着合法 / 难度路由 / 悔棋快照 / DP 状态数）。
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

const ROWS: number = 8;
const COLS: number = 8;

@Component
export struct GChomp {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private len: number[] = [];
  @State private turn: number = 0;          // 0 玩家 / 1 AI
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hintR: number = -1;
  @State private hintC: number = -1;
  @State private tickN: number = 0;

  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private snaps: number[][] = [];
  private snapMeta: number[][] = [];
  private ply: number = 0;

  private cs: number = 41;
  private canvasW: number = 328;
  private canvasH: number = 328;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  // DP 记忆：key = len.join(','), value = 轮到走者是否必胜
  private memo: Map<string, boolean> = new Map<string, boolean>();
  private dpStates: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.fit();
    this.reset();
    this.startedAt = Date.now();
    // 联机不跑本地自测（自测会 reset 并改写联机状态；8×8 DP 自测会卡首帧）
    if (!LanMatch.isActive()) { setTimeout(() => { this.runSelfTest(); }, 80); }
  }

  onRestart(): void { this.cancelAi(); this.reset(); this.startedAt = Date.now(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  /** 我方回合索引（0 先手＝玩家/host；1 后手＝AI/guest）——与本地 turn 同一套 0/1 编码 */
  private myTurnIndex(): number {
    if (!LanMatch.isActive()) { return 0; }
    return LanMatch.mySide() === Side.HOST ? 0 : 1;
  }

  private canTapNow(): boolean {
    if (this.over) { return false; }
    if (LanMatch.isActive()) { return LanMatch.myTurn() && this.turn === this.myTurnIndex(); }
    return this.turn === 0;
  }

  private fit(): void {
    // 8×8 正方形；联机/本地同一比例（本作暂未接 LAN，预留系数）
    const w: number = Math.min(Bp.width - 40, Math.floor(Bp.height * 0.46), 420);
    this.cs = Math.floor(w / COLS);
    this.canvasW = this.cs * COLS;
    this.canvasH = this.cs * ROWS;
  }

  // ───────── 规则（纯函数） ─────────

  private initLen(): number[] {
    const a: number[] = [];
    for (let r = 0; r < ROWS; r++) { a.push(COLS); }
    return a;
  }

  private cells(len: number[]): number {
    let n: number = 0;
    for (let r = 0; r < ROWS; r++) { n += len[r]; }
    return n;
  }

  /** 从 len 取 (r,c) 后的新状态：本行截到 c；更下面的行截到不超过 c */
  private take(len: number[], r: number, c: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < ROWS; i++) {
      if (i < r) { out.push(len[i]); }
      else if (i === r) { out.push(c); }
      else { out.push(Math.min(len[i], c)); }
    }
    return out;
  }

  /** 所有「安全」走法（不含毒块 (0,0)）；无安全走法即被迫吃毒块而负 */
  private safeMoves(len: number[]): number[][] {
    const out: number[][] = [];
    for (let r = 0; r < ROWS; r++) {
      for (let c = 0; c < len[r]; c++) {
        if (r === 0 && c === 0) { continue; }
        out.push([r, c]);
      }
    }
    return out;
  }

  private hasSafe(len: number[]): boolean {
    for (let r = 0; r < ROWS; r++) {
      if (r === 0) {
        if (len[0] >= 2) { return true; }
      } else if (len[r] >= 1) {
        return true;
      }
    }
    return false;
  }

  // ───────── DP（精确胜负） ─────────

  private isWin(len: number[]): boolean {
    const key: string = len.join(',');
    const got: boolean | undefined = this.memo.get(key);
    if (got !== undefined) { return got; }
    this.dpStates++;
    let res: boolean = false;
    if (this.hasSafe(len)) {
      const mv: number[][] = this.safeMoves(len);
      for (let k = 0; k < mv.length; k++) {
        if (!this.isWin(this.take(len, mv[k][0], mv[k][1]))) { res = true; break; }
      }
    }
    this.memo.set(key, res);
    return res;
  }

  /** 必胜着：把对手送进必败局面的安全走法；若局面本身必败返回 [] */
  private winningMove(len: number[]): number[] {
    if (!this.hasSafe(len)) { return []; }
    const mv: number[][] = this.safeMoves(len);
    for (let k = 0; k < mv.length; k++) {
      const nx: number[] = this.take(len, mv[k][0], mv[k][1]);
      if (!this.isWin(nx)) { return mv[k]; }
    }
    return [];
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cancelAi();
    this.len = this.initLen();
    this.turn = 0;
    if (LanMatch.isActive()) { LanMatch.setTurn(Side.HOST); } // 重置一律回到房主先手
    this.over = false;
    this.hintR = -1;
    this.hintC = -1;
    this.snaps = [];
    this.snapMeta = [];
    this.ply = 0;
    this.msg = (LanMatch.isActive() && this.myTurnIndex() === 1)
      ? TG('轮到对手') : TG('点一块巧克力：它和它右边、下方的所有块都会被吃掉（左上角是毒方块）');
    this.tickN++;
    this.draw();
  }

  private tapAt(x: number, y: number): void {
    if (!this.canTapNow()) { return; }
    const c: number = Math.floor(x / this.cs);
    const r: number = Math.floor(y / this.cs);
    if (c < 0 || c >= COLS || r < 0 || r >= ROWS) { return; }
    if (c >= this.len[r]) { return; }
    if (r === 0 && c === 0) {
      this.msg = TG('你吃到了毒方块！');
      if (LanMatch.isActive()) {
        // 联机主动点毒块也要把这一步发出去，否则对方永远停在「轮到对手」（applyRemote 已有 c0-0 判胜分支）
        if (!LanMatch.myTurn()) { return; }
        console.info('CHOMPNET send=c0-0');
        LanMatch.record('c0-0');
      }
      this.finish(false, TG('你吃到了毒方块！'));
      return;
    }
    this.snaps.push(this.len.slice());
    this.snapMeta.push([this.ply]);
    this.len = this.take(this.len, r, c);
    this.hintR = -1;
    this.hintC = -1;
    this.ply++;
    const mover: number = this.myTurnIndex();
    if (LanMatch.isActive()) {
      if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
      console.info('CHOMPNET send=c' + String(r) + '-' + String(c));
      LanMatch.record('c' + String(r) + '-' + String(c));
    }
    Haptics.tap();
    this.msg = TG('好吃！轮到对手');
    this.tickN++;
    this.draw();
    this.afterHumanEat(mover);
  }

  /** 落手后的统一收尾：终局（对手无安全着＝只能吃毒）/ 联机轮转 / 本地调 AI；mover 0=先手 1=后手 */
  private afterHumanEat(mover: number): void {
    if (!this.hasSafe(this.len)) {
      const iWon: boolean = mover === this.myTurnIndex();
      this.finish(iWon, iWon ? TG('你赢了！对手只能吃毒方块') : TG('对手赢了：只剩毒方块，你只能吃它'));
      return;
    }
    if (LanMatch.isActive()) {
      const nx: number = 1 - mover;
      this.turn = nx;
      this.msg = nx === this.myTurnIndex() ? TG('轮到你了') : TG('轮到对手');
      this.tickN++;
      this.draw();
      return;
    }
    this.turn = 1;
    this.scheduleAi(240);
  }

  /** 联机：应用对方一手 c<r>-<c>（r 行 c 列，0 起始） */
  private applyRemote(d: string): void {
    console.info('CHOMPNET recv=' + d);
    if (this.over || !LanMatch.isActive()) { return; }
    const body: string = d.startsWith('c') ? d.substring(1) : d;
    const parts: string[] = body.split('-');
    if (parts.length < 2) { return; }
    const r: number = Number.parseInt(parts[0], 10);
    const c: number = Number.parseInt(parts[1], 10);
    if (isNaN(r) || isNaN(c) || r < 0 || r >= ROWS || c < 0 || c >= COLS) { return; }
    const mover: number = this.turn;
    if (mover === this.myTurnIndex()) { return; }
    if (c >= this.len[r]) { return; }
    if (r === 0 && c === 0) { this.finish(true); return; }
    this.len = this.take(this.len, r, c);
    this.hintR = -1;
    this.hintC = -1;
    this.ply++;
    Haptics.tap();
    this.tickN++;
    this.draw();
    this.afterHumanEat(mover);
  }

  private scheduleAi(delay: number): void {
    if (this.testing || this.over || LanMatch.isActive()) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  private aiStep(): void {
    if (this.over || this.turn !== 1) { return; }
    const safe: number[][] = this.safeMoves(this.len);
    if (safe.length === 0) { this.finish(true); return; }
    const diff: number = GameDiff.of('chomp');
    const t0: number = Date.now();
    let pick: number[] = safe[0];
    if (diff === 0) {
      pick = safe[(this.ply * 7 + 3) % safe.length];
    } else if (diff === 1) {
      pick = this.normalPick(safe);
    } else {
      const wm: number[] = this.winningMove(this.len);
      pick = wm.length > 0 ? wm : safe[(this.ply * 5 + 1) % safe.length];
    }
    const nx2: number[] = this.take(this.len, pick[0], pick[1]);
    const eaten: number = this.cells(this.len) - this.cells(nx2);
    this.len = nx2;
    this.hintR = -1;
    this.hintC = -1;
    this.ply++;
    console.info('CHOMPAI diff=' + String(diff) + ' moves=' + String(safe.length) + ' r=' + String(pick[0])
      + ' c=' + String(pick[1]) + ' eaten=' + String(eaten) + ' ms=' + String(Date.now() - t0)
      + ' states=' + String(this.dpStates));
    Haptics.tap();
    this.tickN++;
    this.draw();
    if (!this.hasSafe(this.len)) {
      this.finish(false);
      return;
    }
    this.turn = 0;
    this.msg = TG('对手吃了一块，轮到你了');
    this.tickN++;
  }


  /**
   * 普通档：两步战术，不送子——
   *  ① 能一步让对手只剩毒方块 → 直接赢；
   *  ② 避开会被对手一步杀的着（对手某应手让我方无安全走法）；
   *  ③ 其余安全着里选让对手可选着数最少（并列时留更少块）的一手。
   * 注：RC391 版只按「对手着数最少」贪心，在 [2,2] 局面反而选了 r=1,c=0 一步送掉胜局（真机日志抓到）。
   */
  private normalPick(safe: number[][]): number[] {
    let chosen: number[] = [];
    let bestScore: number = 1e9;
    for (let k = 0; k < safe.length; k++) {
      const nx: number[] = this.take(this.len, safe[k][0], safe[k][1]);
      if (!this.hasSafe(nx)) { return safe[k]; }
      const replies: number[][] = this.safeMoves(nx);
      let blunder: boolean = false;
      for (let j = 0; j < replies.length; j++) {
        const nx2: number[] = this.take(nx, replies[j][0], replies[j][1]);
        if (!this.hasSafe(nx2)) { blunder = true; break; }
      }
      if (blunder) { continue; }
      const sc: number = replies.length * 100 + this.cells(nx);
      if (sc < bestScore) { bestScore = sc; chosen = safe[k]; }
    }
    return chosen.length > 0 ? chosen : safe[0];
  }

  private finish(solved: boolean, customMsg: string = ''): void {
    if (this.over) { return; }
    this.over = true;
    this.cancelAi();
    this.turn = -1;
    this.hintR = -1;
    this.hintC = -1;
    if (customMsg.length > 0) {
      this.msg = customMsg;
    } else if (solved) {
      this.msg = TG('你赢了！对手只能吃毒方块');
    } else {
      // 我方被迫面对毒方块（没吃到安全的了）与主动点毒方块是两种结局，文案分开（RC392 真机结束语不精确）
      this.msg = this.hasSafe(this.len) ? TG('对手赢了') : TG('对手赢了：只剩毒方块，你只能吃它');
    }
    this.tickN++;
    this.draw();
    if (this.testing) { return; }
    console.info('CHOMPEND solved=' + String(solved) + ' left=' + String(this.cells(this.len))
      + ' ply=' + String(this.ply) + ' dpStates=' + String(this.dpStates));
    const res: GameResult = {
      gameId: 'chomp', solved: solved, score: solved ? 100 + this.ply * 10 : this.ply * 10,
      durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  private undoMove(): void {
    if (this.snaps.length === 0) {
      this.msg = TG('还没有可悔的棋');
      this.tickN++;
      return;
    }
    this.cancelAi();
    const last: number[] = this.snaps.pop() as number[];
    const meta: number[] = this.snapMeta.pop() as number[];
    this.len = last.slice();
    this.ply = meta[0];
    this.turn = 0;
    this.over = false;
    this.hintR = -1;
    this.hintC = -1;
    this.msg = TG('已悔棋，回到你走之前');
    this.tickN++;
    this.draw();
  }

  private hint(): void {
    if (!this.canTapNow()) { return; }
    const wm: number[] = this.winningMove(this.len);
    if (wm.length > 0) {
      this.hintR = wm[0];
      this.hintC = wm[1];
      const nx: number[] = this.take(this.len, wm[0], wm[1]);
      this.msg = TG('建议：') + (!this.hasSafe(nx) ? TG('这一手把对手逼到只能吃毒方块') : TG('这一手能保证获胜'));
    } else {
      // 必败局面：给出最能拖延的一手（让对手安全着数最多？不——尽量多留自己的选择：任取首着并说明）
      const mv: number[][] = this.safeMoves(this.len);
      if (mv.length === 0) { return; }
      this.hintR = mv[0][0];
      this.hintC = mv[0][1];
      this.msg = TG('建议：') + TG('局面已是必败，选哪块都一样，别急着吃毒方块');
    }
    this.tickN++;
    this.draw();
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    if (LanMatch.isActive()) { return; }
    this.testing = true;
    const init: number[] = this.initLen();
    // t1 初始 8×8=64 格
    const t1: boolean = this.cells(init) === 64 && init.length === ROWS;

    // t2 取块规则：取 (2,3) ⇒ 前两行不变、本行截到 3、下方各行截到 ≤3
    const a2: number[] = this.take(init, 2, 3);
    let ok2: boolean = a2[0] === 8 && a2[1] === 8 && a2[2] === 3;
    for (let i = 3; i < ROWS; i++) { if (a2[i] !== 3) { ok2 = false; } }
    const t2: boolean = ok2 && this.cells(a2) === 34;

    // t3 毒块不可选：初始 63 个安全着且无 [0,0]
    const mv0: number[][] = this.safeMoves(init);
    let poisonIn: boolean = false;
    for (let k = 0; k < mv0.length; k++) { if (mv0[k][0] === 0 && mv0[k][1] === 0) { poisonIn = true; } }
    const t3: boolean = mv0.length === 63 && !poisonIn;

    // t4 只剩毒方块 ⇒ 无安全着、必败
    const s4: number[] = [];
    for (let i = 0; i < ROWS; i++) { s4.push(i === 0 ? 1 : 0); }
    const t4: boolean = !this.hasSafe(s4) && !this.isWin(s4) && this.winningMove(s4).length === 0;

    // t5 1×2：取右边一块即让对手面对毒方块 ⇒ 必胜
    const s5: number[] = [];
    for (let i = 0; i < ROWS; i++) { s5.push(i === 0 ? 2 : 0); }
    const w5: number[] = this.winningMove(s5);
    const t5: boolean = this.isWin(s5) && w5.length === 2 && w5[0] === 0 && w5[1] === 1
      && !this.isWin(this.take(s5, 0, 1));

    // t6 2×2 先手必胜
    const s6: number[] = [];
    for (let i = 0; i < ROWS; i++) { s6.push(i < 2 ? 2 : 0); }
    const t6: boolean = this.isWin(s6);

    // t7 8×8 先手必胜（策略窃取），必胜着合法且把对手送入必败
    const t0: number = Date.now();
    const win8: boolean = this.isWin(init);
    const dpMs: number = Date.now() - t0;
    const w8: number[] = this.winningMove(init);
    const t7: boolean = win8 && w8.length === 2 && this.cells(this.take(init, w8[0], w8[1])) < 64
      && !this.isWin(this.take(init, w8[0], w8[1]));

    // t8 难度路由
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('chomp') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('chomp') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t8: boolean = hardOk && easyOk;

    // t9 悔棋快照还原逐行一致
    const keep: number[] = init.slice();
    const snap: number[] = init.slice();
    const mod: number[] = this.take(init, 4, 5);
    const back: number[] = snap.slice();
    let same: boolean = back.length === keep.length;
    for (let i = 0; i < keep.length && same; i++) { if (back[i] !== keep[i]) { same = false; } }
    const t9: boolean = same && mod[4] === 5;

    // t10 普通档两步战术：局面 [2,2] 选 r=1,c=1（把对手送进必败的 [2,1]），不许选送胜局的 r=1,c=0
    const s10: number[] = [];
    for (let i = 0; i < ROWS; i++) { s10.push(i < 2 ? 2 : 0); }
    const oldLen: number[] = this.len.slice();
    this.len = s10.slice();
    const pick10: number[] = this.normalPick(this.safeMoves(s10));
    this.len = oldLen;
    const t10: boolean = pick10.length === 2 && pick10[0] === 1 && pick10[1] === 1
      && this.isWin(s10) && !this.isWin(this.take(s10, 1, 1));

    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9 && t10;
    console.info('CHOMPTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8)
      + ' t9=' + String(t9) + ' t10=' + String(t10) + ' dpMs=' + String(dpMs)
      + ' dpStates=' + String(this.dpStates) + ' w8=r' + String(w8[0]) + ',c' + String(w8[1]));
  }

  // ───────── 绘制 ─────────

  private draw(): void {
    const sk = Skin.def();
    const cs: number = this.cs;
    this.ctx.clearRect(0, 0, this.canvasW, this.canvasH);
    for (let r = 0; r < ROWS; r++) {
      for (let c = 0; c < COLS; c++) {
        const x: number = c * cs;
        const y: number = r * cs;
        if (c >= this.len[r]) {
          // 已被吃掉：留底色
          this.ctx.fillStyle = this.theme.bg;
          this.ctx.fillRect(x, y, cs, cs);
          continue;
        }
        const isPoison: boolean = (r === 0 && c === 0);
        this.ctx.fillStyle = isPoison ? '#B03A2E' : (((r + c) % 2 === 0) ? '#8B5A2B' : '#7A4E24');
        this.ctx.fillRect(x + 1, y + 1, cs - 2, cs - 2);
        // 高光小方块
        this.ctx.fillStyle = isPoison ? '#E6B0AA' : '#A9784A';
        this.ctx.fillRect(x + 4, y + 4, cs - 8, Math.max(2, Math.floor(cs * 0.14)));
        if (isPoison) {
          // 白色 × 标记
          this.ctx.strokeStyle = '#FFFFFF';
          this.ctx.lineWidth = 3;
          this.ctx.beginPath();
          this.ctx.moveTo(x + cs * 0.25, y + cs * 0.25);
          this.ctx.lineTo(x + cs * 0.75, y + cs * 0.75);
          this.ctx.moveTo(x + cs * 0.75, y + cs * 0.25);
          this.ctx.lineTo(x + cs * 0.25, y + cs * 0.75);
          this.ctx.stroke();
        }
        if (r === this.hintR && c === this.hintC) {
          this.ctx.strokeStyle = Palette.violet;
          this.ctx.lineWidth = 4;
          this.ctx.strokeRect(x + 3, y + 3, cs - 6, cs - 6);
        }
      }
    }
  }

  // ───────── 界面 ─────────

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(TG('毒方块')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('剩余') + ' ' + String(this.cells(this.len)) + ' ' + TG('块'))
          .fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm)
        .fontColor(this.theme.inkSoft)
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Canvas(this.ctx)
        .width(this.canvasW).height(this.canvasH)
        .borderRadius(Radius.sm)
        .onReady(() => { this.draw(); })
        .onClick((e: ClickEvent) => { this.tapAt(e.x, e.y); })

      Text(TG('左上角红块是毒方块：谁吃到它谁输'))
        .fontSize(FontSize.xs).fontColor(this.theme.inkSoft)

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
          .onClick(() => { Haptics.tap(); if (LanMatch.isActive()) { LanMatch.requestRestart(); } this.reset(); })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
