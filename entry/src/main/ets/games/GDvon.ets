/**
 * #457 德冯 DVONN（GIPF 计划风格叠摞抽象棋，原创 ArkTS 实现）
 *
 * 规则（本应用明确边界）：
 *   · 49 格长六边形棋盘：5 行（9/10/11/10/9 格）三角格阵；格号 0..48 行优先。
 *   · 白方（你）= 23 白子 + 2 红子（德冯子），黑方（电脑）= 23 黑子 + 1 红子；红子中立。
 *   · 布子阶段：白放红1 → 黑放红2 → 白放红3 → 黑放黑子 → 白放白子，交替放满 49 格；随后由白方立即先走移动阶段。
 *   · 移动阶段：每回合移动一摞顶子为己方的棋子；整摞沿直线恰好移动「摞高」格，可越过空格/棋子，落点必须是已被占据的格；
 *     四周 6 个相邻格全被占据的摞不能移动；单枚红子不能移动（被压入摞后可随摞移动）。
 *   · 每次移动后，所有与红子（或含红子的摞）不连通的摞立即移出棋盘；红子自身永远保留。
 *   · 无合法移动的一方跳过；双方都无合法移动时结束：按每摞顶子颜色清点摞中棋子总数，多者胜，相等和棋。
 *   · 计分：胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20，和 = 40；提示次数按难度 3/2/1。
 *   · 日志 DVONN_START / DVONN_TURN / DVONN_HUMAN / DVONN_AI / DVONN_REMOVE / DVONN_PASS / DVONN_HINT / DVONN_UNDO / DVONN_END / DVONNTEST。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const DV_ROWS: number[] = [9, 10, 11, 10, 9];
const DV_START: number[] = [0, 9, 19, 30, 40];
const DV_DX: number[] = [2, 1, 0, 1, 2];
const DV_DR: number[] = [0, 0, 1, 1, -1, -1];
const DV_DXD: number[] = [2, -2, 1, -1, 1, -1];
const DV_N: number = 49;
const DV_PW: number = 0;
const DV_PB: number = 1;
const DV_PR: number = 2;
const DV_PH_PLACE: number = 0;
const DV_PH_MOVE: number = 1;
const DV_PH_OVER: number = 2;
const DV_ACT_PLACE: number = 0;
const DV_ACT_MOVE: number = 1;
const DV_NODE_CAP: number = 400;
const DV_INF: number = 100000000;

interface DvState { cells: number[][]; turn: number; phase: number; filled: number; moves: number; passes: number; removed: number; winner: number; sw: number; sb: number; }
interface DvAct { kind: number; from: number; to: number; }
interface DvTest { pass: number; fail: number; line: string; }

function dvRowOf(i: number): number { if (i < 9) { return 0; } if (i < 19) { return 1; } if (i < 30) { return 2; } if (i < 40) { return 3; } return 4; }
function dvColOf(i: number): number { return i - DV_START[dvRowOf(i)]; }
function dvXOf(i: number): number { const r: number = dvRowOf(i); return 2 * (i - DV_START[r]) + DV_DX[r]; }
function dvIdOf(r: number, x: number): number {
  if (r < 0 || r > 4) { return -1; }
  const d: number = x - DV_DX[r];
  if (d < 0 || d % 2 !== 0) { return -1; }
  const c: number = d / 2;
  if (c < 0 || c >= DV_ROWS[r]) { return -1; }
  return DV_START[r] + c;
}
function dvStepTarget(i: number, d: number, k: number): number {
  const r: number = dvRowOf(i) + DV_DR[d] * k;
  const x: number = dvXOf(i) + DV_DXD[d] * k;
  return dvIdOf(r, x);
}
function dvAdj(i: number): number[] {
  const out: number[] = [];
  for (let d = 0; d < 6; d++) { const t: number = dvStepTarget(i, d, 1); if (t >= 0) { out.push(t); } }
  return out;
}
function dvNewGame(): DvState {
  const cs: number[][] = [];
  for (let i = 0; i < DV_N; i++) { cs.push([]); }
  return { cells: cs, turn: 0, phase: DV_PH_PLACE, filled: 0, moves: 0, passes: 0, removed: 0, winner: -1, sw: 0, sb: 0 };
}
function dvClone(st: DvState): DvState {
  const cs: number[][] = [];
  for (let i = 0; i < DV_N; i++) { cs.push(st.cells[i].slice()); }
  return { cells: cs, turn: st.turn, phase: st.phase, filled: st.filled, moves: st.moves, passes: st.passes, removed: st.removed, winner: st.winner, sw: st.sw, sb: st.sb };
}
function dvRequiredPiece(filled: number): number { if (filled < 3) { return DV_PR; } return filled % 2; }
function dvPieceStr(piece: number): string { if (piece === DV_PR) { return 'red'; } if (piece === DV_PW) { return 'white'; } if (piece === DV_PB) { return 'black'; } return '-'; }
function dvHasRed(cells: number[][], i: number): boolean {
  const s: number[] = cells[i];
  for (let k = 0; k < s.length; k++) { if (s[k] === DV_PR) { return true; } }
  return false;
}
function dvTop(cells: number[][], i: number): number { const s: number[] = cells[i]; return s.length === 0 ? -1 : s[s.length - 1]; }
function dvSurrounded(cells: number[][], i: number): boolean {
  if (cells[i].length === 0) { return false; }
  let deg: number = 0; let occ: number = 0;
  for (let d = 0; d < 6; d++) {
    const t: number = dvStepTarget(i, d, 1);
    if (t >= 0) { deg += 1; if (cells[t].length > 0) { occ += 1; } }
  }
  return deg === 6 && occ === 6;
}
function dvEmptyCells(st: DvState): number[] {
  const out: number[] = [];
  for (let i = 0; i < DV_N; i++) { if (st.cells[i].length === 0) { out.push(i); } }
  return out;
}
function dvLegalFor(st: DvState, player: number): DvAct[] {
  const out: DvAct[] = [];
  if (st.phase === DV_PH_OVER) { return out; }
  if (st.phase === DV_PH_PLACE) {
    for (let i = 0; i < DV_N; i++) { if (st.cells[i].length === 0) { out.push({ kind: DV_ACT_PLACE, from: -1, to: i }); } }
    return out;
  }
  for (let i = 0; i < DV_N; i++) {
    const s: number[] = st.cells[i];
    if (s.length === 0) { continue; }
    const top: number = s[s.length - 1];
    if (top !== player) { continue; }
    if (dvSurrounded(st.cells, i)) { continue; }
    const h: number = s.length;
    for (let d = 0; d < 6; d++) {
      const t: number = dvStepTarget(i, d, h);
      if (t >= 0 && st.cells[t].length > 0) { out.push({ kind: DV_ACT_MOVE, from: i, to: t }); }
    }
  }
  return out;
}
function dvLegal(st: DvState): DvAct[] {
  if (st.phase === DV_PH_PLACE) { return dvLegalFor(st, st.filled % 2); }
  if (st.phase === DV_PH_MOVE) { return dvLegalFor(st, st.turn); }
  return [];
}
function dvHasLegal(st: DvState, player: number): boolean { return dvLegalFor(st, player).length > 0; }
function dvSameAct(a: DvAct, b: DvAct): boolean { return a.kind === b.kind && a.from === b.from && a.to === b.to; }
function dvInLegal(legal: DvAct[], act: DvAct): boolean {
  for (let i = 0; i < legal.length; i++) { if (dvSameAct(legal[i], act)) { return true; } }
  return false;
}
function dvRemoveDisconnected(cells: number[][]): number {
  const seen: boolean[] = [];
  for (let i = 0; i < DV_N; i++) { seen.push(false); }
  const q: number[] = [];
  for (let i = 0; i < DV_N; i++) {
    if (cells[i].length > 0 && dvHasRed(cells, i) && !seen[i]) { seen[i] = true; q.push(i); }
  }
  let qi: number = 0;
  while (qi < q.length) {
    const cur: number = q[qi]; qi += 1;
    const adj: number[] = dvAdj(cur);
    for (let k = 0; k < adj.length; k++) {
      const j: number = adj[k];
      if (!seen[j] && cells[j].length > 0) { seen[j] = true; q.push(j); }
    }
  }
  let removedPieces: number = 0;
  for (let i = 0; i < DV_N; i++) {
    if (cells[i].length > 0 && !seen[i]) { removedPieces += cells[i].length; cells[i] = []; }
  }
  return removedPieces;
}
function dvCount(st: DvState): number[] {
  let w: number = 0; let b: number = 0;
  for (let i = 0; i < DV_N; i++) {
    const s: number[] = st.cells[i];
    if (s.length === 0) { continue; }
    const top: number = s[s.length - 1];
    if (top === DV_PW) { w += s.length; } else if (top === DV_PB) { b += s.length; }
  }
  return [w, b];
}
function dvFinalize(st: DvState): void {
  const c: number[] = dvCount(st);
  st.sw = c[0]; st.sb = c[1];
  st.winner = c[0] > c[1] ? DV_PW : (c[1] > c[0] ? DV_PB : 2);
  st.phase = DV_PH_OVER;
}
function dvSettle(st: DvState): void {
  if (st.phase !== DV_PH_MOVE) { return; }
  const cur: number = st.turn;
  if (!dvHasLegal(st, cur)) {
    if (!dvHasLegal(st, 1 - cur)) { dvFinalize(st); return; }
    st.turn = 1 - cur; st.passes += 1;
  }
}
function dvApply(st: DvState, act: DvAct): DvState {
  const ns: DvState = dvClone(st);
  if (ns.phase === DV_PH_OVER) { return ns; }
  const legal: DvAct[] = dvLegal(st);
  if (!dvInLegal(legal, act)) { return ns; }
  if (st.phase === DV_PH_PLACE) {
    const piece: number = dvRequiredPiece(st.filled);
    ns.cells[act.to] = [piece];
    ns.filled = st.filled + 1;
    ns.moves = st.moves + 1;
    if (ns.filled >= DV_N) { ns.phase = DV_PH_MOVE; ns.turn = 0; dvSettle(ns); }
    else { ns.turn = ns.filled % 2; }
    return ns;
  }
  const src: number[] = ns.cells[act.from];
  const dst: number[] = ns.cells[act.to];
  const merged: number[] = [];
  for (let k = 0; k < dst.length; k++) { merged.push(dst[k]); }
  for (let k = 0; k < src.length; k++) { merged.push(src[k]); }
  ns.cells[act.to] = merged;
  ns.cells[act.from] = [];
  ns.moves = st.moves + 1;
  ns.removed = st.removed + dvRemoveDisconnected(ns.cells);
  ns.turn = 1 - st.turn;
  dvSettle(ns);
  return ns;
}

// ───────── AI：简单 = 合法集中等概率（LCG）；普通 = 贪心/静态评估；困难 = 启发式布子 + 确定性 Alpha-Beta ─────────
function dvDist(a: number, b: number): number {
  const dr: number = Math.abs(dvRowOf(a) - dvRowOf(b));
  const dX: number = Math.abs(dvXOf(a) - dvXOf(b));
  const hx: number = Math.ceil(dX / 2);
  return dr > hx ? dr : hx;
}
function dvPlaceScore(st: DvState, cell: number, piece: number): number {
  const r: number = dvRowOf(cell); const X: number = dvXOf(cell);
  const adj: number[] = dvAdj(cell); const deg: number = adj.length;
  const cent: number = (10 - Math.abs(X - 10)) + (2 - Math.abs(r - 2)) * 2;
  let dmin: number = 99;
  for (let i = 0; i < DV_N; i++) {
    if (st.cells[i].length > 0 && dvHasRed(st.cells, i)) { const d: number = dvDist(cell, i); if (d < dmin) { dmin = d; } }
  }
  if (piece === DV_PR) {
    const spread: number = dmin < 99 ? Math.min(dmin, 6) * 12 : 0;
    return cent * 10 + deg * 8 + spread;
  }
  let sup: number = 0;
  for (let k = 0; k < adj.length; k++) {
    const j: number = adj[k];
    if (st.cells[j].length > 0) {
      if (dvHasRed(st.cells, j)) { sup += 12; }
      const top: number = st.cells[j][st.cells[j].length - 1];
      if (top === piece) { sup += 8; } else if (top !== DV_PR) { sup -= 2; }
    }
  }
  const near: number = dmin < 99 ? Math.max(0, 6 - dmin) * 6 : 0;
  return sup * 10 + near + cent * 2;
}
function dvPlaceNormal(st: DvState): DvAct {
  const piece: number = dvRequiredPiece(st.filled);
  let best: number = -1; let bestS: number = -999999;
  for (let c = 0; c < DV_N; c++) {
    if (st.cells[c].length > 0) { continue; }
    const s: number = dvPlaceScore(st, c, piece);
    if (s > bestS) { bestS = s; best = c; }
  }
  return { kind: DV_ACT_PLACE, from: -1, to: best < 0 ? 0 : best };
}
function dvPlaceHard(st: DvState): DvAct {
  const piece: number = dvRequiredPiece(st.filled);
  const nextPiece: number = dvRequiredPiece(st.filled + 1);
  let best: number = -1; let bestS: number = -9999999;
  for (let c = 0; c < DV_N; c++) {
    if (st.cells[c].length > 0) { continue; }
    const own: number = dvPlaceScore(st, c, piece);
    st.cells[c] = [piece];
    let oppBest: number = -999999;
    for (let j = 0; j < DV_N; j++) {
      if (st.cells[j].length > 0) { continue; }
      const os: number = dvPlaceScore(st, j, nextPiece);
      if (os > oppBest) { oppBest = os; }
    }
    st.cells[c] = [];
    const net: number = own - oppBest * 0.35;
    if (net > bestS) { bestS = net; best = c; }
  }
  return { kind: DV_ACT_PLACE, from: -1, to: best < 0 ? 0 : best };
}
function dvEval(st: DvState, seat: number): number {
  let mine: number = 0; let opp: number = 0; let ms: number = 0; let os: number = 0; let mr: number = 0; let orr: number = 0;
  for (let i = 0; i < DV_N; i++) {
    const s: number[] = st.cells[i];
    if (s.length === 0) { continue; }
    const top: number = s[s.length - 1];
    if (top === seat) { mine += s.length; ms += 1; if (dvHasRed(st.cells, i)) { mr += 1; } }
    else if (top === 1 - seat) { opp += s.length; os += 1; if (dvHasRed(st.cells, i)) { orr += 1; } }
  }
  return (mine - opp) * 100 + (ms - os) * 6 + (mr - orr) * 25;
}
function dvEvalState(st: DvState, seat: number): number {
  if (st.phase === DV_PH_OVER) { if (st.winner === 2) { return 0; } return st.winner === seat ? 500000 : -500000; }
  return dvEval(st, seat);
}
function dvMoveNormal(st: DvState): DvAct {
  const seat: number = st.turn;
  const legal: DvAct[] = dvLegalFor(st, seat);
  let best: DvAct = legal[0]; let bestV: number = -99999999;
  for (let i = 0; i < legal.length; i++) {
    const ns: DvState = dvApply(st, legal[i]);
    const v: number = dvEvalState(ns, seat);
    if (v > bestV) { bestV = v; best = legal[i]; }
  }
  return best;
}
function dvSearch(st: DvState, depth: number, alpha0: number, beta0: number, nodes: number[]): number {
  nodes[0] += 1;
  const seat: number = st.turn;
  if (st.phase === DV_PH_OVER || depth <= 0 || nodes[0] > DV_NODE_CAP) { return dvEvalState(st, seat); }
  const moves: DvAct[] = dvLegalFor(st, seat);
  if (moves.length === 0) { return dvEvalState(st, seat); }
  let alpha: number = alpha0; let beta: number = beta0; let best: number = -DV_INF;
  for (let i = 0; i < moves.length; i++) {
    const ns: DvState = dvApply(st, moves[i]);
    let v: number = 0;
    if (ns.phase === DV_PH_OVER) { v = ns.winner === 2 ? 0 : (ns.winner === seat ? 500000 : -500000); }
    else if (ns.turn === seat) { v = dvSearch(ns, depth - 1, alpha, beta, nodes); }
    else { v = -dvSearch(ns, depth - 1, -beta, -alpha, nodes); }
    if (v > best) { best = v; }
    if (best > alpha) { alpha = best; }
    if (alpha >= beta) { break; }
  }
  return best;
}
function dvMoveHard(st: DvState): DvAct {
  const seat: number = st.turn;
  const legal: DvAct[] = dvLegalFor(st, seat);
  let best: DvAct = legal[0]; let bestV: number = -DV_INF;
  const nodes: number[] = [0];
  for (let i = 0; i < legal.length; i++) {
    const ns: DvState = dvApply(st, legal[i]);
    let v: number = 0;
    if (ns.phase === DV_PH_OVER) { v = ns.winner === 2 ? 0 : (ns.winner === seat ? 500000 : -500000); }
    else if (ns.turn === seat) { v = dvSearch(ns, 1, -DV_INF, DV_INF, nodes); }
    else { v = -dvSearch(ns, 1, -DV_INF, DV_INF, nodes); }
    if (v > bestV) { bestV = v; best = legal[i]; }
  }
  return best;
}
function dvAiAct(st: DvState, diff: number, salt: number): DvAct {
  const legal: DvAct[] = dvLegal(st);
  if (legal.length === 0) { return { kind: -1, from: -1, to: -1 }; }
  if (diff <= 0) {
    const actor: number = st.phase === DV_PH_PLACE ? st.filled % 2 : st.turn;
    let st0: number = (salt * 2654435761) % 4294967296;
    if (st0 < 0) { st0 = st0 + 4294967296; }
    st0 = (st0 + st.moves * 40503 + actor * 97 + 17) % 4294967296;
    const st1: number = (st0 * 1664525 + 1013904223) % 4294967296;
    const idx: number = Math.floor(st1) % legal.length;
    return legal[idx];
  }
  if (st.phase === DV_PH_PLACE) { return diff >= 2 ? dvPlaceHard(st) : dvPlaceNormal(st); }
  return diff >= 2 ? dvMoveHard(st) : dvMoveNormal(st);
}
function dvHintAct(st: DvState, diff: number): DvAct {
  const legal: DvAct[] = dvLegal(st);
  if (legal.length === 0) { return { kind: -1, from: -1, to: -1 }; }
  if (st.phase === DV_PH_PLACE) { return diff > 0 ? dvPlaceHard(st) : dvPlaceNormal(st); }
  return diff >= 2 ? dvMoveHard(st) : dvMoveNormal(st);
}

// ───────── 自测 DURAK 风格 8 组 ─────────
function dvState(cells: number[][], turn: number): DvState {
  let nOn: number = 0;
  for (let i = 0; i < DV_N; i++) { nOn += cells[i].length; }
  return { cells: cells, turn: turn, phase: DV_PH_MOVE, filled: DV_N, moves: DV_N, passes: 0, removed: DV_N - nOn, winner: -1, sw: 0, sb: 0 };
}
function dvHasFrom(legal: DvAct[], from: number): boolean {
  for (let i = 0; i < legal.length; i++) { if (legal[i].from === from) { return true; } }
  return false;
}
function dvHasMove(legal: DvAct[], from: number, to: number): boolean {
  for (let i = 0; i < legal.length; i++) { if (legal[i].kind === DV_ACT_MOVE && legal[i].from === from && legal[i].to === to) { return true; } }
  return false;
}
function dvSelfTest(): DvTest {
  // t1 几何：49 格 / 行 9,10,11,10,9 / 度 3:6、4:18、6:25 / 关键邻接 / 方向对称
  let t1: boolean = true;
  let total: number = 0; const dc: number[] = [0, 0, 0, 0, 0, 0, 0];
  for (let r = 0; r < 5; r++) { total += DV_ROWS[r]; }
  if (total !== 49) { t1 = false; }
  for (let i = 0; i < DV_N; i++) {
    const r: number = dvRowOf(i); const c: number = dvColOf(i);
    if (c < 0 || c >= DV_ROWS[r]) { t1 = false; }
    const a: number[] = dvAdj(i); dc[a.length] += 1;
    for (let k = 0; k < a.length; k++) { if (dvAdj(a[k]).indexOf(i) < 0) { t1 = false; } }
    for (let d = 0; d < 6; d++) {
      const t: number = dvStepTarget(i, d, 1);
      if (t >= 0) { const od: number = d === 0 ? 1 : (d === 1 ? 0 : (d === 2 ? 5 : (d === 5 ? 2 : (d === 3 ? 4 : 3)))); if (dvStepTarget(t, od, 1) !== i) { t1 = false; } }
    }
  }
  if (dc[3] !== 6 || dc[4] !== 18 || dc[6] !== 25) { t1 = false; }
  const a0: number[] = dvAdj(0); const a24: number[] = dvAdj(24);
  t1 = t1 && a0.length === 3 && a0.indexOf(1) >= 0 && a0.indexOf(9) >= 0 && a0.indexOf(10) >= 0 && a24.length === 6 && a24.indexOf(13) >= 0 && a24.indexOf(14) >= 0 && a24.indexOf(23) >= 0 && a24.indexOf(25) >= 0 && a24.indexOf(34) >= 0 && a24.indexOf(35) >= 0 && dvAdj(19).length === 3 && dvAdj(4).length === 4;
  t1 = t1 && dvStepTarget(2, 0, 2) === 4 && dvStepTarget(24, 0, 2) === 26 && dvStepTarget(24, 2, 3) === -1 && dvStepTarget(19, 1, 1) === -1;
  // t2 布子：顺序与放满 49 格
  let t2: boolean = true;
  let g: DvState = dvNewGame();
  const seq: number[] = [2, 2, 2, 1, 0, 1, 0, 1, 0, 1];
  for (let m = 0; m < 10; m++) { if (dvRequiredPiece(m) !== seq[m]) { t2 = false; } }
  if (dvLegal(g).length !== 49) { t2 = false; }
  const badP: DvState = dvApply(g, { kind: DV_ACT_MOVE, from: 0, to: 1 });
  if (badP.moves !== 0 || badP.filled !== 0) { t2 = false; }
  for (let m = 0; m < DV_N; m++) {
    const legal: DvAct[] = dvLegal(g);
    if (legal.length !== DV_N - m) { t2 = false; }
    const want: number = dvRequiredPiece(m);
    g = dvApply(g, { kind: DV_ACT_PLACE, from: -1, to: m });
    if (g.cells[m].length !== 1 || g.cells[m][0] !== want) { t2 = false; }
    if (m < 48 && (g.phase !== DV_PH_PLACE || g.turn !== (m + 1) % 2)) { t2 = false; }
  }
  let cw: number = 0; let cb: number = 0; let cr: number = 0; let emptyN: number = 0;
  for (let i = 0; i < DV_N; i++) {
    if (g.cells[i].length === 0) { emptyN += 1; } else if (g.cells[i][0] === 0) { cw += 1; } else if (g.cells[i][0] === 1) { cb += 1; } else { cr += 1; }
  }
  t2 = t2 && emptyN === 0 && cw === 23 && cb === 23 && cr === 3 && g.filled === 49 && g.moves === 49 && g.phase === DV_PH_MOVE && g.turn === 0 && g.removed === 0;
  const occ0: DvState = dvApply(g, { kind: DV_ACT_PLACE, from: -1, to: 0 });
  t2 = t2 && occ0.moves === 49;
  // t3 移动：步长=摞高 / 落点必须被占 / 跳越 / 被围 / 边角 / 红子不可动
  let t3: boolean = true;
  const c3: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c3.push([]); }
  c3[24] = [DV_PR]; c3[2] = [0, 0]; c3[4] = [1]; c3[0] = [0]; c3[1] = [1];
  let s3: DvState = dvState(c3, 0);
  let l3: DvAct[] = dvLegal(s3);
  t3 = t3 && dvHasMove(l3, 2, 4) && !dvHasMove(l3, 2, 3) && dvHasMove(l3, 0, 1) && dvHasFrom(l3, 24) === false;
  const c3b: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c3b.push([]); }
  c3b[2] = [0, 0]; c3b[3] = [1]; c3b[24] = [2];
  s3 = dvState(c3b, 0); l3 = dvLegal(s3);
  t3 = t3 && !dvHasMove(l3, 2, 4) && dvHasMove(l3, 2, 0) === false;
  const c3c: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c3c.push([]); }
  const n24: number[] = dvAdj(24);
  for (let k = 0; k < n24.length; k++) { c3c[n24[k]] = [k % 2 === 0 ? 1 : 0]; }
  c3c[24] = [0];
  s3 = dvState(c3c, 0); l3 = dvLegal(s3);
  t3 = t3 && dvSurrounded(s3.cells, 24) && dvHasFrom(l3, 24) === false;
  const c3d: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c3d.push([]); }
  const n0: number[] = dvAdj(0);
  for (let k = 0; k < n0.length; k++) { c3d[n0[k]] = [1]; }
  c3d[0] = [0];
  s3 = dvState(c3d, 0); l3 = dvLegal(s3);
  t3 = t3 && !dvSurrounded(s3.cells, 0) && dvHasMove(l3, 0, 1);
  const c3e: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c3e.push([]); }
  const n4: number[] = dvAdj(4);
  for (let k = 0; k < n4.length; k++) { c3e[n4[k]] = [1]; }
  c3e[4] = [0];
  s3 = dvState(c3e, 0); l3 = dvLegal(s3);
  t3 = t3 && !dvSurrounded(s3.cells, 4) && dvHasMove(l3, 4, 5) && dvHasMove(l3, 4, 13);
  // t4 叠摞、归属、红子随摞移动
  let t4: boolean = true;
  const c4a: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c4a.push([]); }
  c4a[24] = [2]; c4a[23] = [0]; c4a[25] = [0]; c4a[35] = [1];
  s3 = dvState(c4a, 0);
  const s4a: DvState = dvApply(s3, { kind: DV_ACT_MOVE, from: 23, to: 24 });
  t4 = t4 && s4a.cells[24].join(',') === '2,0' && s4a.cells[23].length === 0 && s4a.removed === s3.removed && dvCount(s4a)[0] === 3 && dvCount(s4a)[1] === 1 && s4a.turn === 1;
  const c4b: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c4b.push([]); }
  c4b[24] = [2, 0]; c4b[25] = [0]; c4b[35] = [1]; c4b[26] = [1];
  s3 = dvState(c4b, 0); l3 = dvLegal(s3);
  t4 = t4 && dvHasMove(l3, 24, 26);
  const s4b: DvState = dvApply(s3, { kind: DV_ACT_MOVE, from: 24, to: 26 });
  t4 = t4 && s4b.cells[26].join(',') === '1,2,0' && s4b.cells[24].length === 0 && dvCount(s4b)[0] === 4 && s4b.removed === s3.removed;
  // t5 断连移除
  let t5: boolean = true;
  const c5: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c5.push([]); }
  c5[0] = [2]; c5[24] = [2]; c5[23] = [0]; c5[22] = [1]; c5[33] = [0]; c5[32] = [1];
  s3 = dvState(c5, 0);
  const s5a: DvState = dvApply(s3, { kind: DV_ACT_MOVE, from: 23, to: 24 });
  let on5: number = 0; for (let i = 0; i < DV_N; i++) { on5 += s5a.cells[i].length; }
t5 = t5 && s5a.cells[24].join(',') === '2,0' && s5a.cells[22].length === 0 && s5a.cells[33].length === 0 && s5a.cells[32].length === 0 && s5a.removed === s3.removed + 3 && on5 + s5a.removed === 49 && s5a.cells[0].join(',') === '2';
  t5 = t5 && s5a.phase === DV_PH_OVER && s5a.winner === 0 && s5a.sw === 2 && s5a.sb === 0 && s5a.passes === 0;
  const c5b: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c5b.push([]); }
  c5b[24] = [2, 0]; c5b[25] = [1]; c5b[35] = [0];
  s3 = dvState(c5b, 1); l3 = dvLegal(s3);
  t5 = t5 && dvHasMove(l3, 25, 24);
  const s5b: DvState = dvApply(s3, { kind: DV_ACT_MOVE, from: 25, to: 24 });
  t5 = t5 && s5b.cells[24].join(',') === '2,0,1' && s5b.cells[35].join(',') === '0' && s5b.removed === s3.removed && dvCount(s5b)[0] === 1 && dvCount(s5b)[1] === 3;
  // t6 pass / 终局 / 计分 / 和棋
  let t6: boolean = true;
  const c6: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c6.push([]); }
  c6[24] = [2]; c6[23] = [0]; c6[25] = [0]; c6[22] = [1];
  s3 = dvState(c6, 0);
  const s6a: DvState = dvApply(s3, { kind: DV_ACT_MOVE, from: 23, to: 24 });
  t6 = t6 && s6a.phase === DV_PH_MOVE && s6a.turn === 0 && s6a.passes === 1 && s6a.removed === s3.removed + 1 && s6a.cells[24].join(',') === '2,0' && s6a.cells[25].join(',') === '0';
  const s6b: DvState = dvApply(s6a, { kind: DV_ACT_MOVE, from: 25, to: 24 });
  t6 = t6 && s6b.phase === DV_PH_OVER && s6b.turn === 1 && s6b.winner === 0 && s6b.sw === 3 && s6b.sb === 0 && s6b.moves === s3.moves + 2 && s6b.cells[24].join(',') === '2,0,0';
  const c6d: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c6d.push([]); }
  c6d[24] = [2];
  let s6d: DvState = dvState(c6d, 0); dvFinalize(s6d);
  t6 = t6 && s6d.winner === 2 && s6d.sw === 0 && s6d.sb === 0 && s6d.phase === DV_PH_OVER;
  const c6e: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c6e.push([]); }
  c6e[24] = [1, 0]; c6e[25] = [2, 1]; c6e[26] = [2];
  const s6e: DvState = dvState(c6e, 0);
  t6 = t6 && dvCount(s6e)[0] === 2 && dvCount(s6e)[1] === 2; dvFinalize(s6e); t6 = t6 && s6e.winner === 2;
  // t7 AI / hint：合法、确定性、不改输入；一整局 easy 对局终止与守恒
  let t7: boolean = true;
  const g7: DvState = dvNewGame();
  for (let df = 0; df < 3; df++) {
    const la: DvAct[] = dvLegal(g7);
    const a1: DvAct = dvAiAct(g7, df, 4242 + df); const a2: DvAct = dvAiAct(g7, df, 4242 + df);
    if (!dvInLegal(la, a1) || !dvSameAct(a1, a2) || g7.moves !== 0) { t7 = false; }
    const h1: DvAct = dvHintAct(g7, df); if (!dvInLegal(la, h1) || g7.moves !== 0) { t7 = false; }
  }
  const c7: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c7.push([]); }
  c7[24] = [2]; c7[23] = [0]; c7[25] = [0]; c7[35] = [1]; c7[34] = [1];
  s3 = dvState(c7, 0);
  for (let df = 0; df < 3; df++) {
    const la: DvAct[] = dvLegal(s3);
    const a1: DvAct = dvAiAct(s3, df, 777 + df); const a2: DvAct = dvAiAct(s3, df, 777 + df);
    if (!dvInLegal(la, a1) || !dvSameAct(a1, a2) || s3.moves !== DV_N) { t7 = false; }
    const h1: DvAct = dvHintAct(s3, df); if (!dvInLegal(la, h1) || s3.moves !== DV_N) { t7 = false; }
  }
  let gg: DvState = dvNewGame(); let guard: number = 0; let okG: boolean = true;
  while (gg.phase !== DV_PH_OVER && guard < 200) {
    const la: DvAct[] = dvLegal(gg);
    if (la.length === 0) { okG = false; break; }
    const act: DvAct = dvAiAct(gg, 0, 999 + guard);
    if (!dvInLegal(la, act)) { okG = false; break; }
    gg = dvApply(gg, act); guard += 1;
  }
  let onBoard: number = 0; for (let i = 0; i < DV_N; i++) { onBoard += gg.cells[i].length; }
  t7 = t7 && okG && gg.phase === DV_PH_OVER && guard < 150 && gg.moves <= 97 && gg.winner >= 0 && gg.winner <= 2 && onBoard + gg.removed === 49 && gg.sw + gg.sb <= onBoard;
  // t8 边界与不变量
  let t8: boolean = true;
  const c8: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c8.push([]); }
  c8[24] = [2]; c8[23] = [1];
  const s8: DvState = dvState(c8, 0);
  t8 = t8 && dvLegal(s8).length === 0 && !dvHasLegal(s8, 0) && dvHasLegal(s8, 1);
  const s8b: DvState = dvApply(s8, { kind: DV_ACT_MOVE, from: 23, to: 24 });
  t8 = t8 && s8b.moves === s8.moves && s8b.cells[24].length === 1;
  const s8c: DvState = dvApply(dvNewGame(), { kind: DV_ACT_PLACE, from: -1, to: 5 });
  t8 = t8 && s8c.cells[5].join(',') === '2' && s8c.moves === 1 && s8c.filled === 1 && s8c.turn === 1;
  t8 = t8 && dvRequiredPiece(0) === 2 && dvRequiredPiece(2) === 2 && dvRequiredPiece(3) === 1 && dvRequiredPiece(4) === 0 && dvRequiredPiece(48) === 0;
  const c8d: number[][] = [];
  for (let i = 0; i < DV_N; i++) { c8d.push([]); }
  c8d[24] = [2]; c8d[25] = [0];
  const s8d: DvState = dvState(c8d, 0);
  const l8d: DvAct[] = dvLegal(s8d);
  t8 = t8 && l8d.length === 1 && dvSameAct(l8d[0], { kind: DV_ACT_MOVE, from: 25, to: 24 });
  const arr: boolean[] = [t1, t2, t3, t4, t5, t6, t7, t8];
  let np: number = 0;
  for (let i = 0; i < arr.length; i++) { if (arr[i]) { np += 1; } }
  const line: string = 't1=' + t1 + ' t2=' + t2 + ' t3=' + t3 + ' t4=' + t4 + ' t5=' + t5 + ' t6=' + t6 + ' t7=' + t7 + ' t8=' + t8;
  return { pass: np, fail: arr.length - np, line: line };
}

@Component
export struct GDvon {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cellH: number[] = [];
  @State private cellTop: number[] = [];
  @State private cellRed: boolean[] = [];
  @State private phaseV: number = 0;
  @State private turnV: number = 0;
  @State private filledV: number = 0;
  @State private movesV: number = 0;
  @State private over: boolean = false;
  @State private winnerV: number = -1;
  @State private swV: number = 0;
  @State private sbV: number = 0;
  @State private hintsLeft: number = 2;
  @State private hintsUsed: number = 0;
  @State private undos: number = 0;
  @State private undoCount: number = 0;
  @State private msg: string = '';
  @State private showHelp: boolean = false;
  @State private tickN: number = 0;
  @State private selFrom: number = -1;
  @State private targets: number[] = [];
  @State private hintCell: number = -1;
  @State private hintFrom: number = -1;
  @State private hintTo: number = -1;

  private st: DvState = dvNewGame();
  private undoStack: DvState[] = [];
  private diff: number = 1;
  private aiSalt: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;
  private gen: number = 0;

  aboutToAppear(): void { LanRace.noteStart(); this.reset(); setTimeout(() => { this.runSelfTest(); }, 80); }
  onRestart(): void { this.reset(); }

  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private darkBg(): boolean { return Skin.isDarkBg(Skin.surfaceBg(this.theme.surface)); }
  private accentInk(): string { return this.darkBg() ? '#FDBA74' : '#B45309'; }
  private range(n: number): number[] { const out: number[] = []; for (let i = 0; i < n; i++) { out.push(i); } return out; }
  private fill(t: string, a0: string): string { return t.split('{0}').join(a0); }
  private fill2(t: string, a0: string, a1: string): string { return t.split('{0}').join(a0).split('{1}').join(a1); }
  private pieceName(piece: number): string { return piece === DV_PR ? TG('红子') : (piece === DV_PW ? TG('白子') : TG('黑子')); }

  private sync(): void {
    const hs: number[] = []; const ts: number[] = []; const rs: boolean[] = [];
    for (let i = 0; i < DV_N; i++) {
      const s: number[] = this.st.cells[i];
      hs.push(s.length); ts.push(s.length === 0 ? -1 : s[s.length - 1]); rs.push(dvHasRed(this.st.cells, i));
    }
    this.cellH = hs; this.cellTop = ts; this.cellRed = rs;
    this.phaseV = this.st.phase; this.turnV = this.st.phase === DV_PH_PLACE ? this.st.filled % 2 : this.st.turn;
    this.filledV = this.st.filled; this.movesV = this.st.moves;
    this.over = this.st.phase === DV_PH_OVER; this.winnerV = this.st.winner; this.swV = this.st.sw; this.sbV = this.st.sb;
    this.tickN += 1;
  }
  private applyState(ns: DvState): void {
    this.st = ns; this.selFrom = -1; this.targets = []; this.hintCell = -1; this.hintFrom = -1; this.hintTo = -1; this.sync();
  }
  private stackCount(): number { let n: number = 0; for (let i = 0; i < DV_N; i++) { if (this.st.cells[i].length > 0) { n += 1; } } return n; }
  private legalPlaceStr(): string { const l: DvAct[] = dvLegal(this.st); const a: string[] = []; for (let i = 0; i < l.length; i++) { a.push(String(l[i].to)); } return a.join(','); }
  private legalMoveStr(): string { const l: DvAct[] = dvLegal(this.st); const a: string[] = []; for (let i = 0; i < l.length; i++) { a.push(String(l[i].from) + '>' + String(l[i].to)); } return a.join('|'); }
  private removedLog(before: DvState, after: DvState, from: number): void {
    const ids: number[] = [];
    for (let i = 0; i < DV_N; i++) { if (before.cells[i].length > 0 && after.cells[i].length === 0 && i !== from) { ids.push(i); } }
    if (ids.length > 0) { console.info('DVONN_REMOVE n=' + String(ids.length) + ' cells=' + ids.join(',')); }
  }
  private passLog(before: DvState, after: DvState): void {
    if (after.passes > before.passes) {
      const passer: number = 1 - after.turn;
      console.info('DVONN_PASS who=' + (passer === 0 ? 'you' : 'ai'));
    }
  }

  private reset(): void {
    this.gen += 1;
    this.diff = GameDiff.of('dvonn');
    this.hintsLeft = this.diff <= 0 ? 3 : (this.diff === 1 ? 2 : 1);
    this.hintsUsed = 0; this.undos = 0; this.undoStack = []; this.undoCount = 0;
    this.showHelp = false; this.selFrom = -1; this.targets = []; this.hintCell = -1; this.hintFrom = -1; this.hintTo = -1;
    this.aiSalt = (Date.now() % 100000) + 1;
    this.startedAt = Date.now();
    this.st = dvNewGame();
    this.sync();
    this.msg = '';
    console.info('DVONN_START diff=' + String(this.diff) + ' hints=' + String(this.hintsLeft) + ' seed=' + String(this.aiSalt));
    this.afterState();
  }
  private afterState(): void {
    if (this.st.phase === DV_PH_OVER) { this.finish(); return; }
    if (this.turnV === 0) { this.humanTurn(); return; }
    if (this.st.phase === DV_PH_PLACE) { this.msg = this.fill(TG('等待{0}布子…'), TG('电脑')); }
    else { this.msg = this.fill(TG('等待{0}移动…'), TG('电脑')); }
    this.aiTurn();
  }
  private humanTurn(): void {
    this.hintCell = -1; this.hintFrom = -1; this.hintTo = -1;
    if (this.st.phase === DV_PH_PLACE) {
      const piece: number = dvRequiredPiece(this.st.filled);
      this.msg = this.fill(TG('请落下一枚{0}。'), this.pieceName(piece));
      console.info('DVONN_TURN who=you kind=place piece=' + dvPieceStr(piece) + ' legal=' + this.legalPlaceStr());
    } else {
      if (this.selFrom < 0) { this.msg = TG('请选择顶子为己方的一摞棋子。'); }
      else { this.msg = this.fill(TG('已选中 {0} 枚棋子的摞，请选择落点。'), String(this.st.cells[this.selFrom].length)); }
      console.info('DVONN_TURN who=you kind=move legal=' + this.legalMoveStr());
    }
  }
  private aiTurn(): void {
    const g: number = this.gen;
    setTimeout(() => {
      if (g !== this.gen) { return; }
      if (this.st.phase === DV_PH_OVER) { return; }
      if (this.turnV === 0) { this.humanTurn(); return; }
      this.aiStep();
    }, 480);
  }
  private aiStep(): void {
    const before: DvState = this.st;
    const act: DvAct = dvAiAct(this.st, this.diff, this.aiSalt);
    if (act.kind < 0) { return; }
    const legalNow: DvAct[] = dvLegal(this.st);
    if (!dvInLegal(legalNow, act)) { return; }
    const piece: number = act.kind === DV_ACT_PLACE ? dvRequiredPiece(this.st.filled) : (this.st.cells[act.from][this.st.cells[act.from].length - 1] === DV_PW ? DV_PW : DV_PB);
    const h: number = act.kind === DV_ACT_MOVE ? this.st.cells[act.from].length : 1;
    const ns: DvState = dvApply(this.st, act);
    console.info('DVONN_AI act=' + (act.kind === DV_ACT_PLACE ? 'place' : 'move') + ' piece=' + dvPieceStr(piece) + ' from=' + (act.kind === DV_ACT_MOVE ? String(act.from) : '-') + ' to=' + String(act.to));
    this.removedLog(before, ns, act.kind === DV_ACT_MOVE ? act.from : -1);
    this.passLog(before, ns);
    let m: string = '';
    if (act.kind === DV_ACT_PLACE) { m = this.fill(TG('电脑落下一枚{0}。'), this.pieceName(piece)); }
    else { m = this.fill2(TG('电脑把 {0} 枚棋子的摞移到第 {1} 格。'), String(h), String(act.to)); }
    const removedCells: number = this.countRemoved(before, ns, act.kind === DV_ACT_MOVE ? act.from : -1);
    if (removedCells > 0) { m = m + ' ' + this.fill(TG('{0} 摞棋子失去连接，被移出棋盘。'), String(removedCells)); }
    this.applyState(ns);
    this.msg = m;
    if (ns.phase === DV_PH_OVER) { this.finish(); return; }
    this.afterState();
  }
  private countRemoved(before: DvState, after: DvState, from: number): number {
    let n: number = 0;
    for (let i = 0; i < DV_N; i++) { if (before.cells[i].length > 0 && after.cells[i].length === 0 && i !== from) { n += 1; } }
    return n;
  }
  private humanApply(act: DvAct, hintUse: number): void {
    if (this.over || this.turnV !== 0) { return; }
    const legal: DvAct[] = dvLegal(this.st);
    if (!dvInLegal(legal, act)) { return; }
    const before: DvState = this.st;
    this.undoStack.push(dvClone(this.st));
    this.undoCount = this.undoStack.length;
    const piece: number = act.kind === DV_ACT_PLACE ? dvRequiredPiece(this.st.filled) : (this.st.cells[act.from][this.st.cells[act.from].length - 1] === DV_PW ? DV_PW : DV_PB);
    const h: number = act.kind === DV_ACT_MOVE ? this.st.cells[act.from].length : 1;
    const ns: DvState = dvApply(this.st, act);
    console.info('DVONN_HUMAN act=' + (act.kind === DV_ACT_PLACE ? 'place' : 'move') + ' piece=' + dvPieceStr(piece) + ' from=' + (act.kind === DV_ACT_MOVE ? String(act.from) : '-') + ' to=' + String(act.to) + ' hintUse=' + String(hintUse) + ' undo=0');
    this.removedLog(before, ns, act.kind === DV_ACT_MOVE ? act.from : -1);
    this.passLog(before, ns);
    let m: string = '';
    if (act.kind === DV_ACT_MOVE) { m = this.fill2(TG('你把 {0} 枚棋子的摞移到第 {1} 格。'), String(h), String(act.to)); }
    const removedCells: number = this.countRemoved(before, ns, act.kind === DV_ACT_MOVE ? act.from : -1);
    if (removedCells > 0) { m = m + ' ' + this.fill(TG('{0} 摞棋子失去连接，被移出棋盘。'), String(removedCells)); }
    this.applyState(ns);
    this.msg = m;
    Haptics.tick();
    if (ns.phase === DV_PH_OVER) { this.finish(); return; }
    this.afterState();
  }
  private ownMovableFroms(): number[] {
    const legal: DvAct[] = dvLegal(this.st); const out: number[] = [];
    for (let i = 0; i < legal.length; i++) { const f: number = legal[i].from; if (out.indexOf(f) < 0) { out.push(f); } }
    return out;
  }
  private targetsOf(from: number): number[] {
    const legal: DvAct[] = dvLegal(this.st); const out: number[] = [];
    for (let i = 0; i < legal.length; i++) { if (legal[i].from === from) { out.push(legal[i].to); } }
    return out;
  }
  private moveInLegal(from: number, to: number): boolean {
    const legal: DvAct[] = dvLegal(this.st);
    return dvInLegal(legal, { kind: DV_ACT_MOVE, from: from, to: to });
  }
  private onCellTap(cell: number): void {
    if (this.over || this.turnV !== 0) { return; }
    if (this.st.phase === DV_PH_PLACE) {
      if (this.st.cells[cell].length > 0) { this.msg = TG('这里不能放。'); this.tickN += 1; Haptics.tick(); return; }
      this.humanApply({ kind: DV_ACT_PLACE, from: -1, to: cell }, this.hintCell === cell ? 1 : 0);
      return;
    }
    const froms: number[] = this.ownMovableFroms();
    if (this.selFrom < 0) {
      if (froms.indexOf(cell) >= 0) {
        this.selFrom = cell; this.targets = this.targetsOf(cell);
        this.msg = this.fill(TG('已选中 {0} 枚棋子的摞，请选择落点。'), String(this.st.cells[cell].length));
        this.tickN += 1; Haptics.tick();
      } else if (this.st.cells[cell].length === 0) {
        this.msg = TG('请选择顶子为己方的一摞棋子。'); this.tickN += 1; Haptics.tick();
      } else if (this.cellTop[cell] !== DV_PW) {
        this.msg = TG('这不是你的棋子。'); this.tickN += 1; Haptics.tick();
      } else if (dvSurrounded(this.st.cells, cell)) {
        this.msg = TG('这摞棋子被围住了，不能移动。'); this.tickN += 1; Haptics.tick();
      } else {
        this.msg = TG('只能落在已被占据的格上。'); this.tickN += 1; Haptics.tick();
      }
      return;
    }
    if (cell === this.selFrom) {
      this.selFrom = -1; this.targets = []; this.msg = TG('请选择顶子为己方的一摞棋子。'); this.tickN += 1; Haptics.tick(); return;
    }
    if (this.targets.indexOf(cell) >= 0) {
      const hintUse: number = (this.hintFrom === this.selFrom && this.hintTo === cell) ? 1 : 0;
      const frm: number = this.selFrom;
      this.humanApply({ kind: DV_ACT_MOVE, from: frm, to: cell }, hintUse);
      return;
    }
    if (froms.indexOf(cell) >= 0) {
      this.selFrom = cell; this.targets = this.targetsOf(cell);
      this.msg = this.fill(TG('已选中 {0} 枚棋子的摞，请选择落点。'), String(this.st.cells[cell].length));
      this.tickN += 1; Haptics.tick(); return;
    }
    if (this.st.cells[cell].length === 0) { this.msg = TG('只能落在已被占据的格上。'); }
    else { this.msg = this.fill(TG('这一摞必须直线移动恰好 {0} 格。'), String(this.st.cells[this.selFrom].length)); }
    this.tickN += 1; Haptics.tick();
  }
  private undo(): void {
    if (this.over || this.turnV !== 0 || this.undoStack.length === 0) { return; }
    this.gen += 1;
    const prev: DvState = this.undoStack.pop() as DvState;
    this.undoCount = this.undoStack.length;
    this.undos += 1;
    this.applyState(dvClone(prev));
    console.info('DVONN_UNDO undos=' + String(this.undos) + ' left=' + String(this.undoStack.length));
    Haptics.tick();
    this.afterState();
  }
  private hintNow(): void {
    if (this.over || this.turnV !== 0) { return; }
    if (this.hintsLeft <= 0) { this.msg = TG('提示次数用完了，靠你自己啦！'); this.tickN += 1; Haptics.tick(); return; }
    const act: DvAct = dvHintAct(this.st, this.diff);
    if (act.kind < 0) { return; }
    this.hintsLeft -= 1; this.hintsUsed += 1;
    this.hintCell = -1; this.hintFrom = -1; this.hintTo = -1;
    if (act.kind === DV_ACT_PLACE) {
      const piece: number = dvRequiredPiece(this.st.filled);
      this.hintCell = act.to;
      console.info('DVONN_HINT act=place piece=' + dvPieceStr(piece) + ' from=- to=' + String(act.to));
      this.msg = this.fill(TG('建议：放在第 {0} 格'), String(act.to));
    } else {
      const piece: number = this.st.cells[act.from][this.st.cells[act.from].length - 1] === DV_PW ? DV_PW : DV_PB;
      this.hintFrom = act.from; this.hintTo = act.to;
      console.info('DVONN_HINT act=move piece=' + dvPieceStr(piece) + ' from=' + String(act.from) + ' to=' + String(act.to));
      this.msg = this.fill2(TG('建议：从第 {0} 格移到第 {1} 格'), String(act.from), String(act.to));
    }
    this.tickN += 1; Haptics.tick();
  }
  private finish(): void {
    const w: number = this.st.winner;
    let m: string = '';
    if (w === 0) { m = TG('你控制了更多的棋子，赢了！'); }
    else if (w === 1) { m = TG('电脑控制了更多的棋子，你输了。'); }
    else { m = TG('双方控制相同数量的棋子，和棋。'); }
    this.msg = m + ' ' + this.fill2(TG('白方 {0} 枚 · 黑方 {1} 枚'), String(this.st.sw), String(this.st.sb)) + ' ' + TG('已到终局，点击「重开」再来一局。');
    console.info('DVONN_END winner=' + (w === 0 ? 'you' : (w === 1 ? 'ai' : 'draw')) + ' white=' + String(this.st.sw) + ' black=' + String(this.st.sb) + ' moves=' + String(this.st.moves) + ' hints=' + String(this.hintsUsed) + ' undos=' + String(this.undos));
    LanRace.noteDone();
    if (!this.testing) {
      const score: number = w === 0 ? Math.max(20, 100 - 5 * this.hintsUsed - 10 * this.undos) : (w === 2 ? 40 : 20);
      this.onFinish({ gameId: 'dvonn', solved: w === 0, score: score, durationMs: Date.now() - this.startedAt });
    }
  }
  private runSelfTest(): void {
    this.testing = true;
    const res: DvTest = dvSelfTest();
    console.info('DVONNTEST self=' + (res.fail === 0 ? 'PASS' : 'FAIL') + ' groups=' + String(res.pass) + '/' + String(res.pass + res.fail) + ' ' + res.line);
    this.testing = false;
  }

  private statusText(): string {
    if (this.over) { return this.winnerV === 2 ? TG('和棋') : (this.winnerV === 0 ? TG('你赢了！') : TG('你输了')); }
    if (this.phaseV === DV_PH_PLACE) {
      if (this.turnV === 0) { return TG('轮到你布子'); }
      return this.fill(TG('等待{0}布子…'), TG('电脑'));
    }
    if (this.turnV === 0) { return TG('轮到你移动'); }
    return this.fill(TG('等待{0}移动…'), TG('电脑'));
  }
  private infoText(): string {
    if (this.phaseV === DV_PH_PLACE) { return TG('布子阶段') + ' ' + String(this.filledV) + '/49'; }
    if (this.phaseV === DV_PH_MOVE) { return TG('移动阶段') + ' · ' + this.fill(TG('棋盘 {0} 摞'), String(this.stackCount())); }
    return this.fill2(TG('白方 {0} 枚 · 黑方 {1} 枚'), String(this.swV), String(this.sbV));
  }
  private cellFill(i: number): string {
    const h: number = this.cellH.length > i ? this.cellH[i] : 0;
    if (h === 0) { return '#00000000'; }
    const top: number = this.cellTop[i];
    if (top === DV_PR) { return '#DC2626'; }
    if (top === DV_PW) { return '#F3E3C3'; }
    return this.darkBg() ? '#94A3B8' : '#334155';
  }
  private cellInk(i: number): string {
    const top: number = this.cellTop[i];
    if (top === DV_PW) { return '#3E2C12'; }
    if (top === DV_PR) { return '#FFFFFF'; }
    return this.darkBg() ? '#0F172A' : '#F8FAFC';
  }
  private cellBorder(i: number): string {
    if (this.hintCell === i) { return '#F59E0B'; }
    if (this.selFrom === i) { return '#F59E0B'; }
    if (this.targets.indexOf(i) >= 0) { return '#2563EB'; }
    if (this.hintFrom === i || this.hintTo === i) { return '#F97316'; }
    return '#9A8F7D';
  }
  private cellBorderW(i: number): number {
    if (this.hintCell === i || this.selFrom === i) { return 3; }
    if (this.targets.indexOf(i) >= 0) { return 3; }
    if (this.hintFrom === i || this.hintTo === i) { return 3; }
    return 1.5;
  }
  private cellLabel(i: number): string { const h: number = this.cellH.length > i ? this.cellH[i] : 0; return h > 1 ? String(h) : ''; }
  private cellIsTarget(i: number): boolean { return this.targets.indexOf(i) >= 0; }

  @Builder
  private cellView(i: number) {
    Stack() {
      if (this.cellH[i] > 0) {
        Stack() { Text(this.cellLabel(i)).fontSize(10).fontWeight(FontWeight.Bold).fontColor(this.cellInk(i)).maxLines(1) }
          .width(24).height(24).borderRadius(12).backgroundColor(this.cellFill(i)).border({ width: this.cellBorderW(i), color: this.cellBorder(i) }).alignContent(Alignment.Center)
        if (this.cellRed[i] && this.cellTop[i] !== DV_PR) {
          Circle().width(6).height(6).fill('#DC2626').stroke('#FFFFFF').strokeWidth(1).position({ x: 17, y: 17 })
        }
      } else {
        Stack() {}.width(20).height(20).borderRadius(10)
          .backgroundColor(this.cellIsTarget(i) || this.hintCell === i ? '#38BDF8' : '#00000000')
          .border({ width: this.hintCell === i ? 2.5 : 1.2, color: this.hintCell === i ? '#F59E0B' : (this.cellIsTarget(i) ? '#2563EB' : this.skSoft()) })
          .opacity(this.hintCell === i || this.cellIsTarget(i) ? 0.9 : 0.45)
      }
      Button('').type(ButtonType.Normal).width(28).height(28).padding(0).borderRadius(14).backgroundColor('#00000000').position({ x: 0, y: 0 })
        .onClick(() => { this.onCellTap(i); })
    }.width(28).height(28).position({ x: 16 + dvXOf(i) * 15 - 14, y: 16 + dvRowOf(i) * 26 - 14 })
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_dvonn')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('德冯')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('叠起棋子，连住红子：谁掌控的棋子多，谁就赢！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Row({ space: 6 }) {
            Text(this.statusText()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1)
            Text('·').fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            Text(this.infoText()).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center)

          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(2).textAlign(TextAlign.Center).width('100%').height(44)

          Row({ space: 4 }) {
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .enabled(!this.over && this.turnV === 0).onClick(() => { this.hintNow(); })
            Button(TG('撤销')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .enabled(!this.over && this.turnV === 0 && this.undoCount > 0).onClick(() => { this.undo(); })
            Button(TG('重开')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.reset(); })
            Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
              .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
          }.width('100%')

          Row({ space: 8 }) {
            Row({ space: 4 }) { Circle().width(12).height(12).fill('#F3E3C3').stroke('#9A7F4D').strokeWidth(1); Text(TG('白子')).fontSize(FontSize.micro).fontColor(this.skSoft()).maxLines(1) }
            Row({ space: 4 }) { Circle().width(12).height(12).fill(this.darkBg() ? '#94A3B8' : '#334155').stroke('#64748B').strokeWidth(1); Text(TG('黑子')).fontSize(FontSize.micro).fontColor(this.skSoft()).maxLines(1) }
            Row({ space: 4 }) { Circle().width(12).height(12).fill('#DC2626').stroke('#FCA5A5').strokeWidth(1); Text(TG('红子')).fontSize(FontSize.micro).fontColor(this.skSoft()).maxLines(1) }
          }.width('100%').justifyContent(FlexAlign.Center)

          Stack() {
            ForEach(this.range(DV_N), (i: number) => { this.cellView(i) }, (i: number) => 'c' + String(i) + '_' + String(this.tickN))
          }.width(332).height(138).backgroundColor(this.theme.surface).borderRadius(12).direction(Direction.Ltr)

          if (this.over) {
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#2563EB').height(40).width('100%').borderRadius(12)
              .onClick(() => { Haptics.tap(); this.reset(); })
          }

          if (this.showHelp) {
            Text(TG('棋盘是 5 行、共 49 格的长六边形（每行 9、10、11、10、9 格）。白方有 23 枚白子和 2 枚红色德冯子，黑方有 23 枚黑子和 1 枚红子。先把棋盘放满，再轮流移动叠摞；你的目标是在终局时让顶子为己方的摞里包含尽可能多的棋子。') + '\n\n' + TG('布子阶段：白方先在任意空格放第 1 枚红子，黑方放第 2 枚红子，白方放第 3 枚红子；之后黑方先放自己的黑子，白方放白子，交替把棋盘放满。白方放完最后一枚棋子后，立即由白方先开始移动。') + '\n\n' + TG('移动阶段：每回合移动一摞顶子为己方的棋子。整摞必须沿直线移动恰好等于摞高（棋子数）的格数；可以越过空格或棋子，但落点必须是已被占据的格。单枚红子不能移动；四周 6 个相邻格全被占据的摞不能移动。每次移动后，所有与红子（或含红子的摞）不连通的摞立即被移出棋盘，红子自身永远保留。无合法移动的一方跳过回合，由对方继续。') + '\n\n' + TG('终局与计分：双方都无合法移动时结束，分别清点顶子为己方的摞中棋子总数，多者胜，相等为和棋。每用一次提示 −5 分，每撤销一步 −10 分；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20，和 = 40。'))
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(44)
          }
        }
        .width('100%').constraintSize({ maxWidth: 430 })
        .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.sm })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%').height('100%').scrollBar(BarState.Off).edgeEffect(EdgeEffect.Spring).align(Alignment.Top)
    }
    .width('100%').height('100%')
  }
}
