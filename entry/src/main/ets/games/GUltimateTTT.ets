/**
 * 终极井字棋 / Ultimate Tic-Tac-Toe —— 9 个 3×3 小盘嵌套成大盘（2026-12-08，第 379 款）
 *
 * 规则：
 *  · 9 个小盘排成 3×3；先手 X、后手 O；
 *  · 你落在哪个小盘的哪一格，对手下一步就必须去对应的小盘（第 0 格 → 左上小盘）；
 *    如果那个小盘已经分出胜负或下满，对手可以下任意未结束的小盘；
 *  · 小盘里连成三子者赢下该小盘；大盘里赢得三个小盘连成一线者获胜；
 *  · 全部小盘结束仍未分胜负判和。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanMatch, Side } from '../core/LanMatch';
import { LanRace } from '../core/LanRace';

const N: number = 3;
const MAC: number = 9;
const CELLS: number = 81;
const LINES: number[][] = [
  [0, 1, 2], [3, 4, 5], [6, 7, 8],
  [0, 3, 6], [1, 4, 7], [2, 5, 8],
  [0, 4, 8], [2, 4, 6]
];

/** 某 3×3 区段是否三连（0 无，1 X，2 O，3 满） */
function localResult(cells: number[], base: number): number {
  const v: number[] = [cells[base], cells[base + 1], cells[base + 2], cells[base + 3], cells[base + 4],
    cells[base + 5], cells[base + 6], cells[base + 7], cells[base + 8]];
  for (let i = 0; i < LINES.length; i++) {
    const L: number[] = LINES[i];
    const a: number = v[L[0]];
    if (a !== 0 && a === v[L[1]] && a === v[L[2]]) { return a; }
  }
  for (let k = 0; k < 9; k++) { if (v[k] === 0) { return 0; } }
  return 3;
}

/** 大盘是否三连（0 无，1 X，2 O） */
function macroWin(mac: number[]): number {
  for (let i = 0; i < LINES.length; i++) {
    const L: number[] = LINES[i];
    const a: number = mac[L[0]];
    if ((a === 1 || a === 2) && a === mac[L[1]] && a === mac[L[2]]) { return a; }
  }
  return 0;
}

/** RC707：一次候选落子后的纯盘面副本；不读写组件、随机数、答案或日志。 */
interface UtttAfterMove {
  cells: number[];
  mac: number[];
  target: number;
  localWin: number;
}

function utttZeros(n: number): number[] {
  const a: number[] = [];
  for (let i = 0; i < n; i++) { a.push(0); }
  return a;
}

function utttAfterMove(cells: number[], mac: number[], turn: number, i: number): UtttAfterMove {
  const c: number[] = cells.slice();
  c[i] = turn;
  const mb: number = Math.floor(i / 9);
  const lr: number = localResult(c, mb * 9);
  const m: number[] = mac.slice();
  if (lr !== 0) { m[mb] = lr; }
  // 下一手强制盘 = 本次落点在小盘中的位置；该盘已结束/满则自由选盘。
  const local: number = i % 9;
  return { cells: c, mac: m, target: m[local] === 0 ? local : -1, localWin: lr };
}

/**
 * RC707：对手在我方落子后的真实一步威胁。返回2=对手可立即赢下整盘，1=可立即赢下一个小盘，0=无立即赢盘。
 * 只枚举遵从我方送出的 target 空格的合法空位；已赢/满小盘不再落子，和为3也不误当空盘。
 */
function utttReplyThreat(after: UtttAfterMove, turn: number): number {
  const opp: number = turn === 1 ? 2 : 1;
  let localWin: boolean = false;
  for (let j = 0; j < CELLS; j++) {
    if (after.cells[j] !== 0) { continue; }
    const ob: number = Math.floor(j / 9);
    if (after.mac[ob] !== 0) { continue; }
    if (after.target >= 0 && ob !== after.target) { continue; }
    const cc: number[] = after.cells.slice();
    cc[j] = opp;
    const om: number[] = after.mac.slice();
    const lr: number = localResult(cc, ob * 9);
    if (lr !== 0) { om[ob] = lr; }
    if (macroWin(om) === opp) { return 2; }
    if (lr === opp) { localWin = true; }
  }
  return localWin ? 1 : 0;
}

