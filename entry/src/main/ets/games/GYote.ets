/**
 * 约特棋 / Yoté（#435，BOARD 传统跳吃策略棋；西非传统双人棋，5 行 ×6 列）
 *
 * 规则来源：Wikipedia「Yoté」（https://en.wikipedia.org/wiki/Yot%C3%A9，2026-12-18 取摘要核对）：
 *   5×6 棋盘、开局空盘、双方各 12 颗棋子全在手中；轮流行动（白先）；每回合可：落一子到任意空格 / 己子走到上下左右相邻空格 /
 *   跳过上下左右相邻的一颗敌子落到正后方空格，吃掉它，并从对手盘面再移除一颗自选棋子（若还有）；吃光对手全部棋子者胜；双方都≤3 颗时和棋。
 * 本作声明口径（页脚/HowTo/报告一致）：
 *   ① 你执紫先手（对应白先），电脑执琥珀后手；棋盘 5 行 ×6 列（30 格）。
 *   ② 吃子非强制；仅单次跳跃（不能连跳），吃子后没有额外回合；不可跳过己子。
 *   ③ 奖励移除：跳吃后若对手盘面仍有其他棋子（不含刚被吃掉的），必须任选其中一颗移除；若已无其他盘面棋子则跳过此步。被移除的棋子永久离场，不回手牌。
 *   ④ 某方全部棋子（手牌 + 盘面）被清空 → 对方胜；双方存活棋子总数（手牌+盘面）都 ≤3 且未分胜负 → 立即和棋。
 *   ⑤ 同一局面（棋盘、双方手牌、行棋方完全一致）第三次出现 → 和棋（防循环）。
 *   ⑥ 轮到一方无合法行动（手中无子且盘面棋子均不能走/跳）→ 该方判负。
 *   ⑦ 胜 100 / 和 40 / 负 20；solved = 玩家胜；无投降。
 * AI：ytChooseMove(board, hands, side, diff, seed, info) 纯函数，只读公开棋盘与双方手牌数量，不接收任何隐藏信息（本作无隐藏）；
 *   简单(diff<=0, 提示3)：1 层贪心评估（30% 概率按种子随机选合法招）；普通(diff=1, 提示2)：2 层 α-β；困难(diff>=2, 提示1)：3 层 α-β + 吃子优先排序；
 *   评估 = 双方存活总数差×120 + 盘面棋子差×30 + 我方跳吃威胁数−对方×60 + 中心分差×2；评估采用整数、确定、同参同果；为启发式搜索非已解博弈。
 *   额外移除目标启发式 ytPickBonusExcluding：优先移除对对手威胁最大（可跳吃我方棋子数×30）且更靠中心的敌子；搜索中每个跳吃保留该启发式目标（根节点同样），玩家奖励阶段可自由点选任意敌子。
 * 提示：用 2 层 α-β 求当前最佳招（ytChooseMove diff=1），高亮 from(sky)/to(emerald)/bonus(rose)，文案按 place/step/jump(+bonus) 说明；并追加「为什么」理由行（ytHintFacts：跳吃直接移除子数、走完后对手是否有立即跳吃/最多被夺子数、我方形成跳吃威胁数、2 层搜索节点数），次数 3/2/1，用完复用既有文案；不自动代走。
 * 交互：轮到你（play）：点空格→手牌落子；点己子→选中（再点取消）；选中后点相邻空格→走一步；选中后点相邻敌子（正后方为空）→跳吃进入奖励移除（bonus）或直接完成；奖励阶段点任意对手盘面棋子完成移除。非法输入只提示不发呆。AI 回合 650ms 后行动。
 * 日志：YOTE_START diff hints p=12 a=12；YOTE_MOVE who=player|ai kind=place|step|jump from=.. to=.. over=.. bonus=.. removed=.. pHand=.. aHand=.. pBoard=.. aBoard=..；
 *   YOTE_JUMP_PENDING who=player from=.. to=.. over=.. aBoard=..；YOTE_AI diff=.. kind=.. from=.. to=.. bonus=.. ms=.. nodes=.. score=.. pHand=.. aHand=.. pBoard=.. aBoard=..；
 *   YOTE_HINT kind=place|step|jump from=.. to=.. bonus=.. hintsLeft=.. removed=.. oppMax=.. oppThreats=.. ourThreats=.. nodes=.. score=..；YOTE_TURN turn=player|ai|over moves=..；YOTE_END solved=.. score=.. outcome=.. diff=.. moves=.. pTotal=.. aTotal=.. reason=eliminated|three_left|repetition|nomove；YOTETEST self=PASS t1..t8 ms=..。
 * 自测（testing=true 时静默业务日志，只留 YOTETEST）：t1 常量/邻接/跳吃落点/中心分；t2 ytApply 落子/走步/跳吃+奖励/无奖励；t3 招法生成（空盘 30 落子、走步/跳吃、完整奖励候选、搜索裁剪、无子可动空表）；t4 吃子与奖励计数/威胁启发；t5 终局判定（清空胜、双方≤3 和、无合法行动负、进行中）；
 *   t6 AI 三档（确定、合法、战术双吃取胜/同层不选送；节点数 hard>=normal>=easy；无招返回 -1）；t7 提示（落子/双吃跳/次数耗尽/高亮同步/不代走 + 理由行与 ytHintFacts：双吃 removed=2/oppMax=0、警告夹具 oppMax=2）；t8 流程闭环（settle：跳吃清空→玩家胜+100；双方≤3→和+40；三次重复局面→和；无子可动→负）。
 * 局域网联机（LAN 54→55，§1104）：LanLobby 白名单 yote；房主=紫(色1)先手、加入方=琥珀(色2)后手；
 *   协议 m<kind>,<from>,<to>,<bonus>（kind 0 落子/1 走步/2 跳吃；bonus=-1 无额外移除；落子/跳吃+奖励移除在本地动作完成后才发完整动作）；
 *   双方用同一 ytApply 确定性演化；LanMatch.setHandler/record；applyRemote 实时校验行动方颜色 + ytFullMoves 合法性，拒绝记 YOTE_LAN_REJECT；观战 applySync 只校验合法性不校验颜色；
 *   暂停/投票重开/表情喊话/观战/复盘由 LanMatch+GameHost 复用；提示按本地执色计算；联机结束/文案按本地视角计分（对手落子/跳吃/赢了等新键）；
 *   日志 YOTE_LAN_LOCAL/REMOTE/REJECT、YOTE_TURN turn=host|guest lan=1、YOTE_END ... winner=local|opponent|draw lan=1；YOTELANTEST 双角色+拒绝己色/非法占位/非法奖励+跳吃奖励协议自测。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const YT_ROWS: number = 5;
const YT_COLS: number = 6;
const YT_N: number = 30;
const YT_START: number = 12;
const YT_ROW_LIST: number[] = [0, 1, 2, 3, 4];
const YT_COL_LIST: number[] = [0, 1, 2, 3, 4, 5];

function ytEmptyBoard(): number[] {
  const b: number[] = [];
  for (let i = 0; i < YT_N; i++) { b.push(0); }
  return b;
}

function ytFullBoard(v: number): number[] {
  const b: number[] = [];
  for (let i = 0; i < YT_N; i++) { b.push(v); }
  return b;
}

/** 上下左右相邻格（固定顺序：上、左、右、下） */
function ytNeighbors(cell: number): number[] {
  const out: number[] = [];
  const r: number = Math.floor(cell / YT_COLS);
  const c: number = cell % YT_COLS;
  if (r > 0) { out.push(cell - YT_COLS); }
  if (c > 0) { out.push(cell - 1); }
  if (c < YT_COLS - 1) { out.push(cell + 1); }
  if (r < YT_ROWS - 1) { out.push(cell + YT_COLS); }
  return out;
}

function ytAdjacent(a: number, b: number): boolean {
  const dr: number = Math.abs(Math.floor(a / YT_COLS) - Math.floor(b / YT_COLS));
  const dc: number = Math.abs((a % YT_COLS) - (b % YT_COLS));
  return dr + dc === 1;
}

/** from 跳过相邻的 over 后落点；over 非相邻或落点出界返回 -1 */
function ytJumpLanding(from: number, over: number): number {
  const r1: number = Math.floor(from / YT_COLS);
  const c1: number = from % YT_COLS;
  const r2: number = Math.floor(over / YT_COLS);
  const c2: number = over % YT_COLS;
  const dr: number = r2 - r1;
  const dc: number = c2 - c1;
  if (Math.abs(dr) + Math.abs(dc) !== 1) { return -1; }
  const r3: number = r2 + dr;
  const c3: number = c2 + dc;
  if (r3 < 0 || r3 >= YT_ROWS || c3 < 0 || c3 >= YT_COLS) { return -1; }
  return r3 * YT_COLS + c3;
}

