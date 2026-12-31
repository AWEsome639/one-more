/**
 * #450 乌尔王棋 Royal Game of Ur（约公元前 2600 年美索不达米亚骰子竞速棋，Finkel 规则集，原创 ArkTS 实现）
 *
 * 规则（依据 royalur.net/rules「Finkel ruleset」与官方棋盘路径/花格示意图核对，本应用明确边界）：
 *   · 20 格棋盘：左块 L0..L11（3 行×4 列）、中桥 M0=12,M1=13、右块 R0..R5=14..19（3 行×2 列）；花格 5 个：L0=0、L7=7、L8=8、R0=14、R4=18。
 *   · 双方各 7 子从盘外（位置 0）出发，沿各自 14 步路径前进；你走下方与中路：
 *     [R4,R5,R3,R2,M1,M0,L7,L6,L5,L4,L8,L9,L10,L11] = [18,19,17,16,13,12,7,6,5,4,8,9,10,11]；
 *     电脑走上方与中路：[R0,R1,R3,R2,M1,M0,L7,L6,L5,L4,L0,L1,L2,L3] = [14,15,17,16,13,12,7,6,5,4,0,1,2,3]。
 *     两路径在 step 3..10 共享同一批 8 格（step 编号一一对应）；第 15 步即出盘（scored）。
 *   · 每回合掷 4 枚二面签骰（每枚白角朝上概率 1/2），点数 r=朝上枚数 0..4，概率 1,4,6,4,1 /16。
 *   · 点数 1..4：任选一枚未出盘棋子前进 r 步；盘外棋子直接入场到 step=r；不能落在己方棋子所在格；
 *     落在共享格（step 3..10）上的对方棋子且非花格（step 7 为花格）→ 吃掉，对方该子回盘外（位置 0）；
 *     花格（step 1、7、11）安全（不能被吃、不能落上去吃），落到花格立即再掷一次；须正好 t=s+r==15 才出盘（t>15 非法）；出盘不加掷。
 *   · 点数 0 或无任何合法走法 → 跳过回合（不额外掷）。先出完全部 7 子者胜。
 *   · AI：0 简单（合法走法随机）；1 普通（进度+出盘 60+花格 12+吃子 15+q−受威胁 4）；
 *     2 困难（普通估值之外再叠加 −(10 + 15×精确吃子概率)：精确窗口 q∈{0..14}，含对手盘外入场吃 step3/4 与步 1/2 威胁）。提示 3/2/1 次用困难估值给最佳走法。
 *   · 计分：胜 = max(20, 100 + 5×(7 − 电脑已出盘数) − 5×提示次数)；负 = 20。
 *   · 日志：UR_START / UR_ROLL / UR_MOVE / UR_SKIP / UR_AI / UR_HINT / UR_END / URTEST。自测 URTEST t1..t8（同步、毫秒级）。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const UR_STEPS: number = 14;
const UR_OUT: number = 15;
const UR_PIECES: number = 7;
const UR_YOU_PATH: number[] = [18, 19, 17, 16, 13, 12, 7, 6, 5, 4, 8, 9, 10, 11];
const UR_AI_PATH: number[] = [14, 15, 17, 16, 13, 12, 7, 6, 5, 4, 0, 1, 2, 3];
const UR_ROSETTE_TILES: number[] = [0, 7, 8, 14, 18];

interface UrMove { from: number; to: number; piece: number; cap: boolean; rose: boolean; out: boolean; }
interface UrAiTurn { you: number[]; ai: number[]; dice: number[]; logs: string[]; won: boolean; rolled: number; lastRoll: number; lastFrom: number; lastTo: number; lastCap: boolean; lastRose: boolean; lastOut: boolean; skipped: boolean; }
interface UrGameResult { winner: number; turns: number; rolls: number; }

function urHintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
function urZeroPieces(): number[] { const p: number[] = []; for (let i = 0; i < UR_PIECES; i++) { p.push(0); } return p; }
function urCopyPieces(p: number[]): number[] { const o: number[] = []; for (let i = 0; i < p.length; i++) { o.push(p[i]); } return o; }
function urIsRosetteStep(s: number): boolean { return s === 1 || s === 7 || s === 11; }
function urIsRosetteTile(tile: number): boolean {
  for (let i = 0; i < UR_ROSETTE_TILES.length; i++) { if (UR_ROSETTE_TILES[i] === tile) { return true; } }
  return false;
}
function urPathOf(pl: number): number[] { return pl === 1 ? UR_YOU_PATH : UR_AI_PATH; }
function urTileAt(pl: number, s: number): number { return urPathOf(pl)[s - 1]; }
function urScored(pos: number[]): number { let n: number = 0; for (let i = 0; i < pos.length; i++) { if (pos[i] === UR_OUT) { n += 1; } } return n; }
function urOffCount(pos: number[]): number { let n: number = 0; for (let i = 0; i < pos.length; i++) { if (pos[i] === 0) { n += 1; } } return n; }
function urPipProb(r: number): number {
  if (r === 0) { return 1 / 16; }
  if (r === 1) { return 4 / 16; }
  if (r === 2) { return 6 / 16; }
  if (r === 3) { return 4 / 16; }
  if (r === 4) { return 1 / 16; }
  return 0;
}
function urPipCounts(): number[] { return [1, 4, 6, 4, 1]; }

class UrRng {
  seed: number = 1;
  constructor(seed: number) {
    let s: number = seed % 4294967296;
    if (s < 0) { s += 4294967296; }
    if (s === 0) { s = 1; }
    this.seed = s;
  }
  next(): number { this.seed = (this.seed * 1664525 + 1013904223) % 4294967296; return this.seed; }
  coin(): number { const v: number = Math.floor(this.next() / 4294967296 * 2); return v < 0 ? 0 : (v > 1 ? 1 : v); }
  pick(n: number): number { const k: number = Math.floor(this.next() / 4294967296 * n); return k < 0 ? 0 : (k >= n ? n - 1 : k); }
}
function urRoll(rng: UrRng): number {
  let r: number = 0;
  for (let i = 0; i < 4; i++) { r += rng.coin(); }
  return r;
}

function urPushMove(out: UrMove[], from: number, to: number, piece: number, cap: boolean, rose: boolean, outFlag: boolean): void {
  for (let i = 0; i < out.length; i++) { if (out[i].from === from && out[i].to === to) { return; } }
  const mv: UrMove = { from: from, to: to, piece: piece, cap: cap, rose: rose, out: outFlag };
  out.push(mv);
}

/** 合法走法：按 (fromStep,toStep) 去重，保留首个棋子下标 */
function urLegalMoves(pYou: number[], pAi: number[], pl: number, r: number): UrMove[] {
  const out: UrMove[] = [];
  if (r <= 0) { return out; }
  const me: number[] = pl === 1 ? pYou : pAi;
  const opp: number[] = pl === 1 ? pAi : pYou;
  for (let i = 0; i < me.length; i++) {
    const s: number = me[i];
    if (s === UR_OUT) { continue; }
    const t: number = s + r;
    if (t > UR_OUT) { continue; }
    if (t === UR_OUT) { urPushMove(out, s, UR_OUT, i, false, false, true); continue; }
    let own: boolean = false;
    for (let j = 0; j < me.length; j++) { if (j !== i && me[j] === t) { own = true; } }
    if (own) { continue; }
    let cap: boolean = false;
    if (t >= 3 && t <= 10) {
      let oppThere: boolean = false;
      for (let j = 0; j < opp.length; j++) { if (opp[j] === t) { oppThere = true; } }
      if (oppThere) {
        if (urIsRosetteStep(t)) { continue; }
        cap = true;
      }
    }
    urPushMove(out, s, t, i, cap, urIsRosetteStep(t), false);
  }
  return out;
}