/** 我方落子后在当前小盘制造了多少条“差一子成线”的威胁（只数仍开放的小盘）。 */
function utttThreatCount(cells: number[], mb: number, turn: number): number {
  if (localResult(cells, mb * 9) !== 0) { return 0; }
  const base: number = mb * 9;
  let n: number = 0;
  for (let k = 0; k < LINES.length; k++) {
    const L: number[] = LINES[k];
    let mine: number = 0;
    let empty: number = 0;
    for (let q = 0; q < 3; q++) {
      const v: number = cells[base + L[q]];
      if (v === turn) { mine++; } else if (v === 0) { empty++; }
    }
    if (mine === 2 && empty === 1) { n++; }
  }
  return n;
}

/**
 * RC710：我方走后，对手遵从我方送出的强制盘，有多少个合法应手能“立刻制造>=2条一击威胁”（fork），
 * 且不是立即赢盘/和盘。这样的送法会让对手下一回合拥有双杀，两步风险不应被当成安全中立。
 */
function utttReplyForkCount(after: UtttAfterMove, turn: number): number {
  const opp: number = turn === 1 ? 2 : 1;
  let forks: number = 0;
  for (let j = 0; j < CELLS; j++) {
    if (after.cells[j] !== 0) { continue; }
    const ob: number = Math.floor(j / 9);
    if (after.mac[ob] !== 0) { continue; }
    if (after.target >= 0 && ob !== after.target) { continue; }
    const cc: number[] = after.cells.slice();
    cc[j] = opp;
    const lr: number = localResult(cc, ob * 9);
    if (lr !== 0) { continue; } // 立即赢/和已由 ReplyThreat/终局处理，不算“造叉”。
    if (utttThreatCount(cc, ob, opp) >= 2) { forks++; }
  }
  return forks;
}

/**
 * RC707：AI/提示共用的一步半战术评估（纯函数、确定性，不含难度噪声）。
 * 自己的整盘胜最高；会立即送对手整盘胜的候选重罚；自己赢小盘优先于仅防小盘；再比小盘威胁数与既有权重。
 */
function utttScoreMove(cells: number[], mac: number[], turn: number, i: number): number {
  const a: UtttAfterMove = utttAfterMove(cells, mac, turn, i);
  if (macroWin(a.mac) === turn) { return 1000000; }
  const threat: number = utttReplyThreat(a, turn);
  let sc: number = 0;
  if (threat === 2) { sc -= 900000; } else if (threat === 1) { sc -= 3000; }
  // RC710：比立即输盘轻、比一般位置分重：不把对手送进可造双杀的一步。
  sc -= utttReplyForkCount(a, turn) * 480;
  if (a.localWin === turn) { sc += 5000; }
  const threats: number = utttThreatCount(a.cells, Math.floor(i / 9), turn);
  sc += threats * 160;
  // 自由选盘通常给对手更多选择，略降权；但仍远低于立即输赢的优先级。
  if (a.target < 0) { sc -= 25; }
  const mb: number = Math.floor(i / 9);
  const cix: number = i % 9;
  if (mb === 4) { sc += 30; }
  if (cix === 4) { sc += 12; }
  if (cix === 0 || cix === 2 || cix === 6 || cix === 8) { sc += 6; }
  return sc;
}

/**
 * RC707：可核对的提示理由。只在候选真正赢盘/赢小盘/避免立即失盘/制造双威胁/占中盘时给相应词；
 * 其余仍用既有“限制对手”，不再把单纯位置分说成别的战术。只返回既有TG键，无新文案。
 */
