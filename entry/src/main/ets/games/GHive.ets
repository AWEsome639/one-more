/**
 * #455 蜂巢棋 Hive（无棋盘六边形抽象棋，原创 ArkTS 实现）
 *
 * 规则（本应用明确边界）：
 *   · 六边形轴向坐标 (q,r)；6 邻接方向 (1,0),(1,-1),(0,-1),(-1,0),(-1,1),(0,1)；cell=(q+40)*100+(r+40)。
 *   · 双方各 11 枚棋子：蜂后×1、蜘蛛×2、甲虫×2、蚱蜢×3、兵蚁×3。玩家=浅色(owner 0，先手)，电脑=深色(owner 1)。
 *     棋子 id 0..10=玩家（0 蜂后,1-2 蜘蛛,3-4 甲虫,5-7 蚱蜢,8-10 兵蚁），11..21=电脑（11 蜂后,12-13 蜘蛛,14-15 甲虫,16-18 蚱蜢,19-21 兵蚁）。
 *     每枚棋子 pos（cell 或 -1 未上场）与 level（0 地面 / 1 叠顶；每格最高 2 层：地面 1 枚 + 甲虫 1 枚）。
 *   · 放置：空闲棋盘第一子只能放 (0,0)；后手第一子必须紧贴先手第一子；此后放置的空格必须至少邻接 1 枚顶层归属己方的棋子、且不邻接任何顶层归属对方的棋子。
 *     顶层归属：该格有 level1 甲虫时归甲虫 owner，否则归 level0 棋子 owner；空格不属于任何方。
 *   · 蜂后时限：己方回合序号 = floor(moves/2)+1；蜂后未上场且回合序号 ≥4 → 本回合唯一合法行动是放置蜂后；
 *     蜂后未上场且回合序号 <4 → 只能放置（任意种类），不能移动棋子；蜂后已上场 → 可放置储备或移动己方棋子（每次一枚）。
 *   · 移动（one-hive rule）：先把移动棋子移出棋盘，其余占用格必须连通，否则不能动。滑动一步的夹缝规则：相邻格 A→B 时，A、B 的两个共同邻格不能同时被占用（高度≥1）。
 *     每一步滑动落点必须与其余棋子相邻（沿蜂巢外缘）；蜂后 1 步；蜘蛛恰好 3 步（3 步内不重复经过同一格）；兵蚁沿外缘滑行任意格；
 *     蚱蜢沿 6 方向之一越过 ≥1 枚连续棋子落到其后第一个空格（不查夹缝；但同样受 one-hive 约束——移除后其余须连通，割点不可跳）；甲虫 1 步到相邻格：若目标格高度 0 → 落地面，高度 1 → 爬到其顶，高度 2 不可；
 *     甲虫门：令 hA=起点移除该甲虫后的高度、hB=目标格当前高度，若两个共同邻格高度都 >hA 且 >hB 则非法。被 level1 甲虫压住的 level0 棋子不能移动。
 *   · 围蜂后：某方蜂后在场上且其 6 邻格全部被占据（高度≥1）→ 被围。落子后：双方同时被围 → 和棋(reason 2)；仅玩家被围 → 电脑胜；仅电脑被围 → 玩家胜（reason 1）。
 *   · 无合法行动 → 跳过（pass）：翻转回合、pass+1；连续双方跳过（pass≥2）→ 和棋(reason 5)。正常行动后 pass 归 0。
 *   · 和棋（界面层）：同一局面 hvKey 第 3 次出现（reason 3）或到达 200 步（reason 4）；和棋得 40 分，胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20。
 *   · AI：0 简单随机；1 普通一步贪心（静态评估）；2 困难 alpha-beta（节点上限 HV_NODE_CAP）。仅用公开信息。
 *   · 日志 HIVE_START/MOVE/HINT/UNDO/END、HIVETEST。自测 t1..t8 轻量，不做整局模拟（hvPlayAiGame 仅供离线镜像）。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const HV_PIECES: number = 22;
const HV_WIN: number = 100000000;
const HV_INF: number = 1000000000;
const HV_NODE_CAP: number = 1500;
const HV_DEPTH: number = 2;
const HV_OFF: number = 40;
const HV_R: number = 22;
const HV_SQ3: number = 1.7320508;
const HV_BOX_W: number = 40;
const HV_BOX_H: number = 44;
const HV_BW: number = 340;
const HV_BH: number = 300;
const HV_DQ: number[] = [1, 1, 0, -1, -1, 0];
const HV_DR: number[] = [0, -1, -1, 0, 1, 1];
const HV_MAT: number[] = [10, 12, 15, 9, 13];
const HV_DANGER: number[] = [0, 10, 26, 60, 150, 520];
const HV_GLYPH: string[] = ['Q', 'S', 'B', 'G', 'A'];
const HV_KNAME: string[] = ['蜂后', '蜘蛛', '甲虫', '蚱蜢', '兵蚁'];
const HV_INIT_CNT: number[] = [1, 2, 2, 3, 3];

interface HiveState { pos: number[]; level: number[]; turn: number; moves: number; pass: number; winner: number; reason: number; }
interface HiveMove { pass: boolean; id: number; from: number; to: number; toLevel: number; }
interface HiveSim { winner: number; reason: number; moves: number; }

function hvCell(q: number, r: number): number { return (q + HV_OFF) * 100 + (r + HV_OFF); }
function hvQ(cell: number): number { return Math.floor(cell / 100) - HV_OFF; }
function hvR(cell: number): number { return cell % 100 - HV_OFF; }
function hvKindOf(id: number): number {
  const k: number = id < 11 ? id : id - 11;
  if (k === 0) { return 0; }
  if (k <= 2) { return 1; }
  if (k <= 4) { return 2; }
  if (k <= 7) { return 3; }
  return 4;
}
function hvOwnerOf(id: number): number { return id < 11 ? 0 : 1; }
function hvHintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
function hvQueenId(owner: number): number { return owner === 0 ? 0 : 11; }

function hvInitial(): HiveState {
  const pos: number[] = []; const level: number[] = [];
  for (let i = 0; i < HV_PIECES; i++) { pos.push(-1); level.push(0); }
  return { pos: pos, level: level, turn: 0, moves: 0, pass: 0, winner: -1, reason: 0 };
}
function hvCopy(st: HiveState): HiveState {
  return { pos: st.pos.slice(), level: st.level.slice(), turn: st.turn, moves: st.moves, pass: st.pass, winner: st.winner, reason: st.reason };
}

function hvHeightAt(st: HiveState, cell: number): number {
  let h: number = 0;
  for (let i = 0; i < HV_PIECES; i++) { if (st.pos[i] === cell) { h++; } }
  return h;
}
function hvPieceAt(st: HiveState, cell: number, level: number): number {
  for (let i = 0; i < HV_PIECES; i++) { if (st.pos[i] === cell && st.level[i] === level) { return i; } }
  return -1;
}
function hvTopId(st: HiveState, cell: number): number {
  const t: number = hvPieceAt(st, cell, 1);
  if (t >= 0) { return t; }
  return hvPieceAt(st, cell, 0);
}
function hvTopOwner(st: HiveState, cell: number): number {
  const t: number = hvTopId(st, cell);
  return t < 0 ? -1 : hvOwnerOf(t);
}
function hvOccupiedCells(st: HiveState, skipId: number): number[] {
  const out: number[] = [];
  for (let i = 0; i < HV_PIECES; i++) {
    if (i === skipId) { continue; }
    const c: number = st.pos[i];
    if (c >= 0 && out.indexOf(c) < 0) { out.push(c); }
  }
  return out;
}
function hvConnected(cells: number[]): boolean {
  const n: number = cells.length;
  if (n <= 1) { return true; }
  const seen: boolean[] = [];
  for (let i = 0; i < n; i++) { seen.push(false); }
  const stack: number[] = [0];
  seen[0] = true;
  let count: number = 0;
  while (stack.length > 0) {
    const idx: number = stack[stack.length - 1];
    stack.pop();
    count++;
    const cell: number = cells[idx];
    const q: number = hvQ(cell); const r: number = hvR(cell);
    for (let d = 0; d < 6; d++) {
      const nc: number = hvCell(q + HV_DQ[d], r + HV_DR[d]);
      for (let j = 0; j < n; j++) {
        if (!seen[j] && cells[j] === nc) { seen[j] = true; stack.push(j); }
      }
    }
  }
  return count === n;
}
function hvRemainingConnected(st: HiveState, skipId: number): boolean {
  return hvConnected(hvOccupiedCells(st, skipId));
}
function hvOccAfterSkip(st: HiveState, cell: number, skipId: number): boolean {
  for (let i = 0; i < HV_PIECES; i++) { if (i !== skipId && st.pos[i] === cell) { return true; } }
  return false;
}
function hvAdjAfterSkip(st: HiveState, cell: number, skipId: number): boolean {
  const q: number = hvQ(cell); const r: number = hvR(cell);
  for (let d = 0; d < 6; d++) {
    if (hvOccAfterSkip(st, hvCell(q + HV_DQ[d], r + HV_DR[d]), skipId)) { return true; }
  }
  return false;
}
function hvIsDir(dq: number, dr: number): boolean {
  return (dq === 1 && dr === 0) || (dq === 1 && dr === -1) || (dq === 0 && dr === -1) || (dq === -1 && dr === 0) || (dq === -1 && dr === 1) || (dq === 0 && dr === 1);
}
function hvAreAdjacent(a: number, b: number): boolean {
  return hvIsDir(hvQ(b) - hvQ(a), hvR(b) - hvR(a));
}
function hvCommon(from: number, to: number): number[] {
  const out: number[] = [];
  const qa: number = hvQ(from); const ra: number = hvR(from);
  const qb: number = hvQ(to); const rb: number = hvR(to);
  for (let d = 0; d < 6; d++) {
    const nq: number = qa + HV_DQ[d]; const nr: number = ra + HV_DR[d];
    const nc: number = hvCell(nq, nr);
    if (nc === to) { continue; }
    if (hvIsDir(qb - nq, rb - nr)) { out.push(nc); }
  }
  return out;
}
function hvClear(st: HiveState, from: number, to: number, skipId: number): boolean {
  const cm: number[] = hvCommon(from, to);
  if (cm.length < 2) { return true; }
  return !(hvOccAfterSkip(st, cm[0], skipId) && hvOccAfterSkip(st, cm[1], skipId));
}
function hvSurrounded(st: HiveState, cell: number): boolean {
  const q: number = hvQ(cell); const r: number = hvR(cell);
  for (let d = 0; d < 6; d++) {
    if (hvHeightAt(st, hvCell(q + HV_DQ[d], r + HV_DR[d])) === 0) { return false; }
  }
  return true;
}

function hvQueenOn(st: HiveState, owner: number): boolean { return st.pos[hvQueenId(owner)] >= 0; }

function hvPlacementTargets(st: HiveState, me: number): number[] {
  const out: number[] = [];
  let boardCount: number = 0; let myCount: number = 0; let oppCount: number = 0; let firstOppCell: number = -1;
  for (let i = 0; i < HV_PIECES; i++) {
    if (st.pos[i] >= 0) {
      boardCount++;
      if (hvOwnerOf(i) === me) { myCount++; } else { oppCount++; firstOppCell = st.pos[i]; }
    }
  }
  if (boardCount === 0) { out.push(hvCell(0, 0)); return out; }
  if (oppCount === 1 && myCount === 0) {
    const q: number = hvQ(firstOppCell); const r: number = hvR(firstOppCell);
    for (let d = 0; d < 6; d++) {
      const nc: number = hvCell(q + HV_DQ[d], r + HV_DR[d]);
      if (hvHeightAt(st, nc) === 0) { out.push(nc); }
    }
    return out;
  }
  const cand: number[] = [];
  for (let i = 0; i < HV_PIECES; i++) {
    if (st.pos[i] >= 0 && hvOwnerOf(i) === me) {
      const q: number = hvQ(st.pos[i]); const r: number = hvR(st.pos[i]);
      for (let d = 0; d < 6; d++) {
        const nc: number = hvCell(q + HV_DQ[d], r + HV_DR[d]);
        if (cand.indexOf(nc) < 0 && hvHeightAt(st, nc) === 0) { cand.push(nc); }
      }
    }
  }
  for (let i = 0; i < cand.length; i++) {
    const nc: number = cand[i];
    const q: number = hvQ(nc); const r: number = hvR(nc);
    let ok: boolean = true;
    for (let d = 0; d < 6; d++) {
      const nb: number = hvCell(q + HV_DQ[d], r + HV_DR[d]);
      if (hvHeightAt(st, nb) > 0 && hvTopOwner(st, nb) !== me) { ok = false; break; }
    }
    if (ok) { out.push(nc); }
  }
  return out;
}

function hvBeetleMoves(st: HiveState, id: number, from: number, out: HiveMove[]): void {
  const onTop: boolean = st.level[id] === 1;
  if (!onTop && !hvRemainingConnected(st, id)) { return; }
  const hA: number = onTop ? hvHeightAt(st, from) - 1 : 0;
  const q: number = hvQ(from); const r: number = hvR(from);
  for (let d = 0; d < 6; d++) {
    const nc: number = hvCell(q + HV_DQ[d], r + HV_DR[d]);
    const hB: number = hvHeightAt(st, nc);
    if (hB >= 2) { continue; }
    if (hB === 0 && !onTop && !hvAdjAfterSkip(st, nc, id)) { continue; }
    const cm: number[] = hvCommon(from, nc);
    if (cm.length === 2) {
      const h1: number = hvHeightAt(st, cm[0]); const h2: number = hvHeightAt(st, cm[1]);
      if (h1 > hA && h1 > hB && h2 > hA && h2 > hB) { continue; }
    }
    out.push({ pass: false, id: id, from: from, to: nc, toLevel: hB });
  }
}
function hvGrasshopperMoves(st: HiveState, id: number, from: number, out: HiveMove[]): void {
  if (!hvRemainingConnected(st, id)) { return; }
  const q: number = hvQ(from); const r: number = hvR(from);
  for (let d = 0; d < 6; d++) {
    let cq: number = q + HV_DQ[d]; let cr: number = r + HV_DR[d];
    let cell: number = hvCell(cq, cr);
    if (hvHeightAt(st, cell) === 0) { continue; }
    while (hvHeightAt(st, cell) > 0) { cq += HV_DQ[d]; cr += HV_DR[d]; cell = hvCell(cq, cr); }
    out.push({ pass: false, id: id, from: from, to: cell, toLevel: 0 });
  }
}
function hvSpiderDfs(st: HiveState, id: number, cur: number, depth: number, path: number[], ends: number[]): void {
  if (depth === 3) { if (ends.indexOf(cur) < 0) { ends.push(cur); } return; }
  const q: number = hvQ(cur); const r: number = hvR(cur);
  for (let d = 0; d < 6; d++) {
    const nc: number = hvCell(q + HV_DQ[d], r + HV_DR[d]);
    if (hvHeightAt(st, nc) > 0) { continue; }
    if (path.indexOf(nc) >= 0) { continue; }
    if (!hvAdjAfterSkip(st, nc, id)) { continue; }
    if (!hvClear(st, cur, nc, id)) { continue; }
    path.push(nc);
    hvSpiderDfs(st, id, nc, depth + 1, path, ends);
    path.pop();
  }
}
function hvSlideMoves(st: HiveState, id: number, from: number, out: HiveMove[]): void {
  const kind: number = hvKindOf(id);
  if (!hvRemainingConnected(st, id)) { return; }
  const q0: number = hvQ(from); const r0: number = hvR(from);
  if (kind === 0) {
    for (let d = 0; d < 6; d++) {
      const nc: number = hvCell(q0 + HV_DQ[d], r0 + HV_DR[d]);
      if (hvHeightAt(st, nc) === 0 && hvAdjAfterSkip(st, nc, id) && hvClear(st, from, nc, id)) {
        out.push({ pass: false, id: id, from: from, to: nc, toLevel: 0 });
      }
    }
    return;
  }
  if (kind === 1) {
    const ends: number[] = [];
    hvSpiderDfs(st, id, from, 0, [from], ends);
    for (let i = 0; i < ends.length; i++) { out.push({ pass: false, id: id, from: from, to: ends[i], toLevel: 0 }); }
    return;
  }
  // Soldier Ant: BFS
  const visited: number[] = [from];
  const queue: number[] = [from];
  let head: number = 0;
  while (head < queue.length) {
    const cur: number = queue[head]; head++;
    const q: number = hvQ(cur); const r: number = hvR(cur);
    for (let d = 0; d < 6; d++) {
      const nc: number = hvCell(q + HV_DQ[d], r + HV_DR[d]);
      if (hvHeightAt(st, nc) > 0) { continue; }
      if (visited.indexOf(nc) >= 0) { continue; }
      if (!hvAdjAfterSkip(st, nc, id)) { continue; }
      if (!hvClear(st, cur, nc, id)) { continue; }
      visited.push(nc); queue.push(nc);
      out.push({ pass: false, id: id, from: from, to: nc, toLevel: 0 });
    }
  }
}

function hvLegalMoves(st: HiveState): HiveMove[] {
  const out: HiveMove[] = [];
  if (st.winner >= 0) { return out; }
  const me: number = st.turn;
  const myQOn: boolean = hvQueenOn(st, me);
  const turnNo: number = Math.floor(st.moves / 2) + 1;
  const forcedQueen: boolean = !myQOn && turnNo >= 4;
  const targets: number[] = hvPlacementTargets(st, me);
  if (targets.length > 0) {
    for (let i = 0; i < HV_PIECES; i++) {
      if (hvOwnerOf(i) !== me || st.pos[i] >= 0) { continue; }
      if (forcedQueen && hvNotQueen(i, me)) { continue; }
      for (let t = 0; t < targets.length; t++) { out.push({ pass: false, id: i, from: -1, to: targets[t], toLevel: 0 }); }
    }
  }
  if (myQOn) {
    for (let i = 0; i < HV_PIECES; i++) {
      if (hvOwnerOf(i) !== me || st.pos[i] < 0) { continue; }
      const from: number = st.pos[i];
      if (st.level[i] === 0) {
        if (hvPieceAt(st, from, 1) >= 0) { continue; }
        const kind: number = hvKindOf(i);
        if (kind === 2) { hvBeetleMoves(st, i, from, out); }
        else if (kind === 3) { hvGrasshopperMoves(st, i, from, out); }
        else { hvSlideMoves(st, i, from, out); }
      } else {
        if (hvKindOf(i) === 2) { hvBeetleMoves(st, i, from, out); }
      }
    }
  }
  if (out.length === 0) { out.push({ pass: true, id: -1, from: -1, to: -1, toLevel: 0 }); }
  return out;
}
function hvNotQueen(id: number, me: number): boolean { return id !== hvQueenId(me); }

function hvApply(st: HiveState, mv: HiveMove): HiveState {
  const ns: HiveState = hvCopy(st);
  if (mv.pass) {
    ns.turn = 1 - st.turn;
    ns.pass = st.pass + 1;
    if (ns.pass >= 2) { ns.winner = 2; ns.reason = 5; }
    return ns;
  }
  ns.pos[mv.id] = mv.to;
  ns.level[mv.id] = mv.toLevel;
  ns.moves = st.moves + 1;
  ns.pass = 0;
  ns.turn = 1 - st.turn;
  const pq: number = ns.pos[0];
  const cq: number = ns.pos[11];
  const pSur: boolean = pq >= 0 && hvSurrounded(ns, pq);
  const cSur: boolean = cq >= 0 && hvSurrounded(ns, cq);
  if (pSur && cSur) { ns.winner = 2; ns.reason = 2; }
  else if (pSur) { ns.winner = 1; ns.reason = 1; }
  else if (cSur) { ns.winner = 0; ns.reason = 1; }
  return ns;
}

function hvKey(st: HiveState): string {
  let s: string = '';
  for (let i = 0; i < HV_PIECES; i++) {
    if (st.pos[i] >= 0) { s += String(i) + ':' + String(st.pos[i]) + ':' + String(st.level[i]) + ';'; }
  }
  return s + 't' + String(st.turn);
}

function hvEval(st: HiveState, whoMax: number): number {
  let mat0: number = 0; let mat1: number = 0; let n0: number = 0; let n1: number = 0;
  const q0: number = st.pos[0]; const q1: number = st.pos[11];
  for (let i = 0; i < HV_PIECES; i++) {
    const c: number = st.pos[i];
    if (c < 0) { continue; }
    const w: number = HV_MAT[hvKindOf(i)];
    if (hvOwnerOf(i) === 0) { mat0 += w; } else { mat1 += w; }
    if (st.level[i] === 0) {
      if (q0 >= 0 && i !== 0 && hvAreAdjacent(c, q0)) { n0++; }
      if (q1 >= 0 && i !== 11 && hvAreAdjacent(c, q1)) { n1++; }
    }
  }
  const d0: number = n0 > 5 ? 5 : n0; const d1: number = n1 > 5 ? 5 : n1;
  const s: number = (mat0 - mat1) + (HV_DANGER[d1] - HV_DANGER[d0]) + (q0 < 0 ? -12 : 0) + (q1 < 0 ? 12 : 0);
  return whoMax === 0 ? s : -s;
}
function hvTerminalScore(ns: HiveState, whoMax: number): number {
  if (ns.winner === 2) { return 0; }
  const sp: number = 200 - ns.moves;
  if (ns.winner === whoMax) { return HV_WIN - 400 + sp; }
  return -(HV_WIN - 400 + sp);
}
function hvTacticalMoves(st: HiveState): HiveMove[] {
  const all: HiveMove[] = hvLegalMoves(st);
  if (all.length <= 1) { return all; }
  const me: number = st.turn;
  const q0: number = st.pos[0]; const q1: number = st.pos[11];
  const qm: number = hvQueenId(me);
  const out: HiveMove[] = [];
  for (let i = 0; i < all.length; i++) {
    const mv: HiveMove = all[i];
    if (mv.pass || mv.from < 0 || mv.id === qm) { out.push(mv); continue; }
    const nearFrom: boolean = (q0 >= 0 && hvAreAdjacent(mv.from, q0)) || (q1 >= 0 && hvAreAdjacent(mv.from, q1));
    const nearTo: boolean = (q0 >= 0 && hvAreAdjacent(mv.to, q0)) || (q1 >= 0 && hvAreAdjacent(mv.to, q1));
    if (nearFrom || nearTo) { out.push(mv); }
  }
  if (out.length === 0) { return all; }
  return out;
}
function hvOrder(st: HiveState, moves: HiveMove[]): HiveMove[] {
  const wins: HiveMove[] = []; const places: HiveMove[] = []; const slides: HiveMove[] = []; const passes: HiveMove[] = [];
  for (let i = 0; i < moves.length; i++) {
    const mv: HiveMove = moves[i];
    if (mv.pass) { passes.push(mv); continue; }
    const ns: HiveState = hvApply(st, mv);
    if (ns.winner === st.turn) { wins.push(mv); continue; }
    if (mv.from < 0) { places.push(mv); } else { slides.push(mv); }
  }
  return wins.concat(places).concat(slides).concat(passes);
}
function hvSearch(st: HiveState, whoMax: number, depth: number, alpha: number, beta: number, nodes: number[]): number {
  nodes[0] = nodes[0] + 1;
  if (nodes[0] > HV_NODE_CAP || depth <= 0) { return hvEval(st, whoMax); }
  const moves: HiveMove[] = hvOrder(st, hvTacticalMoves(st));
  const my: number = st.turn;
  let best: number = my === whoMax ? -HV_INF : HV_INF;
  let al: number = alpha; let be: number = beta;
  for (let i = 0; i < moves.length; i++) {
    const ns: HiveState = hvApply(st, moves[i]);
    let sc: number = 0;
    if (ns.winner >= 0) { sc = hvTerminalScore(ns, whoMax); }
    else if (depth <= 1) { sc = hvEval(ns, whoMax); }
    else { sc = hvSearch(ns, whoMax, depth - 1, al, be, nodes); }
    if (my === whoMax) { if (sc > best) { best = sc; } if (best > al) { al = best; } }
    else { if (sc < best) { best = sc; } if (best < be) { be = best; } }
    if (al >= be) { break; }
  }
  return best;
}
function hvAiMove(st: HiveState, diff: number, salt: number): HiveMove {
  const moves: HiveMove[] = hvLegalMoves(st);
  if (diff <= 0) {
    const idx: number = ((salt * 7 + 3) % moves.length + moves.length) % moves.length;
    return moves[idx];
  }
  const me: number = st.turn;
  const ordered: HiveMove[] = hvOrder(st, moves);
  if (diff === 1) {
    let best: number = -HV_INF - 1; let bm: HiveMove = ordered[0];
    for (let i = 0; i < ordered.length; i++) {
      const ns: HiveState = hvApply(st, ordered[i]);
      const sc: number = ns.winner >= 0 ? hvTerminalScore(ns, me) : hvEval(ns, me);
      if (sc > best) { best = sc; bm = ordered[i]; }
    }
    return bm;
  }
  // 困难：全部根着法 1 层评分 → 取前 10 名做 2 层验证（对手最佳应手）
  const sc1: number[] = [];
  for (let i = 0; i < ordered.length; i++) {
    const ns: HiveState = hvApply(st, ordered[i]);
    sc1.push(ns.winner >= 0 ? hvTerminalScore(ns, me) : hvEval(ns, me));
  }
  const K: number = ordered.length < 10 ? ordered.length : 10;
  const picked: number[] = [];
  for (let k = 0; k < K; k++) {
    let bi: number = -1; let bs: number = -HV_INF - 1;
    for (let i = 0; i < ordered.length; i++) {
      if (picked.indexOf(i) >= 0) { continue; }
      if (sc1[i] > bs) { bs = sc1[i]; bi = i; }
    }
    if (bi >= 0) { picked.push(bi); }
  }
  let best: number = -HV_INF - 1; let bm: HiveMove = ordered[picked[0]];
  for (let k = 0; k < picked.length; k++) {
    const mv: HiveMove = ordered[picked[k]];
    const ns: HiveState = hvApply(st, mv);
    let sc: number = 0;
    if (ns.winner >= 0) { sc = hvTerminalScore(ns, me); }
    else {
      const opp: HiveMove[] = hvLegalMoves(ns);
      const oppWho: number = 1 - me;
      let oppBest: number = -HV_INF - 1;
      for (let j = 0; j < opp.length; j++) {
        const no: HiveState = hvApply(ns, opp[j]);
        const osc: number = no.winner >= 0 ? hvTerminalScore(no, oppWho) : hvEval(no, oppWho);
        if (osc > oppBest) { oppBest = osc; }
      }
      sc = -oppBest;
    }
    if (sc > best) { best = sc; bm = mv; }
  }
  return bm;
}
function hvHint(st: HiveState, diff: number): HiveMove {
  if (diff <= 0) { return hvAiMove(st, 1, 1); }
  return hvAiMove(st, diff, 1);
}
/** 离线整场自对弈（仅镜像用；自测不调用） */
function hvPlayAiGame(d0: number, d1: number, seed: number): HiveSim {
  let st: HiveState = hvInitial();
  let salt: number = seed;
  let guard: number = 0;
  while (st.winner < 0 && guard < 300) {
    guard++;
    salt = (salt * 1103515245 + 12345) % 2147483647;
    const mv: HiveMove = hvAiMove(st, st.turn === 0 ? d0 : d1, salt + guard);
    st = hvApply(st, mv);
  }
  return { winner: st.winner, reason: st.reason, moves: st.moves };
}