/** from 到空格 to 若是直线两格跳，返回中间被跳格索引；否则 -1 */
function ytJumpOver(from: number, to: number): number {
  const r1: number = Math.floor(from / YT_COLS);
  const c1: number = from % YT_COLS;
  const r2: number = Math.floor(to / YT_COLS);
  const c2: number = to % YT_COLS;
  const dr: number = r2 - r1;
  const dc: number = c2 - c1;
  if (Math.abs(dr) + Math.abs(dc) !== 2) { return -1; }
  if (dr !== 0 && dc !== 0) { return -1; }
  return r1 * YT_COLS + c1 + (dr / 2) * YT_COLS + dc / 2;
}

/** 中心分（中央两格最高 12，边角最低） */
function ytCentral(cell: number): number {
  const r: number = Math.floor(cell / YT_COLS);
  const c: number = cell % YT_COLS;
  return 12 - 2 * Math.abs(r - 2) - Math.abs(2 * c - 5);
}

function ytCount(board: number[], color: number): number {
  let n: number = 0;
  for (let i = 0; i < board.length; i++) { if (board[i] === color) { n += 1; } }
  return n;
}

function ytTotal(board: number[], hand: number, color: number): number {
  return hand + ytCount(board, color);
}

/** 纯函数应用一步：[kind,from,to,bonus]；side 0=玩家(色1) 1=电脑(色2)；返回 [新棋盘, 新手牌] */
function ytApply(board: number[], hands: number[], side: number, mv: number[]): number[][] {
  const nb: number[] = board.slice();
  const nh: number[] = hands.slice();
  const color: number = side + 1;
  const kind: number = mv[0];
  const from: number = mv[1];
  const to: number = mv[2];
  const bonus: number = mv[3];
  if (kind === 0) {
    nb[to] = color;
    nh[side] = Math.max(0, nh[side] - 1);
  } else if (kind === 1) {
    nb[from] = 0;
    nb[to] = color;
  } else if (kind === 2) {
    const over: number = (from + to) / 2;
    nb[from] = 0;
    nb[to] = color;
    if (over >= 0 && over < YT_N && nb[over] === 3 - color) { nb[over] = 0; }
    if (bonus >= 0 && bonus < YT_N && bonus !== over && nb[bonus] === 3 - color) { nb[bonus] = 0; }
  }
  return [nb, nh];
}

/** 选额外移除目标（可排除刚被跳过的格子）：优先移除对手盘面中能跳吃我方棋子最多的棋子，其次中心；无则 -1 */
function ytPickBonusExcluding(board: number[], oppColor: number, exclude: number): number {
  const myColor: number = 3 - oppColor;
  let best: number = -1; let bestScore: number = -99999;
  for (let i = 0; i < YT_N; i++) {
    if (board[i] !== oppColor || i === exclude) { continue; }
    let threat: number = 0;
    const nbs: number[] = ytNeighbors(i);
    for (let k = 0; k < nbs.length; k++) {
      const nb: number = nbs[k];
      if (board[nb] === myColor) {
        const land: number = ytJumpLanding(i, nb);
        if (land >= 0 && board[land] === 0) { threat += 1; }
      }
    }
    const sc: number = threat * 30 + ytCentral(i);
    if (sc > bestScore) { bestScore = sc; best = i; }
  }
  return best;
}

/** 完整合法招法（每个跳吃展开全部奖励移除候选；用于自测/校验/测试 AI 走法合法性） */
function ytFullMoves(board: number[], hands: number[], side: number): number[][] {
  const out: number[][] = [];
  const me: number = side + 1; const opp: number = 3 - me;
  if (hands[side] > 0) {
    for (let i = 0; i < YT_N; i++) { if (board[i] === 0) { out.push([0, -1, i, -1]); } }
  }
  for (let from = 0; from < YT_N; from++) {
    if (board[from] !== me) { continue; }
    const nbs: number[] = ytNeighbors(from);
    for (let k = 0; k < nbs.length; k++) {
      const nb: number = nbs[k];
      if (board[nb] === 0) { out.push([1, from, nb, -1]); }
    }
  }
  for (let from = 0; from < YT_N; from++) {
    if (board[from] !== me) { continue; }
    const nbs: number[] = ytNeighbors(from);
    for (let k = 0; k < nbs.length; k++) {
      const over: number = nbs[k];
      if (board[over] !== opp) { continue; }
      const land: number = ytJumpLanding(from, over);
      if (land < 0 || board[land] !== 0) { continue; }
      const bonuses: number[] = [];
      for (let j = 0; j < YT_N; j++) { if (board[j] === opp && j !== over) { bonuses.push(j); } }
      if (bonuses.length === 0) { out.push([2, from, land, -1]); }
      else { for (let j = 0; j < bonuses.length; j++) { out.push([2, from, land, bonuses[j]]); } }
    }
  }
  return out;
}

/** 搜索/启发式招法：跳吃在前（吃子优先排序），每个跳吃带启发式额外移除目标（无其他敌子则 -1）；之后走步、落子 */
function ytSearchMoves(board: number[], hands: number[], side: number): number[][] {
  const out: number[][] = [];
  const me: number = side + 1; const opp: number = 3 - me;
  for (let from = 0; from < YT_N; from++) {
    if (board[from] !== me) { continue; }
    const nbs: number[] = ytNeighbors(from);
    for (let k = 0; k < nbs.length; k++) {
      const over: number = nbs[k];
      if (board[over] !== opp) { continue; }
      const land: number = ytJumpLanding(from, over);
      if (land < 0 || board[land] !== 0) { continue; }
      const bonus: number = ytPickBonusExcluding(board, opp, over);
      out.push([2, from, land, bonus]);
    }
  }
  for (let from = 0; from < YT_N; from++) {
    if (board[from] !== me) { continue; }
    const nbs: number[] = ytNeighbors(from);
    for (let k = 0; k < nbs.length; k++) {
      const nb: number = nbs[k];
      if (board[nb] === 0) { out.push([1, from, nb, -1]); }
    }
  }
  if (hands[side] > 0) {
    for (let i = 0; i < YT_N; i++) { if (board[i] === 0) { out.push([0, -1, i, -1]); } }
  }
  return out;
}

/** 终局判定（玩家视角）：1 玩家胜；-1 电脑胜；0 和棋；2 进行中。以行棋方 toMove(0/1) 判断无子可动。 */
function ytBasicOutcome(board: number[], hands: number[], toMove: number): number {
  const pt: number = hands[0] + ytCount(board, 1);
  const at: number = hands[1] + ytCount(board, 2);
  if (at === 0) { return 1; }
  if (pt === 0) { return -1; }
  if (pt <= 3 && at <= 3) { return 0; }
  if (ytSearchMoves(board, hands, toMove).length === 0) { return toMove === 0 ? -1 : 1; }
  return 2;
}

/** 静态评估（side 视角，整数）：总数差×120 + 盘面差×30 + 跳吃威胁数差×60 + 中心分差×2 */
function ytEvaluate(board: number[], hands: number[], side: number): number {
  const me: number = side + 1; const opp: number = 3 - me;
  let myB: number = 0; let opB: number = 0; let myJ: number = 0; let opJ: number = 0; let myC: number = 0; let opC: number = 0;
  for (let i = 0; i < YT_N; i++) {
    const v: number = board[i];
    if (v !== me && v !== opp) { continue; }
    let threat: number = 0;
    const nbs: number[] = ytNeighbors(i);
    for (let k = 0; k < nbs.length; k++) {
      const nb: number = nbs[k];
      if (board[nb] === 3 - v) {
        const land: number = ytJumpLanding(i, nb);
        if (land >= 0 && board[land] === 0) { threat += 1; }
      }
    }
    if (v === me) { myB += 1; myJ += threat; myC += ytCentral(i); } else { opB += 1; opJ += threat; opC += ytCentral(i); }
  }
  const myTotal: number = hands[side] + myB;
  const opTotal: number = hands[1 - side] + opB;
  if (opTotal === 0) { return 100000; }
  if (myTotal === 0) { return -100000; }
  if (myTotal <= 3 && opTotal <= 3) { return 0; }
  return (myTotal - opTotal) * 120 + (myB - opB) * 30 + (myJ - opJ) * 60 + (myC - opC) * 2;
}