function urApply(pYou: number[], pAi: number[], pl: number, mv: UrMove): UrMove {
  const me: number[] = pl === 1 ? pYou : pAi;
  const opp: number[] = pl === 1 ? pAi : pYou;
  me[mv.piece] = mv.to;
  if (mv.to >= 3 && mv.to <= 10 && mv.cap) {
    for (let j = 0; j < opp.length; j++) { if (opp[j] === mv.to) { opp[j] = 0; } }
  }
  return mv;
}

/** 精确吃子风险：t 为落点步数（仅共享非花格 3..10 可被吃）；对手可来自步 q=t-d（d=1..4，q>=1 需有棋在 q；q=0 需有盘外子可入场到 t=3/4） */
function urCapRisk(pOpp: number[], t: number): number {
  if (t < 3 || t > 10 || urIsRosetteStep(t)) { return 0; }
  const off: number = urOffCount(pOpp);
  let risk: number = 0;
  for (let d = 1; d <= 4; d++) {
    const q: number = t - d;
    if (q === 0) { if (off > 0) { risk += urPipProb(d); } }
    else if (q >= 1 && q <= 14) { for (let j = 0; j < pOpp.length; j++) { if (pOpp[j] === q) { risk += urPipProb(d); } } }
  }
  return risk;
}

/** 走法估值：普通 diff=1（有威胁 −4）；困难 diff>=2（−10 − 15×精确吃子概率） */
function urMoveValue(pYou: number[], pAi: number[], pl: number, mv: UrMove, diff: number): number {
  const opp: number[] = pl === 1 ? pAi : pYou;
  let v: number = mv.to - mv.from;
  if (mv.out) { v += 60; }
  if (mv.rose) { v += 12; }
  if (mv.cap) { v += 15 + mv.to; }
  const t: number = mv.to;
  if (t >= 3 && t <= 10 && !urIsRosetteStep(t)) {
    const risk: number = urCapRisk(opp, t);
    if (diff === 1) { if (risk > 0) { v -= 4; } }
    else if (diff >= 2) { v -= 10 + 15 * risk; }
  }
  return v;
}