@Component
export struct GHive {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private pos: number[] = [];
  @State private level: number[] = [];
  @State private turnV: number = 0;
  @State private winnerV: number = -1;
  @State private reasonV: number = 0;
  @State private movesDone: number = 0;
  @State private over: boolean = false;
  @State private selKind: number = -1;
  @State private selId: number = -1;
  @State private targets: number[] = [];
  @State private hintsLeft: number = 2;
  @State private hintsUsed: number = 0;
  @State private undos: number = 0;
  @State private undoCount: number = 0;
  @State private msg: string = '';
  @State private showHelp: boolean = false;
  @State private tickN: number = 0;
  @State private cellsList: number[] = [];

  private st: HiveState = hvInitial();
  private undoStack: HiveState[] = [];
  private posKeys: string[] = [];
  private diff: number = 1;
  private aiSalt: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;
  private fitS: number = 1;
  private fitOX: number = 0;
  private fitOY: number = 0;

  aboutToAppear(): void { LanRace.noteStart(); this.reset(); setTimeout(() => { this.runSelfTest(); }, 80); }
  onRestart(): void { this.reset(); }

  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private cardsDark(): boolean { return Skin.isDarkBg(Skin.surfaceBg(this.theme.surface)); }
  private accentInk(): string { return this.cardsDark() ? '#FDBA74' : '#B45309'; }
  private hiBlue(): string { return this.cardsDark() ? '#60A5FA' : '#2563EB'; }
  private range(n: number): number[] { const out: number[] = []; for (let i = 0; i < n; i++) { out.push(i); } return out; }
  private fill(t: string, a0: string): string { return t.split('{0}').join(a0); }
  private kindName(k: number): string { return TG(HV_KNAME[k]); }
  private basePrompt(): string { return TG('请选择：点储备棋子放置，或点己方棋子移动。'); }
  private statusText(): string {
    if (this.over) { return this.winnerV === 2 ? TG('和棋') : (this.winnerV === 0 ? TG('你赢了！') : TG('你输了')); }
    return this.turnV === 1 ? TG('电脑思考中…') : TG('轮到你：放置或移动');
  }
  private countsText(): string { return this.fill(TG('蜂巢·步数 {0}'), String(this.movesDone)); }

