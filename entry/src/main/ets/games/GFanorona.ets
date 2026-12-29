/**
 * #442 法诺罗纳 Fanorona（马达加斯加传统棋：Fanoron-Sivy 5 行 × 9 列 = 45 点）
 *
 * 规则（依据 Wikipedia「Fanorona」与 BoardSpace「Rules for Fanorona」正文，本应用在此基础上明确边界）：
 *   · 棋盘：5 行 × 9 列 = 45 个交叉点（idx = r*9 + c）；r+c 为偶数的是强点（8 向：横竖斜），奇数的是弱点（只走横竖 4 向）。
 *     斜线按传统棋盘穿过所有强点（10 条长斜线：两条斜向族各 5/3 条）。
 *   · 开局：除正中心 (2,4)=22 外 44 点摆满；你执象牙白（ME，先手）= 上两行 + 中行左四点（22 子）；
 *     电脑执墨黑（AI）= 下两行 + 中行右四点（22 子）。
 *   · 走子：沿线走到相邻空点。只要场上有任何吃子着法，就必须吃子（不得走不吃子的 paika 步）。
 *   · 吃子：撞吃（approach）= 走到与敌子相邻的空点，且敌子在移动方向延长线上 → 吃掉该敌子及其后连续敌子；
 *     退吃（withdrawal）= 从紧挨敌子的位置沿直线退走 → 吃掉身后那条线上的敌子及连续敌子。
 *     同一步同时可撞吃与退吃时只能二选一（视为两种着法，界面弹出「撞吃 / 退吃」按钮）。
 *   · 连吃：首次吃子后，同一棋子可继续吃（可选停止）。限制：不能回到本回合已到过的点；不能连续两步朝同一方向走。
 *     注意：连吃中可落到本回合早先被吃空的位置（被吃掉的点已为空）。
 *   · 胜负：吃光对方全部棋子即胜；轮到某方无任何合法着法该方判负。
 *   · 和棋（本应用约定）：同一局面（棋盘 + 行棋方）第三次出现；或连续 80 半回合（40 轮）无吃子。
 *   · 难度（只影响电脑搜索与提示次数，AI 只从合法着法里选，不作弊）：
 *     简单 = 1 层静态评估前三随机（60/25/15 权重），提示 3 次；
 *     普通 = αβ 迭代加深至 2 层（限时 800ms），提示 2 次；困难 = 迭代加深至 4 层（限时 1500ms），提示 1 次；
 *     提示搜索 2/3 层（限时 700ms，确定性窄窗）。
 *   · 计分：胜 100 / 和 40 / 负 20，每提示 −5，最低 20。
 *   · 与 RC780/RC781 同机制：AI 档根节点对「使局面第 2/3 次重现」的着法施加和棋惩罚（−250 / −50），优先求变。
 * 规则 / 搜索 / 绘制 / 提示 / 自测均为原创原生实现（Python 原型 out/verify/rc782/fanorona_ref.py 先行校验）。
 */
