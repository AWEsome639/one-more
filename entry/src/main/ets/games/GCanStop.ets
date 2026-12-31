/**
 * #449 停不下来 Can't Stop（两人骰子推进游戏，Sid Sackson 1980 经典机制，原创 ArkTS 实现）
 *
 * 规则（依据 Wikipedia / nordicdicegames 规则页与 ultraboardgames 规则页核对，本应用明确边界）：
 *   · 棋盘 11 条列 c=2..12，列长 len(c)=2*min(c-2,12-c)+3 → 3,5,7,9,11,13,11,9,7,5,3，共 83 格。
 *   · 双方各有标记 marks[玩家][列]（0..len）；某玩家标记到达 len 即占下该列（claimed），对方该列标记清零，该列关闭。
 *   · 每回合掷 4 颗骰子，分两对求和（三种配法，排序去重；如 1,2,3,6 → (3,7),(4,6),(5,5)）。
 *   · 每回合 3 个共用跑者（当回合玩家使用）：某和 s 可走一步 = 有跑者在 s 列且未到顶 → 上爬 1 格；否则若有空闲跑者且 s 列未被占 →
 *     新跑者入场于 marks[玩家][s]+1（无标记则 1）。一对 (s1,s2) 可用 ⇔ 至少一个和能走一步。
 *   · 应用配对：s1≠s2 时两个和都尽量用上（能走就走，不能走就跳过）；s1==s2=s 时对 s 连续走两步（能走多少走多少，至少 1 步才可用）。
 *   · 掷出后全部配对都不可用 → 爆牌：本轮跑者清空，marks 不变，回合结束。
 *   · 随时收手：把跑者所在格记入 marks；跑者在顶格（step==len）即占下该列；先占 3 列者立即胜。
 *   · 难度只改 AI：0 简单（配对随机、50% 随机收手、到顶必停）/ 1 普通（配对按估值最大、到顶或精确爆牌率>60% 收手）/
 *     2 困难（配对按估值最大、以 1296 骰面穷举的再掷期望 EV 与当前收手估值比较决定掷/停）。
 *   · 提示：选配对阶段给最佳配对；掷/停阶段给收手/再掷建议 + 精确爆牌概率；次数 3/2/1。
 *   · 计分：胜 = max(20, 100 + 10×(2 − 电脑已占列数) − 5×提示次数)；负 = 20。
 *   · 日志：CS_START / CS_ROLL / CS_PAIR / CS_STOP / CS_CLAIM / CS_BUST / CS_AI / CS_HINT / CS_END / CSTEST。自测 CSTEST t1..t8。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const CS_N: number = 11;
const CS_TOP: number = 13;

interface CsRunner { col: number; step: number; }
interface CsAiResult { marks: number[][]; dice: number[]; bust: boolean; won: boolean; claimed: number[]; logs: string[]; rolls: number; }
interface CsGameResult { winner: number; turns: number; rolls: number; }

function csLen(c: number): number { const k: number = c <= 7 ? c - 2 : 12 - c; return k * 2 + 3; }
function csHintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
function csZeroRow(): number[] { return [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]; }
function csNewMarks(): number[][] { const a: number[] = []; const b: number[] = []; for (let i = 0; i < CS_N; i++) { a.push(0); b.push(0); } const out: number[][] = []; out.push(a); out.push(b); return out; }
function csCopyMarks(m: number[][]): number[][] { return [m[0].slice(), m[1].slice()]; }
function csCopyRunners(r: CsRunner[]): CsRunner[] { const o: CsRunner[] = []; for (let i = 0; i < r.length; i++) { const x: CsRunner = { col: r[i].col, step: r[i].step }; o.push(x); } return o; }
function csRunnerStr(r: CsRunner[]): string { let s: string = ''; for (let i = 0; i < r.length; i++) { s = s + (i > 0 ? ';' : '') + String(r[i].col) + ':' + String(r[i].step); } return s.length > 0 ? s : '-'; }

class CsRng {
  seed: number = 1;
  constructor(seed: number) {
    let s: number = seed % 4294967296;
    if (s < 0) { s += 4294967296; }
    if (s === 0) { s = 1; }
    this.seed = s;
  }
  next(): number { this.seed = (this.seed * 1664525 + 1013904223) % 4294967296; return this.seed; }
  die(): number { return Math.floor(this.next() / 4294967296 * 6) + 1; }
  chance(): number { return this.next() / 4294967296; }
  pick(n: number): number { const k: number = Math.floor(this.next() / 4294967296 * n); return k < 0 ? 0 : (k >= n ? n - 1 : k); }
}

function csClaimedBy(m: number[][], c: number): number {
  const L: number = csLen(c);
  if (m[0][c - 2] === L) { return 1; }
  if (m[1][c - 2] === L) { return 2; }
  return 0;
}
function csClaimCount(m: number[][], p: number): number {
  let n: number = 0;
  for (let c = 2; c <= 12; c++) { if (csClaimedBy(m, c) === p) { n += 1; } }
  return n;
}
function csRunnerIdx(r: CsRunner[], c: number): number {
  for (let i = 0; i < r.length; i++) { if (r[i].col === c) { return i; } }
  return -1;
}
function csAnyTop(r: CsRunner[]): boolean {
  for (let i = 0; i < r.length; i++) { if (r[i].step === csLen(r[i].col)) { return true; } }
  return false;
}
function csClaimsOfRunners(r: CsRunner[]): number[] {
  const out: number[] = [];
  for (let i = 0; i < r.length; i++) { if (r[i].step === csLen(r[i].col)) { out.push(r[i].col); } }
  return out;
}
function csCanStep(m: number[][], r: CsRunner[], p: number, c: number): boolean {
  const L: number = csLen(c);
  const idx: number = csRunnerIdx(r, c);
  if (idx >= 0) { return r[idx].step < L; }
  if (r.length >= 3) { return false; }
  if (csClaimedBy(m, c) !== 0) { return false; }
  return m[p - 1][c - 2] < L;
}
function csStepRunners(m: number[][], inR: CsRunner[], p: number, c: number): CsRunner[] {
  const r: CsRunner[] = csCopyRunners(inR);
  const idx: number = csRunnerIdx(r, c);
  if (idx >= 0) {
    if (r[idx].step < csLen(c)) { r[idx].step = r[idx].step + 1; }
    return r;
  }
  if (r.length >= 3 || csClaimedBy(m, c) !== 0) { return r; }
  const st: number = m[p - 1][c - 2] + 1;
  const nr: CsRunner = { col: c, step: st };
  r.push(nr);
  return r;
}
function csPairOptions(dice: number[]): number[][] {
  const out: number[][] = [];
  const a0: number = dice[0] + dice[1]; const a1: number = dice[2] + dice[3];
  const b0: number = dice[0] + dice[2]; const b1: number = dice[1] + dice[3];
  const c0: number = dice[0] + dice[3]; const c1: number = dice[1] + dice[2];
  const raw: number[][] = [[a0, a1], [b0, b1], [c0, c1]];
  for (let k = 0; k < 3; k++) {
    let x: number = raw[k][0]; let y: number = raw[k][1];
    if (x > y) { const t: number = x; x = y; y = t; }
    let dup: boolean = false;
    for (let j = 0; j < out.length; j++) { if (out[j][0] === x && out[j][1] === y) { dup = true; } }
    if (!dup) { out.push([x, y]); }
  }
  return out;
}
function csPairUsable(m: number[][], r: CsRunner[], p: number, a: number, b: number): boolean {
  if (a === b) { return csCanStep(m, r, p, a); }
  return csCanStep(m, r, p, a) || csCanStep(m, r, p, b);
}
function csApplyPair(m: number[][], inR: CsRunner[], p: number, a: number, b: number): CsRunner[] {
  let r: CsRunner[] = csCopyRunners(inR);
  if (a === b) {
    if (csCanStep(m, r, p, a)) { r = csStepRunners(m, r, p, a); }
    if (csCanStep(m, r, p, a)) { r = csStepRunners(m, r, p, a); }
  } else {
    if (csCanStep(m, r, p, a)) { r = csStepRunners(m, r, p, a); }
    if (csCanStep(m, r, p, b)) { r = csStepRunners(m, r, p, b); }
  }
  return r;
}
function csApplyStop(inM: number[][], r: CsRunner[], p: number): number[][] {
  const nm: number[][] = csCopyMarks(inM);
  const opp: number = 3 - p;
  for (let i = 0; i < r.length; i++) {
    const c: number = r[i].col; const L: number = csLen(c);
    if (r[i].step === L) { nm[p - 1][c - 2] = L; nm[opp - 1][c - 2] = 0; }
    else if (r[i].step > nm[p - 1][c - 2]) { nm[p - 1][c - 2] = r[i].step; }
  }
  return nm;
}
function csStopValue(m: number[][], r: CsRunner[], p: number): number {
  let claims: number = 0; let frac: number = 0;
  for (let c = 2; c <= 12; c++) {
    const i: number = c - 2; const L: number = csLen(c); const cb: number = csClaimedBy(m, c);
    if (cb === p) { claims += 1; continue; }
    if (cb !== 0) { continue; }
    let st: number = m[p - 1][i];
    const ri: number = csRunnerIdx(r, c);
    if (ri >= 0 && r[ri].step > st) { st = r[ri].step; }
    if (st >= L) { claims += 1; } else { frac += st / L; }
  }
  if (claims >= 3) { return 100000; }
  return 1000 * claims + 100 * frac;
}
function csBestPairIdx(m: number[][], r: CsRunner[], p: number, opts: number[][], ok: boolean[]): number {
  let best: number = -1; let bestV: number = -1;
  for (let k = 0; k < opts.length; k++) {
    if (!ok[k]) { continue; }
    const nr: CsRunner[] = csApplyPair(m, r, p, opts[k][0], opts[k][1]);
    const v: number = csStopValue(m, nr, p);
    if (v > bestV) { bestV = v; best = k; }
  }
  return best;
}
function csBustCount(m: number[][], r: CsRunner[], p: number): number {
  let cnt: number = 0;
  for (let a = 1; a <= 6; a++) { for (let b = 1; b <= 6; b++) { for (let c = 1; c <= 6; c++) { for (let d = 1; d <= 6; d++) {
    const opts: number[][] = csPairOptions([a, b, c, d]);
    let okAny: boolean = false;
    for (let k = 0; k < opts.length; k++) { if (csPairUsable(m, r, p, opts[k][0], opts[k][1])) { okAny = true; } }
    if (!okAny) { cnt += 1; }
  } } } }
  return cnt;
}
function csEvalRoll(m: number[][], r: CsRunner[], p: number): number {
  let cl: number = 0; let fr: number = 0;
  for (let c = 2; c <= 12; c++) {
    const i: number = c - 2; const L: number = csLen(c); const cb: number = csClaimedBy(m, c);
    if (cb === p) { cl += 1; } else if (cb === 0) { fr += m[p - 1][i] / L; }
  }
  const bustVal: number = cl >= 3 ? 100000 : 1000 * cl + 100 * fr;
  let sum: number = 0;
  for (let a = 1; a <= 6; a++) { for (let b = 1; b <= 6; b++) { for (let c = 1; c <= 6; c++) { for (let d = 1; d <= 6; d++) {
    const opts: number[][] = csPairOptions([a, b, c, d]);
    let best: number = -1;
    for (let k = 0; k < opts.length; k++) {
      if (!csPairUsable(m, r, p, opts[k][0], opts[k][1])) { continue; }
      const nr: CsRunner[] = csApplyPair(m, r, p, opts[k][0], opts[k][1]);
      const v: number = csStopValue(m, nr, p);
      if (v > best) { best = v; }
    }
    sum += best < 0 ? bustVal : best;
  } } } }
  return sum / 1296;
}
function csAiTurn(inM: number[][], p: number, diff: number, rng: CsRng): CsAiResult {
  let m: number[][] = csCopyMarks(inM);
  let runners: CsRunner[] = [];
  const logs: string[] = [];
  let dice: number[] = [1, 1, 1, 1];
  let rolls: number = 0; let bust: boolean = false; const claimed: number[] = [];
  while (rolls < 200) {
    dice = [rng.die(), rng.die(), rng.die(), rng.die()];
    rolls += 1;
    logs.push('CS_ROLL by=' + String(p) + ' dice=' + String(dice[0]) + ',' + String(dice[1]) + ',' + String(dice[2]) + ',' + String(dice[3]) + ' diff=' + String(diff));
    const opts: number[][] = csPairOptions(dice);
    const ok: boolean[] = [];
    let usableCount: number = 0;
    for (let k = 0; k < opts.length; k++) { const u: boolean = csPairUsable(m, runners, p, opts[k][0], opts[k][1]); ok.push(u); if (u) { usableCount += 1; } }
    if (usableCount === 0) { logs.push('CS_BUST by=' + String(p)); bust = true; break; }
    let idx: number = 0;
    if (diff <= 0) {
      const pick: number = rng.pick(usableCount); let seen: number = 0;
      for (let k = 0; k < opts.length; k++) { if (ok[k]) { if (seen === pick) { idx = k; } seen += 1; } }
    } else {
      idx = csBestPairIdx(m, runners, p, opts, ok);
    }
    const s1: number = opts[idx][0]; const s2: number = opts[idx][1];
    runners = csApplyPair(m, runners, p, s1, s2);
    logs.push('CS_PAIR by=' + String(p) + ' sums=' + String(s1) + ',' + String(s2) + ' runners=' + csRunnerStr(runners));
    let stopNow: boolean = false;
    if (csAnyTop(runners)) { stopNow = true; }
    else if (diff <= 0) { stopNow = rng.chance() < 0.5; }
    else if (diff === 1) { const bc: number = csBustCount(m, runners, p); stopNow = bc * 100 > 60 * 1296; }
    else {
      const sv: number = csStopValue(m, runners, p);
      const ev: number = csEvalRoll(m, runners, p);
      stopNow = sv >= 100000 || ev <= sv;
      logs.push('CS_AI diff=' + String(diff) + ' stop=' + String(Math.round(sv)) + ' ev=' + String(Math.round(ev * 10) / 10) + ' roll=' + (stopNow ? '0' : '1'));
    }
    if (stopNow) { break; }
  }
  if (!bust) {
    const cl: number[] = csClaimsOfRunners(runners);
    for (let i = 0; i < cl.length; i++) { claimed.push(cl[i]); }
    m = csApplyStop(m, runners, p);
    for (let i = 0; i < claimed.length; i++) { logs.push('CS_CLAIM by=' + String(p) + ' col=' + String(claimed[i])); }
    logs.push('CS_STOP by=' + String(p) + ' claims=' + (claimed.length > 0 ? claimed.join(',') : '-') + ' rolls=' + String(rolls));
  }
  const won: boolean = !bust && csClaimCount(m, p) >= 3;
  return { marks: m, dice: dice, bust: bust, won: won, claimed: claimed, logs: logs, rolls: rolls };
}
function csPlayGame(d1: number, d2: number, seed: number): CsGameResult {
  const rng: CsRng = new CsRng(seed);
  let m: number[][] = csNewMarks();
  let p: number = 1; let turns: number = 0; let rolls: number = 0; let winner: number = 0;
  while (turns < 300 && winner === 0) {
    const diff: number = p === 1 ? d1 : d2;
    const res: CsAiResult = csAiTurn(m, p, diff, rng);
    m = res.marks; rolls += res.rolls;
    if (res.won) { winner = p; }
    turns += 1; p = 3 - p;
  }
  return { winner: winner, turns: turns, rolls: rolls };
}

@Component
export struct GCanStop {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private marksYou: number[] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
  @State private marksAi: number[] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
  @State private rCols: number[] = [];
  @State private rSteps: number[] = [];
  @State private dice: number[] = [];
  @State private pairA: number[] = [];
  @State private pairB: number[] = [];
  @State private pairOk: boolean[] = [];
  @State private hintPair: number = -1;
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
  private rng: CsRng = new CsRng(1);
  private turns: number = 0;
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
  private cols(): number[] { const out: number[] = []; for (let c = 2; c <= 12; c++) { out.push(c); } return out; }
  private slotLevels(): number[] { const out: number[] = []; for (let lv = CS_TOP; lv >= 1; lv--) { out.push(lv); } return out; }

  private curMarks(): number[][] { return [this.marksYou.slice(), this.marksAi.slice()]; }
  private curRunners(): CsRunner[] {
    const out: CsRunner[] = [];
    for (let i = 0; i < this.rCols.length; i++) { const x: CsRunner = { col: this.rCols[i], step: this.rSteps[i] }; out.push(x); }
    return out;
  }
  private setMarks(m: number[][]): void { this.marksYou = m[0].slice(); this.marksAi = m[1].slice(); }
  private setRunners(r: CsRunner[]): void {
    const c: number[] = []; const s: number[] = [];
    for (let i = 0; i < r.length; i++) { c.push(r[i].col); s.push(r[i].step); }
    this.rCols = c; this.rSteps = s;
  }
  private clearPairs(): void { this.pairA = []; this.pairB = []; this.pairOk = []; }

  private reset(): void {
    this.diff = GameDiff.of('cantstop');
    let sd: number = Date.now() % 2147483647;
    if (sd <= 0) { sd += 2147483647; }
    this.seed = sd;
    this.rng = new CsRng(sd);
    this.marksYou = csZeroRow(); this.marksAi = csZeroRow();
    this.rCols = []; this.rSteps = []; this.dice = []; this.clearPairs();
    this.hintPair = -1; this.phase = 0; this.over = false; this.winner = 0;
    this.hintsLeft = csHintsOf(this.diff); this.hintUsed = 0; this.turns = 0;
    this.showHelp = false;
    this.startedAt = Date.now(); this.aiToken += 1; this.tickN += 1;
    this.msg = TG('请先掷骰。');
    console.info('CS_START diff=' + String(this.diff) + ' seed=' + String(this.seed) + ' hints=' + String(this.hintsLeft));
  }

  private statusLine(): string {
    if (this.over) { return this.winner === 1 ? TG('你赢了！') : TG('电脑赢了本局'); }
    if (this.phase === 3) { return TG('电脑的回合'); }
    return TG('你的回合');
  }

  private applyPair(idx: number): void {
    if (this.over || this.phase !== 1 || idx < 0 || idx >= this.pairA.length || !this.pairOk[idx]) { return; }
    const m: number[][] = this.curMarks();
    const s1: number = this.pairA[idx]; const s2: number = this.pairB[idx];
    const nr: CsRunner[] = csApplyPair(m, this.curRunners(), 1, s1, s2);
    this.setRunners(nr);
    console.info('CS_PAIR by=1 idx=' + String(idx + 1) + ' sums=' + String(s1) + ',' + String(s2) + ' runners=' + csRunnerStr(nr));
    this.hintPair = -1; this.phase = 2; this.tickN += 1; this.msg = '';
    Haptics.tap();
  }

  private startAiTimer(): void {
    const token: number = this.aiToken;
    setTimeout(() => { this.aiPlay(token); }, 750);
  }

  private doRoll(): void {
    if (this.over || (this.phase !== 0 && this.phase !== 2)) { return; }
    const wasDecide: boolean = this.phase === 2;
    const d: number[] = [this.rng.die(), this.rng.die(), this.rng.die(), this.rng.die()];
    this.dice = d; this.hintPair = -1;
    const m: number[][] = this.curMarks();
    const runners: CsRunner[] = wasDecide ? this.curRunners() : [];
    console.info('CS_ROLL by=1 dice=' + String(d[0]) + ',' + String(d[1]) + ',' + String(d[2]) + ',' + String(d[3]) + ' decide=' + (wasDecide ? '1' : '0'));
    const opts: number[][] = csPairOptions(d);
    const ok: boolean[] = []; const pa: number[] = []; const pb: number[] = [];
    let usable: number = 0;
    for (let k = 0; k < opts.length; k++) {
      const u: boolean = csPairUsable(m, runners, 1, opts[k][0], opts[k][1]);
      ok.push(u); pa.push(opts[k][0]); pb.push(opts[k][1]);
      if (u) { usable += 1; }
    }
    this.pairA = pa; this.pairB = pb; this.pairOk = ok;
    if (usable === 0) {
      this.phase = 1; this.tickN += 1; this.msg = TG('没有可用的配对——爆牌！'); Haptics.tick();
      console.info('CS_BUST by=1');
      const token: number = this.aiToken;
      setTimeout(() => {
        if (token !== this.aiToken || this.over || this.phase !== 1) { return; }
        this.setRunners([]); this.clearPairs();
        if (this.msg === TG('没有可用的配对——爆牌！')) { this.msg = TG('爆牌了！这一轮进度全没了。'); }
        this.phase = 3; this.tickN += 1; this.startAiTimer();
      }, 900);
      return;
    }
    if (usable === 1) {
      let idx: number = 0;
      for (let k = 0; k < opts.length; k++) { if (ok[k]) { idx = k; } }
      this.phase = 1;
      this.applyPair(idx);
      return;
    }
    this.phase = 1; this.tickN += 1; this.msg = TG('选择一组配对');
  }

  private doStop(): void {
    if (this.over || this.phase !== 2) { return; }
    const m: number[][] = this.curMarks(); const runners: CsRunner[] = this.curRunners();
    const claimed: number[] = csClaimsOfRunners(runners);
    const nm: number[][] = csApplyStop(m, runners, 1);
    this.setMarks(nm); this.setRunners([]); this.clearPairs();
    this.turns += 1;
    console.info('CS_STOP by=1 claims=' + (claimed.length > 0 ? claimed.join(',') : '-') + ' turns=' + String(this.turns));
    for (let i = 0; i < claimed.length; i++) { console.info('CS_CLAIM by=1 col=' + String(claimed[i])); }
    if (csClaimCount(nm, 1) >= 3) { this.finish(1); return; }
    if (claimed.length > 0) { this.msg = TG2('你占了 {0} 号列！', String(claimed[claimed.length - 1])); }
    else { this.msg = TG('你收手了，进度已落袋。'); }
    this.phase = 3; this.tickN += 1; Haptics.tap();
    this.startAiTimer();
  }

  private aiPlay(token: number): void {
    if (token !== this.aiToken || this.over || this.phase !== 3) { return; }
    const m: number[][] = this.curMarks();
    const res: CsAiResult = csAiTurn(m, 2, this.diff, this.rng);
    for (let i = 0; i < res.logs.length; i++) { console.info(res.logs[i]); }
    this.setMarks(res.marks); this.setRunners([]); this.clearPairs();
    this.dice = res.dice; this.turns += 1;
    if (res.won) { this.phase = 0; this.finish(2); return; }
    if (res.bust) { this.msg = TG('电脑爆牌了，这一轮进度全没了。'); }
    else if (res.claimed.length > 0) { this.msg = TG2('电脑占了 {0} 号列。', String(res.claimed[res.claimed.length - 1])); }
    else { this.msg = TG('电脑收手了。'); }
    this.phase = 0; this.tickN += 1;
  }

  private finish(w: number): void {
    if (this.over) { return; }
    this.over = true; this.winner = w; this.phase = 4;
    const aiCols: number = csClaimCount(this.curMarks(), 2);
    let score: number = 20;
    if (w === 1) {
      const s: number = 100 + 10 * (2 - aiCols) - 5 * this.hintUsed;
      score = s < 20 ? 20 : s;
      this.msg = TG('你赢下了三列，停得漂亮！🎉');
    } else {
      this.msg = TG('电脑抢先占了三列。');
    }
    this.tickN += 1;
    console.info('CS_END score=' + String(score) + ' winner=' + String(w) + ' hints=' + String(this.hintUsed) + ' turns=' + String(this.turns) + ' diff=' + String(this.diff));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'cantstop', solved: w === 1, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || this.phase === 3 || this.phase === 4) { return; }
    if (this.phase === 0) { this.msg = TG('请先掷骰。'); this.tickN += 1; return; }
    if (this.hintsLeft <= 0) { this.msg = TG('提示次数用完了，靠你自己啦！'); this.tickN += 1; console.info('CS_HINT none'); return; }
    const m: number[][] = this.curMarks();
    if (this.phase === 1) {
      if (this.pairA.length === 0) { return; }
      let best: number = -1; let bestV: number = -1;
      for (let j = 0; j < this.pairA.length; j++) {
        if (!this.pairOk[j]) { continue; }
        const nr: CsRunner[] = csApplyPair(m, this.curRunners(), 1, this.pairA[j], this.pairB[j]);
        const v: number = csStopValue(m, nr, 1);
        if (v > bestV) { bestV = v; best = j; }
      }
      if (best < 0) { return; }
      this.hintsLeft -= 1; this.hintUsed += 1; this.hintPair = best;
      this.msg = TG2('建议配对 {0}。', '#' + String(best + 1) + ' ' + String(this.pairA[best]) + ' · ' + String(this.pairB[best]));
      console.info('CS_HINT phase=choose pair=' + String(best + 1) + ' sums=' + String(this.pairA[best]) + ',' + String(this.pairB[best]) + ' hintsLeft=' + String(this.hintsLeft));
    } else {
      const r: CsRunner[] = this.curRunners();
      const sv: number = csStopValue(m, r, 1);
      const ev: number = csEvalRoll(m, r, 1);
      const bc: number = csBustCount(m, r, 1);
      const pct: number = Math.round(bc * 100 / 1296);
      this.hintsLeft -= 1; this.hintUsed += 1;
      if (sv >= ev || sv >= 100000) {
        this.msg = TG('现在收手更稳：先把进度落袋。') + ' ' + TG2('爆牌概率 {0}%', String(pct));
      } else {
        this.msg = TG2('可以再掷一次：爆牌概率 {0}%。', String(pct));
      }
      console.info('CS_HINT phase=decide stop=' + String(Math.round(sv)) + ' ev=' + String(Math.round(ev * 10) / 10) + ' bust=' + String(bc) + ' hintsLeft=' + String(this.hintsLeft));
    }
    this.tickN += 1; Haptics.tap();
  }

  private rStepAt(c: number): number {
    for (let i = 0; i < this.rCols.length; i++) { if (this.rCols[i] === c) { return this.rSteps[i]; } }
    return -1;
  }
  private cellColor(c: number, level: number): string {
    const i: number = c - 2; const L: number = csLen(c);
    if (this.marksYou[i] === L) { return '#1D4ED8'; }
    if (this.marksAi[i] === L) { return '#BE123C'; }
    if (this.rStepAt(c) === level) { return '#2563EB'; }
    if (this.marksYou[i] >= level) { return '#93C5FD'; }
    if (this.marksAi[i] >= level) { return '#FDA4AF'; }
    return this.theme.surfaceAlt;
  }
  private isRunnerCell(c: number, level: number): boolean { return this.rStepAt(c) === level; }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_cantstop')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('停不下来')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
            Text(TG('先占 3 列者胜')).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }
          .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('掷四颗骰子，两列齐爬；见好就收，先占三列者胜！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Text(this.statusLine()).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).textAlign(TextAlign.Center).maxLines(1).width('100%')

          Row({ space: 4 }) {
            Text(TG2('你 {0} 列', String(csClaimCount(this.curMarks(), 1)))).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            Text('·').fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            Text(TG2('电脑 {0} 列', String(csClaimCount(this.curMarks(), 2)))).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }
          .width('100%').justifyContent(FlexAlign.Center)

          Text(this.msg).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(2).textAlign(TextAlign.Center).width('100%').height(44)

          Row({ space: 8 }) {
            ForEach(this.range(4), (k: number) => {
              Column() {
                Text(this.dice.length > k ? String(this.dice[k]) : '·').fontSize(22).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
              }
              .width(40).height(40).justifyContent(FlexAlign.Center).backgroundColor(this.theme.surfaceAlt).borderRadius(9).border({ width: 1, color: '#00000022' })
            }, (k: number) => 'd' + String(k) + '_' + String(this.tickN))
          }
          .width('100%').justifyContent(FlexAlign.Center)

          Column() {
            Row({ space: 6 }) {
              ForEach(this.range(this.pairA.length), (j: number) => {
                Button('#' + String(j + 1) + '  ' + String(this.pairA[j]) + ' · ' + String(this.pairB[j]))
                  .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk())
                  .backgroundColor(this.hintPair === j && this.phase === 1 ? '#93C5FD' : this.theme.surfaceAlt)
                  .height(34).padding({ left: 2, right: 2 }).layoutWeight(1)
                  .enabled(this.phase === 1 && !this.over && this.pairOk[j])
                  .onClick(() => { this.applyPair(j); })
              }, (j: number) => 'p' + String(j) + '_' + String(this.tickN))
            }
            .width('100%').direction(Direction.Ltr)
          }
          .width('100%').height(38).justifyContent(FlexAlign.Center)

          Row({ space: Space.xs }) {
            Button(this.phase === 2 ? TG('再掷一次') : TG('掷骰')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#2563EB').height(40).layoutWeight(1)
              .enabled((this.phase === 0 || this.phase === 2) && !this.over)
              .onClick(() => { this.doRoll(); })
            Button(TG('停手')).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor('#D97706').height(40).layoutWeight(1)
              .enabled(this.phase === 2 && !this.over)
              .onClick(() => { this.doStop(); })
          }
          .width('100%')

          Row({ space: Space.xs }) {
            Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold).padding({ left: 2, right: 2 })
              .backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .enabled(!this.over && this.phase !== 3)
              .onClick(() => { this.hint(); })
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.reset(); })
            Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor(Palette.violet).height(34).layoutWeight(1)
              .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
          }
          .width('100%')

          Row({ space: 3 }) {
            ForEach(this.cols(), (c: number) => {
              Column({ space: 2 }) {
                Text(String(c)).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(1)
                ForEach(this.slotLevels(), (lv: number) => {
                  if (lv <= csLen(c)) {
                    Row().width(26).height(12).borderRadius(3).backgroundColor(this.cellColor(c, lv)).border({ width: this.isRunnerCell(c, lv) ? 2 : 0, color: '#F59E0B' })
                  } else {
                    Row().width(26).height(12)
                  }
                }, (lv: number) => 's' + String(c) + '_' + String(lv) + '_' + String(this.tickN))
              }
              .alignItems(HorizontalAlign.Center)
            }, (c: number) => 'c' + String(c) + '_' + String(this.tickN))
          }
          .width('100%').justifyContent(FlexAlign.Center).direction(Direction.Ltr).padding({ top: 6, bottom: 6, left: 4, right: 4 }).backgroundColor(this.theme.surface).borderRadius(12)

          if (this.showHelp) {
            Text(TG('规则：棋盘有 2 到 12 共 11 条列，长度依次是 3、5、7、9、11、13、11、9、7、5、3 格。每回合掷四颗骰子，把它们分成两对，两对的和就是这一步要爬的列。每回合有三个跑者：某列已有你的跑者就把它向上爬一格；没有就从你标记的上一格入场（没有标记则从底格）；两对和相同，该列跑者一次爬两格。选好配对后能用的点数都要用上；只要至少一对能用就可以继续。你可以随时收手，把跑者所在格记成你的标记；跑者到达列顶时收手就占下该列，其他人在该列的标记作废，先占三列者胜。掷出后所有配对都无法移动任何跑者就爆牌，本轮进度清零。提示会给出配对建议或爆牌概率，用一次提示 −5 分，最低 20 分。'))
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(16)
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
    // t1 列长
    let t1: boolean = csLen(2) === 3 && csLen(3) === 5 && csLen(4) === 7 && csLen(5) === 9 && csLen(6) === 11 && csLen(7) === 13 && csLen(8) === 11 && csLen(9) === 9 && csLen(10) === 7 && csLen(11) === 5 && csLen(12) === 3;
    let tot: number = 0;
    for (let c = 2; c <= 12; c++) { tot += csLen(c); }
    if (tot !== 83) { t1 = false; }
    // t2 配对去重
    const o1: number[][] = csPairOptions([1, 2, 3, 6]);
    const o2: number[][] = csPairOptions([6, 6, 6, 6]);
    const o3: number[][] = csPairOptions([1, 1, 2, 2]);
    let t2: boolean = o1.length === 3 && o1[0][0] === 3 && o1[0][1] === 9 && o1[1][0] === 4 && o1[1][1] === 8 && o1[2][0] === 5 && o1[2][1] === 7;
    if (o2.length !== 1 || o2[0][0] !== 12 || o2[0][1] !== 12) { t2 = false; }
    if (o3.length !== 2 || o3[0][0] !== 2 || o3[0][1] !== 4 || o3[1][0] !== 3 || o3[1][1] !== 3) { t2 = false; }
    // t3 同和爬 2 格
    const m3: number[][] = csNewMarks();
    const r3a: CsRunner[] = csApplyPair(m3, [], 1, 7, 7);
    let t3: boolean = r3a.length === 1 && r3a[0].col === 7 && r3a[0].step === 2;
    m3[0][5] = 4;
    const r3b: CsRunner[] = csApplyPair(m3, [], 1, 7, 7);
    if (!(r3b.length === 1 && r3b[0].step === 6)) { t3 = false; }
    const m3c: number[][] = csNewMarks();
    m3c[0][0] = 2;
    const r3c: CsRunner[] = csApplyPair(m3c, [], 1, 2, 2);
    if (!(r3c.length === 1 && r3c[0].step === 3 && csClaimsOfRunners(r3c).length === 1)) { t3 = false; }
    // t4 标记上一格入场 / 两对都用 / 3 跑者上限
    const m4: number[][] = csNewMarks();
    m4[0][5] = 4;
    const r4a: CsRunner[] = csApplyPair(m4, [], 1, 4, 9);
    let t4: boolean = r4a.length === 2 && r4a[0].col === 4 && r4a[0].step === 1 && r4a[1].col === 9 && r4a[1].step === 1;
    const r4b: CsRunner[] = csApplyPair(m4, r4a, 1, 4, 10);
    if (!(r4b.length === 3 && r4b[0].step === 2 && r4b[2].col === 10 && r4b[2].step === 1)) { t4 = false; }
    if (csPairUsable(m4, r4b, 1, 5, 11)) { t4 = false; }
    const r4c: CsRunner[] = csApplyPair(m4, r4b, 1, 4, 12);
    if (!(r4c.length === 3 && r4c[0].step === 3)) { t4 = false; }
    // t5 收手占列/清对方/关列
    const m5: number[][] = csNewMarks();
    m5[0][0] = 2; m5[1][0] = 1;
    const none5: CsRunner[] = [];
    const r5: CsRunner[] = csApplyPair(m5, none5, 1, 2, 3);
    const t5a: boolean = r5.length === 2 && r5[0].step === 3 && csClaimsOfRunners(r5).length === 1 && csClaimsOfRunners(r5)[0] === 2;
    let t5: boolean = t5a;
    const nm5: number[][] = csApplyStop(m5, r5, 1);
    const t5b: boolean = csClaimedBy(nm5, 2) === 1 && csClaimCount(nm5, 1) === 1 && nm5[1][0] === 0 && nm5[0][1] === 1 && !csCanStep(nm5, [], 1, 2);
    if (!t5b) { t5 = false; }
    const m5b: number[][] = csNewMarks();
    m5b[0][4] = 11; m5b[0][6] = 11;
    const r5b: CsRunner[] = [{ col: 2, step: 3 }, { col: 4, step: 7 }];
    const nm5b: number[][] = csApplyStop(m5b, r5b, 1);
    const t5c: boolean = csClaimCount(nm5b, 1) === 4 && csClaimedBy(nm5b, 2) === 1 && csClaimedBy(nm5b, 4) === 1;
    if (!t5c) { t5 = false; }
    // t6 精确爆牌计数
    const m6: number[][] = csNewMarks();
    const r6a: CsRunner[] = [{ col: 2, step: 1 }, { col: 3, step: 1 }, { col: 4, step: 1 }];
    const bustA: number = csBustCount(m6, r6a, 1);
    const bust0: number = csBustCount(m6, [], 1);
    const m6b: number[][] = csNewMarks();
    for (let c = 2; c <= 12; c++) { if (c !== 7) { m6b[1][c - 2] = csLen(c); } }
    const bust7: number = csBustCount(m6b, [], 1);
    const t6: boolean = bust0 === 0 && bustA === 620 && bust7 === 462;
    // t7 AI 决策/确定性
    const m7: number[][] = csNewMarks();
    m7[0][4] = 11; m7[0][6] = 11;
    const r7: CsRunner[] = [{ col: 7, step: 13 }];
    let t7: boolean = csStopValue(m7, r7, 1) >= 100000;
    const m7b: number[][] = csNewMarks();
    const r7b: CsRunner[] = [{ col: 2, step: 2 }];
    const opts7: number[][] = csPairOptions([1, 1, 3, 3]);
    const ok7: boolean[] = [csPairUsable(m7b, r7b, 1, opts7[0][0], opts7[0][1]), csPairUsable(m7b, r7b, 1, opts7[1][0], opts7[1][1])];
    if (!(opts7.length === 2 && opts7[0][0] === 2 && opts7[0][1] === 6 && csBestPairIdx(m7b, r7b, 1, opts7, ok7) === 0)) { t7 = false; }
    const r7c: CsRunner[] = csApplyPair(m7b, r7b, 1, 2, 6);
    if (!(r7c.length === 2 && r7c[0].step === 3 && r7c[1].col === 6 && r7c[1].step === 1)) { t7 = false; }
    const m7d: number[][] = csNewMarks();
    const r7d: CsRunner[] = [{ col: 2, step: 1 }, { col: 3, step: 1 }, { col: 7, step: 13 }];
    const bustD: number = csBustCount(m7d, r7d, 1);
    if (!(bustD === 881 && bustD * 100 > 60 * 1296 && bustA * 100 <= 60 * 1296)) { t7 = false; }
    const g1: CsRng = new CsRng(42); const g2: CsRng = new CsRng(42);
    for (let k = 0; k < 8; k++) { if (g1.next() !== g2.next()) { t7 = false; } }
    // t8 确定性 AI 单回合（轻量：简单/普通，不进整局 EV 模拟）
    const e1: CsAiResult = csAiTurn(csNewMarks(), 2, 0, new CsRng(777));
    const e2: CsAiResult = csAiTurn(csNewMarks(), 2, 0, new CsRng(777));
    const n1: CsAiResult = csAiTurn(csNewMarks(), 1, 1, new CsRng(2024));
    let t8: boolean = e1.rolls === 3 && !e1.bust && e1.claimed.length === 0 && e1.dice[0] === 4 && e1.dice[1] === 3 && e1.dice[2] === 3 && e1.dice[3] === 5 && e1.rolls === e2.rolls && e1.dice[0] === e2.dice[0] && e1.dice[3] === e2.dice[3];
    if (!(n1.rolls === 6 && !n1.bust && n1.claimed.length === 1 && n1.claimed[0] === 11 && n1.dice[0] === 2 && n1.dice[3] === 3 && csClaimCount(n1.marks, 1) === 1)) { t8 = false; }
    console.info('CSTEST e1=' + String(e1.rolls) + '/d' + String(e1.dice[0]) + String(e1.dice[1]) + String(e1.dice[2]) + String(e1.dice[3]) + ' n1=' + String(n1.rolls) + '/c' + String(n1.claimed.length) + ' t5=' + String(t5a) + String(t5b) + String(t5c) + '/s' + String(r5[0].step) + '/c' + String(csClaimCount(nm5b, 1)));
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('CSTEST self=' + (all ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' bustA=' + String(bustA) + ' bust7=' + String(bust7) + ' ms=' + String(Date.now() - t0));
    this.testing = false;
  }
}