  private cellPx(cell: number): number { return HV_SQ3 * HV_R * (hvQ(cell) + hvR(cell) / 2); }
  private cellPy(cell: number): number { return 1.5 * HV_R * hvR(cell); }

  private refreshCells(): void {
    const cells: number[] = [];
    for (let i = 0; i < HV_PIECES; i++) {
      const c: number = this.pos.length > i ? this.pos[i] : -1;
      if (c >= 0) { if (cells.indexOf(c) < 0) { cells.push(c); } }
    }
    for (let i = 0; i < HV_PIECES; i++) {
      const c: number = this.pos.length > i ? this.pos[i] : -1;
      if (c < 0) { continue; }
      const q: number = hvQ(c); const r: number = hvR(c);
      for (let d = 0; d < 6; d++) {
        const nc: number = hvCell(q + HV_DQ[d], r + HV_DR[d]);
        if (this.heightAt(nc) === 0 && cells.indexOf(nc) < 0) { cells.push(nc); }
      }
    }
    for (let i = 0; i < this.targets.length; i++) { if (cells.indexOf(this.targets[i]) < 0) { cells.push(this.targets[i]); } }
    cells.sort((a: number, b: number) => a - b);
    let minX: number = 0; let maxX: number = 0; let minY: number = 0; let maxY: number = 0; let first: boolean = true;
    for (let i = 0; i < cells.length; i++) {
      const x: number = this.cellPx(cells[i]); const y: number = this.cellPy(cells[i]);
      if (first) { minX = x; maxX = x; minY = y; maxY = y; first = false; }
      else { if (x < minX) { minX = x; } if (x > maxX) { maxX = x; } if (y < minY) { minY = y; } if (y > maxY) { maxY = y; } }
    }
    if (first) { minX = 0; maxX = 0; minY = 0; maxY = 0; }
    const sx: number = (HV_BW - 52) / (maxX - minX + 1);
    const sy: number = (HV_BH - 52) / (maxY - minY + 1);
    let s: number = sx < sy ? sx : sy;
    if (s > 1) { s = 1; }
    this.fitS = s;
    this.fitOX = HV_BW / 2 - ((minX + maxX) / 2) * s;
    this.fitOY = HV_BH / 2 - ((minY + maxY) / 2) * s;
    this.cellsList = cells;
  }
  private heightAt(cell: number): number {
    let h: number = 0;
    for (let i = 0; i < HV_PIECES; i++) { if (this.pos.length > i && this.pos[i] === cell) { h++; } }
    return h;
  }
  private topId(cell: number): number {
    for (let i = 0; i < HV_PIECES; i++) { if (this.pos.length > i && this.pos[i] === cell && this.level[i] === 1) { return i; } }
    for (let i = 0; i < HV_PIECES; i++) { if (this.pos.length > i && this.pos[i] === cell && this.level[i] === 0) { return i; } }
    return -1;
  }
  private hasTop(cell: number): boolean {
    for (let i = 0; i < HV_PIECES; i++) { if (this.pos.length > i && this.pos[i] === cell && this.level[i] === 1) { return true; } }
    return false;
  }
  private topPieceId(cell: number): number {
    for (let i = 0; i < HV_PIECES; i++) { if (this.pos.length > i && this.pos[i] === cell && this.level[i] === 1) { return i; } }
    return -1;
  }
  private bottomId(cell: number): number {
    for (let i = 0; i < HV_PIECES; i++) { if (this.pos.length > i && this.pos[i] === cell && this.level[i] === 0) { return i; } }
    return -1;
  }
  private pieceFill(id: number): string {
    if (hvOwnerOf(id) === 0) { return '#F3E3C3'; }
    return this.cardsDark() ? '#8095BA' : '#334155';
  }
  private pieceInk(id: number): string {
    if (hvOwnerOf(id) === 0) { return '#3E2C12'; }
    return this.cardsDark() ? '#0B1220' : '#FFFFFF';
  }
  private pieceStroke(id: number): string {
    if (this.selId === id) { return '#00E5FF'; }
    if (hvOwnerOf(id) === 0) { return '#9A7B45'; }
    return this.cardsDark() ? '#E5EAF2' : '#0F172A';
  }
  private cellFill(cell: number): string {
    if (this.targets.indexOf(cell) >= 0) { return this.cardsDark() ? '#3360A5FA' : '#222563EB'; }
    if (this.heightAt(cell) > 0) { return this.cardsDark() ? '#1B2436' : '#F2EFE7'; }
    return this.cardsDark() ? '#131C2E' : '#FFFFFF';
  }
  private cellStroke(cell: number): string {
    if (this.targets.indexOf(cell) >= 0) { return this.hiBlue(); }
    if (this.heightAt(cell) > 0) { return this.cardsDark() ? '#55FFFFFF' : '#55000000'; }
    return this.cardsDark() ? '#3DFFFFFF' : '#33000000';
  }
  private cellStrokeW(cell: number): number { return this.targets.indexOf(cell) >= 0 ? 3 : 1; }
  private reserveCount(kind: number): number {
    let n: number = 0;
    for (let i = 0; i < 11; i++) { if (hvKindOf(i) === kind && this.pos.length > i && this.pos[i] < 0) { n++; } }
    return n;
  }