/** negamax + α-β（counter[0] 节点数；到达终局先判胜负/和，再 depth） */
function ytNegamax(board: number[], hands: number[], side: number, depth: number, alphaIn: number, betaIn: number, counter: number[]): number {
  counter[0] += 1;
  const myTotal: number = hands[side] + ytCount(board, side + 1);
  const opTotal: number = hands[1 - side] + ytCount(board, 3 - (side + 1));
  if (opTotal === 0) { return 90000 + depth * 100; }
  if (myTotal === 0) { return -90000 - depth * 100; }
  if (myTotal <= 3 && opTotal <= 3) { return 0; }
  if (depth <= 0) { return ytEvaluate(board, hands, side); }
  const moves: number[][] = ytSearchMoves(board, hands, side);
  if (moves.length === 0) { return -80000 - depth * 100; }
  let alpha: number = alphaIn; const beta: number = betaIn;
  let best: number = -999998;
  for (let i = 0; i < moves.length; i++) {
    const st: number[][] = ytApply(board, hands, side, moves[i]);
    const sc: number = -ytNegamax(st[0], st[1], 1 - side, depth - 1, -beta, -alpha, counter);
    if (sc > best) { best = sc; }
    if (best > alpha) { alpha = best; }
    if (alpha >= beta) { break; }
  }
  return best;
}

/**
 * 电脑/提示选步（纯函数，确定性）：返回 [kind,from,to,bonus]；无合法招返回 [-1,-1,-1,-1]。
 * diff<=0：1 层贪心 + 30% 种子随机；diff===1：2 层 α-β；diff>=2：3 层 α-β。info[0]=节点数，info[1]=根分值。
 */
function ytChooseMove(board: number[], hands: number[], side: number, diff: number, seed: number, info: number[]): number[] {
  const moves: number[][] = ytSearchMoves(board, hands, side);
  if (moves.length === 0) { info[0] = 0; info[1] = -999999; return [-1, -1, -1, -1]; }
  if (diff <= 0 && (Math.abs(seed) % 100) < 30) {
    const k: number = Math.abs(Math.floor(seed / 7)) % moves.length;
    info[0] = 1; info[1] = 0;
    return moves[k].slice();
  }
  const depth: number = diff <= 0 ? 1 : (diff === 1 ? 2 : 3);
  const counter: number[] = [0];
  let best: number[] = moves[0].slice();
  let bestScore: number = -999998;
  for (let i = 0; i < moves.length; i++) {
    const st: number[][] = ytApply(board, hands, side, moves[i]);
    const sc: number = -ytNegamax(st[0], st[1], 1 - side, depth - 1, -999998, -bestScore, counter);
    if (sc > bestScore) { bestScore = sc; best = moves[i].slice(); }
  }
  info[0] = counter[0]; info[1] = bestScore;
  return best;
}

/**
 * 提示「为什么」事实（纯函数，只用公开局面）：对当前 side 走 mv 后计算
 *  [removed, oppMax, oppThreats, ourThreats]
 *  removed：本步立即移除的对手棋子数（跳吃 1 + 有奖励目标再 1；落子/走步 0）
 *  oppMax：走完后对手在其回合立即跳吃时最多可夺走的我方棋子数（无跳吃 0）
 *  oppThreats：走完后对手可选的立即跳吃招数（按 from→to 计）
 *  ourThreats：走完后若轮到我方，能形成的不同跳吃落点机会数（from→to 去重）
 */
function ytHintFacts(board: number[], hands: number[], side: number, mv: number[]): number[] {
  const removed: number = mv[0] === 2 ? (1 + (mv[3] >= 0 ? 1 : 0)) : 0;
  const st: number[][] = ytApply(board, hands, side, mv);
  const opp: number = 1 - side;
  const om: number[][] = ytSearchMoves(st[0], st[1], opp);
  let oppMoves: number = 0; let oppMax: number = 0;
  for (let i = 0; i < om.length; i++) {
    if (om[i][0] === 2) {
      oppMoves += 1;
      const rem: number = 1 + (om[i][3] >= 0 ? 1 : 0);
      if (rem > oppMax) { oppMax = rem; }
    }
  }
  const mine: number[][] = ytSearchMoves(st[0], st[1], side);
  const keys: string[] = [];
  for (let i = 0; i < mine.length; i++) {
    if (mine[i][0] === 2) {
      const k: string = String(mine[i][1]) + '>' + String(mine[i][2]);
      if (keys.indexOf(k) < 0) { keys.push(k); }
    }
  }
  return [removed, oppMax, oppMoves, keys.length];
}

function ytPosKey(board: number[], hands: number[], side: number): string {
  return board.join('') + '|' + String(hands[0]) + ',' + String(hands[1]) + '|' + String(side);
}

@Component
export struct GYote {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = ytEmptyBoard();
  @State private pHand: number = YT_START;
  @State private aHand: number = YT_START;
  @State private turn: number = 0;
  @State private phase: string = 'play';
  @State private selected: number = -1;
  @State private pFrom: number = -1;
  @State private pTo: number = -1;
  @State private pOver: number = -1;
  @State private msg: string = '';
  @State private hintsLeft: number = 2;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;
  @State private hintsMax: number = 2;
  @State private hintFrom: number = -1;
  @State private hintTo: number = -1;
  @State private hintBonus: number = -1;
  @State private hintWhy: string = '';
  @State private movesPlayed: number = 0;
  @State private lanUiTick: number = 0;

  private diff: number = 1;
  private aiSeq: number = 0;
  private startedAt: number = 0;
  private rngSeed: number = 1;
  private testing: boolean = false;
  private lanTesting: boolean = false;
  private outcome: number = 0;
  private posSeen: string[] = [];