import { FontSize, Space, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const FN_ROWS: number = 5;
const FN_COLS: number = 9;
const FN_N: number = 45;
const FN_ME: number = 1;
const FN_AI: number = 2;
const FN_MATE: number = 100000;
const FN_INF: number = 1000000000;
const FN_MAXPLY: number = 80;
const FN_W: number = 312;
const FN_H: number = 184;
const FN_X0: number = 28;
const FN_Y0: number = 28;
const FN_CELL: number = 32;
const FN_DR: number[] = [-1, 1, 0, 0, -1, -1, 1, 1];
const FN_DC: number[] = [0, 0, -1, 1, 1, -1, 1, -1];
const FN_OPP: number[] = [1, 0, 3, 2, 7, 6, 5, 4];
/** 传统 5×9 棋盘的 10 条斜线（端点序号对，取自 Wikipedia Fanorona-1.svg 的线位） */
const FN_DIAG: number[] = [36, 4, 40, 8, 18, 2, 42, 26, 20, 6, 44, 4, 40, 0, 26, 6, 20, 18, 42, 2];

/** 着法：path = [起点, 落点, 连吃落点...]；caps = 被吃掉的敌子（按吃子顺序）；kind 0=paika 1=capture；first 0=paika 1=approach 2=withdrawal */
interface FnMove { path: number[]; caps: number[]; kind: number; first: number; }
interface FnPick { move: FnMove; value: number; nodes: number; depth: number; }
interface FnSearchCtx { nodes: number; t0: number; limit: number; aborted: boolean; }
interface FnCont { dir: number; to: number; app: number[]; wdr: number[]; }

function fnRow(idx: number): number { return Math.floor(idx / FN_COLS); }
function fnCol(idx: number): number { return idx % FN_COLS; }
/** RC783：预计算表（强点布尔 / 45×8 步进表 / 位置分表），用查表替换热路径里的除法取模，语义与原函数完全一致 */
function fnBuildStrong(): boolean[] {
  const t: boolean[] = [];
  for (let i = 0; i < FN_N; i++) { t.push((fnRow(i) + fnCol(i)) % 2 === 0); }
  return t;
}

function fnBuildStepTbl(): number[] {
  const t: number[] = [];
  for (let i = 0; i < FN_N; i++) {
    const strong: boolean = (fnRow(i) + fnCol(i)) % 2 === 0;
    for (let k = 0; k < 8; k++) {
      if (k >= 4 && !strong) { t.push(-2); continue; }
      const r: number = fnRow(i) + FN_DR[k];
      const c: number = fnCol(i) + FN_DC[k];
      t.push((r < 0 || r >= FN_ROWS || c < 0 || c >= FN_COLS) ? -1 : r * FN_COLS + c);
    }
  }
  return t;
}

function fnBuildBonus(): number[] {
  const t: number[] = [];
  for (let i = 0; i < FN_N; i++) {
    let bonus: number = 0;
    if ((fnRow(i) + fnCol(i)) % 2 === 0) { bonus += 2; }
    if (i === 22) { bonus += 4; }
    t.push(bonus);
  }
  return t;
}

const FN_STRONG: boolean[] = fnBuildStrong();
const FN_STEP_TBL: number[] = fnBuildStepTbl();
const FN_BONUS: number[] = fnBuildBonus();

function fnStrong(idx: number): boolean { return FN_STRONG[idx]; }

function fnStep(idx: number, k: number): number { return FN_STEP_TBL[idx * 8 + k]; }

function fnEmpty(): number[] {
  const b: number[] = [];
  for (let i = 0; i < FN_N; i++) { b.push(0); }
  return b;
}

function fnInitBoard(): number[] {
  const b: number[] = fnEmpty();
  for (let r = 0; r < FN_ROWS; r++) {
    for (let c = 0; c < FN_COLS; c++) {
      const i: number = r * FN_COLS + c;
      if (i === 22) { continue; }
      b[i] = (r <= 1 || (r === 2 && c < 4)) ? FN_ME : FN_AI;
    }
  }
  return b;
}

function fnCount(b: number[], who: number): number {
  let n: number = 0;
  for (let i = 0; i < FN_N; i++) { if (b[i] === who) { n += 1; } }
  return n;
}

/** 撞吃目标：从 t 沿方向 k 的下一格起，连续敌子 */
function fnAppCaps(b: number[], opp: number, t: number, k: number): number[] {
  const out: number[] = [];
  let p: number = t;
  while (true) {
    p = fnStep(p, k);
    if (p < 0 || b[p] !== opp) { break; }
    out.push(p);
  }
  return out;
}

/** 退吃目标：从 s 沿方向 k 的反方向（身后）起，连续敌子 */
function fnWdrCaps(b: number[], opp: number, s: number, k: number): number[] {
  const out: number[] = [];
  let p: number = s;
  while (true) {
    p = fnStep(p, FN_OPP[k]);
    if (p < 0 || b[p] !== opp) { break; }
    out.push(p);
  }
  return out;
}

function fnMove(path: number[], caps: number[], kind: number, first: number): FnMove {
  return { path: path, caps: caps, kind: kind, first: first };
}

function fnNone(): FnMove { return fnMove([], [], -1, 0); }

function fnSame(m1: FnMove, m2: FnMove): boolean {
  if (m1.kind !== m2.kind || m1.path.length !== m2.path.length || m1.caps.length !== m2.caps.length) { return false; }
  for (let i = 0; i < m1.path.length; i++) { if (m1.path[i] !== m2.path[i]) { return false; } }
  for (let i = 0; i < m1.caps.length; i++) { if (m1.caps[i] !== m2.caps[i]) { return false; } }
  return true;
}

function fnHasMove(ms: FnMove[], path: number[], caps: number[], first: number): boolean {
  const probe: FnMove = fnMove(path, caps, 1, first);
  for (let i = 0; i < ms.length; i++) { if (fnSame(ms[i], probe)) { return true; } }
  return false;
}

/** 连吃递归：b 已落子并移除本轮吃掉的敌子；visited 含起点与所有落点；prevDir 为上一动方向 */
function fnChainRec(b: number[], who: number, cur: number, visited: number[], prevDir: number, path: number[], caps: number[], firstType: number, out: FnMove[]): void {
  const nd: number = fnStrong(cur) ? 8 : 4;
  for (let k = 0; k < nd; k++) {
    if (k === prevDir) { continue; }
    const t: number = fnStep(cur, k);
    if (t < 0 || b[t] !== 0) { continue; }
    if (visited.indexOf(t) >= 0) { continue; }
    const app: number[] = fnAppCaps(b, 3 - who, t, k);
    const wdr: number[] = fnWdrCaps(b, 3 - who, cur, k);
    if (app.length === 0 && wdr.length === 0) { continue; }
    if (app.length > 0) { fnChainStep(b, who, cur, t, k, visited, path, caps, firstType, app, out); }
    if (wdr.length > 0) { fnChainStep(b, who, cur, t, k, visited, path, caps, firstType, wdr, out); }
  }
}

function fnChainStep(b: number[], who: number, cur: number, t: number, k: number, visited: number[], path: number[], caps: number[], firstType: number, got: number[], out: FnMove[]): void {
  const nb: number[] = b.slice();
  nb[cur] = 0;
  nb[t] = who;
  for (let i = 0; i < got.length; i++) { nb[got[i]] = 0; }
  const np: number[] = path.slice();
  np.push(t);
  const nc: number[] = caps.slice();
  for (let i = 0; i < got.length; i++) { nc.push(got[i]); }
  const nv: number[] = visited.slice();
  nv.push(t);
  out.push(fnMove(np, nc, 1, firstType));
  fnChainRec(nb, who, t, nv, k, np, nc, firstType, out);
}

function fnExpand(b: number[], who: number, frm: number, to: number, k: number, got: number[], firstType: number, out: FnMove[]): void {
  const nb: number[] = b.slice();
  nb[frm] = 0;
  nb[to] = who;
  for (let i = 0; i < got.length; i++) { nb[got[i]] = 0; }
  const path0: number[] = [frm, to];
  const caps0: number[] = got.slice();
  out.push(fnMove(path0, caps0, 1, firstType));
  fnChainRec(nb, who, to, [frm, to], k, path0, caps0, firstType, out);
}

/** 全部合法着法：有吃子时只返回吃子着法（含所有连吃前缀/变体）；否则返回 paika 步 */
function fnGenMoves(b: number[], who: number): FnMove[] {
  const capMoves: FnMove[] = [];
  const paika: FnMove[] = [];
  for (let s = 0; s < FN_N; s++) {
    if (b[s] !== who) { continue; }
    const nd: number = fnStrong(s) ? 8 : 4;
    for (let k = 0; k < nd; k++) {
      const t: number = fnStep(s, k);
      if (t < 0 || b[t] !== 0) { continue; }
      const app: number[] = fnAppCaps(b, 3 - who, t, k);
      const wdr: number[] = fnWdrCaps(b, 3 - who, s, k);
      if (app.length > 0 || wdr.length > 0) {
        if (app.length > 0) { fnExpand(b, who, s, t, k, app, 1, capMoves); }
        if (wdr.length > 0) { fnExpand(b, who, s, t, k, wdr, 2, capMoves); }
      } else {
        paika.push(fnMove([s, t], [], 0, 0));
      }
    }
  }
  return capMoves.length > 0 ? capMoves : paika;
}

function fnHasCapture(b: number[], who: number): boolean {
  for (let s = 0; s < FN_N; s++) {
    if (b[s] !== who) { continue; }
    const nd: number = fnStrong(s) ? 8 : 4;
    for (let k = 0; k < nd; k++) {
      const t: number = fnStep(s, k);
      if (t < 0 || b[t] !== 0) { continue; }
      if (fnAppCaps(b, 3 - who, t, k).length > 0) { return true; }
      if (fnWdrCaps(b, 3 - who, s, k).length > 0) { return true; }
    }
  }
  return false;
}

/** 连吃中当前棋子的合法续吃落点（供人类交互与高亮；与 fnChainRec 同口径） */
function fnContinuations(b: number[], who: number, pos: number, visited: number[], prevDir: number): FnCont[] {
  const out: FnCont[] = [];
  const nd: number = fnStrong(pos) ? 8 : 4;
  for (let k = 0; k < nd; k++) {
    if (k === prevDir) { continue; }
    const t: number = fnStep(pos, k);
    if (t < 0 || b[t] !== 0 || visited.indexOf(t) >= 0) { continue; }
    const app: number[] = fnAppCaps(b, 3 - who, t, k);
    const wdr: number[] = fnWdrCaps(b, 3 - who, pos, k);
    if (app.length > 0 || wdr.length > 0) { out.push({ dir: k, to: t, app: app, wdr: wdr }); }
  }
  return out;
}

/** 执行整回合着法：先把路径与吃子全部清空，再把棋子放到最终落点（最终落点可能正是早先被吃空的点） */
function fnApply(b: number[], who: number, m: FnMove): number[] {
  const nb: number[] = b.slice();
  nb[m.path[0]] = 0;
  for (let i = 1; i < m.path.length; i++) { nb[m.path[i]] = 0; }
  for (let i = 0; i < m.caps.length; i++) { nb[m.caps[i]] = 0; }
  nb[m.path[m.path.length - 1]] = who;
  return nb;
}

function fnPosKey(b: number[], turn: number): string {
  return b.join('') + '|' + String(turn);
}

/** 叶子静态评估（行棋方视角）：子力差 ×100 + 强点占位差 ×2 + 中心占位差 ×4（表驱动，语义同原实现） */
function fnEval(b: number[], who: number): number {
  const opp: number = 3 - who;
  let mat: number = 0;
  let pos: number = 0;
  for (let i = 0; i < FN_N; i++) {
    const v: number = b[i];
    if (v === 0) { continue; }
    const bonus: number = FN_BONUS[i];
    if (v === who) { mat += 1; pos += bonus; }
    else if (v === opp) { mat -= 1; pos -= bonus; }
  }
  return mat * 100 + pos;
}

/** RC783：已知双方子数时的等价评估（搜索叶层用，省掉逐节点子数扫描） */
function fnEvalCnt(b: number[], who: number, myCnt: number, oppCnt: number): number {
  let pos: number = 0;
  for (let i = 0; i < FN_N; i++) {
    const v: number = b[i];
    if (v === 0) { continue; }
    if (v === who) { pos += FN_BONUS[i]; } else { pos -= FN_BONUS[i]; }
  }
  return (myCnt - oppCnt) * 100 + pos;
}

/** 吃子多的着法排前（简单插入排序，供 αβ 内部排序） */
function fnSortByCaps(ms: FnMove[]): void {
  for (let i = 1; i < ms.length; i++) {
    const cur: FnMove = ms[i];
    const key: number = cur.caps.length;
    let j: number = i - 1;
    while (j >= 0 && ms[j].caps.length < key) { ms[j + 1] = ms[j]; j -= 1; }
    ms[j + 1] = cur;
  }
}

/** RC783：负极大 αβ（子数沿树传递；depth==1 内联叶评估；限时每 16 节点检查一次；语义与原实现一致） */
function fnNegamax(b: number[], who: number, depth: number, alphaIn: number, betaIn: number, sc: FnSearchCtx, myCnt: number, oppCnt: number): number {
  sc.nodes += 1;
  if ((sc.nodes & 15) === 0 && Date.now() - sc.t0 > sc.limit) { sc.aborted = true; }
  if (sc.aborted) { return alphaIn; }
  if (oppCnt === 0) { return FN_MATE + depth; }
  if (myCnt === 0) { return -(FN_MATE + depth); }
  const opp: number = 3 - who;
  if (depth <= 0) { return fnEvalCnt(b, who, myCnt, oppCnt); }
  const ms: FnMove[] = fnGenMoves(b, who);
  if (ms.length === 0) { return -(FN_MATE + depth); }
  fnSortByCaps(ms);
  let alpha: number = alphaIn;
  let beta: number = betaIn;
  let best: number = -FN_INF;
  if (depth === 1) {
    for (let i = 0; i < ms.length; i++) {
      const nb: number[] = fnApply(b, who, ms[i]);
      const leftOpp: number = oppCnt - ms[i].caps.length;
      const v: number = leftOpp <= 0 ? FN_MATE : -fnEvalCnt(nb, opp, leftOpp, myCnt);
      if (v > best) { best = v; }
      if (best > alpha) { alpha = best; }
      if (alpha >= beta) { break; }
    }
    return best;
  }
  for (let i = 0; i < ms.length; i++) {
    const nb: number[] = fnApply(b, who, ms[i]);
    const v: number = -fnNegamax(nb, opp, depth - 1, -beta, -alpha, sc, oppCnt - ms[i].caps.length, myCnt);
    if (sc.aborted) { return alpha; }
    if (v > best) { best = v; }
    if (best > alpha) { alpha = best; }
    if (alpha >= beta) { break; }
  }
  return best;
}

function fnPick(move: FnMove, value: number, nodes: number, depth: number): FnPick {
  return { move: move, value: value, nodes: nodes, depth: depth };
}

function fnOrderFirst(moves: FnMove[], orderFirst: FnMove): FnMove[] {
  const out: FnMove[] = [];
  if (orderFirst.kind >= 0) { out.push(orderFirst); }
  for (let i = 0; i < moves.length; i++) {
    const m: FnMove = moves[i];
    if (orderFirst.kind >= 0 && fnSame(m, orderFirst)) { continue; }
    out.push(m);
  }
  return out;
}

// RC782：AI 档的重复局面规避（与 RC780 动物将棋 / RC781 苏拉卡尔塔棋·达拉棋同一机制）。
// aiTurn 选步前把已出现过的局面键（posSeen）暂存到模块级表；根节点对「走完后局面将第 2 次 / 第 3 次重现」的着法施加和棋惩罚
// （第 3 次即判和 → 重罚 −250；第 2 次 → 轻罚 −50），让 AI 档优先求变。提示档与简单档不读该表。
let fnRepKeys: string[] = [];

/** 迭代加深 αβ：depthMax 层、limitMs 限时；超时丢弃未完成层并取上一层最优合法步 */
function fnIterDeep(b: number[], who: number, depthMax: number, limitMs: number): FnPick {
  const moves: FnMove[] = fnGenMoves(b, who);
  if (moves.length === 0) { return fnPick(fnNone(), -FN_MATE, 0, 0); }
  const sc: FnSearchCtx = { nodes: 0, t0: Date.now(), limit: limitMs, aborted: false };
  const cntWho: number = fnCount(b, who);
  const cntOpp: number = fnCount(b, 3 - who);
  let best: FnMove = moves[0];
  let bestV: number = 0;
  let reached: number = 0;
  for (let d = 1; d <= depthMax; d++) {
    // AI 档（普通 800ms / 困难 1500ms）根节点对同分最优步随机选取并打乱非首选顺序；根节点用全窗口求精确值（只有真同分才随机）；
    // 提示（700ms）保持确定性窄窗。
    const jitterTie: boolean = limitMs > 700;
    const ordered: FnMove[] = fnOrderFirst(moves, reached > 0 ? best : fnNone());
    if (jitterTie) {
      for (let k = ordered.length - 1; k > 1; k--) {
        const j: number = 1 + Math.floor(Math.random() * k);
        const tmp: FnMove = ordered[k];
        ordered[k] = ordered[j];
        ordered[j] = tmp;
      }
    }
    let alpha: number = -FN_INF;
    let localBest: FnMove = ordered[0];
    let localV: number = -FN_INF;
    let complete: boolean = true;
    for (let i = 0; i < ordered.length; i++) {
      const nb: number[] = fnApply(b, who, ordered[i]);
      let v: number = -fnNegamax(nb, 3 - who, d - 1, -FN_INF, jitterTie ? FN_INF : -alpha, sc, cntOpp - ordered[i].caps.length, cntWho);
      if (sc.aborted) { complete = false; break; }
      // RC782：AI 档重复局面规避（只罚非胜分着法；提示 700ms 的 jitterTie=false 路径不进入）。
      if (jitterTie && fnRepKeys.length > 0 && v < FN_MATE - 1000) {
        const childKey: string = fnPosKey(nb, 3 - who);
        let seen: number = 0;
        for (let q = 0; q < fnRepKeys.length; q++) { if (fnRepKeys[q] === childKey) { seen += 1; } }
        if (seen >= 2) { v = -250; } else if (seen === 1) { v = v - 50; }
      }
      if (v > localV || (jitterTie && v === localV && v > -FN_INF && Math.random() < 0.5)) { localV = v; localBest = ordered[i]; }
      if (v > alpha) { alpha = v; }
    }
    if (complete) { best = localBest; bestV = localV; reached = d; }
    else { break; }
  }
  return fnPick(best, bestV, sc.nodes, reached);
}

/** 简单档：1 层静态评估，在评分最高的前三名里按 60/25/15 随机 */
function fnEasyPick(b: number[], who: number): FnPick {
  const moves: FnMove[] = fnGenMoves(b, who);
  if (moves.length === 0) { return fnPick(fnNone(), -FN_MATE, 0, 0); }
  const idx: number[] = [];
  const vals: number[] = [];
  for (let i = 0; i < moves.length; i++) {
    const nb: number[] = fnApply(b, who, moves[i]);
    const v: number = -fnEval(nb, 3 - who);
    idx.push(i);
    vals.push(v);
    let j: number = idx.length - 1;
    while (j > 0 && vals[j] > vals[j - 1]) {
      const ti: number = idx[j - 1]; idx[j - 1] = idx[j]; idx[j] = ti;
      const tv: number = vals[j - 1]; vals[j - 1] = vals[j]; vals[j] = tv;
      j -= 1;
    }
  }
  const top: number = Math.min(3, idx.length);
  let slot: number = 0;
  if (top >= 3) {
    const r: number = Math.random();
    slot = r < 0.6 ? 0 : (r < 0.85 ? 1 : 2);
  } else if (top === 2) {
    slot = Math.random() < 0.75 ? 0 : 1;
  }
  return fnPick(moves[idx[slot]], vals[slot], moves.length, 1);
}

function fnChooseAi(b: number[], who: number, level: number): FnPick {
  if (level <= 0) { return fnEasyPick(b, who); }
  if (level === 1) { return fnIterDeep(b, who, 2, 800); }
  return fnIterDeep(b, who, 4, 1500);
}

function fnHint(b: number[], who: number, depth: number): FnPick {
  return fnIterDeep(b, who, depth, 700);
}

@Component
export struct GFanorona {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = fnInitBoard();
  @State private turn: number = FN_ME;
  @State private selected: number = -1;
  @State private chainPos: number = -1;
  @State private chainVisited: number[] = [];
  @State private chainDir: number = -1;
  @State private chainCaps: number = 0;
  @State private choiceFrom: number = -1;
  @State private choiceTo: number = -1;
  @State private choiceDir: number = -1;
  @State private choiceApp: number[] = [];
  @State private choiceWdr: number[] = [];
  @State private hintFrom: number = -1;
  @State private hintTo: number = -1;
  @State private hintPath: number[] = [];
  @State private hintCaps: number[] = [];
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private over: boolean = false;
  @State private outcome: number = 0;
  @State private msgKey: string = '';
  @State private msgN: number = 0;
  @State private whyKey: string = '';
  @State private whyA: number = 0;
  @State private whyB: number = 0;
  @State private whyC: number = 0;

  private diff: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;
  private seq: number = 0;
  private movesPlayed: number = 0;
  private posSeen: string[] = [];
  private noCap: number = 0;
  private ready: boolean = false;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  aboutToDisappear(): void { this.seq += 1; }

  onRestart(): void { this.seq += 1; this.reset(); }

  // ───────── 配置 / 计分 ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
  private hintDepth(): number { return this.diff >= 2 ? 3 : 2; }
  private scoreNow(): number { return Math.max(20, 100 - 5 * (this.hintsMax - this.hintsLeft)); }
  private scoreFor(outcome: number, hintsUsed: number): number {
    const base: number = outcome === 1 ? 100 : (outcome === 0 ? 40 : 20);
    return Math.max(20, base - 5 * hintsUsed);
  }
  private myCount(): number { return fnCount(this.board, FN_ME); }
  private aiCount(): number { return fnCount(this.board, FN_AI); }

  // ───────── 皮肤取色 ─────────

  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private skPanel(): string { return Skin.altBg(this.theme.surfaceAlt); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private accentInk(): string { return this.cardsDark() ? '#C4B5FD' : '#6D28D9'; }
  private youColor(): string { return this.cardsDark() ? '#FBBF24' : '#B45309'; }
  private youInner(): string { return this.cardsDark() ? '#FDE68A' : '#FFF7E6'; }
  private aiColor(): string { return this.cardsDark() ? '#C4B5FD' : '#4338CA'; }
  private aiInner(): string { return this.cardsDark() ? '#EDE9FE' : '#E0E7FF'; }
  private selColor(): string { return this.cardsDark() ? '#34D399' : '#059669'; }
  private stepColor(): string { return this.cardsDark() ? '#38BDF8' : '#0284C7'; }
  private capColor(): string { return this.cardsDark() ? '#FB7185' : '#E11D48'; }
  private hintFromColor(): string { return this.cardsDark() ? '#22D3EE' : '#0891B2'; }
  private lineColor(): string { return this.cardsDark() ? '#4B5A78' : '#C9B79C'; }
  private dotColor(): string { return this.cardsDark() ? '#64748B' : '#B9A88C'; }

  // ───────── 文案（只存语义 key，build 时实时本地化） ─────────

  private say(key: string, n: number = 0): void { this.msgKey = key; this.msgN = n; this.clearWhy(); }
  private clearWhy(): void { this.whyKey = ''; this.whyA = 0; this.whyB = 0; this.whyC = 0; }
  private clearHint(): void { this.hintFrom = -1; this.hintTo = -1; this.hintPath = []; this.hintCaps = []; }
  private clearChoice(): void { this.choiceFrom = -1; this.choiceTo = -1; this.choiceDir = -1; this.choiceApp = []; this.choiceWdr = []; }
  private clearChain(): void { this.chainPos = -1; this.chainVisited = []; this.chainDir = -1; this.chainCaps = 0; }
  private hintUsable(): boolean { return !this.over && !this.testing && this.turn === FN_ME && this.hintsLeft > 0 && this.chainPos < 0 && this.choiceFrom < 0; }
  private stopUsable(): boolean { return !this.over && !this.testing && this.turn === FN_ME && this.chainPos >= 0; }
  private statusText(): string {
    if (this.over) { return TG('对局结束'); }
    if (this.turn === FN_AI) { return TG('电脑思考中…'); }
    return TG('你的回合');
  }

  // ───────── 生命周期 / 回合 ─────────

  private reset(): void {
    this.diff = this.testing ? 1 : GameDiff.of('fanorona');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.board = fnInitBoard();
    this.turn = FN_ME;
    this.selected = -1;
    this.clearChain();
    this.clearChoice();
    this.clearHint();
    this.over = false;
    this.outcome = 0;
    this.msgKey = '有吃子必须吃；点棋子，再点高亮空位。';
    this.msgN = 0;
    this.clearWhy();
    this.movesPlayed = 0;
    this.posSeen = [];
    this.noCap = 0;
    this.startedAt = Date.now();
    this.seq += 1;
    this.drawBoard();
    if (!this.testing) {
      console.info('FANORONA_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' turn=me');
    }
  }

  private restartNow(): void {
    Haptics.tap();
    this.seq += 1;
    this.reset();
  }

  private scheduleAi(): void {
    const s: number = this.seq;
    setTimeout(() => { this.aiTurn(s); }, 380);
  }

  /** 人类一回合彻底结束（含 paika 步 / 吃子 / 连吃停手）后的统一收尾：判胜负、记局面、交给电脑 */
  private endHumanTurn(): void {
    if (this.over) { return; }
    this.clearChain();
    this.clearChoice();
    this.selected = -1;
    if (this.aiCount() === 0) { this.finish(1, 'all'); return; }
    if (fnGenMoves(this.board, FN_AI).length === 0) { this.finish(1, 'stuck_ai'); return; }
    this.turn = FN_AI;
    this.seq += 1;
    if (this.recordDraw()) { return; }
    this.drawBoard();
    if (!this.testing) { this.scheduleAi(); }
  }

  private aiTurn(s: number): void {
    if (s !== this.seq || this.testing || this.over || this.turn !== FN_AI) { return; }
    const t0: number = Date.now();
    fnRepKeys = this.posSeen.slice();
    const p: FnPick = fnChooseAi(this.board, FN_AI, this.diff);
    fnRepKeys = [];
    if (p.move.kind < 0) { this.finish(1, 'stuck_ai'); return; }
    const nb: number[] = fnApply(this.board, FN_AI, p.move);
    this.board = nb;
    this.movesPlayed += 1;
    const nCaps: number = p.move.caps.length;
    const nSteps: number = p.move.path.length - 1;
    this.noCap = nCaps > 0 ? 0 : this.noCap + 1;
    this.turn = FN_ME;
    this.selected = -1;
    this.clearHint();
    if (nCaps > 0) { this.say('电脑吃掉了你的 {0} 子。', nCaps); } else { this.say('电脑走了一步。'); }
    if (!this.testing) {
      console.info('FANORONA_AI kind=' + (nCaps > 0 ? 'capture' : 'move') + ' from=' + String(p.move.path[0]) + ' to=' + String(p.move.path[1]) + ' caps=' + String(nCaps) + ' steps=' + String(nSteps) + ' depth=' + String(p.depth) + ' nodes=' + String(p.nodes) + ' ms=' + String(Date.now() - t0) + ' value=' + String(p.value) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' noCap=' + String(this.noCap));
    }
    if (this.myCount() === 0) { this.finish(-1, 'all'); return; }
    if (fnGenMoves(this.board, FN_ME).length === 0) { this.finish(-1, 'stuck_me'); return; }
    if (this.recordDraw()) { return; }
    this.drawBoard();
  }

  /** 记录当前局面（棋盘 + 行棋方）：三次重现判和；连续 80 半回合无吃子判和 */
  private recordDraw(): boolean {
    const key: string = fnPosKey(this.board, this.turn);
    let c: number = 1;
    for (let i = 0; i < this.posSeen.length; i++) { if (this.posSeen[i] === key) { c += 1; } }
    this.posSeen.push(key);
    if (c >= 3) { this.finish(0, 'repeat'); return true; }
    if (this.noCap >= FN_MAXPLY) { this.finish(0, 'draw40'); return true; }
    return false;
  }

  private finish(outcome: number, reason: string): void {
    if (this.over) { return; }
    this.over = true;
    this.outcome = outcome;
    this.selected = -1;
    this.clearChain();
    this.clearChoice();
    this.clearHint();
    this.clearWhy();
    this.msgN = 0;
    this.seq += 1;
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const sc: number = this.scoreFor(outcome, hintsUsed);
    if (outcome === 1) {
      this.msgKey = reason === 'all' ? '你吃光了电脑的棋子，赢了！' : '电脑无子可走，你赢了！';
    } else if (outcome === 0) {
      this.msgKey = reason === 'repeat' ? '三次重复局面：和棋。' : '连续 40 轮无吃子：和棋。';
    } else {
      this.msgKey = reason === 'all' ? '你的棋子被吃光了，输了。' : '你无子可走，输了。';
    }
    if (!this.testing) {
      console.info('FANORONA_END outcome=' + (outcome === 1 ? 'win' : (outcome === 0 ? 'draw' : 'lose')) + ' reason=' + reason + ' score=' + String(sc) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' hintsUsed=' + String(hintsUsed) + ' moves=' + String(this.movesPlayed) + ' noCap=' + String(this.noCap));
      Haptics.tap();
      LanRace.noteDone();
      const r: GameResult = { gameId: 'fanorona', solved: outcome === 1, score: sc, durationMs: Date.now() - this.startedAt };
      this.onFinish(r);
    }
    this.drawBoard();
  }

  // ───────── 交互 ─────────

  private dirOf(s: number, t: number): number {
    const nd: number = fnStrong(s) ? 8 : 4;
    for (let k = 0; k < nd; k++) { if (fnStep(s, k) === t) { return k; } }
    return -1;
  }

  private onPoint(idx: number): void {
    if (this.over || this.testing || this.turn !== FN_ME || idx < 0 || idx >= FN_N) { return; }
    if (this.choiceFrom >= 0) { return; }
    if (this.chainPos >= 0) { this.tapChain(idx); return; }
    if (this.board[idx] === FN_ME) {
      this.selected = this.selected === idx ? -1 : idx;
      this.clearHint();
      this.say(this.selected >= 0 ? '已选中，点高亮空位。' : '点棋子，再点高亮空位。');
      this.drawBoard();
      return;
    }
    if (this.selected < 0) { this.say('先点自己的棋子。'); this.drawBoard(); return; }
    if (this.board[idx] !== 0) { this.say('这里不能走。'); this.drawBoard(); return; }
    const s: number = this.selected;
    const k: number = this.dirOf(s, idx);
    if (k < 0) { this.say('这里不能走。'); this.drawBoard(); return; }
    const app: number[] = fnAppCaps(this.board, FN_AI, idx, k);
    const wdr: number[] = fnWdrCaps(this.board, FN_AI, s, k);
    if (app.length === 0 && wdr.length === 0) {
      if (fnHasCapture(this.board, FN_ME)) { this.say('有吃子时必须吃子。'); this.drawBoard(); return; }
      const nb: number[] = this.board.slice();
      nb[s] = 0;
      nb[idx] = FN_ME;
      this.board = nb;
      this.selected = -1;
      this.clearHint();
      this.movesPlayed += 1;
      this.noCap += 1;
      this.say('你走了一步。');
      if (!this.testing) {
        Haptics.tap();
        console.info('FANORONA_MOVE who=me kind=move type=paika from=' + String(s) + ' to=' + String(idx) + ' caps=0 steps=1 my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()) + ' noCap=' + String(this.noCap));
      }
      this.endHumanTurn();
      return;
    }
    if (app.length > 0 && wdr.length > 0) {
      this.choiceFrom = s;
      this.choiceTo = idx;
      this.choiceDir = k;
      this.choiceApp = app;
      this.choiceWdr = wdr;
      this.say('撞吃还是退吃？请选择。');
      this.drawBoard();
      return;
    }
    const caps: number[] = app.length > 0 ? app : wdr;
    const type: number = app.length > 0 ? 1 : 2;
    this.execCapture(s, idx, k, caps, type);
  }

  private tapChain(idx: number): void {
    const pos: number = this.chainPos;
    const conts: FnCont[] = fnContinuations(this.board, FN_ME, pos, this.chainVisited, this.chainDir);
    let hitIdx: number = -1;
    for (let i = 0; i < conts.length; i++) { if (conts[i].to === idx) { hitIdx = i; break; } }
    if (hitIdx < 0) { this.say('这里不能连吃，点「停手」结束回合。'); this.drawBoard(); return; }
    const c: FnCont = conts[hitIdx];
    if (c.app.length > 0 && c.wdr.length > 0) {
      this.choiceFrom = pos;
      this.choiceTo = idx;
      this.choiceDir = c.dir;
      this.choiceApp = c.app;
      this.choiceWdr = c.wdr;
      this.say('撞吃还是退吃？请选择。');
      this.drawBoard();
      return;
    }
    const caps: number[] = c.app.length > 0 ? c.app : c.wdr;
    const type: number = c.app.length > 0 ? 1 : 2;
    this.execCapture(pos, idx, c.dir, caps, type);
  }

  private pickChoice(type: number): void {
    if (this.choiceFrom < 0 || this.over || this.testing || this.turn !== FN_ME) { return; }
    const s: number = this.choiceFrom;
    const t: number = this.choiceTo;
    const k: number = this.choiceDir;
    const caps: number[] = type === 1 ? this.choiceApp.slice() : this.choiceWdr.slice();
    this.clearChoice();
    this.execCapture(s, t, k, caps, type);
  }

  private execCapture(from: number, to: number, k: number, caps: number[], type: number): void {
    const nb: number[] = this.board.slice();
    nb[from] = 0;
    nb[to] = FN_ME;
    for (let i = 0; i < caps.length; i++) { nb[caps[i]] = 0; }
    this.board = nb;
    const wasChaining: boolean = this.chainPos >= 0;
    const vis: number[] = wasChaining ? this.chainVisited.slice() : [from];
    vis.push(to);
    this.chainVisited = vis;
    this.chainPos = to;
    this.chainDir = k;
    this.chainCaps = (wasChaining ? this.chainCaps : 0) + caps.length;
    this.selected = -1;
    this.clearChoice();
    this.clearHint();
    this.clearWhy();
    if (!this.testing) {
      Haptics.tap();
      console.info('FANORONA_MOVE who=me kind=capture type=' + (type === 1 ? 'approach' : 'withdrawal') + ' from=' + String(from) + ' to=' + String(to) + ' caps=' + String(caps.length) + ' total=' + String(this.chainCaps) + ' my=' + String(this.myCount()) + ' ai=' + String(this.aiCount()));
    }
    const conts: FnCont[] = fnContinuations(this.board, FN_ME, to, this.chainVisited, k);
    if (conts.length > 0) {
      this.msgKey = '吃 {0} 子！可继续连吃：点高亮空位，或点「停手」。';
      this.msgN = caps.length;
      this.clearWhy();
      this.drawBoard();
      return;
    }
    this.msgKey = '吃 {0} 子！';
    this.msgN = caps.length;
    this.clearWhy();
    this.endHumanTurn();
  }

  private stopChain(): void {
    if (this.over || this.testing || this.turn !== FN_ME || this.chainPos < 0) { return; }
    Haptics.tap();
    this.selected = -1;
    this.clearHint();
    this.say('你走了一步。');
    this.endHumanTurn();
  }

  private hint(): void {
    if (this.over || this.testing || this.turn !== FN_ME || this.chainPos >= 0 || this.choiceFrom >= 0) { return; }
    if (this.hintsLeft <= 0) { this.msgKey = '提示已用完'; this.msgN = 0; this.clearWhy(); this.clearHint(); this.drawBoard(); return; }
    const t0: number = Date.now();
    const depth: number = this.hintDepth();
    const p: FnPick = fnHint(this.board, FN_ME, depth);
    if (p.move.kind < 0) { return; }
    this.hintsLeft -= 1;
    this.selected = -1;
    this.hintFrom = p.move.path[0];
    this.hintTo = p.move.path[1];
    this.hintPath = p.move.path.slice();
    this.hintCaps = p.move.caps.slice();
    const nb: number[] = fnApply(this.board, FN_ME, p.move);
    const myAfter: number = fnCount(nb, FN_ME);
    const aiAfter: number = fnCount(nb, FN_AI);
    const isCap: boolean = p.move.kind === 1;
    this.msgN = 0;
    this.whyKey = '为什么：往后看 {0} 层，这步最稳；走完你 {1} 子、电脑 {2} 子。';
    this.whyA = p.depth;
    this.whyB = myAfter;
    this.whyC = aiAfter;
    if (isCap) { this.msgKey = '提示：按青圈走到绿圈吃子，红圈会被吃掉。'; }
    else { this.msgKey = '提示：按青圈与绿圈移动。'; }
    if (!this.testing) {
      Haptics.tap();
      console.info('FANORONA_HINT kind=' + (isCap ? 'capture' : 'move') + ' from=' + String(this.hintFrom) + ' to=' + String(this.hintTo) + ' caps=' + String(p.move.caps.length) + ' steps=' + String(p.move.path.length - 1) + ' depth=' + String(p.depth) + ' nodes=' + String(p.nodes) + ' ms=' + String(Date.now() - t0) + ' value=' + String(p.value) + ' hintsLeft=' + String(this.hintsLeft) + ' my=' + String(myAfter) + ' ai=' + String(aiAfter) + ' score=' + String(this.scoreNow()));
    }
    this.drawBoard();
  }

  // ───────── 自测（aboutToAppear 后 80ms 运行；纯函数，不改存档/对局） ─────────

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 开局：45 点、22 对 22、中心空；强点奇偶；开局恰 4 种撞吃且全为一步
    const e0: number[] = fnInitBoard();
    const m0: FnMove[] = fnGenMoves(e0, FN_ME);
    let m0ok: boolean = m0.length === 4;
    for (let i = 0; i < m0.length; i++) { if (m0[i].kind !== 1 || m0[i].first !== 1 || m0[i].path.length !== 2) { m0ok = false; } }
    const t1: boolean = e0.length === 45 && fnCount(e0, FN_ME) === 22 && fnCount(e0, FN_AI) === 22 && e0[22] === 0 &&
      fnStrong(0) && fnStrong(12) && fnStrong(44) && fnStrong(22) && fnStrong(10) &&
      !fnStrong(1) && !fnStrong(9) && !fnStrong(3) && !fnStrong(43) &&
      m0ok && fnHasMove(m0, [12, 22], [32, 42], 1) && fnHasMove(m0, [21, 22], [23, 24, 25, 26], 1);
    // t2 无吃子时的 paika 步：强点 (0,0) 三向；弱点 (0,1) 只横竖三向
    const b2: number[] = fnEmpty();
    b2[0] = FN_ME; b2[44] = FN_AI;
    const m2: FnMove[] = fnGenMoves(b2, FN_ME);
    let p2ok: boolean = m2.length === 3;
    let p2a: boolean = false; let p2b: boolean = false; let p2c: boolean = false;
    for (let i = 0; i < m2.length; i++) {
      if (m2[i].kind !== 0 || m2[i].caps.length !== 0 || m2[i].path[0] !== 0) { p2ok = false; }
      if (m2[i].path[1] === 1) { p2a = true; }
      if (m2[i].path[1] === 9) { p2b = true; }
      if (m2[i].path[1] === 10) { p2c = true; }
    }
    const b2w: number[] = fnEmpty();
    b2w[1] = FN_ME; b2w[44] = FN_AI;
    const m2w: FnMove[] = fnGenMoves(b2w, FN_ME);
    let p2wok: boolean = m2w.length === 3;
    let p2wa: boolean = false; let p2wb: boolean = false; let p2wc: boolean = false;
    for (let i = 0; i < m2w.length; i++) {
      if (m2w[i].kind !== 0 || m2w[i].path[0] !== 1) { p2wok = false; }
      if (m2w[i].path[1] === 0) { p2wa = true; }
      if (m2w[i].path[1] === 2) { p2wb = true; }
      if (m2w[i].path[1] === 10) { p2wc = true; }
    }
    const t2: boolean = p2ok && p2a && p2b && p2c && p2wok && p2wa && p2wb && p2wc;
    // t3 撞吃：ME@0；AI@2,3,4 → 唯一着法 0→1 撞吃 [2,3,4]
    const b3: number[] = fnEmpty();
    b3[0] = FN_ME; b3[2] = FN_AI; b3[3] = FN_AI; b3[4] = FN_AI;
    const m3: FnMove[] = fnGenMoves(b3, FN_ME);
    const t3: boolean = m3.length === 1 && fnHasMove(m3, [0, 1], [2, 3, 4], 1) && m3[0].path.length === 2;
    // t4 退吃：ME@2；AI@3,4 → 唯一着法 2→1 退吃 [3,4]
    const b4: number[] = fnEmpty();
    b4[2] = FN_ME; b4[3] = FN_AI; b4[4] = FN_AI;
    const m4: FnMove[] = fnGenMoves(b4, FN_ME);
    const t4: boolean = m4.length === 1 && fnHasMove(m4, [2, 1], [3, 4], 2);
    // t5 同一步撞吃/退吃二选一：ME@2；AI@0,3 → 2→1 撞吃 [0] 与 2→1 退吃 [3] 两种着法
    const b5: number[] = fnEmpty();
    b5[2] = FN_ME; b5[0] = FN_AI; b5[3] = FN_AI;
    const m5: FnMove[] = fnGenMoves(b5, FN_ME);
    const t5: boolean = m5.length === 2 && fnHasMove(m5, [2, 1], [0], 1) && fnHasMove(m5, [2, 1], [3], 2);
    // t6 连吃（两步，不同方向）：ME@0；AI@2,3,19,28 → 0→1 撞吃 [2,3]，可续 1→10 撞吃 [19,28]
    const b6: number[] = fnEmpty();
    b6[0] = FN_ME; b6[2] = FN_AI; b6[3] = FN_AI; b6[19] = FN_AI; b6[28] = FN_AI;
    const m6: FnMove[] = fnGenMoves(b6, FN_ME);
    const t6: boolean = m6.length === 2 && fnHasMove(m6, [0, 1], [2, 3], 1) && fnHasMove(m6, [0, 1, 10], [2, 3, 19, 28], 1);
    // t7 禁止连续两步同方向：ME@4；AI@5,1 → 4→3 退吃 [5] 后不能再向 W 2→ 撞吃 1
    const b7: number[] = fnEmpty();
    b7[4] = FN_ME; b7[5] = FN_AI; b7[1] = FN_AI;
    const m7: FnMove[] = fnGenMoves(b7, FN_ME);
    const t7: boolean = m7.length === 1 && fnHasMove(m7, [4, 3], [5], 2);
    // t8 四步连吃：ME@9；AI@18,27,2,19,12 → 9→0 退吃[18,27] → 0→1 撞吃[2] → 1→10 撞吃[19] → 10→11 撞吃[12]
    const b8: number[] = fnEmpty();
    b8[9] = FN_ME; b8[18] = FN_AI; b8[27] = FN_AI; b8[2] = FN_AI; b8[19] = FN_AI; b8[12] = FN_AI;
    const m8: FnMove[] = fnGenMoves(b8, FN_ME);
    let t8u: boolean = true;
    for (let i = 0; i < m8.length; i++) {
      const seenQ: number[] = [];
      for (let j = 0; j < m8[i].path.length; j++) { if (seenQ.indexOf(m8[i].path[j]) >= 0) { t8u = false; } seenQ.push(m8[i].path[j]); }
    }
    const t8: boolean = m8.length === 4 && t8u && fnHasMove(m8, [9, 0, 1, 10], [18, 27, 2, 19], 2) && fnHasMove(m8, [9, 0, 1, 10, 11], [18, 27, 2, 19, 12], 2);
    // t8b 禁止回到已到过的点：ME@10；AI@12,2,29 → 10→11 撞吃[12]，可续 11→20（撞吃[29] 或 退吃[2]）；从 20 退回 11 会退吃 29 但 11 已到过 → 不存在
    const b8b: number[] = fnEmpty();
    b8b[10] = FN_ME; b8b[12] = FN_AI; b8b[2] = FN_AI; b8b[29] = FN_AI;
    const m8b: FnMove[] = fnGenMoves(b8b, FN_ME);
    let t8bu: boolean = true;
    let t8bl: boolean = false;
    for (let i = 0; i < m8b.length; i++) {
      const seenQ: number[] = [];
      for (let j = 0; j < m8b[i].path.length; j++) { if (seenQ.indexOf(m8b[i].path[j]) >= 0) { t8bu = false; } seenQ.push(m8b[i].path[j]); }
      if (m8b[i].path.length === 4 && m8b[i].path[0] === 10 && m8b[i].path[1] === 11 && m8b[i].path[2] === 20) { t8bl = true; }
    }
    const t8b: boolean = m8b.length === 4 && t8bu && !t8bl && fnHasMove(m8b, [10, 11, 20], [12, 29], 1) && fnHasMove(m8b, [10, 11, 20], [12, 2], 1);
    // t9 AI 三档与提示冒烟（初始局面 + 人走 21→22 后的中盘）：全部合法、节点 >0
    const isLegal = (ms: FnMove[], m: FnMove): boolean => {
      for (let i = 0; i < ms.length; i++) { if (fnSame(ms[i], m)) { return true; } }
      return false;
    };
    const am9: FnMove[] = fnGenMoves(e0, FN_AI);
    const e9: FnPick = fnEasyPick(e0, FN_AI);
    const n9: FnPick = fnIterDeep(e0, FN_AI, 2, 800);
    const h9: FnPick = fnIterDeep(e0, FN_AI, 4, 500);
    const hi9: FnPick = fnHint(e0, FN_ME, 2);
    let mv21: FnMove = m0[0];
    for (let i = 0; i < m0.length; i++) { if (m0[i].path[0] === 21 && m0[i].path[1] === 22) { mv21 = m0[i]; } }
    const after1: number[] = fnApply(e0, FN_ME, mv21);
    const mb: FnMove[] = fnGenMoves(after1, FN_AI);
    const nb9: FnPick = fnIterDeep(after1, FN_AI, 2, 800);
    const mbLen: number = mb.length;
    const t9: boolean = isLegal(am9, e9.move) && isLegal(am9, n9.move) && isLegal(am9, h9.move) && isLegal(m0, hi9.move) && isLegal(mb, nb9.move) &&
      e9.nodes > 0 && n9.nodes > 0 && h9.nodes > 0 && n9.depth === 2 && h9.depth >= 1 && hi9.nodes > 0 && hi9.depth >= 1 && nb9.nodes > 0 && nb9.depth >= 1 && mbLen > 0;
    // t10 计分：胜 100 / 和 40 / 负 20，每提示 -5，下限 20
    const t10: boolean = this.scoreFor(1, 0) === 100 && this.scoreFor(0, 0) === 40 && this.scoreFor(-1, 0) === 20 && this.scoreFor(1, 2) === 90 && this.scoreFor(1, 20) === 20;
    // t11 评估与落点：子力+位置分对称；「最终落点正是早先被吃空的点」时落子仍保留（7→16→24→25 吃 25,34,43,32,40,26）
    const bX: number[] = fnEmpty();
    bX[7] = FN_ME; bX[25] = FN_AI; bX[34] = FN_AI; bX[43] = FN_AI; bX[32] = FN_AI; bX[40] = FN_AI; bX[26] = FN_AI;
    const mX: FnMove[] = fnGenMoves(bX, FN_ME);
    const probeX: FnMove = fnMove([7, 16, 24, 25], [25, 34, 43, 32, 40, 26], 1, 1);
    const afterX: number[] = fnApply(bX, FN_ME, probeX);
    const t11: boolean = fnHasMove(mX, [7, 16, 24, 25], [25, 34, 43, 32, 40, 26], 1) && afterX[25] === FN_ME && afterX[24] === 0 && afterX[16] === 0 &&
      fnCount(afterX, FN_ME) === 1 && fnCount(afterX, FN_AI) === 0 && fnEval(b3, FN_ME) === -202 && fnEval(b3, FN_AI) === 202 && fnPosKey(e0, FN_ME) !== fnPosKey(e0, FN_AI);
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t8b && t9 && t10 && t11;
    this.testing = false;
    console.info('FANORONATEST ' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t8b=' + String(t8b) + ' t9=' + String(t9) + ' t10=' + String(t10) + ' t11=' + String(t11) + ' ms=' + String(Date.now() - t0) + ' nodes=' + String(e9.nodes + n9.nodes + h9.nodes + hi9.nodes + nb9.nodes) + ' hintDepth=' + String(hi9.depth) + ' hardDepth=' + String(h9.depth));
    this.reset();
  }

  // ───────── 绘制 ─────────

  private px(c: number): number { return FN_X0 + c * FN_CELL; }
  private py(r: number): number { return FN_Y0 + r * FN_CELL; }

  private drawRing(ctx: CanvasRenderingContext2D, x: number, y: number, rad: number, color: string, lw: number): void {
    ctx.beginPath();
    ctx.arc(x, y, rad, 0, Math.PI * 2);
    ctx.lineWidth = lw;
    ctx.strokeStyle = color;
    ctx.stroke();
  }

  private panelPath(ctx: CanvasRenderingContext2D, x0: number, y0: number, w: number, h: number, rad: number): void {
    ctx.beginPath();
    ctx.moveTo(x0 + rad, y0);
    ctx.lineTo(x0 + w - rad, y0);
    ctx.arc(x0 + w - rad, y0 + rad, rad, -Math.PI / 2, 0);
    ctx.lineTo(x0 + w, y0 + h - rad);
    ctx.arc(x0 + w - rad, y0 + h - rad, rad, 0, Math.PI / 2);
    ctx.lineTo(x0 + rad, y0 + h);
    ctx.arc(x0 + rad, y0 + h - rad, rad, Math.PI / 2, Math.PI);
    ctx.lineTo(x0, y0 + rad);
    ctx.arc(x0 + rad, y0 + rad, rad, Math.PI, Math.PI * 1.5);
    ctx.closePath();
  }

  private drawBoard(): void {
    if (!this.ready) { return; }
    const ctx: CanvasRenderingContext2D = this.ctx;
    ctx.clearRect(0, 0, FN_W, FN_H);
    // 圆角棋盘底板（皮肤 altBg）
    this.panelPath(ctx, 0, 0, FN_W, FN_H, 16);
    ctx.fillStyle = this.skPanel();
    ctx.fill();
    // 网格：5 横 + 9 竖 + 10 条长斜线
    ctx.strokeStyle = this.lineColor();
    ctx.lineWidth = 1.1;
    for (let r = 0; r < FN_ROWS; r++) {
      ctx.beginPath();
      ctx.moveTo(this.px(0), this.py(r));
      ctx.lineTo(this.px(FN_COLS - 1), this.py(r));
      ctx.stroke();
    }
    for (let c = 0; c < FN_COLS; c++) {
      ctx.beginPath();
      ctx.moveTo(this.px(c), this.py(0));
      ctx.lineTo(this.px(c), this.py(FN_ROWS - 1));
      ctx.stroke();
    }
    for (let i = 0; i < FN_DIAG.length; i += 2) {
      const a: number = FN_DIAG[i];
      const b: number = FN_DIAG[i + 1];
      ctx.beginPath();
      ctx.moveTo(this.px(fnCol(a)), this.py(fnRow(a)));
      ctx.lineTo(this.px(fnCol(b)), this.py(fnRow(b)));
      ctx.stroke();
    }
    // 交叉点小圆点（弱点半透明、强点稍亮）
    for (let i = 0; i < FN_N; i++) {
      ctx.beginPath();
      ctx.arc(this.px(fnCol(i)), this.py(fnRow(i)), 2.1, 0, Math.PI * 2);
      ctx.fillStyle = this.dotColor();
      ctx.fill();
    }
    // 选中子时的可走点：有吃子时只标吃子落点（玫红圈）；无吃子时标空位（天蓝圈）；连吃时标续吃落点（玫红圈）
    if (!this.over && this.turn === FN_ME && this.selected >= 0 && !(this.chainPos >= 0) && this.choiceFrom < 0 && this.board[this.selected] === FN_ME) {
      const capExists: boolean = fnHasCapture(this.board, FN_ME);
      const nd: number = fnStrong(this.selected) ? 8 : 4;
      for (let k = 0; k < nd; k++) {
        const t: number = fnStep(this.selected, k);
        if (t < 0 || this.board[t] !== 0) { continue; }
        const app: number[] = fnAppCaps(this.board, FN_AI, t, k);
        const wdr: number[] = fnWdrCaps(this.board, FN_AI, this.selected, k);
        if (app.length > 0 || wdr.length > 0) { this.drawRing(ctx, this.px(fnCol(t)), this.py(fnRow(t)), 14.2, this.capColor(), 2.6); }
        else if (!capExists) { this.drawRing(ctx, this.px(fnCol(t)), this.py(fnRow(t)), 13.8, this.stepColor(), 2.3); }
      }
    }
    if (!this.over && this.turn === FN_ME && this.chainPos >= 0 && this.choiceFrom < 0) {
      const conts: FnCont[] = fnContinuations(this.board, FN_ME, this.chainPos, this.chainVisited, this.chainDir);
      for (let i = 0; i < conts.length; i++) {
        const t: number = conts[i].to;
        this.drawRing(ctx, this.px(fnCol(t)), this.py(fnRow(t)), 14.2, this.capColor(), 2.8);
      }
    }
    // 提示：起点青圈；被吃敌子红圈；所有落点绿圈（红圈先画，落点绿圈在上）
    if (this.hintFrom >= 0) { this.drawRing(ctx, this.px(fnCol(this.hintFrom)), this.py(fnRow(this.hintFrom)), 15.2, this.hintFromColor(), 3.2); }
    for (let i = 0; i < this.hintCaps.length; i++) {
      const id: number = this.hintCaps[i];
      this.drawRing(ctx, this.px(fnCol(id)), this.py(fnRow(id)), 15.0, this.capColor(), 3.0);
    }
    for (let i = 1; i < this.hintPath.length; i++) {
      const id: number = this.hintPath[i];
      this.drawRing(ctx, this.px(fnCol(id)), this.py(fnRow(id)), 14.4, this.selColor(), 3.0);
    }
    // 棋子：你=琥珀金环碟（象牙白心）；电脑=靛蓝环碟
    for (let i = 0; i < FN_N; i++) {
      const v: number = this.board[i];
      if (v === 0) { continue; }
      const x: number = this.px(fnCol(i));
      const y: number = this.py(fnRow(i));
      if (v === FN_ME) {
        ctx.beginPath(); ctx.arc(x, y, 12.4, 0, Math.PI * 2); ctx.fillStyle = this.youColor(); ctx.fill();
        ctx.beginPath(); ctx.arc(x, y, 7.4, 0, Math.PI * 2); ctx.fillStyle = this.youInner(); ctx.fill();
        ctx.beginPath(); ctx.arc(x, y, 2.8, 0, Math.PI * 2); ctx.fillStyle = this.youColor(); ctx.fill();
      } else {
        ctx.beginPath(); ctx.arc(x, y, 12.4, 0, Math.PI * 2); ctx.fillStyle = this.aiColor(); ctx.fill();
        ctx.beginPath(); ctx.arc(x, y, 7.4, 0, Math.PI * 2); ctx.fillStyle = this.aiInner(); ctx.fill();
        ctx.beginPath(); ctx.arc(x, y, 2.8, 0, Math.PI * 2); ctx.fillStyle = this.aiColor(); ctx.fill();
      }
    }
    // 选中圈（画在棋子上方）
    if (this.selected >= 0 && this.board[this.selected] === FN_ME) {
      this.drawRing(ctx, this.px(fnCol(this.selected)), this.py(fnRow(this.selected)), 15.4, this.selColor(), 3.2);
    }
  }

  // ───────── 界面 ─────────

  build() {
    Stack() {
      Scroll() {
        Column() {
          Column({ space: 8 }) {
            Row({ space: Space.xs }) {
              Image($r('app.media.gico_fanorona')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
              Text(TG('法诺罗纳')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
            }
            .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

            Text(TG('撞吃退吃，把对手的棋子全部吃光！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
              Text(TG2('你 {0} 子', this.myCount())).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
              Text(TG2('电脑 {0} 子', this.aiCount())).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
              Text(TG2('提示 {0}/{1}', this.hintsLeft, this.hintsMax)).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(1).padding({ top: 4, bottom: 4, left: 10, right: 10 }).margin({ left: 3, right: 3, top: 2, bottom: 2 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
            }
            .width('100%')

            Row({ space: Space.xs }) {
              Text(this.statusText()).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1).maxLines(1)
              Text('5 × 9').fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            }
            .width('100%')

            Canvas(this.ctx)
              .width(FN_W)
              .height(FN_H)
              .onReady(() => { this.ready = true; this.drawBoard(); })
              .onTouch((e: TouchEvent) => {
                if (e.type !== TouchType.Down || this.over || this.testing || this.turn !== FN_ME) { return; }
                const x: number = e.touches[0].x;
                const y: number = e.touches[0].y;
                const c: number = Math.round((x - FN_X0) / FN_CELL);
                const r: number = Math.round((y - FN_Y0) / FN_CELL);
                if (c < 0 || c > 8 || r < 0 || r > 4) { return; }
                const dx: number = x - this.px(c);
                const dy: number = y - this.py(r);
                if (dx * dx + dy * dy > 17 * 17) { return; }
                this.onPoint(r * FN_COLS + c);
              })

            Text(TG2(this.msgKey, this.msgN)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(4).width('100%')
            if (this.whyKey.length > 0) {
              Text(TG4(this.whyKey, this.whyA, this.whyB, this.whyC)).fontSize(FontSize.xs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(5).width('100%')
            }

            if (this.choiceFrom >= 0) {
              Row({ space: Space.sm }) {
                Button(TG2('撞吃 {0} 子', this.choiceApp.length)).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.skSurface()).borderRadius(19).border({ width: 1.6, color: this.capColor() }).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
                  .onClick(() => { this.pickChoice(1); })
                Button(TG2('退吃 {0} 子', this.choiceWdr.length)).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.skSurface()).borderRadius(19).border({ width: 1.6, color: this.hintFromColor() }).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
                  .onClick(() => { this.pickChoice(2); })
              }
              .width('100%')
            }

            Row({ space: Space.sm }) {
              Button(TG('提示')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.skSurface()).borderRadius(19).border({ width: 1, color: Skin.def().line }).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
                .enabled(this.hintUsable()).opacity(this.hintUsable() ? 1 : 0.45).onClick(() => { this.hint(); })
              Button(TG('停手')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.skSurface()).borderRadius(19).border({ width: 1, color: Skin.def().line }).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
                .enabled(this.stopUsable()).opacity(this.stopUsable() ? 1 : 0.45).onClick(() => { this.stopChain(); })
              Button(TG('重开')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.skSurface()).borderRadius(19).border({ width: 1, color: Skin.def().line }).height(38).padding({ left: 2, right: 2 }).layoutWeight(1)
                .onClick(() => { this.restartNow(); })
            }
            .width('100%')
          }
          .width('100%')
          .constraintSize({ maxWidth: 420 })
          .padding({ left: Space.md, right: Space.md, top: 4 })
          .alignItems(HorizontalAlign.Center)
        }
        .width('100%')
        .constraintSize({ minHeight: '100%' })
        .padding({ top: 2, bottom: 10 })
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%').height('100%')
  }
}