  private sync(): void {
    this.pos = this.st.pos.slice();
    this.level = this.st.level.slice();
    this.turnV = this.st.turn; this.winnerV = this.st.winner; this.reasonV = this.st.reason;
    this.over = this.st.winner >= 0; this.movesDone = this.st.moves;
    this.tickN += 1;
    this.refreshCells();
  }
  private applyState(ns: HiveState): void { this.st = ns; this.sync(); }
  private clearSel(): void { this.selKind = -1; this.selId = -1; this.targets = []; }

  private reset(): void {
    this.diff = GameDiff.of('hive');
    this.hintsLeft = hvHintsOf(this.diff); this.hintsUsed = 0; this.undos = 0;
    this.clearSel(); this.showHelp = false; this.undoStack = []; this.undoCount = 0; this.posKeys = [];
    this.aiSalt = (Date.now() % 100000) + 1;
    this.startedAt = Date.now();
    this.applyState(hvInitial());
    this.msg = this.basePrompt();
    this.posKeys.push(hvKey(this.st));
    console.info('HIVE_START diff=' + String(this.diff) + ' hints=' + String(this.hintsLeft) + ' starter=you');
  }

  private onReserveTap(kind: number): void {
    if (this.over || this.turnV !== 0) { return; }
    if (this.reserveCount(kind) <= 0) { return; }
    const ms: HiveMove[] = hvLegalMoves(this.st);
    const tg: number[] = [];
    for (let i = 0; i < ms.length; i++) {
      if (!ms[i].pass && ms[i].from < 0 && hvKindOf(ms[i].id) === kind && tg.indexOf(ms[i].to) < 0) { tg.push(ms[i].to); }
    }
    if (tg.length === 0) {
      if (this.st.pos[0] < 0 && Math.floor(this.st.moves / 2) + 1 >= 4 && kind !== 0) { this.msg = TG('蜂后必须先放下：请放置蜂后。'); }
      else { this.msg = TG('没有可放置的位置。'); }
      Haptics.tick();
      return;
    }
    this.clearSel();
    this.selKind = kind; this.targets = tg;
    this.msg = this.fill(TG('已选中储备：{0}，请点击高亮格放置。'), this.kindName(kind));
    this.tickN += 1; this.refreshCells(); Haptics.tick();
  }