  aboutToAppear(): void {
    console.info('LANGBG game=yote lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('yote');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('yote');
    console.info('RULESINTRO game=yote plays=' + String(ProgressStore.playsOf('yote')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    if (!LanMatch.isActive()) { setTimeout(() => { this.runSelfTest(); }, 80); }
  }

  onRestart(): void { this.reset(); }

  aboutToDisappear(): void { this.aiSeq += 1; }

  // ───────── 基础 ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private scoreFor(outcome: number): number { return outcome > 0 ? 100 : (outcome === 0 ? 40 : 20); }

  /** 本地视角：离线/房主=0（紫/色1），加入方=1（琥珀/色2） */
  private myIndex(): number {
    if (!LanMatch.isActive()) { return 0; }
    return LanMatch.mySide() === Side.GUEST ? 1 : 0;
  }

  private myColor(): number { return this.myIndex() + 1; }

  /** 当前是否允许本地玩家操作（离线仅玩家回合；联机需本地回合且未暂停；观战/测试均不可） */
  private canInteract(): boolean {
    if (this.phase === 'over' || this.testing) { return false; }
    if (LanMatch.isActive()) { return LanMatch.myTurn() && !LanMatch.isPaused(); }
    return this.turn === 0;
  }

  private pillLocalHand(): number { return this.myIndex() === 0 ? this.pHand : this.aHand; }

  private pillLocalBoard(): number { return ytCount(this.board, this.myColor()); }

  private pillOppHand(): number { return this.myIndex() === 0 ? this.aHand : this.pHand; }

  private pillOppBoard(): number { return ytCount(this.board, 3 - this.myColor()); }

  /** 皮肤取色：页面墨色/次墨色/卡片面/棋盘衬底；经典浅色保留紫副标题，其他皮肤用次墨色 */
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private skPanel(): string { return Skin.altBg(this.theme.surfaceAlt); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  private skAccent(): string { return Skin.def().id === Skin.CLASSIC ? Palette.violet : this.skSoft(); }
  /** 双方棋子色：紫方/琥珀方；浅底用深色（#6B46C1/#B26205），深底用亮色（#B49CFF/#FFC866） */
  private pieceColor(color: number): string {
    const dark: boolean = this.cardsDark();
    if (color === 1) { return dark ? '#B49CFF' : '#6B46C1'; }
    return dark ? '#FFC866' : Palette.amber;
  }
  /** 棋盘四类高亮描边：浅底用原 Palette 深色系，深底用亮色系，均对卡片面 ≥4.3 */
  private hiSky(): string { return this.cardsDark() ? '#7DD3FC' : Palette.sky; }
  private hiEmerald(): string { return this.cardsDark() ? '#4FD1C5' : Palette.emerald; }
  private hiRose(): string { return this.cardsDark() ? '#FB9AB5' : Palette.rose; }
  private hiAmber(): string { return this.cardsDark() ? '#FFC866' : Palette.amber; }

  private pillLocalColor(): string { return this.pieceColor(this.myColor()); }

  private pillOppColor(): string { return this.pieceColor(3 - this.myColor()); }

  private pillOppText(): string {
    if (LanMatch.isActive()) { return TG2('对手：手 {0} · 盘 {1}', this.pillOppHand(), this.pillOppBoard()); }
    return TG2('电脑：手 {0} · 盘 {1}', this.pillOppHand(), this.pillOppBoard());
  }

  private statusText(): string {
    if (this.lanUiTick < 0) { return TG('本局结束'); }
    if (this.phase === 'over') { return TG('本局结束'); }
    if (this.phase === 'bonus') { return TG('选择移除的目标'); }
    if (LanMatch.isActive()) { return LanMatch.myTurn() ? TG('你的回合') : TG('对手回合'); }
    return this.turn === 0 ? TG('你的回合') : TG('电脑思考中…');
  }

  private nextSeed(): number {
    this.rngSeed = (this.rngSeed * 16807) % 2147483647;
    return this.rngSeed;
  }

  private reset(): void {
    this.aiSeq += 1;
    this.diff = GameDiff.of('yote');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.board = ytEmptyBoard();
    this.pHand = YT_START;
    this.aHand = YT_START;
    this.turn = 0;
    this.phase = 'play';
    this.selected = -1;
    this.pFrom = -1; this.pTo = -1; this.pOver = -1;
    this.hintFrom = -1; this.hintTo = -1; this.hintBonus = -1;
    this.hintWhy = '';
    this.movesPlayed = 0;
    this.outcome = 0;
    this.rngSeed = (Date.now() % 2147483646) + 1;
    this.startedAt = Date.now();
    this.posSeen = [ytPosKey(this.board, [this.pHand, this.aHand], 0)];
    this.msg = TG('落子、跳吃、再夺一子——先清空对手者胜！');
    if (!this.testing && !this.lanTesting) {
      console.info('YOTE_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' p=' + String(this.pHand) + ' a=' + String(this.aHand) + (LanMatch.isActive() ? ' lan=1' : ''));
    }
  }

  private logMove(who: string, kind: string, from: number, to: number, over: number, bonus: number, removed: number): void {
    if (this.testing || this.lanTesting) { return; }
    console.info('YOTE_MOVE who=' + who + ' kind=' + kind + ' from=' + String(from) + ' to=' + String(to) + ' over=' + String(over) + ' bonus=' + String(bonus) + ' removed=' + String(removed)
      + ' pHand=' + String(this.pHand) + ' aHand=' + String(this.aHand) + ' pBoard=' + String(ytCount(this.board, 1)) + ' aBoard=' + String(ytCount(this.board, 2)));
  }

  /** 一步完整落定后的统一收尾：计步、终局/和棋/重复检查、换手、触发 AI 或记录回合 */
  private settle(mover: number, baseMsg: string): void {
    this.movesPlayed += 1;
    const next: number = 1 - mover;
    this.selected = -1;
    this.pFrom = -1; this.pTo = -1; this.pOver = -1;
    this.hintFrom = -1; this.hintTo = -1; this.hintBonus = -1;
    const pt: number = this.pHand + ytCount(this.board, 1);
    const at: number = this.aHand + ytCount(this.board, 2);
    const out: number = ytBasicOutcome(this.board, [this.pHand, this.aHand], next);
    if (out !== 2) {
      this.turn = next;
      this.phase = 'over';
      let reason: string = 'nomove';
      let suffix: string = '';
      const lanOn0: boolean = LanMatch.isActive();
      const localWin: boolean = lanOn0 ? (this.myIndex() === 0 ? out > 0 : out < 0) : (out > 0);
      const winMsg: string = TG('你赢了！🎉');
      const loseMsg: string = lanOn0 ? TG('对手赢了，再来一局试试？') : TG('电脑赢了，再来一局试试？');
      if (at === 0 || pt === 0) {
        reason = 'eliminated'; this.outcome = out;
        suffix = localWin ? winMsg : loseMsg;
      } else if (pt <= 3 && at <= 3) {
        reason = 'three_left'; this.outcome = 0; suffix = TG('双方都只剩 3 颗以内，和棋。');
      } else {
        reason = 'nomove'; this.outcome = out; suffix = TG('无子可动，轮到的一方判负。') + ' ' + (localWin ? winMsg : loseMsg);
      }
      this.msg = baseMsg + ' ' + suffix;
      this.finish(out, reason);
      return;
    }
    this.turn = next;
    this.phase = 'play';
    const key: string = ytPosKey(this.board, [this.pHand, this.aHand], next);
    this.posSeen.push(key);
    let cnt: number = 0;
    for (let i = 0; i < this.posSeen.length; i++) { if (this.posSeen[i] === key) { cnt += 1; } }
    if (cnt >= 3) {
      this.phase = 'over'; this.outcome = 0;
      this.msg = baseMsg + ' ' + TG('三次重复局面，和棋。');
      this.finish(0, 'repetition');
      return;
    }
    this.msg = baseMsg;
    const lanOn1: boolean = LanMatch.isActive();
    if (!this.testing && !this.lanTesting) {
      const turnName: string = lanOn1 ? (next === 0 ? 'host' : 'guest') : (next === 0 ? 'player' : 'ai');
      console.info('YOTE_TURN turn=' + turnName + ' moves=' + String(this.movesPlayed) + ' pHand=' + String(this.pHand) + ' aHand=' + String(this.aHand) + ' pBoard=' + String(ytCount(this.board, 1)) + ' aBoard=' + String(ytCount(this.board, 2)) + (lanOn1 ? ' lan=1' : ''));
    }
    if (next === 1 && !this.testing && !lanOn1) { this.scheduleAi(650); }
  }

  private finish(outcome: number, reason: string): void {
    this.aiSeq += 1;
    this.phase = 'over';
    this.hintWhy = '';
    const lanOn: boolean = LanMatch.isActive();
    const localOutcome: number = (lanOn && this.myIndex() === 1) ? -outcome : outcome;
    this.outcome = localOutcome;
    const score: number = this.scoreFor(localOutcome);
    const solved: boolean = localOutcome > 0;
    const winner: string = localOutcome > 0 ? (lanOn ? 'local' : 'player') : (localOutcome === 0 ? 'draw' : (lanOn ? 'opponent' : 'ai'));
    if (!this.testing) {
      console.info('YOTE_END solved=' + String(solved) + ' score=' + String(score) + ' outcome=' + String(localOutcome) + ' diff=' + String(this.diff) + ' moves=' + String(this.movesPlayed) + ' pTotal=' + String(ytTotal(this.board, this.pHand, 1)) + ' aTotal=' + String(ytTotal(this.board, this.aHand, 2)) + ' winner=' + winner + ' reason=' + reason + (lanOn ? ' lan=1' : ''));
      LanRace.noteDone();
      const r: GameResult = { gameId: 'yote', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
      this.onFinish(r);
    }
  }

  private scheduleAi(delay: number): void {
    const tk: number = this.aiSeq + 1;
    this.aiSeq = tk;
    setTimeout(() => {
      if (tk === this.aiSeq && !this.testing && this.phase === 'play' && this.turn === 1) { this.aiAct(); }
    }, delay);
  }

  // ───────── 电脑回合 ─────────

  private aiAct(): void {
    if (this.phase !== 'play' || this.turn !== 1 || this.testing || LanMatch.isActive()) { return; }
    const t0: number = Date.now();
    const info: number[] = [0, 0];
    const hands: number[] = [this.pHand, this.aHand];
    const seed: number = this.nextSeed();
    const mv: number[] = ytChooseMove(this.board, hands, 1, this.diff, seed, info);
    const ms: number = Date.now() - t0;
    if (mv[0] < 0) {
      this.turn = 1; this.phase = 'over'; this.outcome = 1;
      this.msg = TG('无子可动，轮到的一方判负。') + ' ' + TG('你赢了！🎉');
      this.finish(1, 'nomove');
      return;
    }
    const kind: string = mv[0] === 0 ? 'place' : (mv[0] === 1 ? 'step' : 'jump');
    const over: number = mv[0] === 2 ? Math.floor((mv[1] + mv[2]) / 2) : -1;
    const st: number[][] = ytApply(this.board, hands, 1, mv);
    this.board = st[0]; this.pHand = st[1][0]; this.aHand = st[1][1];
    const removed: number = mv[0] === 2 ? (mv[3] >= 0 ? 2 : 1) : 0;
    if (!this.testing) {
      console.info('YOTE_AI diff=' + String(this.diff) + ' kind=' + kind + ' from=' + String(mv[1]) + ' to=' + String(mv[2]) + ' bonus=' + String(mv[3]) + ' ms=' + String(ms) + ' nodes=' + String(info[0]) + ' score=' + String(info[1])
        + ' pHand=' + String(this.pHand) + ' aHand=' + String(this.aHand) + ' pBoard=' + String(ytCount(this.board, 1)) + ' aBoard=' + String(ytCount(this.board, 2)));
    }
    let base: string = '';
    if (kind === 'place') { base = TG('电脑落下一枚棋子。'); }
    else if (kind === 'step') { base = TG('电脑移动了一枚棋子。'); }
    else { base = removed >= 2 ? TG('电脑跳吃，并额外移除你的一颗棋子。') : TG('电脑跳吃，移除了你的一颗棋子。'); }
    this.logMove('ai', kind, mv[1], mv[2], over, mv[3], removed);
    this.settle(1, base);
  }

  // ───────── 玩家交互 ─────────

  private recordLocal(kind: number, from: number, to: number, bonus: number): void {
    if (!LanMatch.isActive()) { return; }
    if (!this.lanTesting && (!LanMatch.myTurn() || LanMatch.isPaused())) { return; }
    const payload: string = 'm' + String(kind) + ',' + String(from) + ',' + String(to) + ',' + String(bonus);
    LanMatch.record(payload);
    if (!this.lanTesting) {
      console.info('YOTE_LAN_LOCAL kind=' + String(kind) + ' from=' + String(from) + ' to=' + String(to) + ' bonus=' + String(bonus) + ' moves=' + String(this.movesPlayed + 1));
    }
  }

  /** 远端动作：协议 m<kind>,<from>,<to>,<bonus>；LanMatch.receive 已翻 LanMatch.turn；实时接收校验行动方颜色与 ytFullMoves 合法性；观战回放只校验合法性 */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.testing || this.phase !== 'play' || d.length < 4 || d.charAt(0) !== 'm') { return; }
    const seg: string[] = d.substring(1).split(',');
    if (seg.length !== 4) { return; }
    const kind: number = Number.parseInt(seg[0], 10);
    const from: number = Number.parseInt(seg[1], 10);
    const to: number = Number.parseInt(seg[2], 10);
    const bonus: number = Number.parseInt(seg[3], 10);
    if (isNaN(kind) || isNaN(from) || isNaN(to) || isNaN(bonus)) { return; }
    const mover: number = this.turn;
    const myIdx: number = this.myIndex();
    const liveReceive: boolean = LanMatch.myTurn();
    const moverName: string = mover === 0 ? 'host' : 'guest';
    if (liveReceive && mover === myIdx) {
      if (!this.lanTesting) { console.info('YOTE_LAN_REJECT reason=color mover=' + moverName + ' kind=' + String(kind)); }
      return;
    }
    const mv: number[] = [kind, from, to, bonus];
    const hands: number[] = [this.pHand, this.aHand];
    const full: number[][] = ytFullMoves(this.board, hands, mover);
    let legal: boolean = false;
    for (let i = 0; i < full.length; i++) {
      if (full[i][0] === kind && full[i][1] === from && full[i][2] === to && full[i][3] === bonus) { legal = true; break; }
    }
    if (!legal) {
      if (!this.lanTesting) {
        console.info('YOTE_LAN_REJECT reason=illegal mover=' + moverName + ' kind=' + String(kind) + ' from=' + String(from) + ' to=' + String(to) + ' bonus=' + String(bonus));
      }
      return;
    }
    const st: number[][] = ytApply(this.board, hands, mover, mv);
    this.board = st[0]; this.pHand = st[1][0]; this.aHand = st[1][1];
    this.selected = -1; this.hintFrom = -1; this.hintTo = -1; this.hintBonus = -1;
    this.hintWhy = '';
    const overIdx: number = kind === 2 ? Math.floor((from + to) / 2) : -1;
    const removed: number = kind === 2 ? (bonus >= 0 ? 2 : 1) : 0;
    const kindName: string = kind === 0 ? 'place' : (kind === 1 ? 'step' : 'jump');
    if (!this.lanTesting) {
      console.info('YOTE_LAN_REMOTE kind=' + kindName + ' from=' + String(from) + ' to=' + String(to) + ' bonus=' + String(bonus) + ' mover=' + moverName + ' moves=' + String(this.movesPlayed + 1));
    }
    this.logMove('remote', kindName, from, to, overIdx, bonus, removed);
    let base: string = '';
    if (kind === 0) { base = TG('对手落下一枚棋子。'); }
    else if (kind === 1) { base = TG('对手移动了一枚棋子。'); }
    else { base = removed >= 2 ? TG('对手跳吃，并额外移除你的一颗棋子。') : TG('对手跳吃，移除了你的一颗棋子。'); }
    this.settle(mover, base);
    setTimeout(() => { this.lanUiTick += 1; }, 0);
  }

  private doPlayerJump(from: number, land: number, over: number): void {
    const me: number = this.myColor();
    const opp: number = 3 - me;
    const mover: number = this.turn;
    const nb: number[] = this.board.slice();
    nb[from] = 0; nb[land] = me; nb[over] = 0;
    this.board = nb;
    this.selected = -1;
    Haptics.tap();
    const oppBoard: number = ytCount(nb, opp);
    if (oppBoard > 0) {
      this.phase = 'bonus';
      this.pFrom = from; this.pTo = land; this.pOver = over;
      const keepBonus: boolean = this.hintFrom === from && this.hintTo === land && this.hintBonus >= 0 && nb[this.hintBonus] === opp;
      this.hintFrom = -1; this.hintTo = -1;
      if (!keepBonus) { this.hintBonus = -1; }
      this.msg = TG('跳吃成功！点选对手盘面上一颗棋子作为额外移除目标。');
      if (!this.testing) {
        const who: string = LanMatch.isActive() ? 'local' : 'player';
        console.info('YOTE_JUMP_PENDING who=' + who + ' from=' + String(from) + ' to=' + String(land) + ' over=' + String(over) + ' aBoard=' + String(oppBoard));
      }
      return;
    }
    this.recordLocal(2, from, land, -1);
    this.logMove(LanMatch.isActive() ? 'local' : 'player', 'jump', from, land, over, -1, 1);
    this.settle(mover, TG('跳吃！你移除对手一颗棋子。'));
  }

  private onTap(idx: number): void {
    if (!this.canInteract()) { return; }
    this.hintWhy = '';
    const me: number = this.myColor();
    const opp: number = 3 - me;
    const mover: number = this.turn;
    const who: string = LanMatch.isActive() ? 'local' : 'player';
    if (this.phase === 'bonus') {
      if (this.board[idx] !== opp) { return; }
      const nb: number[] = this.board.slice();
      nb[idx] = 0;
      this.board = nb;
      const from: number = this.pFrom; const to: number = this.pTo; const over: number = this.pOver;
      this.phase = 'play';
      this.pFrom = -1; this.pTo = -1; this.pOver = -1;
      this.hintBonus = -1;
      Haptics.tap();
      this.recordLocal(2, from, to, idx);
      this.logMove(who, 'jump', from, to, over, idx, 2);
      this.settle(mover, TG('跳吃！你移除对手两颗棋子。'));
      return;
    }
    const v: number = this.board[idx];
    if (v === 0) {
      if (this.selected >= 0) {
        const from: number = this.selected;
        if (ytAdjacent(from, idx)) {
          const nb: number[] = this.board.slice();
          nb[from] = 0; nb[idx] = me;
          this.board = nb; this.selected = -1;
          Haptics.tap();
          this.recordLocal(1, from, idx, -1);
          this.logMove(who, 'step', from, idx, -1, -1, 0);
          this.settle(mover, TG('你移动了一枚棋子。'));
          return;
        }
        const over: number = ytJumpOver(from, idx);
        if (over >= 0 && this.board[over] === opp) {
          this.doPlayerJump(from, idx, over);
          return;
        }
        this.msg = TG('这步走不了，换一种走法试试。');
        return;
      }
      if ((me === 1 ? this.pHand : this.aHand) > 0) {
        const nb: number[] = this.board.slice();
        nb[idx] = me;
        this.board = nb;
        if (me === 1) { this.pHand -= 1; } else { this.aHand -= 1; }
        this.selected = -1;
        Haptics.tap();
        this.recordLocal(0, -1, idx, -1);
        this.logMove(who, 'place', -1, idx, -1, -1, 0);
        this.settle(mover, TG('你落下一枚棋子。'));
      } else {
        this.msg = TG('这步走不了，换一种走法试试。');
      }
      return;
    }
    if (v === me) {
      if (this.selected === idx) { this.selected = -1; }
      else { this.selected = idx; this.msg = TG('已选中，点相邻空格移动，或点相邻敌子跳吃。'); }
      return;
    }
    if (this.selected >= 0) {
      const from: number = this.selected;
      const land: number = ytJumpLanding(from, idx);
      if (land >= 0 && this.board[land] === 0) { this.doPlayerJump(from, land, idx); return; }
    }
    this.msg = TG('这步走不了，换一种走法试试。');
  }

  // ───────── 提示 ─────────

  /** 把 ytHintFacts + 搜索节点数拼成一句「理由」行（仅提示后显示；点选/远端/重开/终局清空） */
  private hintWhyLine(board: number[], hands: number[], side: number, mv: number[], nodes: number): string {
    const f: number[] = ytHintFacts(board, hands, side, mv);
    const parts: string[] = [];
    if (f[0] > 0) { parts.push(TG2('直接移除对手 {0} 颗棋子', f[0])); }
    if (f[1] === 0) { parts.push(TG('走完这步后对手没有立即跳吃')); }
    else { parts.push(TG2('走完这步后需防对手立即跳吃（最多被夺 {0} 颗）', f[1])); }
    if (f[3] > 0 && f[1] === 0) { parts.push(TG2('形成 {0} 处跳吃威胁', f[3])); }
    parts.push(TG2('搜索：2 层最优（{0} 节点）', nodes));
    return TG('理由') + ': ' + parts.join(' · ');
  }

  private hint(): void {
    if (this.phase !== 'play') { return; }
    if (LanMatch.isActive()) {
      if (this.testing || !LanMatch.myTurn() || LanMatch.isPaused()) { return; }
    } else if (this.turn !== 0) {
      return;
    }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.hintWhy = '';
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    const info: number[] = [0, 0];
    const side: number = this.myIndex();
    const mv: number[] = ytChooseMove(this.board, [this.pHand, this.aHand], side, 1, 1234567, info);
    if (mv[0] < 0) { this.msg = TG('无子可动，轮到的一方判负。'); this.hintWhy = ''; return; }
    this.hintFrom = mv[1]; this.hintTo = mv[2]; this.hintBonus = mv[3];
    let msg: string = '';
    if (mv[0] === 0) { msg = TG('提示：把一枚棋子落在高亮格，占据要点。'); }
    else if (mv[0] === 1) { msg = TG('提示：把高亮处的己方棋子走到相邻高亮格。'); }
    else { msg = mv[3] >= 0 ? TG('提示：用高亮处的己方棋子跳过对手，再点选高亮处的第二颗棋子一并移除。') : TG('提示：用高亮处的己方棋子跳过并吃掉对手。'); }
    this.msg = msg;
    this.hintWhy = this.hintWhyLine(this.board, [this.pHand, this.aHand], side, mv, info[0]);
    const facts: number[] = ytHintFacts(this.board, [this.pHand, this.aHand], side, mv);
    const kind: string = mv[0] === 0 ? 'place' : (mv[0] === 1 ? 'step' : 'jump');
    if (!this.testing) {
      console.info('YOTE_HINT kind=' + kind + ' from=' + String(mv[1]) + ' to=' + String(mv[2]) + ' bonus=' + String(mv[3]) + ' hintsLeft=' + String(this.hintsLeft) + ' removed=' + String(facts[0]) + ' oppMax=' + String(facts[1]) + ' oppThreats=' + String(facts[2]) + ' ourThreats=' + String(facts[3]) + ' nodes=' + String(info[0]) + ' score=' + String(info[1]) + (LanMatch.isActive() ? ' side=' + (side === 0 ? 'host' : 'guest') + ' lan=1' : ''));
    }
  }

  // ───────── 自测 ─────────

  /** 联机协议自测（只在非联机时由 aboutToAppear 调用）：双角色、拒绝己色远端、拒绝非法占位/非法奖励目标、跳吃+奖励协议 */
  private runLanTest(): void {
    this.lanTesting = true;
    LanMatch.begin(true, (_d: string) => {}, 'yote');
    this.reset();
    this.turn = 1;
    this.applyRemote('m0,-1,14,-1');
    const hostPlaced: boolean = this.board[14] === 2 && this.aHand === 11 && this.pHand === 12 && this.turn === 0 && this.phase === 'play';
    this.applyRemote('m0,-1,15,-1');
    const rejectColor: boolean = this.board[15] === 0 && this.turn === 0 && this.pHand === 12;
    this.turn = 1;
    this.applyRemote('m0,-1,14,-1');
    const rejectIllegal: boolean = this.board[14] === 2 && this.aHand === 11 && this.turn === 1 && this.board[15] === 0;
    this.board = ytEmptyBoard();
    this.board[2] = 2; this.board[8] = 1; this.board[15] = 1; this.board[26] = 1; this.board[27] = 1; this.board[28] = 1; this.board[29] = 1;
    this.board[20] = 2; this.board[21] = 2; this.board[22] = 2; this.board[23] = 2;
    this.pHand = 0; this.aHand = 0; this.turn = 1; this.phase = 'play'; this.selected = -1;
    this.pFrom = -1; this.pTo = -1; this.pOver = -1; this.posSeen = []; this.movesPlayed = 0; this.msg = '';
    this.applyRemote('m2,2,14,15');
    const jumpBonus: boolean = this.board[14] === 2 && this.board[8] === 0 && this.board[15] === 0 && this.board[2] === 0 && this.board[27] === 1
      && ytCount(this.board, 1) === 4 && ytCount(this.board, 2) === 5 && this.pHand === 0 && this.aHand === 0 && this.turn === 0 && this.phase === 'play';
    this.board = ytEmptyBoard();
    this.board[2] = 2; this.board[8] = 1; this.board[15] = 1; this.board[16] = 1; this.board[26] = 1; this.board[27] = 1; this.board[28] = 1; this.board[29] = 1;
    this.board[20] = 2; this.board[21] = 2; this.board[22] = 2; this.board[23] = 2;
    this.pHand = 0; this.aHand = 0; this.turn = 1; this.phase = 'play'; this.posSeen = []; this.movesPlayed = 0;
    this.applyRemote('m2,2,14,8');
    const rejectBonus: boolean = this.board[2] === 2 && this.board[14] === 0 && this.board[8] === 1 && this.turn === 1 && this.phase === 'play';
    LanMatch.end();
    LanMatch.begin(false, (_d: string) => {}, 'yote');
    this.reset();
    LanMatch.setTurn(Side.GUEST);
    this.applyRemote('m0,-1,14,-1');
    const guestPlaced: boolean = this.board[14] === 1 && this.pHand === 11 && this.aHand === 12 && this.turn === 1 && this.phase === 'play';
    const guestRole: boolean = this.myColor() === 2 && this.myIndex() === 1 && this.pillLocalHand() === 12;
    const guestTurn: boolean = LanMatch.myTurn() && this.canInteract() && this.statusText() === TG('你的回合');
    LanMatch.end();
    this.lanTesting = false;
    this.reset();
    const ok: boolean = hostPlaced && rejectColor && rejectIllegal && jumpBonus && rejectBonus && guestPlaced && guestRole && guestTurn;
    console.info('YOTELANTEST self=' + (ok ? 'PASS' : 'FAIL') + ' hostPlaced=' + String(hostPlaced) + ' rejectColor=' + String(rejectColor) + ' rejectIllegal=' + String(rejectIllegal) + ' jumpBonus=' + String(jumpBonus) + ' rejectBonus=' + String(rejectBonus) + ' guestPlaced=' + String(guestPlaced) + ' guestRole=' + String(guestRole) + ' guestTurn=' + String(guestTurn));
  }

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 常量/邻接/跳吃落点/中心分
    const t1: boolean = YT_ROWS === 5 && YT_COLS === 6 && YT_N === 30 && YT_START === 12
      && ytNeighbors(0).length === 2 && ytNeighbors(14).length === 4 && ytNeighbors(29).length === 2
      && ytAdjacent(0, 1) === true && ytAdjacent(0, 6) === true && ytAdjacent(0, 7) === false
      && ytJumpLanding(0, 1) === 2 && ytJumpLanding(0, 6) === 12 && ytJumpLanding(1, 0) === -1 && ytJumpLanding(4, 5) === -1 && ytJumpLanding(5, 6) === -1
      && ytJumpOver(0, 2) === 1 && ytJumpOver(0, 12) === 6 && ytJumpOver(12, 14) === 13 && ytJumpOver(0, 7) === -1
      && ytCentral(14) === 11 && ytCentral(15) === 11 && ytCentral(0) < ytCentral(7);
    // t2 ytApply：落子/走步/跳吃+奖励/无奖励
    let b: number[] = ytEmptyBoard(); let h: number[] = [12, 12];
    let st: number[][] = ytApply(b, h, 0, [0, -1, 14, -1]); b = st[0]; h = st[1];
    const t2a: boolean = b[14] === 1 && h[0] === 11 && h[1] === 12;
    st = ytApply(b, h, 0, [1, 14, 8, -1]); b = st[0]; h = st[1];
    const t2b: boolean = b[14] === 0 && b[8] === 1 && h[0] === 11;
    b = ytEmptyBoard(); b[0] = 1; b[1] = 2; b[10] = 2; h = [5, 5];
    st = ytApply(b, h, 0, [2, 0, 2, 10]); b = st[0]; h = st[1];
    const t2c: boolean = b[0] === 0 && b[2] === 1 && b[1] === 0 && b[10] === 0 && h[0] === 5 && h[1] === 5;
    b = ytEmptyBoard(); b[0] = 1; b[1] = 2; b[10] = 2;
    st = ytApply(b, h, 0, [2, 0, 2, -1]); b = st[0];
    const t2d: boolean = b[2] === 1 && b[1] === 0 && b[10] === 2;
    const t2: boolean = t2a && t2b && t2c && t2d;
    // t3 招法生成
    b = ytEmptyBoard(); h = [12, 12];
    const m0: number[][] = ytFullMoves(b, h, 0);
    let placeCnt: number = 0; for (let i = 0; i < m0.length; i++) { if (m0[i][0] === 0) { placeCnt += 1; } }
    const t3a: boolean = m0.length === 30 && placeCnt === 30;
    b = ytEmptyBoard(); b[8] = 1; b[9] = 2; b[20] = 2; b[21] = 2; h = [0, 0];
    const mf: number[][] = ytFullMoves(b, h, 0);
    let jumpCnt: number = 0; let stepCnt: number = 0; let bonusValid: boolean = true;
    for (let i = 0; i < mf.length; i++) {
      if (mf[i][0] === 2) {
        jumpCnt += 1;
        if (mf[i][1] === 8 && mf[i][2] === 10) { if (mf[i][3] !== 20 && mf[i][3] !== 21) { bonusValid = false; } }
      }
      if (mf[i][0] === 1) { stepCnt += 1; }
    }
    const msearch: number[][] = ytSearchMoves(b, h, 0);
    let sJump: number = 0; let sBonus: number = -1;
    for (let i = 0; i < msearch.length; i++) { if (msearch[i][0] === 2) { sJump += 1; if (msearch[i][1] === 8 && msearch[i][2] === 10) { sBonus = msearch[i][3]; } } }
    const t3b: boolean = jumpCnt === 2 && bonusValid && sJump === 1 && sBonus === 20 && stepCnt >= 1;
    b = ytFullBoard(1); h = [0, 2];
    const t3c: boolean = ytFullMoves(b, h, 0).length === 0 && ytSearchMoves(b, h, 0).length === 0;
    const t3: boolean = t3a && t3b && t3c;
    // t4 吃子/奖励计数与威胁启发
    b = ytEmptyBoard(); b[8] = 1; b[9] = 2; b[20] = 2; b[21] = 2; h = [0, 0];
    const pick1: number = ytPickBonusExcluding(b, 2, 9);
    const b4: number[] = ytEmptyBoard(); b4[20] = 2; b4[21] = 2;
    const t4a: boolean = (pick1 === 20 || pick1 === 21) && ytPickBonusExcluding(b, 2, 9) === pick1
      && ytPickBonusExcluding(b4, 2, 20) === 21 && ytPickBonusExcluding(b4, 2, 21) === 20;
    b = ytEmptyBoard(); b[8] = 1; b[9] = 2; h = [0, 0];
    const t4b: boolean = ytPickBonusExcluding(b, 2, 9) === -1;
    b = ytEmptyBoard(); b[8] = 1; b[9] = 2; b[20] = 2; b[21] = 2; h = [4, 6];
    st = ytApply(b, h, 0, [2, 8, 10, 20]); b = st[0]; h = st[1];
    const t4c: boolean = ytCount(b, 2) === 1 && ytTotal(b, h[1], 2) === 7 && ytCount(b, 1) === 1 && ytTotal(b, h[0], 1) === 5;
    const t4: boolean = t4a && t4b && t4c;
    // t5 终局判定
    b = ytEmptyBoard(); b[14] = 1; h = [1, 0];
    const o5a: number = ytBasicOutcome(b, h, 1);
    b = ytEmptyBoard(); b[14] = 2; h = [0, 2];
    const o5b: number = ytBasicOutcome(b, h, 0);
    b = ytEmptyBoard(); b[14] = 1; b[15] = 2; h = [1, 1];
    const o5c: number = ytBasicOutcome(b, h, 0);
    b = ytEmptyBoard(); b[14] = 1; b[15] = 2; h = [3, 1];
    const o5d: number = ytBasicOutcome(b, h, 0);
    b = ytFullBoard(1); b[0] = 2; h = [0, 0];
    const o5e: number = ytBasicOutcome(b, h, 1);
    b = ytFullBoard(1); b[29] = 2; h = [0, 0];
    const o5f: number = ytBasicOutcome(b, h, 0);
    const t5: boolean = o5a === 1 && o5b === -1 && o5c === 0 && o5d === 2 && o5e === 1 && o5f === -1;
    // t6 AI：确定/合法/战术双吃取胜/无招
    b = ytEmptyBoard(); h = [12, 12];
    const i6a: number[] = [0, 0]; const i6b: number[] = [0, 0];
    const mv6a: number[] = ytChooseMove(b, h, 1, 1, 777, i6a);
    const mv6b: number[] = ytChooseMove(b, h, 1, 1, 777, i6b);
    const t6a: boolean = mv6a[0] === 0 && mv6a[1] === -1 && mv6a[2] >= 0 && mv6a[2] < 30 && b[mv6a[2]] === 0 && mv6a[2] === mv6b[2] && i6a[0] === i6b[0];
    // 战术：AI 在 8，玩家在 9 与 20（玩家无手牌，共 2 颗 ≤3，若 AI 双吃则玩家清零）；AI 无手牌但有其他盘面棋子
    b = ytEmptyBoard(); b[8] = 2; b[9] = 1; b[20] = 1; b[27] = 2; b[28] = 2; h = [0, 0];
    const i6c: number[] = [0, 0]; const mv6c: number[] = ytChooseMove(b, h, 1, 2, 5, i6c);
    const st6c: number[][] = ytApply(b, h, 1, mv6c);
    const t6b: boolean = mv6c[0] === 2 && mv6c[1] === 8 && mv6c[2] === 10 && mv6c[3] === 20 && ytTotal(st6c[0], st6c[1][0], 1) === 0;
    const i6d: number[] = [0, 0]; const mv6d: number[] = ytChooseMove(b, h, 1, 1, 5, i6d);
    const st6d: number[][] = ytApply(b, h, 1, mv6d);
    const t6c: boolean = mv6d[0] === 2 && mv6d[1] === 8 && mv6d[2] === 10 && ytTotal(st6d[0], st6d[1][0], 1) === 0;
    const i6e: number[] = [0, 0]; const mv6e: number[] = ytChooseMove(ytFullBoard(1), [0, 0], 1, 2, 5, i6e);
    const t6d: boolean = mv6e[0] === -1 && i6e[0] === 0;
    const i6n: number[] = [0, 0]; const i6h: number[] = [0, 0];
    ytChooseMove(ytEmptyBoard(), [12, 12], 1, 1, 11, i6n);
    ytChooseMove(ytEmptyBoard(), [12, 12], 1, 2, 11, i6h);
    const t6e: boolean = i6h[0] >= i6n[0] && i6h[0] > 0;
    const t6: boolean = t6a && t6b && t6c && t6d && t6e;
    // t7 提示：落子高亮 / 双吃跳高亮 / 次数耗尽 / 不代走
    this.testing = true;
    this.board = ytEmptyBoard(); this.pHand = 12; this.aHand = 12; this.turn = 0; this.phase = 'play'; this.selected = -1; this.msg = '';
    this.hintsMax = 2; this.hintsLeft = 2; this.hintFrom = -1; this.hintTo = -1; this.hintBonus = -1;
    this.hint();
    const t7a: boolean = this.hintsLeft === 1 && this.hintFrom === -1 && this.hintTo >= 0 && this.board[this.hintTo] === 0 && this.pHand === 12 && this.msg.length > 5;
    const why7a: boolean = this.hintWhy.indexOf(TG('理由') + ': ') === 0 && this.hintWhy.indexOf(' · ') > 0;
    this.board = ytEmptyBoard(); this.board[8] = 1; this.board[9] = 2; this.board[10] = 0; this.board[20] = 2; this.board[21] = 2; this.pHand = 0; this.aHand = 0; this.turn = 0; this.phase = 'play'; this.msg = '';
    this.hintsLeft = 2; this.hintFrom = -1; this.hintTo = -1; this.hintBonus = -1;
    this.hint();
    const t7b: boolean = this.hintsLeft === 1 && this.hintFrom === 8 && this.hintTo === 10 && (this.hintBonus === 20 || this.hintBonus === 21) && this.board[8] === 1 && this.board[10] === 0 && this.msg.length > 5;
    const b7j: number[] = ytEmptyBoard(); b7j[8] = 1; b7j[9] = 2; b7j[10] = 0; b7j[20] = 2; b7j[21] = 2;
    const f7j: number[] = ytHintFacts(b7j, [0, 0], 0, [2, 8, 10, this.hintBonus]);
    const why7b: boolean = this.hintWhy.indexOf(TG('理由') + ': ') === 0 && this.hintWhy.indexOf(TG2('直接移除对手 {0} 颗棋子', 2)) >= 0 && this.hintWhy.indexOf(TG('走完这步后对手没有立即跳吃')) >= 0 && f7j[0] === 2 && f7j[1] === 0;
    const b7w: number[] = ytEmptyBoard(); b7w[8] = 1; b7w[10] = 1; b7w[9] = 2; b7w[20] = 2; b7w[21] = 2;
    const f7w: number[] = ytHintFacts(b7w, [0, 0], 0, [1, 10, 4, -1]);
    const w7: string = this.hintWhyLine(b7w, [0, 0], 0, [1, 10, 4, -1], 7);
    const t7d: boolean = f7w[0] === 0 && f7w[1] === 2 && f7w[2] === 1 && f7w[3] === 1 && w7.indexOf(TG2('走完这步后需防对手立即跳吃（最多被夺 {0} 颗）', 2)) >= 0 && w7.indexOf(TG2('搜索：2 层最优（{0} 节点）', 7)) >= 0;
    this.hintsLeft = 1; this.msg = '';
    this.hint(); const hl7a: number = this.hintsLeft; const m7a: string = this.msg;
    this.hint(); const hl7b: number = this.hintsLeft; const m7b: string = this.msg;
    const t7c: boolean = hl7a === 0 && hl7b === 0 && m7a.length > 3 && m7b.length > 3 && m7a !== m7b;
    const t7: boolean = t7a && why7a && t7b && why7b && t7d && t7c;
    // t8 流程闭环：settle 清空胜+100 / 双方≤3和+40 / 三次重复和 / 无子可动负
    this.testing = true;
    this.board = ytEmptyBoard(); this.board[8] = 1; this.board[9] = 2; this.board[10] = 0; this.board[20] = 2;
    this.pHand = 0; this.aHand = 0; this.turn = 0; this.phase = 'play'; this.outcome = -1; this.movesPlayed = 0; this.posSeen = []; this.msg = '';
    const nb8: number[] = this.board.slice(); nb8[8] = 0; nb8[10] = 1; nb8[9] = 0; nb8[20] = 0; this.board = nb8;
    this.hintFrom = 8; this.hintTo = 10; this.hintBonus = 20; this.selected = 8;
    this.settle(0, 'test');
    const t8a: boolean = this.phase === 'over' && this.outcome === 1 && this.scoreFor(this.outcome) === 100 && this.hintBonus === -1 && this.selected === -1;
    this.board = ytEmptyBoard(); this.board[8] = 1; this.board[10] = 1; this.board[14] = 2; this.board[16] = 2; this.pHand = 1; this.aHand = 1; this.turn = 0; this.phase = 'play'; this.outcome = 9; this.movesPlayed = 0; this.posSeen = []; this.msg = '';
    const nb8b: number[] = this.board.slice(); nb8b[8] = 0; nb8b[2] = 1; this.board = nb8b;
    this.settle(0, 'testdraw');
    const t8b: boolean = this.phase === 'over' && this.outcome === 0 && this.scoreFor(this.outcome) === 40;
    const preRep: number[] = ytEmptyBoard(); preRep[14] = 1; preRep[15] = 2;
    const afterKeyBoard: number[] = preRep.slice(); afterKeyBoard[0] = 1;
    const k8: string = ytPosKey(afterKeyBoard, [10, 11], 1);
    this.posSeen = [k8, k8];
    this.board = afterKeyBoard; this.pHand = 10; this.aHand = 11; this.turn = 0; this.phase = 'play'; this.outcome = 9; this.movesPlayed = 0; this.msg = '';
    this.settle(0, 'testrep');
    const t8c: boolean = this.phase === 'over' && this.outcome === 0;
    this.board = ytFullBoard(1); this.board[29] = 2; this.pHand = 0; this.aHand = 0; this.turn = 1; this.phase = 'play'; this.outcome = 9; this.movesPlayed = 0; this.posSeen = []; this.msg = '';
    this.settle(0, 'testnomove');
    const t8d: boolean = this.phase === 'over' && this.outcome === 1 && this.scoreFor(this.outcome) === 100;
    const t8: boolean = t8a && t8b && t8c && t8d;
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    const ms: number = Date.now() - t0;
    this.testing = false;
    this.reset();
    console.log('YOTETEST ' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(ms) + ' nrm=' + String(i6n[0]) + ' hard=' + String(i6h[0]) + ' score=' + String(i6c[1]));
  }

  // ───────── UI ─────────

  private cellBorder(idx: number): string {
    if (this.phase === 'bonus') {
      if (this.board[idx] === 3 - this.myColor()) { return this.hiRose(); }
      return Skin.def().line;
    }
    if (this.hintFrom === idx) { return this.hiSky(); }
    if (this.hintTo === idx) { return this.hiEmerald(); }
    if (this.hintBonus === idx) { return this.hiRose(); }
    if (this.selected === idx) { return this.hiAmber(); }
    return Skin.def().line;
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC752：语言文化背景推广批次2——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC745：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC728：豆包CLI原生原创水粉插画《小狮子的紫金圆珠》。只在已读紧凑态置于操作区下方作无字纯装饰；不参与规则/判定/点击，展开长规则时隐藏。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.yote_lion_cubs_gold_violet_beads_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: 6 }) {
      Row({ space: Space.sm }) {
        Text(TG('约特棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
        Text(TG('落子、跳吃、再夺一子——先清空对手者胜！')).fontSize(FontSize.sm).fontColor(this.skAccent()).textAlign(TextAlign.End).layoutWeight(1).maxLines(3)
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Row({ space: 4 }) {
          Text('●').fontSize(FontSize.micro).fontColor(this.pillLocalColor())
          Text(TG2('你：手 {0} · 盘 {1}', this.pillLocalHand(), this.pillLocalBoard())).fontSize(FontSize.micro).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
        }
        .layoutWeight(1).justifyContent(FlexAlign.Center).padding({ top: 4, bottom: 4 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
        Row({ space: 4 }) {
          Text('●').fontSize(FontSize.micro).fontColor(this.pillOppColor())
          Text(this.pillOppText()).fontSize(FontSize.micro).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
        }
        .layoutWeight(1).justifyContent(FlexAlign.Center).padding({ top: 4, bottom: 4 }).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line }).borderRadius(12)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(this.statusText())
          .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1)
        Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(32).padding({ left: 10, right: 10 })
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
      }
      .width('100%')

      Column({ space: 4 }) {
        ForEach(YT_ROW_LIST, (r: number) => {
          Row({ space: 4 }) {
            ForEach(YT_COL_LIST, (c: number) => {
              Stack() {
                if (this.board[r * YT_COLS + c] === 1) {
                  Text('●').fontSize(34).fontWeight(FontWeight.Bold).fontColor(this.pieceColor(1))
                } else if (this.board[r * YT_COLS + c] === 2) {
                  Text('●').fontSize(34).fontWeight(FontWeight.Bold).fontColor(this.pieceColor(2))
                }
              }
              .width(48).height(48).backgroundColor(this.skSurface()).borderRadius(10)
              .border({ width: 2, color: this.cellBorder(r * YT_COLS + c) })
              .onClick(() => { this.onTap(r * YT_COLS + c); })
            }, (c: number) => 'c' + String(c))
          }
        }, (r: number) => 'r' + String(r))
      }
      .padding(6).backgroundColor(this.skPanel()).borderRadius(16)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.skSoft()).maxLines(3).textAlign(TextAlign.Center).width('100%')
      if (this.hintWhy.length > 0) {
        Text(this.hintWhy).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(5).textAlign(TextAlign.Center).width('100%')
      }

      Row({ space: Space.sm }) {
        Button(TG('提示')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line })
          .height(40).layoutWeight(1).enabled(this.phase === 'play' && this.canInteract()).onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.xs).fontColor(this.skInk()).backgroundColor(this.skSurface()).border({ width: 1, color: Skin.def().line })
          .height(40).layoutWeight(1).onClick(() => { if (LanMatch.isActive()) { LanMatch.sendRestartReq(); } else { Haptics.tap(); this.reset(); } })
      }
      .width('100%')

      if (this.showHelp) {
        Text(TG('规则：5×6 棋盘，双方各 12 颗；每回合落子、走一格或跳过相邻敌子到空格并再移除对手盘面一子（若还有）。吃光对手者胜；双方≤3 颗或三次重复局面和棋；无子可动者负；单跳、无额外回合。'))
          .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(9)
      }


          }
      .width('100%')
      .constraintSize({ maxWidth: 420 })
      .padding({ left: Space.md, right: Space.md, top: 4, bottom: Space.lg })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .align(Alignment.Center)
    }
    .width('100%').height('100%')
  }
}