function utttReasonKey(cells: number[], mac: number[], target: number, turn: number, i: number): string {
  const a: UtttAfterMove = utttAfterMove(cells, mac, turn, i);
  if (macroWin(a.mac) === turn) { return '赢下整盘'; }
  if (a.localWin === turn) { return '赢下小盘'; }
  const threat: number = utttReplyThreat(a, turn);
  if (threat === 0) {
    for (let j = 0; j < CELLS; j++) {
      if (j === i || cells[j] !== 0) { continue; }
      const ob: number = Math.floor(j / 9);
      if (mac[ob] !== 0) { continue; }
      if (target >= 0 && ob !== target) { continue; }
      const alt: UtttAfterMove = utttAfterMove(cells, mac, turn, j);
      if (utttReplyThreat(alt, turn) > 0 || utttReplyForkCount(alt, turn) > 0) { return '防守'; }
    }
  }
  const threats: number = utttThreatCount(a.cells, Math.floor(i / 9), turn);
  if (threats >= 2) { return '限制对手'; }
  if (Math.floor(i / 9) === 4) { return '占住中盘'; }
  return '限制对手';
}

@Component
export struct GUltimateTTT {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private mac: number[] = [];
  @State private turn: number = 1;
  @State private target: number = -1;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hotSeat: boolean = false;
  @State private hintCell: number = -1;