  private onPieceTap(id: number): void {
    if (this.over || this.turnV !== 0) { return; }
    if (this.level[id] === 0 && hvPieceAt(this.st, this.pos[id], 1) >= 0) { this.msg = TG('这枚棋子被压住了，不能移动。'); Haptics.tick(); return; }
    const ms: HiveMove[] = hvLegalMoves(this.st);
    const tg: number[] = [];
    for (let i = 0; i < ms.length; i++) {
      if (!ms[i].pass && ms[i].id === id && tg.indexOf(ms[i].to) < 0) { tg.push(ms[i].to); }
    }
    if (tg.length === 0) { this.msg = TG('这枚棋子现在不能移动。'); Haptics.tick(); return; }
    this.clearSel();
    this.selId = id; this.targets = tg;
    this.msg = this.fill(TG('已选中{0}，请点击高亮格移动。'), this.kindName(hvKindOf(id)));
    this.tickN += 1; this.refreshCells(); Haptics.tick();
  }

  private onCellTap(cell: number): void {
    if (this.over || this.turnV !== 0) { return; }
    if (this.targets.indexOf(cell) >= 0) {
      const ms: HiveMove[] = hvLegalMoves(this.st);
      for (let i = 0; i < ms.length; i++) {
        const mv: HiveMove = ms[i];
        if (mv.pass || mv.to !== cell) { continue; }
        if (this.selKind >= 0 && mv.from < 0 && hvKindOf(mv.id) === this.selKind) { this.doMove(mv); return; }
        if (this.selId >= 0 && mv.id === this.selId) { this.doMove(mv); return; }
      }
    }
    const top: number = this.topId(cell);
    if (top >= 0) {
      if (hvOwnerOf(top) === 0) { this.onPieceTap(top); }
      else { this.msg = TG('这枚棋子现在不能移动。'); Haptics.tick(); }
      return;
    }
    if (this.selKind >= 0) { this.msg = TG('这里不能放。'); Haptics.tick(); return; }
    if (this.selId >= 0) { this.msg = TG('这里不能走。'); Haptics.tick(); return; }
    this.msg = this.basePrompt();
  }