function urPickMove(pYou: number[], pAi: number[], pl: number, r: number, diff: number, rng: UrRng): UrMove | null {
  const moves: UrMove[] = urLegalMoves(pYou, pAi, pl, r);
  if (moves.length === 0) { return null; }
  if (diff <= 0) { return moves[rng.pick(moves.length)]; }
  let best: UrMove = moves[0];
  let bestV: number = urMoveValue(pYou, pAi, pl, moves[0], diff);
  for (let i = 1; i < moves.length; i++) {
    const v: number = urMoveValue(pYou, pAi, pl, moves[i], diff);
    if (v > bestV) { bestV = v; best = moves[i]; }
  }
  return best;
}

function urAiTurnP(pYou: number[], pAi: number[], pl: number, diff: number, rng: UrRng): UrAiTurn {
  const you: number[] = urCopyPieces(pYou);
  const ai: number[] = urCopyPieces(pAi);
  const dice: number[] = [];
  const logs: string[] = [];
  let won: boolean = false; let extra: boolean = false; let skipped: boolean = false;
  let lastFrom: number = -1; let lastTo: number = -1; let lastCap: boolean = false; let lastRose: boolean = false; let lastOut: boolean = false;
  for (let guard = 0; guard < 80; guard++) {
    const r: number = urRoll(rng);
    dice.push(r);
    logs.push('UR_ROLL by=' + String(pl) + ' r=' + String(r) + ' extra=' + (extra ? '1' : '0'));
    if (r <= 0) { logs.push('UR_SKIP by=' + String(pl) + ' r=0'); skipped = true; break; }
    const moves: UrMove[] = urLegalMoves(you, ai, pl, r);
    if (moves.length === 0) { logs.push('UR_SKIP by=' + String(pl) + ' r=' + String(r)); skipped = true; break; }
    let mv: UrMove = moves[0];
    if (diff <= 0) { mv = moves[rng.pick(moves.length)]; }
    else {
      let bestV: number = urMoveValue(you, ai, pl, moves[0], diff);
      for (let i = 1; i < moves.length; i++) {
        const v: number = urMoveValue(you, ai, pl, moves[i], diff);
        if (v > bestV) { bestV = v; mv = moves[i]; }
      }
      if (diff >= 2) { logs.push('UR_AI by=' + String(pl) + ' from=' + String(mv.from) + ' to=' + String(mv.to) + ' val=' + String(Math.round(bestV * 10) / 10)); }
    }
    urApply(you, ai, pl, mv);
    lastFrom = mv.from; lastTo = mv.to; lastCap = mv.cap; lastRose = mv.rose; lastOut = mv.out;
    logs.push('UR_MOVE by=' + String(pl) + ' from=' + String(mv.from) + ' to=' + String(mv.to) + ' cap=' + (mv.cap ? '1' : '0') + ' rose=' + (mv.rose ? '1' : '0') + ' out=' + (mv.out ? '1' : '0'));
    const mine: number[] = pl === 1 ? you : ai;
    if (urScored(mine) >= UR_PIECES) { won = true; break; }
    extra = mv.rose;
    if (!mv.rose) { break; }
  }
  let lastRoll: number = 0;
  if (dice.length > 0) { lastRoll = dice[dice.length - 1]; }
  return { you: you, ai: ai, dice: dice, logs: logs, won: won, rolled: dice.length, lastRoll: lastRoll, lastFrom: lastFrom, lastTo: lastTo, lastCap: lastCap, lastRose: lastRose, lastOut: lastOut, skipped: skipped };
}

function urPlayGame(dYou: number, dAi: number, seed: number): UrGameResult {
  const rng: UrRng = new UrRng(seed);
  const you: number[] = urZeroPieces();
  const ai: number[] = urZeroPieces();
  let pl: number = 1; let turns: number = 0; let rolls: number = 0; let winner: number = 0;
  while (turns < 600 && winner === 0) {
    const diff: number = pl === 1 ? dYou : dAi;
    const res: UrAiTurn = urAiTurnP(you, ai, pl, diff, rng);
    for (let i = 0; i < you.length; i++) { you[i] = res.you[i]; ai[i] = res.ai[i]; }
    rolls += res.rolled;
    if (res.won) { winner = pl; }
    turns += 1; pl = 3 - pl;
  }
  return { winner: winner, turns: turns, rolls: rolls };
}

function urPieceAtTile(pos: number[], pl: number, tile: number): boolean {
  const path: number[] = urPathOf(pl);
  for (let i = 0; i < pos.length; i++) {
    const s: number = pos[i];
    if (s >= 1 && s <= UR_STEPS && path[s - 1] === tile) { return true; }
  }
  return false;
}
function urBestIdx(pYou: number[], pAi: number[], pl: number, moves: UrMove[], diff: number): number {
  let best: number = 0;
  let bestV: number = urMoveValue(pYou, pAi, pl, moves[0], diff);
  for (let i = 1; i < moves.length; i++) {
    const v: number = urMoveValue(pYou, pAi, pl, moves[i], diff);
    if (v > bestV) { bestV = v; best = i; }
  }
  return best;
}