  private cs: number = 76;
  private off: number = 8;
  private gap: number = 8;
  private ready: boolean = false;
  private canvasCtx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private aiTimer: number = -1;
  private testing: boolean = false;
  private tick: number = 0;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    const cap: number = Math.min(Bp.width - 32, Bp.height * 0.62);
    this.cs = Math.max(34, Math.floor((cap - 2 * this.gap) / 9));
    this.off = 8;
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.runSelfTest();
    this.runWhyTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    if (LanMatch.isActive()) { this.msg = TG('联机对局：等对手'); }
    this.startedAt = Date.now();
  }

  aboutToDisappear(): void { this.cancelAi(); }

  onRestart(): void {
    this.cancelAi();
    this.testing = false;
    this.reset();
    this.startedAt = Date.now();
  }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private reset(): void {
    const c: number[] = [];
    for (let i = 0; i < CELLS; i++) { c.push(0); }
    const m: number[] = [];
    for (let i = 0; i < MAC; i++) { m.push(0); }
    this.cells = c; this.mac = m;
    this.turn = 1; this.target = -1; this.over = false; this.hintCell = -1;
    this.msg = TG('X 先手：点任意一格开始');
    this.tick = 0;
    this.draw();
  }

  private xs(col: number): number { return this.off + col * this.cs + Math.floor(col / 3) * this.gap; }
  private ys(row: number): number { return this.off + row * this.cs + Math.floor(row / 3) * this.gap; }

  private boardSize(): number { return this.off * 2 + 9 * this.cs + 2 * this.gap; }

  private onReady(): void { this.ready = true; this.draw(); }

  private draw(): void {
    if (!this.ready) { return; }
    const ctx = this.canvasCtx;
    const W: number = this.boardSize();
    ctx.clearRect(0, 0, W, W);
    ctx.fillStyle = Skin.surfaceBg(this.theme.surface);
    ctx.fillRect(0, 0, W, W);
    ctx.strokeStyle = Skin.def().line;
    ctx.lineWidth = 1;
    ctx.strokeRect(0.5, 0.5, W - 1, W - 1);
    // 细格线
    ctx.strokeStyle = Skin.def().line;
    ctx.lineWidth = 1;
    for (let k = 1; k < 9; k++) {
      if (k === 3 || k === 6) { continue; }
      const gx: number = this.off + k * this.cs + (k > 3 ? this.gap : 0);
      ctx.beginPath(); ctx.moveTo(gx, this.off); ctx.lineTo(gx, W - this.off); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(this.off, gx); ctx.lineTo(W - this.off, gx); ctx.stroke();
    }
    // 粗分组线
    ctx.lineWidth = 3;
    ctx.strokeStyle = Skin.def().line;
    for (let k = 1; k < 3; k++) {
      const gx: number = this.xs(k * 3) - this.gap / 2;
      ctx.beginPath(); ctx.moveTo(gx, this.off); ctx.lineTo(gx, W - this.off); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(this.off, gx); ctx.lineTo(W - this.off, gx); ctx.stroke();
    }
    // 已赢下的小盘：半透明覆盖 + 大符号
    for (let mb = 0; mb < MAC; mb++) {
      const lr: number = this.mac[mb];
      if (lr !== 1 && lr !== 2) { continue; }
      const r0: number = Math.floor(mb / 3);
      const c0: number = mb % 3;
      const bx: number = this.xs(c0 * 3) - this.gap / 2;
      const by: number = this.ys(r0 * 3) - this.gap / 2;
      const bw: number = this.cs * 3 + this.gap;
      ctx.globalAlpha = 0.18;
      ctx.fillStyle = lr === 1 ? Palette.primary : Palette.amber;
      ctx.fillRect(bx, by, bw, bw);
      ctx.globalAlpha = 1;
      ctx.fillStyle = lr === 1 ? Palette.primary : Palette.amber;
      ctx.font = 'bold ' + Math.floor(this.cs * 1.5) + 'px sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(lr === 1 ? 'X' : 'O', bx + bw / 2, by + bw / 2);
    }
    // 棋子
    for (let i = 0; i < CELLS; i++) {
      const v: number = this.cells[i];
      if (v === 0) { continue; }
      const r: number = Math.floor(i / 9);
      const c: number = i % 9;
      const cx: number = this.xs(c) + this.cs / 2;
      const cy: number = this.ys(r) + this.cs / 2;
      ctx.strokeStyle = v === 1 ? Palette.primary : Palette.amber;
      ctx.lineWidth = Math.max(2, this.cs * 0.1);
      const s: number = this.cs * 0.24;
      if (v === 1) {
        ctx.beginPath(); ctx.moveTo(cx - s, cy - s); ctx.lineTo(cx + s, cy + s);
        ctx.moveTo(cx + s, cy - s); ctx.lineTo(cx - s, cy + s); ctx.stroke();
      } else {
        ctx.beginPath(); ctx.arc(cx, cy, s, 0, Math.PI * 2); ctx.stroke();
      }
    }
    // 提示环
    if (this.hintCell >= 0) {
      const r: number = Math.floor(this.hintCell / 9);
      const c: number = this.hintCell % 9;
      ctx.beginPath();
      ctx.arc(this.xs(c) + this.cs / 2, this.ys(r) + this.cs / 2, this.cs * 0.38, 0, Math.PI * 2);
      ctx.strokeStyle = Palette.emerald;
      ctx.lineWidth = 3;
      ctx.stroke();
    }
  }

  private canPlay(mb: number): boolean { return this.mac[mb] === 0; }

  private legal(i: number): boolean {
    if (this.over || i < 0 || i >= CELLS || this.cells[i] !== 0) { return false; }
    const mb: number = Math.floor(i / 9);
    if (!this.canPlay(mb)) { return false; }
    if (this.target >= 0 && mb !== this.target) { return false; }
    return true;
  }

  private canAct(): boolean {
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === 1;
  }

  private myNum(): number { return LanMatch.mySide() === Side.HOST ? 1 : 2; }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 2 || d.charAt(0) !== 'm') { return; }
    const idx: number = Number.parseInt(d.substring(1), 10);
    if (idx < 0 || idx >= CELLS || this.cells[idx] !== 0) { return; }
    const save: number = this.turn;
    this.turn = this.myNum() === 1 ? 2 : 1;
    this.play(idx, false);
    this.turn = this.myNum();
    this.draw();
  }

  private play(i: number, recordAction: boolean = true): void {
    if (!this.legal(i)) { return; }
    const mb: number = Math.floor(i / 9);
    const c: number[] = this.cells.slice();
    c[i] = this.turn;
    this.cells = c;
    if (recordAction && LanMatch.isActive()) { LanMatch.record('m' + String(i)); }
    const res: number = localResult(c, mb * 9);
    if (res !== 0) {
      const m: number[] = this.mac.slice();
      m[mb] = res;
      this.mac = m;
    }
    // 下一手的目标小盘 = 本格在小盘里的位置
    const local: number = i % 9;
    this.target = this.mac[local] === 0 ? local : -1;
    this.hintCell = -1;
    const w: number = macroWin(this.mac);
    this.tick++;
    this.draw();
    if (w !== 0) { this.finish(w === 1 ? 1 : 2); return; }
    let all: boolean = true;
    for (let k = 0; k < MAC; k++) { if (this.mac[k] === 0) { all = false; } }
    if (all) { this.finish(0); return; }
    this.turn = this.turn === 1 ? 2 : 1;
    this.draw();
    if (LanMatch.isActive()) { this.turn = this.myNum(); this.draw(); return; }
    if (!this.hotSeat && this.turn === 2) { this.scheduleAi(); }
  }

  private scheduleAi(): void {
    this.cancelAi();
    const level: number = GameDiff.of('ultimate_tic_tac_toe');
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiMove(level); }, 360);
  }

  /** AI：先找能直接赢下大盘/小盘的点，再按中心偏好挑 */
  private aiMove(level: number): void {
    if (this.over || this.turn !== 2) { return; }
    const cands: number[] = [];
    for (let i = 0; i < CELLS; i++) { if (this.legal(i)) { cands.push(i); } }
    if (cands.length === 0) { return; }
    let best: number = cands[0];
    let bestScore: number = -1e9;
    for (let k = 0; k < cands.length; k++) {
      const i: number = cands[k];
      // RC707：共用纯战术评估（自己赢整盘 > 防对手立即赢整盘 > 自己赢小盘 > 防小盘/造威胁/占位）。
      let sc: number = utttScoreMove(this.cells, this.mac, 2, i);
      // 难度仍只作用在非战术的小幅噪声；不会盖过立即赢盘或防止立即输盘的大分差。
      sc += Math.floor(Math.random() * (level === 0 ? 600 : (level === 1 ? 120 : 0)));
      if (sc > bestScore) { bestScore = sc; best = i; }
    }
    this.play(best);
  }

  /** RC707：提示理由直接来自刚才的候选评估，不预写“限制对手”。 */
  private whyUltimate(cells: number[], mac: number[], target: number, turn: number, i: number): string {
    return TG(utttReasonKey(cells, mac, target, turn, i));
  }

  /** RC709：仅中日文保留全角括号；拉丁/其他文字使用符合本地排版的空格+ASCII括号，避免 Suggestion: …（…） 混排。 */
  private whyWrap(why: string): string {
    const code: string = this.langCode;
    if (code === 'zh' || code === 'zh-Hant' || code === 'ja') {
      return '（' + why + '）';
    }
    return ' (' + why + ')';
  }

  private hint(): void {
    if (this.over) { return; }
    if (!this.hotSeat && this.turn !== 1) { return; }
    let best: number = -1;
    let bestScore: number = -1e9;
    for (let i = 0; i < CELLS; i++) {
      if (!this.legal(i)) { continue; }
      const sc: number = utttScoreMove(this.cells, this.mac, this.turn, i);
      if (sc > bestScore) { bestScore = sc; best = i; }
    }
    if (best < 0) { return; }
    this.hintCell = best;
    const why: string = this.whyUltimate(this.cells, this.mac, this.target, this.turn, best);
    this.msg = TG('建议：') + String(Math.floor(best / 9) + 1) + ',' + String(best % 9 + 1) + this.whyWrap(why);
    this.draw();
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === 0 ? TG('和棋') : (winner === 1 ? TG('X 赢了') : TG('O 赢了'));
    this.tick++;
    this.draw();
    const res: GameResult = {
      gameId: 'ultimate_tic_tac_toe', solved: winner === 1,
      score: winner === 1 ? 560 : (winner === 0 ? 240 : 140),
      durationMs: Date.now() - this.startedAt
    };
    if (this.testing) { return; }
LanRace.noteDone();
        this.onFinish(res);
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'ultimate_tic_tac_toe');
    this.reset();
    this.applyRemote('m40');
    const ok: boolean = this.cells[40] === 2 && this.turn === 1;
    LanMatch.end();
    console.info('UTTTLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private runSelfTest(): void {
    this.testing = true;
    this.reset();
    // 1) 大盘三连判定
    const w: number = macroWin([1, 1, 1, 0, 0, 0, 0, 0, 0]);
    // 2) 强制目标：target=4 时，4 号盘的格子合法，0 号盘不合法
    this.target = 4;
    const inTarget: boolean = this.legal(36);
    const offTarget: boolean = this.legal(0);
    // 3) 小盘三连判定
    const c: number[] = this.cells.slice();
    c[0] = 1; c[1] = 1; c[2] = 1;
    const local: number = localResult(c, 0);
    this.testing = false;
    const ok: boolean = w === 1 && inTarget && !offTarget && local === 1;
    console.info('UTTTTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  /** RC707：纯固定盘面战术自测；不改本局、不调用随机数。 */
  private runWhyTest(): void {
    const t0: number = Date.now();
    // t1 自己完成第三个小盘并赢下整盘：最高优先级与准确理由。
    const m1: number[] = utttZeros(9); m1[0] = 2; m1[1] = 2;
    const c1: number[] = utttZeros(81); c1[18] = 2; c1[19] = 2;
    const s1: number = utttScoreMove(c1, m1, 2, 20);
    const t1: boolean = s1 === 1000000 && this.whyUltimate(c1, m1, -1, 2, 20) === TG('赢下整盘');
    // t2 只赢下一个小盘（未形成大盘三连）。
    const m2: number[] = utttZeros(9);
    const c2: number[] = utttZeros(81); c2[0] = 2; c2[1] = 2;
    const s2: number = utttScoreMove(c2, m2, 2, 2);
    const t2: boolean = s2 >= 5000 && s2 < 10000 && macroWin(utttAfterMove(c2, m2, 2, 2).mac) === 0 &&
      this.whyUltimate(c2, m2, -1, 2, 2) === TG('赢下小盘');
    // t3 对手已拿两个小盘并在第三盘两连：送自由选盘会立即输整盘；占中盘安全转向并给出“防守”。
    const m3: number[] = utttZeros(9); m3[0] = 1; m3[1] = 1;
    const c3: number[] = utttZeros(81); c3[21] = 1; c3[22] = 1;
    const riskyMacro: number = utttScoreMove(c3, m3, 2, 18);
    const safeCenter: number = utttScoreMove(c3, m3, 2, 40);
    const t3: boolean = riskyMacro < -800000 && safeCenter > 0 && safeCenter > riskyMacro &&
      utttReplyThreat(utttAfterMove(c3, m3, 2, 18), 2) === 2 &&
      utttReplyThreat(utttAfterMove(c3, m3, 2, 40), 2) === 0 &&
      this.whyUltimate(c3, m3, -1, 2, 40) === TG('防守') && this.whyUltimate(c3, m3, -1, 2, 23) === TG('防守');
    // t4 对手只威胁立即赢一个小盘：直接占住成线空位比把对手送去该盘更优。
    const m4: number[] = utttZeros(9);
    const c4: number[] = utttZeros(81); c4[1] = 1; c4[2] = 1;
    const blockLocal: number = utttScoreMove(c4, m4, 2, 0);
    const feedLocal: number = utttScoreMove(c4, m4, 2, 9);
    const t4: boolean = utttReplyThreat(utttAfterMove(c4, m4, 2, 9), 2) === 1 &&
      utttReplyThreat(utttAfterMove(c4, m4, 2, 0), 2) === 0 && blockLocal > feedLocal &&
      this.whyUltimate(c4, m4, -1, 2, 0) === TG('防守');
    // t5 双威胁计数与空盘中心偏好理由。
    const c5: number[] = utttZeros(81); c5[0] = 2; c5[1] = 2; c5[4] = 2;
    const m7: number[] = utttZeros(9); const c7: number[] = utttZeros(81);
    const t5: boolean = utttThreatCount(c5, 0, 2) >= 2 && utttScoreMove(c7, m7, 1, 40) > utttScoreMove(c7, m7, 1, 41) &&
      this.whyUltimate(c7, m7, -1, 1, 40) === TG('占住中盘');
    // t6 填满成和的小盘必须写成3并关闭，不得继续被当作开放盘。
    const c6: number[] = utttZeros(81);
    // RC708：真和局图案（横/竖/两条对角均无三连）；避免旧夹具实际形成O斜线三连。
    const pat: number[] = [2, 1, 2, 2, 1, 1, 1, 2, 0];
    for (let k = 0; k < 9; k++) { c6[k] = pat[k]; }
    const drawAfter: UtttAfterMove = utttAfterMove(c6, utttZeros(9), 2, 8);
    const t6: boolean = drawAfter.localWin === 3 && drawAfter.mac[0] === 3;
    // t7 RC710：对手在5号小盘的0/5位已有两子；若我方送到5号盘，对手下8位可同时威胁两路（造叉）。
    // 我方改送空盘，不给对手造叉；评分应更优，避叉提示理由为“防守”。
    const m8: number[] = utttZeros(9);
    const c8: number[] = utttZeros(81); c8[45] = 1; c8[50] = 1;
    const riskyFork: number = utttScoreMove(c8, m8, 2, 23); // 23%9=5 -> 送对手去5号盘
    const safeFork: number = utttScoreMove(c8, m8, 2, 24);   // 24%9=6 -> 送对手去空6号盘
    const forkCount: number = utttReplyForkCount(utttAfterMove(c8, m8, 2, 23), 2);
    const t7: boolean = forkCount >= 1 && utttReplyThreat(utttAfterMove(c8, m8, 2, 23), 2) === 0 &&
      utttReplyForkCount(utttAfterMove(c8, m8, 2, 24), 2) === 0 && safeFork > riskyFork &&
      riskyFork < 0 && this.whyUltimate(c8, m8, -1, 2, 24) === TG('防守');
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7;
    console.info('UTTTWHYTEST self=' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) +
      ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) +
      ' t7=' + String(t7) + ' riskyMacro=' + String(riskyMacro) + ' safeCenter=' + String(safeCenter) +
      ' blockLocal=' + String(blockLocal) + ' feedLocal=' + String(feedLocal) +
      ' forkRisk=' + String(forkCount) + ' riskyFork=' + String(riskyFork) + ' safeFork=' + String(safeFork) +
      ' ms=' + String(Date.now() - t0));
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(this.turn === 1 ? 'X' : 'O')
          .fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.turn === 1 ? Palette.primary : Palette.amber)
        Text(this.msg)
          .fontSize(FontSize.sm).fontColor(this.theme.inkSoft)
          .maxLines(2).layoutWeight(1)
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Row({ space: Space.sm }) {
        Button(TG('提示'))
          .fontSize(FontSize.sm).layoutWeight(1)
            .backgroundColor(Skin.surfaceBg(this.theme.surface))
          .fontColor(Skin.inkColor(this.theme.ink))
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(this.hotSeat ? TG('双人') : TG('1 人 + AI'))
          .fontSize(FontSize.sm).layoutWeight(1)
            .backgroundColor(Skin.surfaceBg(this.theme.surface))
          .fontColor(Skin.inkColor(this.theme.ink))
          .onClick(() => {
            Haptics.tap();
            this.hotSeat = !this.hotSeat;
            this.reset();
            this.msg = this.hotSeat ? TG('双人：轮流落子') : TG('X 先手：点任意一格开始');
          })
      }.width('100%').padding({ left: Space.md, right: Space.md })

      Canvas(this.canvasCtx)
        .width(this.boardSize())
        .height(this.boardSize())
        .onReady(() => { this.onReady(); })
        .onTouch((e: TouchEvent) => {
          if (e.type !== TouchType.Down) { return; }
          if (!this.canAct()) { return; }
          const x: number = e.touches[0].x;
          const y: number = e.touches[0].y;
          // 反算行列
          let col: number = -1;
          let row: number = -1;
          for (let c = 0; c < 9; c++) {
            if (x >= this.xs(c) - this.gap / 2 && x < this.xs(c) + this.cs + this.gap / 2) { col = c; }
          }
          for (let r = 0; r < 9; r++) {
            if (y >= this.ys(r) - this.gap / 2 && y < this.ys(r) + this.cs + this.gap / 2) { row = r; }
          }
          if (row < 0 || col < 0) { return; }
          const i: number = row * 9 + col;
          if (!this.legal(i)) { Haptics.fail(); return; }
          Haptics.tap();
          this.play(i);
        })

      Text(TG('落子决定对手下一盘；先赢下三个小盘连成一线'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .textAlign(TextAlign.Center).maxLines(2)
        .padding({ left: Space.md, right: Space.md })
    }
    .width('100%')
    .padding({ top: Space.sm, bottom: Space.md })
  }
}