  private doMove(mv: HiveMove): void {
    if (this.over || this.turnV !== 0) { return; }
    this.undoStack.push(hvCopy(this.st));
    this.undoCount = this.undoStack.length;
    this.clearSel();
    const ns: HiveState = hvApply(this.st, mv);
    this.applyState(ns);
    console.info('HIVE_MOVE who=you pass=0 kind=' + String(hvKindOf(mv.id)) + ' place=' + (mv.from < 0 ? '1' : '0') + ' from=' + String(mv.from) + ' to=' + String(mv.to));
    this.msg = mv.from < 0 ? TG('放好了。') : TG('移动完成。');
    Haptics.tick();
    if (ns.winner >= 0) { this.finish(); return; }
    this.afterMove(0);
  }

  private aiTurn(): void {
    this.msg = TG('电脑思考中…');
    setTimeout(() => { if (!this.over && this.st.turn === 1) { this.aiStep(); } }, 420);
  }

  private aiStep(): void {
    const mv: HiveMove = hvAiMove(this.st, this.diff, this.aiSalt + this.st.moves * 13 + 1);
    const ns: HiveState = hvApply(this.st, mv);
    this.clearSel();
    this.applyState(ns);
    const k: string = mv.pass ? '-1' : String(hvKindOf(mv.id));
    console.info('HIVE_MOVE who=ai pass=' + (mv.pass ? '1' : '0') + ' kind=' + k + ' place=' + (mv.pass ? '0' : (mv.from < 0 ? '1' : '0')) + ' from=' + String(mv.from) + ' to=' + String(mv.to));
    if (mv.pass) { this.msg = TG('电脑无棋可走，跳过一回合。'); }
    if (ns.winner >= 0) { this.finish(); return; }
    this.afterMove(1);
  }

  private declareDraw(reason: number): void {
    const d: HiveState = hvCopy(this.st);
    d.winner = 2; d.reason = reason;
    this.applyState(d);
    this.finish();
  }

  private afterMove(who: number): void {
    if (this.st.winner >= 0) { this.finish(); return; }
    const key: string = hvKey(this.st);
    this.posKeys.push(key);
    let cnt: number = 0;
    for (let i = 0; i < this.posKeys.length; i++) { if (this.posKeys[i] === key) { cnt++; } }
    if (cnt >= 3) { this.declareDraw(3); return; }
    if (this.st.moves >= 200) { this.declareDraw(4); return; }
    if (this.st.turn === 1) { this.aiTurn(); return; }
    const lm: HiveMove[] = hvLegalMoves(this.st);
    if (lm.length === 1 && lm[0].pass) {
      console.info('HIVE_PASS who=you');
      const ns2: HiveState = hvApply(this.st, lm[0]);
      this.applyState(ns2);
      if (ns2.winner >= 0) { this.finish(); return; }
      this.msg = TG('你无棋可走，跳过一回合。');
      this.aiTurn();
      return;
    }
    this.msg = this.st.pass > 0 ? TG('电脑无棋可走，跳过一回合。') : this.basePrompt();
  }

  private undo(): void {
    if (this.over || this.turnV !== 0 || this.undoStack.length === 0) { return; }
    const prev: HiveState = this.undoStack.pop() as HiveState;
    this.undoCount = this.undoStack.length;
    this.undos += 1;
    this.clearSel();
    this.applyState(hvCopy(prev));
    if (this.posKeys.length > 1) { this.posKeys.pop(); }
    this.msg = this.basePrompt();
    console.info('HIVE_UNDO undos=' + String(this.undos) + ' left=' + String(this.undoStack.length));
    Haptics.tick();
  }

  private hintNow(): void {
    if (this.over || this.turnV !== 0) { return; }
    if (this.hintsLeft <= 0) { this.msg = TG('提示次数用完了，靠你自己啦！'); this.tickN += 1; Haptics.tick(); return; }
    const mv: HiveMove = hvHint(this.st, this.diff);
    this.hintsLeft -= 1; this.hintsUsed += 1;
    if (mv.pass) { this.msg = this.basePrompt(); this.tickN += 1; return; }
    this.clearSel();
    if (mv.from < 0) { this.selKind = hvKindOf(mv.id); } else { this.selId = mv.id; }
    this.targets = [mv.to];
    this.msg = TG('建议已标出：点击高亮格。');
    console.info('HIVE_HINT kind=' + (mv.from < 0 ? 'place' : 'move') + ' id=' + String(mv.id) + ' from=' + String(mv.from) + ' to=' + String(mv.to) + ' hintsLeft=' + String(this.hintsLeft));
    this.tickN += 1; this.refreshCells(); Haptics.tick();
  }

  private finish(): void {
    const w: number = this.st.winner; const r: number = this.st.reason;
    let m: string = '';
    if (w === 2) {
      if (r === 2) { m = TG('双方的蜂后同时被围住，和棋。'); }
      else if (r === 3) { m = TG('三次重复局面，和棋。'); }
      else if (r === 4) { m = TG('步数到达上限，和棋。'); }
      else { m = TG('双方都无法行动，和棋。'); }
    } else if (w === 0) { m = TG('你围住了电脑的蜂后，赢了！'); }
    else { m = TG('你的蜂后被围住了，输了。'); }
    this.msg = m + ' ' + TG('已到终局，点击「重开」再来一局。');
    const rn: string = r === 1 ? 'queen' : (r === 2 ? 'both' : (r === 3 ? 'rep' : (r === 4 ? 'cap' : 'pass')));
    console.info('HIVE_END winner=' + (w === 0 ? 'you' : (w === 1 ? 'ai' : 'draw')) + ' reason=' + rn + ' moves=' + String(this.st.moves) + ' hints=' + String(this.hintsUsed) + ' undos=' + String(this.undos));
    LanRace.noteDone();
    if (!this.testing) {
      const score: number = w === 0 ? Math.max(20, 100 - 5 * this.hintsUsed - 10 * this.undos) : (w === 2 ? 40 : 20);
      this.onFinish({ gameId: 'hive', solved: w === 0, score: score, durationMs: Date.now() - this.startedAt });
    }
  }

  @Builder
  private pieceBox(id: number, size: number, fs: number, ox: number, oy: number, strokeW: number, top: boolean) {
    Stack() {
      Circle().width(size).height(size).fill(this.pieceFill(id)).stroke(top && this.selId !== id ? '#F59E0B' : this.pieceStroke(id)).strokeWidth(strokeW)
      Text(HV_GLYPH[hvKindOf(id)]).fontSize(fs).fontWeight(FontWeight.Bold).fontColor(this.pieceInk(id))
    }.width(size).height(size).alignContent(Alignment.Center).position({ x: ox, y: oy })
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_hive')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('蜂巢棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
          }.width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('把昆虫放进蜂巢，抢先用己方棋子围住对方的蜂后！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Row({ space: 6 }) {
            Text(this.statusText()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).maxLines(1)
            Text('·').fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            Text(this.countsText()).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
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

          Row({ space: 4 }) {
            ForEach(this.range(5), (k: number) => {
              Button(HV_GLYPH[k] + ' ' + String(this.reserveCount(k))).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).padding({ left: 0, right: 0 })
                .backgroundColor(this.selKind === k ? Palette.violet : this.theme.surfaceAlt)
                .fontColor(this.selKind === k ? '#FFFFFF' : this.skInk()).height(34).layoutWeight(1)
                .enabled(!this.over && this.turnV === 0 && this.reserveCount(k) > 0)
                .onClick(() => { this.onReserveTap(k); })
            }, (k: number) => 'r' + String(k) + '_' + String(this.tickN))
          }.width('100%')