@Component
export struct GUr {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private posYou: number[] = [0, 0, 0, 0, 0, 0, 0];
  @State private posAi: number[] = [0, 0, 0, 0, 0, 0, 0];
  @State private roll: number = -1;
  @State private mvFrom: number[] = [];
  @State private mvTo: number[] = [];
  @State private mvPiece: number[] = [];
  @State private hintIdx: number = -1;
  @State private phase: number = 0;
  @State private over: boolean = false;
  @State private winner: number = 0;
  @State private msg: string = '';
  @State private hintsLeft: number = 2;
  @State private hintUsed: number = 0;
  @State private showHelp: boolean = false;
  @State private tickN: number = 0;

  private diff: number = 1;
  private seed: number = 1;
  private rng: UrRng = new UrRng(1);
  private turns: number = 0;
  private rolls: number = 0;
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiToken: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private cardsDark(): boolean { return Skin.isDarkBg(Skin.surfaceBg(this.theme.surface)); }
  private accentInk(): string { return this.cardsDark() ? '#FDBA74' : '#B45309'; }
  private range(n: number): number[] { const out: number[] = []; for (let i = 0; i < n; i++) { out.push(i); } return out; }
  private clearMoves(): void { this.mvFrom = []; this.mvTo = []; this.mvPiece = []; }

  private reset(): void {
    this.diff = GameDiff.of('ur');
    let sd: number = Date.now() % 2147483647;
    if (sd <= 0) { sd += 2147483647; }
    this.seed = sd;
    this.rng = new UrRng(sd);
    this.posYou = urZeroPieces(); this.posAi = urZeroPieces();
    this.roll = -1; this.clearMoves(); this.hintIdx = -1;
    this.phase = 0; this.over = false; this.winner = 0;
    this.hintsLeft = urHintsOf(this.diff); this.hintUsed = 0;
    this.turns = 0; this.rolls = 0; this.showHelp = false;
    this.startedAt = Date.now(); this.aiToken += 1; this.tickN += 1;
    this.msg = TG('请先掷骰。');
    console.info('UR_START diff=' + String(this.diff) + ' seed=' + String(this.seed) + ' hints=' + String(this.hintsLeft));
  }

  private statusLine(): string {
    if (this.over) { return this.winner === 1 ? TG('你赢了！') : TG('电脑赢了本局'); }
    if (this.phase === 2) { return TG('电脑的回合'); }
    return TG('你的回合');
  }

  private startAiTimer(): void {
    const token: number = this.aiToken;
    setTimeout(() => { this.aiPlay(token); }, 750);
  }

  private doRoll(): void {
    if (this.over || this.phase !== 0) { return; }
    const r: number = urRoll(this.rng);
    this.roll = r; this.rolls += 1; this.hintIdx = -1;
    console.info('UR_ROLL by=1 r=' + String(r));
    if (r <= 0) { this.noMove(); return; }
    const moves: UrMove[] = urLegalMoves(this.posYou, this.posAi, 1, r);
    if (moves.length === 0) { this.noMove(); return; }
    const f: number[] = []; const t: number[] = []; const pc: number[] = [];
    for (let i = 0; i < moves.length; i++) { f.push(moves[i].from); t.push(moves[i].to); pc.push(moves[i].piece); }
    this.mvFrom = f; this.mvTo = t; this.mvPiece = pc;
    this.phase = 1; this.tickN += 1;
    this.msg = TG('选择一枚棋子移动');
  }

  private noMove(): void {
    this.msg = TG('没有可走的棋子，回合跳过。');
    console.info('UR_SKIP by=1 r=' + String(this.roll));
    this.turns += 1; this.phase = 2; this.tickN += 1;
    this.startAiTimer();
  }

  private chooseMove(j: number): void {
    if (this.over || this.phase !== 1 || j < 0 || j >= this.mvFrom.length) { return; }
    const piece: number = this.mvPiece[j];
    const from: number = this.posYou[piece];
    const to: number = this.mvTo[j];
    let cap: boolean = false;
    if (to >= 3 && to <= 10) { for (let i = 0; i < this.posAi.length; i++) { if (this.posAi[i] === to) { cap = true; } } }
    const rose: boolean = to !== UR_OUT && urIsRosetteStep(to);
    const outFlag: boolean = to === UR_OUT;
    const mv: UrMove = { from: from, to: to, piece: piece, cap: cap, rose: rose, out: outFlag };
    urApply(this.posYou, this.posAi, 1, mv);
    console.info('UR_MOVE by=1 from=' + String(from) + ' to=' + String(to) + ' cap=' + (cap ? '1' : '0') + ' rose=' + (rose ? '1' : '0') + ' out=' + (outFlag ? '1' : '0'));
    this.posYou = this.posYou.slice(); this.posAi = this.posAi.slice();
    this.clearMoves(); this.hintIdx = -1; this.tickN += 1;
    if (urScored(this.posYou) >= UR_PIECES) { this.finish(1); return; }
    if (rose) {
      this.phase = 0;
      this.msg = (cap ? TG('吃掉了对方一枚棋子！') + ' ' : '') + TG('落在花格：安全，再掷一次！');
      Haptics.tap();
      return;
    }
    this.turns += 1;
    if (cap) { this.msg = TG('吃掉了对方一枚棋子！'); }
    else if (outFlag) { this.msg = TG('棋子出盘啦！'); }
    else { this.msg = ''; }
    this.phase = 2; Haptics.tap();
    this.startAiTimer();
  }