          Text('Q ' + TG('蜂后') + ' · S ' + TG('蜘蛛') + ' · B ' + TG('甲虫') + ' · G ' + TG('蚱蜢') + ' · A ' + TG('兵蚁'))
            .fontSize(FontSize.micro).fontColor(this.skSoft()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Stack() {
            ForEach(this.cellsList, (cell: number) => {
              Stack() {
                Polygon().width(HV_BOX_W).height(HV_BOX_H).points([[20, 1], [38, 12], [38, 32], [20, 43], [2, 32], [2, 12]])
                  .fill(this.cellFill(cell)).stroke(this.cellStroke(cell)).strokeWidth(this.cellStrokeW(cell))
                if (this.hasTop(cell)) {
                  this.pieceBox(this.bottomId(cell), 24, 10, 8, 19, 2, false)
                  this.pieceBox(this.topPieceId(cell), 26, 12, 7, 2, 3, true)
                } else if (this.topId(cell) >= 0) {
                  this.pieceBox(this.topId(cell), 30, 14, 5, 7, 2.5, false)
                }
                Button('').type(ButtonType.Normal).width(30).height(30).padding(0).borderRadius(15).backgroundColor('#00000000')
                  .position({ x: 5, y: 7 }).onClick(() => { this.onCellTap(cell); })
              }.width(HV_BOX_W).height(HV_BOX_H)
                .position({ x: this.fitOX + this.cellPx(cell) * this.fitS - HV_BOX_W / 2, y: this.fitOY + this.cellPy(cell) * this.fitS - HV_BOX_H / 2 })
            }, (cell: number) => 'c' + String(cell) + '_' + String(this.tickN))
          }.width(HV_BW).height(HV_BH).backgroundColor(this.theme.surface).borderRadius(12).clip(true).direction(Direction.Ltr)

          if (this.over) {
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#2563EB').height(40).width('100%').borderRadius(12)
              .onClick(() => { Haptics.tap(); this.reset(); })
          }

          if (this.showHelp) {
            Text(TG('规则：蜂巢棋没有棋盘，双方各 11 枚棋子：蜂后 1 枚、蜘蛛 2 枚、甲虫 2 枚、蚱蜢 3 枚、兵蚁 3 枚。先手第一枚任意放，后手第一枚必须与它相邻；之后放置新子必须只与己方棋子相邻、不能挨着对方棋子。蜂后必须在己方前 4 个回合内放下；蜂后放下后才能移动棋子，每次行动一枚。移动时蜂巢必须始终保持整体连通，除蚱蜢外不能从被两侧棋子夹住的缝中滑过。蜂后走 1 格；蜘蛛恰好走 3 格；兵蚁沿外缘滑行任意格；蚱蜢沿直线越过至少 1 枚棋子落到其后的第一个空格；甲虫走 1 格，并可爬到相邻棋子上方（每格最多叠 1 只甲虫）。被压住的棋子不能移动。围住对方蜂后（其相邻 6 格全被占据）即胜；一步同时围住双方蜂后或同一局面第 3 次出现为和棋，到达 200 步也为和棋。每用一次提示 −5 分，每撤销一步 −10 分；胜 = max(20, 100 − 5×提示 − 10×撤销)，负 = 20，和 = 40。'))
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(28)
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

  // ───────── 自测（轻量，不做整局模拟） ─────────
  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 坐标/棋子映射
    let nb: number = 0; const seenNb: number[] = [];
    for (let d = 0; d < 6; d++) { const c: number = hvCell(HV_DQ[d], HV_DR[d]); if (seenNb.indexOf(c) < 0) { seenNb.push(c); nb++; } }
    const t1: boolean = hvCell(0, 0) === 4040 && hvQ(hvCell(5, -7)) === 5 && hvR(hvCell(5, -7)) === -7 && nb === 6 && hvKindOf(0) === 0 && hvKindOf(2) === 1 && hvKindOf(4) === 2 && hvKindOf(7) === 3 && hvKindOf(10) === 4 && hvKindOf(11) === 0 && hvKindOf(13) === 1 && hvKindOf(15) === 2 && hvKindOf(18) === 3 && hvKindOf(21) === 4 && hvOwnerOf(10) === 0 && hvOwnerOf(11) === 1 && hvAreAdjacent(hvCell(0, 0), hvCell(1, -1)) && !hvAreAdjacent(hvCell(0, 0), hvCell(1, 1));
    // t2 初始局面：22 枚储备、11 种首手（都放 (0,0)）
    const st0: HiveState = hvInitial();
    let res0: number = 0; for (let i = 0; i < HV_PIECES; i++) { if (st0.pos[i] < 0) { res0++; } }
    const m2: HiveMove[] = hvLegalMoves(st0);
    let allT0: boolean = true; for (let i = 0; i < m2.length; i++) { if (m2[i].pass || m2[i].from !== -1 || m2[i].to !== hvCell(0, 0)) { allT0 = false; } }
    const t2: boolean = res0 === 22 && st0.turn === 0 && m2.length === 11 && allT0;
    // t3 后手首子：必须贴先手首子（6 邻格 × 11 枚 = 66）
    const s3: HiveState = hvInitial(); s3.pos[0] = hvCell(0, 0); s3.moves = 1; s3.turn = 1;
    const m3: HiveMove[] = hvLegalMoves(s3);
    let ok3: boolean = m3.length === 66;
    for (let i = 0; i < m3.length; i++) { if (m3[i].pass || m3[i].from !== -1 || hvHeightAt(s3, m3[i].to) !== 0 || !hvAreAdjacent(m3[i].to, hvCell(0, 0))) { ok3 = false; } }
    const t3: boolean = ok3;
    // t4 常规放置：只贴己方、不挨对方（3 目标 × 10 枚 = 30）；蜂后 2 个滑步
    const s4: HiveState = hvInitial(); s4.pos[0] = hvCell(0, 0); s4.pos[11] = hvCell(1, 0); s4.moves = 2; s4.turn = 0;
    const m4: HiveMove[] = hvLegalMoves(s4);
    let pl4: number = 0; let mv4: number = 0; let ok4: boolean = true;
    const targets4: number[] = []; const slide4: number[] = [];
    for (let i = 0; i < m4.length; i++) {
      const mv: HiveMove = m4[i];
      if (mv.from < 0) { pl4++; if (targets4.indexOf(mv.to) < 0) { targets4.push(mv.to); } if (hvAreAdjacent(mv.to, hvCell(1, 0))) { ok4 = false; } }
      else { mv4++; if (slide4.indexOf(mv.to) < 0) { slide4.push(mv.to); } }
    }
    const t4: boolean = pl4 === 30 && targets4.length === 3 && targets4.indexOf(hvCell(0, -1)) >= 0 && targets4.indexOf(hvCell(-1, 0)) >= 0 && targets4.indexOf(hvCell(-1, 1)) >= 0 && ok4 && mv4 === 2 && slide4.indexOf(hvCell(1, -1)) >= 0 && slide4.indexOf(hvCell(0, 1)) >= 0;
    // t5 蜂后时限：第 3 回合只能放（18 着）；第 4 回合强制放蜂后（玩家 3 着 / 电脑 5 着）
    const s5a: HiveState = hvInitial(); s5a.pos[1] = hvCell(0, 0); s5a.pos[2] = hvCell(0, 1); s5a.pos[11] = hvCell(1, 0); s5a.pos[12] = hvCell(-1, 1); s5a.moves = 4; s5a.turn = 0;
    const m5a: HiveMove[] = hvLegalMoves(s5a);
    let ok5a: boolean = m5a.length === 18; for (let i = 0; i < m5a.length; i++) { if (m5a[i].from !== -1 || m5a[i].pass) { ok5a = false; } }
    const s5c: HiveState = hvInitial(); s5c.pos[1] = hvCell(0, 0); s5c.pos[2] = hvCell(0, 1); s5c.pos[11] = hvCell(1, 0); s5c.pos[12] = hvCell(-1, 1); s5c.pos[3] = hvCell(-1, 0); s5c.pos[13] = hvCell(1, -1); s5c.moves = 6; s5c.turn = 0;
    const m5c: HiveMove[] = hvLegalMoves(s5c);
    let ok5c: boolean = m5c.length === 3; for (let i = 0; i < m5c.length; i++) { if (m5c[i].id !== 0 || m5c[i].from !== -1) { ok5c = false; } }
    const s5d: HiveState = hvInitial(); s5d.pos[1] = hvCell(0, 0); s5d.pos[2] = hvCell(0, 1); s5d.pos[3] = hvCell(-1, 0); s5d.pos[12] = hvCell(1, 0); s5d.pos[13] = hvCell(-1, 1); s5d.pos[14] = hvCell(1, -1); s5d.moves = 7; s5d.turn = 1;
    const m5d: HiveMove[] = hvLegalMoves(s5d);
    let ok5d: boolean = m5d.length === 5; for (let i = 0; i < m5d.length; i++) { if (m5d[i].id !== 11 || m5d[i].from !== -1) { ok5d = false; } }
    const t5: boolean = ok5a && ok5c && ok5d;
    // t6 蜘蛛恰好 3 步（2 个落点）；蜂后开口被封 0 步
    const s6: HiveState = hvInitial(); s6.pos[0] = hvCell(0, 0); s6.pos[1] = hvCell(1, 0); s6.pos[11] = hvCell(0, -1); s6.pos[12] = hvCell(-1, 1); s6.moves = 2; s6.turn = 0;
    const m6: HiveMove[] = hvLegalMoves(s6);
    const sp6: number[] = []; let q6: number = 0;
    for (let i = 0; i < m6.length; i++) { if (m6[i].id === 1) { sp6.push(m6[i].to); } if (m6[i].id === 0) { q6++; } }
    const t6: boolean = sp6.length === 2 && sp6.indexOf(hvCell(0, -2)) >= 0 && sp6.indexOf(hvCell(-2, 2)) >= 0 && q6 === 0;
    // t7 蜂后 0 步 / 蚱蜢 4 / 兵蚁 11 / 甲虫 6（含 2 次攀爬）/ one-hive 拒绝断开
    const s7: HiveState = hvInitial(); s7.pos[0] = hvCell(0, 0); s7.pos[5] = hvCell(1, 0); s7.pos[8] = hvCell(0, 1); s7.pos[3] = hvCell(-1, 0); s7.pos[11] = hvCell(0, -1); s7.pos[12] = hvCell(1, -1); s7.pos[13] = hvCell(2, -1); s7.moves = 2; s7.turn = 0;
    const m7: HiveMove[] = hvLegalMoves(s7);
    const g7: number[] = []; const a7: number[] = []; const b7: number[] = []; let q7: number = 0; let climb: number = 0;
    for (let i = 0; i < m7.length; i++) {
      const mv: HiveMove = m7[i];
      if (mv.id === 5) { g7.push(mv.to); }
      if (mv.id === 8) { a7.push(mv.to); }
      if (mv.id === 3) { b7.push(mv.to); if (mv.toLevel === 1) { climb++; } }
      if (mv.id === 0) { q7++; }
    }
    const s7b: HiveState = hvInitial(); s7b.pos[0] = hvCell(0, 0); s7b.pos[3] = hvCell(1, 0); s7b.pos[11] = hvCell(2, 0); s7b.moves = 2; s7b.turn = 0;
    const m7b: HiveMove[] = hvLegalMoves(s7b); let splitBeetle: number = 0;
    for (let i = 0; i < m7b.length; i++) { if (m7b[i].id === 3) { splitBeetle++; } }
    const s7c: HiveState = hvInitial(); s7c.pos[0] = hvCell(1, 0); s7c.pos[5] = hvCell(0, 0); s7c.pos[8] = hvCell(-1, 0); s7c.pos[9] = hvCell(2, 0); s7c.moves = 2; s7c.turn = 0;
    const m7c: HiveMove[] = hvLegalMoves(s7c); let grassCut: number = 0;
    for (let i = 0; i < m7c.length; i++) { if (m7c[i].id === 5) { grassCut++; } }
    const t7: boolean = q7 === 0 && g7.length === 4 && g7.indexOf(hvCell(3, -2)) >= 0 && g7.indexOf(hvCell(-1, 2)) >= 0 && a7.length === 11 && a7.indexOf(hvCell(2, 0)) >= 0 && a7.indexOf(hvCell(-1, -1)) >= 0 && b7.length === 4 && b7.indexOf(hvCell(0, 0)) >= 0 && b7.indexOf(hvCell(0, -1)) >= 0 && b7.indexOf(hvCell(-1, -1)) >= 0 && b7.indexOf(hvCell(-1, 1)) >= 0 && climb === 2 && splitBeetle === 0 && grassCut === 0 && hvConnected(hvOccupiedCells(s7, -1));
    // t8 围蜂后唯一胜着（兵蚁 (-2,2)→(0,1)）/ 三档 AI / 同时围双后和棋
    const s8: HiveState = hvInitial(); s8.pos[11] = hvCell(0, 0); s8.pos[1] = hvCell(1, 0); s8.pos[2] = hvCell(1, -1); s8.pos[3] = hvCell(0, -1); s8.pos[5] = hvCell(-1, 0); s8.pos[4] = hvCell(-1, 1); s8.pos[0] = hvCell(-2, 1); s8.pos[8] = hvCell(-2, 2); s8.pos[12] = hvCell(2, 0); s8.moves = 4; s8.turn = 0;
    const m8: HiveMove[] = hvLegalMoves(s8);
    let wins8: number = 0; let winId: number = -1; let winTo: number = -1;
    for (let i = 0; i < m8.length; i++) { const ns: HiveState = hvApply(s8, m8[i]); if (ns.winner === 0) { wins8++; winId = m8[i].id; winTo = m8[i].to; } }
    const h8: HiveMove = hvAiMove(s8, 2, 1); const h8b: HiveMove = hvAiMove(s8, 2, 1); const n8: HiveMove = hvAiMove(s8, 1, 1);
    const w8: HiveState = hvApply(s8, h8);
    const s9: HiveState = hvInitial(); s9.pos[0] = hvCell(0, 0); s9.pos[11] = hvCell(1, 0); s9.pos[1] = hvCell(1, -1); s9.pos[2] = hvCell(0, -1); s9.pos[3] = hvCell(-1, 0); s9.pos[5] = hvCell(-1, 1); s9.pos[8] = hvCell(-2, 2); s9.pos[12] = hvCell(2, 0); s9.pos[13] = hvCell(2, -1); s9.pos[14] = hvCell(1, 1); s9.moves = 2; s9.turn = 0;
    const m9: HiveMove[] = hvLegalMoves(s9); let draw9: number = 0;
    for (let i = 0; i < m9.length; i++) { if (m9[i].id === 8 && m9[i].to === hvCell(0, 1)) { const ns9: HiveState = hvApply(s9, m9[i]); if (ns9.winner === 2 && ns9.reason === 2) { draw9 = 1; } } }
    const t8: boolean = wins8 === 1 && winId === 8 && winTo === hvCell(0, 1) && h8.to === hvCell(0, 1) && h8b.to === h8.to && n8.to === hvCell(0, 1) && w8.winner === 0 && w8.reason === 1 && draw9 === 1;
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('HIVETEST self=' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(Date.now() - t0));
    this.testing = false;
  }
}