  private aiPlay(token: number): void {
    if (token !== this.aiToken || this.over || this.phase !== 2) { return; }
    const res: UrAiTurn = urAiTurnP(this.posYou.slice(), this.posAi.slice(), 2, this.diff, this.rng);
    for (let i = 0; i < res.logs.length; i++) { console.info(res.logs[i]); }
    this.posYou = res.you; this.posAi = res.ai;
    this.turns += 1; this.rolls += res.rolled; this.roll = res.lastRoll; this.tickN += 1;
    if (res.won) { this.finish(2); return; }
    if (res.skipped) { this.msg = TG('电脑没有可走的棋子，回合跳过。'); }
    else if (res.lastRose) { this.msg = (res.lastCap ? TG('电脑吃掉了你的一枚棋子。') + ' ' : '') + TG('电脑落在花格，再掷一次。'); }
    else if (res.lastCap) { this.msg = TG('电脑吃掉了你的一枚棋子。'); }
    else if (res.lastOut) { this.msg = TG('电脑的棋子出盘了。'); }
    else { this.msg = ''; }
    this.phase = 0;
  }

  private finish(w: number): void {
    if (this.over) { return; }
    this.over = true; this.winner = w; this.phase = 3;
    let score: number = 20;
    if (w === 1) {
      const s: number = 100 + 5 * (UR_PIECES - urScored(this.posAi)) - 5 * this.hintUsed;
      score = s < 20 ? 20 : s;
      this.msg = TG('你赢下了整盘七子！🎉');
    } else {
      this.msg = TG('电脑先出完了七枚棋子。');
    }
    this.tickN += 1;
    console.info('UR_END score=' + String(score) + ' winner=' + String(w) + ' hints=' + String(this.hintUsed) + ' turns=' + String(this.turns) + ' rolls=' + String(this.rolls) + ' diff=' + String(this.diff));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'ur', solved: w === 1, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || this.phase === 2 || this.phase === 3) { return; }
    if (this.phase === 0) { this.msg = TG('请先掷骰。'); this.tickN += 1; return; }
    if (this.hintsLeft <= 0) { this.msg = TG('提示次数用完了，靠你自己啦！'); this.tickN += 1; console.info('UR_HINT none'); return; }
    const moves: UrMove[] = urLegalMoves(this.posYou, this.posAi, 1, this.roll);
    if (moves.length === 0) { return; }
    const bi: number = urBestIdx(this.posYou, this.posAi, 1, moves, 2);
    const pick: UrMove = moves[bi];
    let idx: number = -1;
    for (let j = 0; j < this.mvFrom.length; j++) { if (this.mvFrom[j] === pick.from && this.mvTo[j] === pick.to) { idx = j; } }
    this.hintsLeft -= 1; this.hintUsed += 1; this.hintIdx = idx;
    const raw: string = TG('建议走第 {0} 步的棋子（去第 {1} 步）。');
    this.msg = raw.split('{0}').join(String(pick.from)).split('{1}').join(String(pick.to));
    this.tickN += 1; Haptics.tap();
    console.info('UR_HINT from=' + String(pick.from) + ' to=' + String(pick.to) + ' hintsLeft=' + String(this.hintsLeft));
  }

  private rowTiles(row: number): number[] {
    if (row === 0) { return [0, 1, 2, 3, -1, -1, 14, 15]; }
    if (row === 1) { return [4, 5, 6, 7, 12, 13, 16, 17]; }
    return [8, 9, 10, 11, -1, -1, 18, 19];
  }
  private isRosette(tile: number): boolean { return urIsRosetteTile(tile); }
  private hasYou(tile: number): boolean { return urPieceAtTile(this.posYou, 1, tile); }
  private hasAi(tile: number): boolean { return urPieceAtTile(this.posAi, 2, tile); }
  private moveLabel(j: number): string { return String(this.mvFrom[j]) + ' → ' + String(this.mvTo[j]); }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_ur')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('乌尔王棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
            Text(TG('先出完 7 枚棋子者胜')).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }
          .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('掷四枚签骰，七子竞出，先出完者胜！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Text(this.statusLine()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).textAlign(TextAlign.Center).maxLines(1).width('100%')

          Row({ space: Space.xs }) {
            Column({ space: 2 }) {
              Row({ space: 4 }) {
                Text('●').fontSize(FontSize.sm).fontColor('#1D4ED8').maxLines(1)
                Text(TG('你')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
              }.alignItems(VerticalAlign.Center)
              Text(TG2('待出发 {0} · 已出盘 {1}', String(urOffCount(this.posYou)), String(urScored(this.posYou)))).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(1)
            }.layoutWeight(1)
            Column({ space: 2 }) {
              Row({ space: 4 }) {
                Text('○').fontSize(FontSize.sm).fontColor('#BE123C').maxLines(1)
                Text(TG('电脑')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
              }.alignItems(VerticalAlign.Center)
              Text(TG2('待出发 {0} · 已出盘 {1}', String(urOffCount(this.posAi)), String(urScored(this.posAi)))).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(1)
            }.layoutWeight(1)
          }
          .width('100%')

          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(2).textAlign(TextAlign.Center).width('100%').height(44)

          Row({ space: Space.xs }) {
            Column() {
              Text(this.roll >= 0 ? String(this.roll) : '·').fontSize(24).fontWeight(FontWeight.Bold).fontColor(this.roll >= 0 ? '#B45309' : this.skSoft()).maxLines(1)
            }.width(46).height(46).justifyContent(FlexAlign.Center).backgroundColor(this.roll >= 0 ? '#FDE68A' : this.theme.surfaceAlt).borderRadius(10).border({ width: 2, color: this.roll >= 0 ? '#D97706' : '#00000022' })
            Button(TG('掷骰')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#2563EB').height(44).layoutWeight(1)
              .enabled(this.phase === 0 && !this.over)
              .onClick(() => { this.doRoll(); })
          }
          .width('100%')

          Column({ space: 4 }) {
            ForEach(this.range(this.mvFrom.length), (j: number) => {
              Button(this.moveLabel(j)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk())
                .backgroundColor(this.hintIdx === j ? '#93C5FD' : this.theme.surfaceAlt)
                .height(34).width('100%').borderRadius(8).padding({ left: 4, right: 4 })
                .enabled(this.phase === 1 && !this.over)
                .onClick(() => { this.chooseMove(j); })
            }, (j: number) => 'mv' + String(j) + '_' + String(this.tickN))
          }
          .width('100%').direction(Direction.Ltr)

          Row({ space: Space.xs }) {
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold).padding({ left: 2, right: 2 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .enabled(!this.over && this.phase !== 2)
              .onClick(() => { this.hint(); })
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.reset(); })
            Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor(Palette.violet).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
          }
          .width('100%')

          Column({ space: 4 }) {
            ForEach(this.range(3), (row: number) => {
              Row({ space: 4 }) {
                ForEach(this.rowTiles(row), (tile: number) => {
                  if (tile < 0) {
                    Row().width(40).height(36)
                  } else {
                    Column() {
                      Text(this.hasYou(tile) ? '●' : (this.hasAi(tile) ? '○' : '')).fontSize(18).fontWeight(FontWeight.Bold)
                        .fontColor(this.hasYou(tile) ? '#1D4ED8' : '#BE123C').maxLines(1)
                    }
                    .width(40).height(36).justifyContent(FlexAlign.Center)
                    .backgroundColor(this.isRosette(tile) ? '#FDE68A' : this.theme.surfaceAlt)
                    .borderRadius(6).border({ width: this.isRosette(tile) ? 2 : 1, color: this.isRosette(tile) ? '#D97706' : '#00000022' })
                  }
                }, (tile: number) => 't' + String(row) + '_' + String(tile) + '_' + String(this.tickN))
              }
              .justifyContent(FlexAlign.Center).direction(Direction.Ltr)
            }, (row: number) => 'br' + String(row) + '_' + String(this.tickN))
          }
          .width('100%').padding({ top: 6, bottom: 6 }).backgroundColor(this.theme.surface).borderRadius(12)

          if (this.showHelp) {
            Text(TG('规则：棋盘有 20 格，双方各有 7 枚棋子从盘外出发，沿各自 14 步的路径前进（你走下方与中路，电脑走上方与中路），第 15 步即出盘。每回合掷 4 枚四面签骰，数朝上的白角，点数可为 0 到 4（概率为 1、4、6、4、1 / 16）。点数 1 到 4 可把一枚棋子前进相应步数：盘外棋子入场时落在第点数步；不能落在自己棋子所在格；落在对方棋子所在格且该格不是花格，就把它送回盘外重走；落在花格（第 1、7、11 步）则安全且再掷一次；须正好走到第 15 步才能出盘，点数超过则不能这样走。掷出 0 或没有任何合法走法则跳过回合。先出完全部 7 枚棋子者胜。提示会给出建议走法，用一次提示 −5 分；胜分 100 + 5×（7 − 电脑已出盘数）− 5×提示次数，最低 20 分；负 20 分。'))
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(18)
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: 430 })
        .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.sm })
        .alignItems(HorizontalAlign.Center)
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
    }
    .width('100%').height('100%')
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 路径/花格/20 格
    let t1: boolean = UR_YOU_PATH.length === 14 && UR_AI_PATH.length === 14;
    const seen: boolean[] = [];
    for (let i = 0; i < 20; i++) { seen.push(false); }
    for (let i = 0; i < 14; i++) { seen[UR_YOU_PATH[i]] = true; seen[UR_AI_PATH[i]] = true; }
    let uniq: number = 0;
    for (let i = 0; i < 20; i++) { if (seen[i]) { uniq += 1; } }
    if (uniq !== 20) { t1 = false; }
    for (let s = 3; s <= 10; s++) { if (UR_YOU_PATH[s - 1] !== UR_AI_PATH[s - 1]) { t1 = false; } }
    if (UR_YOU_PATH[0] === UR_AI_PATH[0] || UR_YOU_PATH[1] === UR_AI_PATH[1] || UR_YOU_PATH[10] === UR_AI_PATH[10] || UR_YOU_PATH[13] === UR_AI_PATH[13]) { t1 = false; }
    if (UR_YOU_PATH[0] !== 18 || UR_YOU_PATH[6] !== 7 || UR_YOU_PATH[10] !== 8 || UR_AI_PATH[0] !== 14 || UR_AI_PATH[10] !== 0) { t1 = false; }
    if (!urIsRosetteStep(1) || !urIsRosetteStep(7) || !urIsRosetteStep(11) || urIsRosetteStep(0) || urIsRosetteStep(2) || urIsRosetteStep(3) || urIsRosetteStep(10) || urIsRosetteStep(15)) { t1 = false; }
    let rcnt: number = 0;
    for (let i = 0; i < 20; i++) { if (urIsRosetteTile(i)) { rcnt += 1; } }
    if (rcnt !== 5 || !urIsRosetteTile(0) || !urIsRosetteTile(18) || !urIsRosetteTile(7)) { t1 = false; }
    // t2 点数分布与种子序列
    const pc: number[] = urPipCounts();
    let t2: boolean = pc.length === 5 && pc[0] === 1 && pc[1] === 4 && pc[2] === 6 && pc[3] === 4 && pc[4] === 1;
    let sm: number = 0; let wm: number = 0;
    for (let r = 0; r <= 4; r++) { sm += pc[r]; wm += r * pc[r]; }
    if (sm !== 16 || wm !== 32) { t2 = false; }
    if (Math.abs(urPipProb(2) - 0.375) > 0.0001 || Math.abs(urPipProb(0) - 0.0625) > 0.0001 || Math.abs(urPipProb(4) - 0.0625) > 0.0001) { t2 = false; }
    const rg2: UrRng = new UrRng(12345);
    let rs: string = '';
    for (let i = 0; i < 10; i++) { rs += String(urRoll(rg2)); }
    if (rs !== '2232221121') { t2 = false; }
    // t3 空场入场
    const p0: number[] = urZeroPieces();
    let t3: boolean = urLegalMoves(p0, p0, 1, 0).length === 0;
    for (let r = 1; r <= 4; r++) {
      const mm: UrMove[] = urLegalMoves(p0, p0, 1, r);
      if (!(mm.length === 1 && mm[0].from === 0 && mm[0].to === r && mm[0].rose === (r === 1) && !mm[0].cap && !mm[0].out)) { t3 = false; }
    }
    // t4 己方阻挡
    const a4: number[] = [1, 2, 0, 0, 0, 0, 0];
    const m4: UrMove[] = urLegalMoves(a4, p0, 1, 1);
    let t4: boolean = m4.length === 1 && m4[0].from === 2 && m4[0].to === 3 && m4[0].piece === 1;
    const b4: number[] = [1, 2, 3, 4, 5, 6, 0];
    const n4: UrMove[] = urLegalMoves(b4, p0, 1, 1);
    if (!(n4.length === 1 && n4[0].from === 6 && n4[0].to === 7 && n4[0].rose === true)) { t4 = false; }
    // t5 吃子与花格安全
    const yc: number[] = [3, 0, 0, 0, 0, 0, 0];
    const ac: number[] = [4, 0, 0, 0, 0, 0, 0];
    const m5: UrMove[] = urLegalMoves(yc, ac, 1, 1);
    let capIdx: number = -1; let ent1: boolean = false;
    for (let k = 0; k < m5.length; k++) { if (m5[k].from === 3 && m5[k].to === 4) { capIdx = k; } if (m5[k].from === 0 && m5[k].to === 1) { ent1 = true; } }
    let t5: boolean = m5.length === 2 && capIdx >= 0 && m5[capIdx].cap === true && m5[capIdx].rose === false && ent1;
    if (capIdx >= 0) {
      urApply(yc, ac, 1, m5[capIdx]);
      if (!(ac[0] === 0 && yc[0] === 4)) { t5 = false; }
    }
    const a5b: number[] = [7, 0, 0, 0, 0, 0, 0];
    const y5b: number[] = [5, 0, 0, 0, 0, 0, 0];
    const m5b: UrMove[] = urLegalMoves(y5b, a5b, 1, 2);
    if (!(m5b.length === 1 && m5b[0].from === 0 && m5b[0].to === 2)) { t5 = false; }
    const m5c: UrMove[] = urLegalMoves([3, 0, 0, 0, 0, 0, 0], a5b, 1, 4);
    let to7: boolean = false;
    for (let k = 0; k < m5c.length; k++) { if (m5c[k].to === 7) { to7 = true; } }
    if (to7 || m5c.length !== 1) { t5 = false; }
    const m5d: UrMove[] = urLegalMoves([4, 0, 0, 0, 0, 0, 0], [5, 0, 0, 0, 0, 0, 0], 1, 1);
    let cap5: boolean = false;
    for (let k = 0; k < m5d.length; k++) { if (m5d[k].from === 4 && m5d[k].to === 5 && m5d[k].cap === true) { cap5 = true; } }
    if (!cap5) { t5 = false; }
    // t6 精确出盘
    const y14: number[] = [14, 0, 0, 0, 0, 0, 0];
    const r6a: UrMove[] = urLegalMoves(y14, p0, 1, 1);
    let outMv: boolean = false;
    for (let k = 0; k < r6a.length; k++) { if (r6a[k].from === 14 && r6a[k].to === 15 && r6a[k].out === true && r6a[k].rose === false) { outMv = true; } }
    let t6: boolean = r6a.length === 2 && outMv;
    const r6b: UrMove[] = urLegalMoves(y14, p0, 1, 2);
    if (!(r6b.length === 1 && r6b[0].from === 0 && r6b[0].to === 2)) { t6 = false; }
    const y12: number[] = [12, 0, 0, 0, 0, 0, 0];
    const r6c: UrMove[] = urLegalMoves(y12, p0, 1, 3);
    const r6d: UrMove[] = urLegalMoves(y12, p0, 1, 4);
    if (!(r6c.length === 2 && r6d.length === 1 && r6d[0].from === 0)) { t6 = false; }
    const y11: number[] = [11, 0, 0, 0, 0, 0, 0];
    const r6e: UrMove[] = urLegalMoves(y11, p0, 1, 4);
    let out11: boolean = false;
    for (let k = 0; k < r6e.length; k++) { if (r6e[k].from === 11 && r6e[k].to === 15 && r6e[k].out === true) { out11 = true; } }
    if (!(r6e.length === 2 && out11)) { t6 = false; }
    // t7 AI 决策与确定性
    const l7a: UrMove[] = urLegalMoves([11, 2, 0, 0, 0, 0, 0], p0, 1, 4);
    const b7a: number = urBestIdx([11, 2, 0, 0, 0, 0, 0], p0, 1, l7a, 2);
    let t7: boolean = l7a.length === 3 && l7a[b7a].from === 11 && l7a[b7a].to === 15 && l7a[b7a].out === true;
    const l7b: UrMove[] = urLegalMoves([4, 0, 0, 0, 0, 0, 0], [6, 0, 0, 0, 0, 0, 0], 1, 2);
    const b7b: number = urBestIdx([4, 0, 0, 0, 0, 0, 0], [6, 0, 0, 0, 0, 0, 0], 1, l7b, 2);
    if (!(l7b.length === 2 && l7b[b7b].from === 4 && l7b[b7b].to === 6 && l7b[b7b].cap === true)) { t7 = false; }
    const l7c: UrMove[] = urLegalMoves([5, 0, 0, 0, 0, 0, 0], p0, 1, 2);
    const b7c: number = urBestIdx([5, 0, 0, 0, 0, 0, 0], p0, 1, l7c, 2);
    if (!(l7c.length === 2 && l7c[b7c].from === 5 && l7c[b7c].to === 7 && l7c[b7c].rose === true)) { t7 = false; }
    const e7: UrAiTurn = urAiTurnP(p0, p0, 2, 0, new UrRng(777));
    if (!(e7.rolled === 1 && e7.lastRoll === 3 && !e7.won && urOffCount(e7.ai) === 6)) { t7 = false; }
    const n7: UrAiTurn = urAiTurnP(p0, p0, 2, 1, new UrRng(2024));
    if (!(n7.rolled === 1 && n7.lastRoll === 3 && !n7.won && urScored(n7.ai) === 0)) { t7 = false; }
    // t8 固定种子整局模拟
    const gA: UrGameResult = urPlayGame(2, 0, 123);
    const gB: UrGameResult = urPlayGame(2, 2, 456);
    const gC: UrGameResult = urPlayGame(1, 0, 789);
    let t8: boolean = gA.winner === 1 && gA.turns > 0 && gA.turns < 600 && gA.rolls > 0 && gB.winner === 2 && gB.turns > 0 && gB.turns < 600 && gC.winner === 1 && gC.turns > 0 && gC.turns < 600;
    console.info('URTEST sims A=' + String(gA.winner) + '/' + String(gA.turns) + '/r' + String(gA.rolls) + ' B=' + String(gB.winner) + '/' + String(gB.turns) + '/r' + String(gB.rolls) + ' C=' + String(gC.winner) + '/' + String(gC.turns) + '/r' + String(gC.rolls));
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('URTEST self=' + (all ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(Date.now() - t0));
    this.testing = false;
  }
}
