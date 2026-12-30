/**
 * #446 光墙竞速 Light Trails（经典实时光墙对战，原创原生实现）
 *
 * 规则（依据 Wikipedia Surround / Achtung, die Kurve! 传统规则，本应用明确边界）：
 *   · 21×21 场地。2–4 名玩家（你 + 1–3 台电脑，人数在界面可选）。四角对称出生点：左上朝右 / 右上朝下 / 右下朝左 / 左下朝上；
 *     2 人用一对对角（左上+右下）；每局按 (局号-1)%n 轮换座位抵消位置偏差。每名玩家控制一个光点，
 *     每拍所有存活光点同时前进一格，走过（含当前头格）的格子留下永久光墙。
 *   · 方向键转向（上/下/左/右），不能原地掉头（反向输入被拒绝并提示）。
 *   · 出局判定（同一拍同时结算）：目标格出界（撞边界）；目标格在拍开始前已被任何光墙或任何存活头格占据
 *     （撞光墙，含自己的）；两个及以上光点的目标格相同（迎头相撞）。出局者光墙保留在场上，不再移动。
 *   · 每拍之后存活 1 人 → 其赢下本局、积分 +1；存活 0 人 → 本局平局重赛（不加分、局号不变）；
 *     先赢 3 局者赢得整场。单局 400 拍仍未分出胜负判平局重赛（保险）。
 *   · 节拍间隔：起始 200ms，每 8 拍减少 5ms，最低 95ms（越走越快）。
 *   · 难度（GameDiff.of('light_trails')，只影响电脑走位，不作弊，只读公开棋盘）：
 *     简单 = 安全候选里随机；普通 = 洪水填充可达空格最大 + 保持直行 +0.5 − 对手直行格冲突 −12；
 *     困难 = 普通 + 两层评估（自己吃到的空间 − 0.55×对手最佳可得空间）。
 *     普通/困难 每个安全候选加 rng×0.6 噪声：打破对称局面的唯一最优死循环（4 人同归于尽无限重赛），也带来走位变化。
 *   · 得分：赢得整场 100；未赢 = 20 + 15 × 你的局分（0→20、1→35、2→50）。
 *   · 日志：LT_START / LT_DIR / LT_CRASH / LT_ROUND / LT_MATCH / LT_AI / LTTEST。
 *   · 自测：LTTEST t1..t8（前 7 项同步，t8 整场模拟异步执行避免主线程冻结）。参考原型 out/verify/rc791/lt_ref.cjs。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

const LT_N: number = 21;
const LT_CELLS: number = 441;
const LT_TARGET: number = 3;
const LT_MAX_TICKS: number = 400;
const LT_MAX_TOTAL: number = 20000;
const LT_DR: number[] = [-1, 0, 1, 0];
const LT_DC: number[] = [0, 1, 0, -1];
const LT_SLOT_R: number[] = [2, 2, 18, 18];
const LT_SLOT_C: number[] = [2, 18, 18, 2];
const LT_SLOT_D: number[] = [1, 2, 3, 0];
const LT_NOISE: number = 0.6;
const LT_COLORS: string[] = ['#22D3EE', '#F472B6', '#FACC15', '#4ADE80'];
const LT_TRAIL_COLORS: string[] = ['#0891B2', '#DB2777', '#CA8A04', '#16A34A'];

interface LtState {
  grid: number[];
  hr: number[];
  hc: number[];
  hd: number[];
  alive: number[];
}

interface LtStepRes { deadMask: number; reason: number[]; }
interface LtSim { winner: number; rounds: number; ticks: number; pts: number[]; ok: boolean; }
interface LtAudit { violations: number; ticks: number; }

class LtRng {
  private s: number = 1;
  constructor(seed: number) {
    let v: number = Math.floor(Math.abs(seed)) % 4294967296;
    if (v === 0) { v = 1; }
    this.s = v;
  }
  next(): number {
    let x: number = this.s | 0;
    x = x ^ (x << 13);
    x = x ^ (x >>> 17);
    x = x ^ (x << 5);
    const u: number = x >>> 0;
    this.s = u === 0 ? 1 : u;
    return (this.s % 100000) / 100000;
  }
  int(n: number): number {
    const v: number = Math.floor(this.next() * n);
    return v >= n ? n - 1 : v;
  }
}

function ltInterval(tick: number): number {
  const v: number = 200 - 5 * Math.floor(tick / 8);
  return v < 95 ? 95 : v;
}

function ltScore(won: boolean, myPts: number): number {
  return won ? 100 : 20 + 15 * myPts;
}

function ltSlots(n: number): number[] {
  if (n === 2) { return [0, 2]; }
  if (n === 3) { return [0, 1, 2]; }
  return [0, 1, 2, 3];
}

/** 四角对称出生点（顺时针）：槽 0 左上(2,2)朝右、槽 1 右上(2,18)朝下、槽 2 右下(18,18)朝左、槽 3 左下(18,2)朝上。
 *  2 人用对角的槽 0+2；每局按 rot=(局号-1)%n 轮换座位，抵消位置偏差。 */
function ltInitRound(n: number, rot: number): LtState {
  const grid: number[] = [];
  for (let i = 0; i < LT_CELLS; i++) { grid.push(0); }
  const hr: number[] = [-1, -1, -1, -1];
  const hc: number[] = [-1, -1, -1, -1];
  const hd: number[] = [0, 0, 0, 0];
  const alive: number[] = [0, 0, 0, 0];
  const sl: number[] = ltSlots(n);
  for (let p = 0; p < n && p < 4; p++) {
    const s: number = sl[(p + rot) % n];
    hr[p] = LT_SLOT_R[s];
    hc[p] = LT_SLOT_C[s];
    hd[p] = LT_SLOT_D[s];
    grid[hr[p] * LT_N + hc[p]] = p + 1;
    alive[p] = 1;
  }
  return { grid: grid, hr: hr, hc: hc, hd: hd, alive: alive };
}

function ltAliveCount(st: LtState): number {
  let n: number = 0;
  for (let p = 0; p < 4; p++) { if (st.alive[p] === 1) { n++; } }
  return n;
}

function ltStep(st: LtState): LtStepRes {
  const reason: number[] = [-1, -1, -1, -1];
  const tr: number[] = [-1, -1, -1, -1];
  const tc: number[] = [-1, -1, -1, -1];
  const cand: number[] = [0, 0, 0, 0];
  const g: number[] = st.grid;
  for (let p = 0; p < 4; p++) {
    if (st.alive[p] !== 1) { continue; }
    const r: number = st.hr[p] + LT_DR[st.hd[p]];
    const c: number = st.hc[p] + LT_DC[st.hd[p]];
    tr[p] = r; tc[p] = c;
    if (r < 0 || r >= LT_N || c < 0 || c >= LT_N) { reason[p] = 0; continue; }
    if (g[r * LT_N + c] !== 0) { reason[p] = 1; continue; }
    cand[p] = 1;
  }
  for (let a = 0; a < 4; a++) {
    if (cand[a] !== 1) { continue; }
    for (let b = a + 1; b < 4; b++) {
      if (cand[b] !== 1) { continue; }
      if (tr[a] === tr[b] && tc[a] === tc[b]) { reason[a] = 2; reason[b] = 2; }
    }
  }
  let mask: number = 0;
  for (let p = 0; p < 4; p++) {
    if (st.alive[p] !== 1) { continue; }
    if (reason[p] >= 0) { st.alive[p] = 0; mask += (1 << p); }
  }
  for (let p = 0; p < 4; p++) {
    if (reason[p] < 0 && tr[p] >= 0) {
      st.hr[p] = tr[p]; st.hc[p] = tc[p];
      g[tr[p] * LT_N + tc[p]] = p + 1;
    }
  }
  return { deadMask: mask, reason: reason };
}

/** 从 (sr,sc) 出发（该格视为已占据/墙），统计四邻可达空格总数。复用戳数组+队列，避免每次分配 441 长数组 */
const LT_SEEN: number[] = [];
const LT_QR: number[] = [];
const LT_QC: number[] = [];
for (let i = 0; i < LT_CELLS; i++) { LT_SEEN.push(0); LT_QR.push(0); LT_QC.push(0); }
let ltSeenGen: number = 0;

function ltFlood(g: number[], sr: number, sc: number): number {
  ltSeenGen += 1;
  if (ltSeenGen > 2000000000) {
    ltSeenGen = 1;
    for (let i = 0; i < LT_CELLS; i++) { LT_SEEN[i] = 0; }
  }
  const gen: number = ltSeenGen;
  let head: number = 0;
  let tail: number = 0;
  for (let k = 0; k < 4; k++) {
    const r: number = sr + LT_DR[k];
    const c: number = sc + LT_DC[k];
    if (r >= 0 && r < LT_N && c >= 0 && c < LT_N && g[r * LT_N + c] === 0) {
      const idx: number = r * LT_N + c;
      if (LT_SEEN[idx] !== gen) {
        LT_SEEN[idx] = gen;
        LT_QR[tail] = r;
        LT_QC[tail] = c;
        tail++;
      }
    }
  }
  let cnt: number = 0;
  while (head < tail) {
    const r: number = LT_QR[head];
    const c: number = LT_QC[head];
    head++;
    cnt++;
    for (let k = 0; k < 4; k++) {
      const nr: number = r + LT_DR[k];
      const nc: number = c + LT_DC[k];
      if (nr >= 0 && nr < LT_N && nc >= 0 && nc < LT_N) {
        const idx: number = nr * LT_N + nc;
        if (LT_SEEN[idx] !== gen && g[idx] === 0) {
          LT_SEEN[idx] = gen;
          LT_QR[tail] = nr;
          LT_QC[tail] = nc;
          tail++;
        }
      }
    }
  }
  return cnt;
}

function ltSafeAt(g: number[], r: number, c: number): boolean {
  return r >= 0 && r < LT_N && c >= 0 && c < LT_N && g[r * LT_N + c] === 0;
}

function ltChooseDir(st: LtState, p: number, level: number, rng: LtRng): number {
  const d: number = st.hd[p];
  const c0: number = d;
  const c1: number = (d + 1) % 4;
  const c2: number = (d + 3) % 4;
  const cands: number[] = [c0, c1, c2];
  const tr: number[] = [-1, -1, -1];
  const tc: number[] = [-1, -1, -1];
  const safe: boolean[] = [false, false, false];
  let safeCount: number = 0;
  for (let i = 0; i < 3; i++) {
    const r: number = st.hr[p] + LT_DR[cands[i]];
    const c: number = st.hc[p] + LT_DC[cands[i]];
    tr[i] = r; tc[i] = c;
    safe[i] = ltSafeAt(st.grid, r, c);
    if (safe[i]) { safeCount++; }
  }
  if (safeCount === 0) { return cands[rng.int(3)]; }
  if (level <= 0) {
    const pick: number = rng.int(safeCount);
    let k: number = 0;
    for (let i = 0; i < 3; i++) {
      if (safe[i]) {
        if (k === pick) { return cands[i]; }
        k++;
      }
    }
    return cands[0];
  }
  const othR: number[] = [-1, -1, -1, -1];
  const othC: number[] = [-1, -1, -1, -1];
  for (let q = 0; q < 4; q++) {
    if (q === p || st.alive[q] !== 1) { continue; }
    othR[q] = st.hr[q] + LT_DR[st.hd[q]];
    othC[q] = st.hc[q] + LT_DC[st.hd[q]];
  }
  let bestDir: number = -1;
  let bestScore: number = -1000000000;
  for (let i = 0; i < 3; i++) {
    if (!safe[i]) { continue; }
    const tidx: number = tr[i] * LT_N + tc[i];
    const g2: number[] = st.grid.slice();
    g2[tidx] = 7;
    const my: number = ltFlood(g2, tr[i], tc[i]);
    let score: number = my;
    if (cands[i] === d) { score += 0.5; }
    let conflict: boolean = false;
    for (let q = 0; q < 4; q++) {
      if (othR[q] < 0) { continue; }
      if (othR[q] === tr[i] && othC[q] === tc[i]) { conflict = true; }
    }
    if (conflict) { score -= 12; }
    if (level >= 2) {
      let maxOpp: number = 0;
      for (let q = 0; q < 4; q++) {
        if (q === p || st.alive[q] !== 1) { continue; }
        const q0: number = st.hd[q];
        const qs: number[] = [q0, (q0 + 1) % 4, (q0 + 3) % 4];
        let bestQ: number = 0;
        for (let k = 0; k < 3; k++) {
          const qr: number = st.hr[q] + LT_DR[qs[k]];
          const qc: number = st.hc[q] + LT_DC[qs[k]];
          if (!ltSafeAt(g2, qr, qc)) { continue; }
          const g3: number[] = g2.slice();
          g3[qr * LT_N + qc] = 7;
          const qa: number = ltFlood(g3, qr, qc);
          if (qa > bestQ) { bestQ = qa; }
        }
        if (bestQ > maxOpp) { maxOpp = bestQ; }
      }
      score -= 0.55 * maxOpp;
    }
    score += rng.next() * LT_NOISE;
    if (score > bestScore) { bestScore = score; bestDir = cands[i]; }
  }
  if (bestDir < 0) { return cands[0]; }
  return bestDir;
}

function ltSimMatch(seed: number, n: number, levels: number[]): LtSim {
  const rng: LtRng = new LtRng(seed);
  const pts: number[] = [0, 0, 0, 0];
  let rounds: number = 0;
  let totalTicks: number = 0;
  for (let rd = 0; rd < 200; rd++) {
    rounds = rd + 1;
    const st: LtState = ltInitRound(n, rd % n);
    let tick: number = 0;
    let done: boolean = false;
    while (tick < LT_MAX_TICKS && !done) {
      for (let p = 0; p < n; p++) {
        if (st.alive[p] === 1) { st.hd[p] = ltChooseDir(st, p, levels[p], rng); }
      }
      ltStep(st);
      tick++;
      totalTicks++;
      if (totalTicks > LT_MAX_TOTAL) {
        return { winner: -1, rounds: rounds, ticks: totalTicks, pts: pts, ok: false };
      }
      let ac: number = 0;
      let last: number = -1;
      for (let p = 0; p < n; p++) { if (st.alive[p] === 1) { ac++; last = p; } }
      if (ac === 1) {
        pts[last] += 1;
        if (pts[last] >= LT_TARGET) {
          return { winner: last, rounds: rounds, ticks: totalTicks, pts: pts, ok: true };
        }
        done = true;
      } else if (ac === 0) {
        done = true;
      }
    }
  }
  return { winner: -1, rounds: rounds, ticks: totalTicks, pts: pts, ok: false };
}

function ltAuditSim(seed: number, n: number, levels: number[], maxTicks: number): LtAudit {
  const rng: LtRng = new LtRng(seed);
  let violations: number = 0;
  let total: number = 0;
  const st: LtState = ltInitRound(n, 0);
  let done: boolean = false;
  while (total < maxTicks && !done) {
    for (let p = 0; p < n; p++) {
      if (st.alive[p] !== 1) { continue; }
      const d: number = st.hd[p];
      const cands: number[] = [d, (d + 1) % 4, (d + 3) % 4];
      let safeCount: number = 0;
      for (let i = 0; i < 3; i++) {
        const r: number = st.hr[p] + LT_DR[cands[i]];
        const c: number = st.hc[p] + LT_DC[cands[i]];
        if (r >= 0 && r < LT_N && c >= 0 && c < LT_N && st.grid[r * LT_N + c] === 0) { safeCount++; }
      }
      const chosen: number = ltChooseDir(st, p, levels[p], rng);
      if (chosen === (d + 2) % 4) { violations++; }
      const cr: number = st.hr[p] + LT_DR[chosen];
      const cc: number = st.hc[p] + LT_DC[chosen];
      const okCell: boolean = cr >= 0 && cr < LT_N && cc >= 0 && cc < LT_N && st.grid[cr * LT_N + cc] === 0;
      if (safeCount > 0 && !okCell) { violations++; }
      st.hd[p] = chosen;
    }
    ltStep(st);
    total++;
    if (ltAliveCount(st) <= 1) { done = true; }
  }
  return { violations: violations, ticks: total };
}

function ltSame(a: LtSim, b: LtSim): boolean {
  if (a.winner !== b.winner || a.rounds !== b.rounds || a.ticks !== b.ticks || a.ok !== b.ok) { return false; }
  for (let i = 0; i < 4; i++) { if (a.pts[i] !== b.pts[i]) { return false; } }
  return true;
}

@Component
export struct GLightTrails {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private ver: number = 0;
  @State private statusTxt: string = '';
  @State private msgTxt: string = '';
  @State private roundNo: number = 1;
  @State private nPlayers: number = 2;
  @State private pts: number[] = [0, 0, 0, 0];
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private showHelp: boolean = false;

  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private canvasReady: boolean = false;
  private st: LtState = ltInitRound(2, 0);
  private diff: number = 1;
  private seed: number = 1;
  private rng: LtRng = new LtRng(1);
  private tickInRound: number = 0;
  private inRound: boolean = false;
  private serial: number = 0;
  private startedAt: number = 0;
  private testing: boolean = false;
  private testStart: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
    setTimeout(() => { this.drawField(); }, 500);
  }

  aboutToDisappear(): void { this.serial += 1; }

  onRestart(): void { this.serial += 1; this.reset(); }

  private skSurface(): string { return Skin.surfaceBg(this.theme.surface); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  private skInk(): string { return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { return Skin.inkSoftColor(this.theme.inkSoft); }
  private accentInk(): string { return this.cardsDark() ? '#FDBA74' : '#C2410C'; }

  private range(n: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < n; i++) { out.push(i); }
    return out;
  }

  private ptsStr(): string {
    let s: string = '';
    for (let p = 0; p < this.nPlayers; p++) {
      if (p > 0) { s += ','; }
      s += String(this.pts[p]);
    }
    return s;
  }

  private reset(): void {
    this.serial += 1;
    this.diff = GameDiff.of('light_trails');
    const seed: number = Math.floor(Math.random() * 4294967295) + 1;
    this.seed = seed;
    this.rng = new LtRng(seed);
    const zp: number[] = [0, 0, 0, 0];
    this.pts = zp;
    this.roundNo = 1;
    this.over = false;
    this.won = false;
    this.startedAt = Date.now();
    console.info('LT_START players=' + String(this.nPlayers) + ' diff=' + String(this.diff) + ' seed=' + String(seed));
    this.startRound();
  }

  private startRound(): void {
    this.inRound = true;
    this.tickInRound = 0;
    this.st = ltInitRound(this.nPlayers, (this.roundNo - 1) % this.nPlayers);
    this.statusTxt = TG('先赢 3 局者获胜');
    this.msgTxt = TG('点方向键转向，不能掉头。');
    this.ver++;
    this.drawField();
    this.scheduleTick(650);
  }

  private scheduleTick(delay: number): void {
    this.serial += 1;
    const s: number = this.serial;
    setTimeout(() => {
      if (s !== this.serial || this.over || !this.inRound) { return; }
      this.beat();
    }, delay);
  }

  private scheduleRound(delay: number): void {
    this.serial += 1;
    const s: number = this.serial;
    setTimeout(() => {
      if (s !== this.serial || this.over) { return; }
      this.startRound();
    }, delay);
  }

  private reasonTxt(reason: number): string {
    if (reason === 0) { return TG('撞上边界了！'); }
    if (reason === 1) { return TG('撞上光墙了！'); }
    return TG('迎头相撞！');
  }

  private beat(): void {
    if (!this.inRound || this.over) { return; }
    for (let p = 1; p < this.nPlayers; p++) {
      if (this.st.alive[p] === 1) {
        const d: number = ltChooseDir(this.st, p, this.diff, this.rng);
        this.st.hd[p] = d;
        if (this.tickInRound < 1 || this.tickInRound % 24 === 0) {
          console.info('LT_AI p=' + String(p) + ' dir=' + String(d) + ' tick=' + String(this.tickInRound) + ' diff=' + String(this.diff));
        }
      }
    }
    const res: LtStepRes = ltStep(this.st);
    this.tickInRound += 1;
    for (let p = 0; p < this.nPlayers; p++) {
      if (res.reason[p] >= 0) {
        console.info('LT_CRASH who=' + String(p) + ' reason=' + String(res.reason[p]) + ' tick=' + String(this.tickInRound));
      }
    }
    if (res.reason[0] >= 0) {
      this.msgTxt = this.reasonTxt(res.reason[0]) + ' ' + TG('你出局了，观战中…');
    } else {
      for (let p = 1; p < this.nPlayers; p++) {
        if (res.reason[p] >= 0) {
          this.msgTxt = TG('电脑出局了') + ' · ' + this.reasonTxt(res.reason[p]);
          break;
        }
      }
    }
    this.ver++;
    this.drawField();
    const ac: number = ltAliveCount(this.st);
    if (ac === 1) {
      let last: number = -1;
      for (let p = 0; p < this.nPlayers; p++) { if (this.st.alive[p] === 1) { last = p; } }
      this.endRound(last);
      return;
    }
    if (ac === 0 || this.tickInRound >= LT_MAX_TICKS) { this.endRound(-1); return; }
    this.scheduleTick(ltInterval(this.tickInRound));
  }

  private endRound(winner: number): void {
    this.inRound = false;
    if (winner < 0) {
      this.msgTxt = TG('同归于尽，本局重赛');
      this.statusTxt = TG('先赢 3 局者获胜');
      this.ver++;
      console.info('LT_ROUND no=' + String(this.roundNo) + ' winner=-1 draw=1 tick=' + String(this.tickInRound));
      this.scheduleRound(1400);
      return;
    }
    const np: number[] = this.pts.slice();
    np[winner] += 1;
    this.pts = np;
    console.info('LT_ROUND no=' + String(this.roundNo) + ' winner=' + String(winner) + ' pts=' + this.ptsStr() + ' tick=' + String(this.tickInRound));
    if (np[winner] >= LT_TARGET) { this.matchOver(winner); return; }
    this.msgTxt = winner === 0 ? TG('你赢了本局！') : TG('电脑赢了本局');
    this.roundNo += 1;
    this.statusTxt = TG('先赢 3 局者获胜');
    this.ver++;
    this.scheduleRound(1600);
  }

  private matchOver(winner: number): void {
    this.over = true;
    this.inRound = false;
    this.won = winner === 0;
    const score: number = ltScore(winner === 0, this.pts[0]);
    this.statusTxt = winner === 0 ? TG('你赢了！') : TG('电脑赢了');
    this.msgTxt = winner === 0 ? TG('冠军是你！先赢 3 局！🎉') : TG('电脑赢了，再来一局试试？');
    this.ver++;
    this.drawField();
    console.info('LT_MATCH winner=' + String(winner) + ' pts=' + this.ptsStr() + ' score=' + String(score) + ' rounds=' + String(this.roundNo) + ' diff=' + String(this.diff));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'light_trails', solved: winner === 0, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private canPlay(): boolean {
    return !this.over && this.inRound && this.st.alive[0] === 1;
  }

  private setDir(d: number): void {
    if (!this.canPlay()) { return; }
    const cur: number = this.st.hd[0];
    if (d === (cur + 2) % 4) {
      this.msgTxt = TG('不能掉头！');
      this.ver++;
      Haptics.tick();
      console.info('LT_DIR reject=' + String(d) + ' tick=' + String(this.tickInRound));
      return;
    }
    if (d !== cur) {
      this.st.hd[0] = d;
      Haptics.tap();
      console.info('LT_DIR dir=' + String(d) + ' tick=' + String(this.tickInRound));
    }
  }

  private setPlayers(n: number): void {
    if (this.nPlayers === n) { return; }
    this.nPlayers = n;
    this.reset();
  }

  // ───────── Canvas 绘制 ─────────

  private drawField(): void {
    if (!this.canvasReady && !(this.ctx.width > 0 && this.ctx.height > 0)) { return; }
    const w: number = this.ctx.width > 0 ? this.ctx.width : 320;
    const h: number = this.ctx.height > 0 ? this.ctx.height : 320;
    if (!(w > 0) || !(h > 0)) { return; }
    const c: CanvasRenderingContext2D = this.ctx;
    const side: number = w < h ? w : h;
    const cell: number = side / LT_N;
    const ox: number = (w - side) / 2;
    const oy: number = (h - side) / 2;
    c.clearRect(0, 0, w, h);
    c.fillStyle = '#070B18';
    c.fillRect(0, 0, w, h);
    c.fillStyle = '#172440';
    for (let i = 0; i <= LT_N; i++) {
      c.fillRect(ox + i * cell - 0.3, oy, 0.6, side);
      c.fillRect(ox, oy + i * cell - 0.3, side, 0.6);
    }
    for (let r = 0; r < LT_N; r++) {
      for (let cc = 0; cc < LT_N; cc++) {
        const v: number = this.st.grid[r * LT_N + cc];
        if (v > 0) {
          c.fillStyle = LT_TRAIL_COLORS[v - 1];
          c.fillRect(ox + cc * cell + 1, oy + r * cell + 1, cell - 2, cell - 2);
        }
      }
    }
    for (let p = 0; p < this.nPlayers; p++) {
      if (this.st.alive[p] !== 1) { continue; }
      const cx: number = ox + (this.st.hc[p] + 0.5) * cell;
      const cy: number = oy + (this.st.hr[p] + 0.5) * cell;
      c.fillStyle = LT_COLORS[p];
      c.beginPath();
      c.arc(cx, cy, cell * 0.48, 0, Math.PI * 2);
      c.fill();
      c.fillStyle = '#FFFFFF';
      c.beginPath();
      c.arc(cx, cy, cell * 0.18, 0, Math.PI * 2);
      c.fill();
    }
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    this.testStart = Date.now();
    // t1: 出生与初始状态（2/3/4 人）
    let t1: boolean = LT_N === 21 && LT_CELLS === 441 && LT_TARGET === 3;
    const expR: number[] = [2, 2, 18, 18];
    const expC: number[] = [2, 18, 18, 2];
    const expD: number[] = [1, 2, 3, 0];
    for (let n = 2; n <= 4; n++) {
      const sl: number[] = ltSlots(n);
      const st: LtState = ltInitRound(n, 0);
      let occ: number = 0;
      for (let i = 0; i < LT_CELLS; i++) { if (st.grid[i] > 0) { occ++; } }
      if (occ !== n || ltAliveCount(st) !== n) { t1 = false; }
      for (let p = 0; p < n; p++) {
        const s: number = sl[p];
        if (st.hr[p] !== expR[s] || st.hc[p] !== expC[s] || st.hd[p] !== expD[s]) { t1 = false; }
        if (st.grid[st.hr[p] * LT_N + st.hc[p]] !== p + 1) { t1 = false; }
      }
      for (let p = n; p < 4; p++) { if (st.alive[p] !== 0) { t1 = false; } }
    }
    const sr0: LtState = ltInitRound(4, 0);
    const sr1: LtState = ltInitRound(4, 1);
    if (!(sr1.hr[0] === expR[1] && sr1.hc[0] === expC[1] && sr1.hd[0] === expD[1] && sr1.hr[3] === expR[0] && sr1.hc[3] === expC[0] && sr1.hd[3] === expD[0] && sr0.hr[0] === expR[0] && sr0.hc[0] === expC[0])) { t1 = false; }
    // t2: 基本一步移动与留墙
    const a: LtState = ltInitRound(2, 0);
    for (let i = 0; i < LT_CELLS; i++) { a.grid[i] = 0; }
    a.hr[0] = 10; a.hc[0] = 5; a.hd[0] = 1; a.grid[10 * LT_N + 5] = 1;
    a.hr[1] = 10; a.hc[1] = 15; a.hd[1] = 3; a.grid[10 * LT_N + 15] = 2;
    const r2: LtStepRes = ltStep(a);
    const t2: boolean = r2.deadMask === 0 && a.hr[0] === 10 && a.hc[0] === 6 && a.hr[1] === 10 && a.hc[1] === 14
      && a.grid[10 * LT_N + 5] === 1 && a.grid[10 * LT_N + 6] === 1 && a.grid[10 * LT_N + 15] === 2 && a.grid[10 * LT_N + 14] === 2;
    // t3: 撞上光墙（含自己的）出局，光墙保留，其余人继续
    const b: LtState = ltInitRound(2, 0);
    for (let i = 0; i < LT_CELLS; i++) { b.grid[i] = 0; }
    b.hr[0] = 5; b.hc[0] = 5; b.hd[0] = 3; b.grid[5 * LT_N + 5] = 1; b.grid[5 * LT_N + 4] = 1;
    b.hr[1] = 15; b.hc[1] = 15; b.hd[1] = 0; b.grid[15 * LT_N + 15] = 2;
    const r3: LtStepRes = ltStep(b);
    const t3: boolean = r3.deadMask === 1 && r3.reason[0] === 1 && b.alive[0] === 0 && b.alive[1] === 1
      && b.hr[1] === 14 && b.hc[1] === 15 && b.grid[5 * LT_N + 5] === 1 && b.grid[14 * LT_N + 15] === 2;
    // t4: 撞边界出局
    const c: LtState = ltInitRound(2, 0);
    for (let i = 0; i < LT_CELLS; i++) { c.grid[i] = 0; }
    c.hr[0] = 0; c.hc[0] = 5; c.hd[0] = 0; c.grid[0 * LT_N + 5] = 1;
    c.hr[1] = 15; c.hc[1] = 15; c.hd[1] = 0; c.grid[15 * LT_N + 15] = 2;
    const r4: LtStepRes = ltStep(c);
    const t4: boolean = r4.deadMask === 1 && r4.reason[0] === 0 && c.alive[0] === 0 && c.alive[1] === 1 && c.hr[1] === 14;
    // t5: 迎头相撞（同格）双方出局，第三人存活
    const d: LtState = ltInitRound(3, 0);
    for (let i = 0; i < LT_CELLS; i++) { d.grid[i] = 0; }
    d.hr[0] = 5; d.hc[0] = 5; d.hd[0] = 1; d.grid[5 * LT_N + 5] = 1;
    d.hr[1] = 4; d.hc[1] = 6; d.hd[1] = 2; d.grid[4 * LT_N + 6] = 2;
    d.hr[2] = 15; d.hc[2] = 15; d.hd[2] = 0; d.grid[15 * LT_N + 15] = 3;
    const r5: LtStepRes = ltStep(d);
    const t5: boolean = r5.deadMask === 3 && r5.reason[0] === 2 && r5.reason[1] === 2 && r5.reason[2] === -1
      && d.alive[0] === 0 && d.alive[1] === 0 && d.alive[2] === 1 && d.hr[2] === 14 && d.hc[2] === 15
      && d.grid[5 * LT_N + 6] === 0 && d.grid[14 * LT_N + 15] === 3;
    // t6: 节拍与得分公式、存活计数
    const t6: boolean = ltInterval(0) === 200 && ltInterval(7) === 200 && ltInterval(8) === 195 && ltInterval(24) === 185
      && ltInterval(64) === 160 && ltInterval(400) === 95 && ltScore(true, 3) === 100 && ltScore(false, 0) === 20
      && ltScore(false, 2) === 50 && ltAliveCount(a) === 2 && ltAliveCount(b) === 1 && ltAliveCount(d) === 1;
    // t7a: AI 合法性 + 决定性（构造中局，轻量，不做整场模拟）
    let bad: number = 0;
    for (let lv = 0; lv < 3; lv++) {
      bad += this.ltAuditState(this.ltCraft(5, 6), lv, new LtRng(101 + lv));
      bad += this.ltAuditState(this.ltCraft(9, 10), lv, new LtRng(202 + lv));
      bad += this.ltAuditState(ltInitRound(4, 0), lv, new LtRng(303 + lv));
    }
    const s1: LtState = ltInitRound(4, 0);
    const s2: LtState = ltInitRound(4, 0);
    const detN: boolean = ltChooseDir(s1, 1, 1, new LtRng(77)) === ltChooseDir(s2, 1, 1, new LtRng(77));
    const detH: boolean = ltChooseDir(s1, 2, 2, new LtRng(77)) === ltChooseDir(s2, 2, 2, new LtRng(77));
    const t7: boolean = bad === 0 && detN && detH;
    const ok1: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7;
    console.info('LTTEST part1 t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' violations=' + String(bad) + ' ms=' + String(Date.now() - this.testStart));
    setTimeout(() => { this.runSelfTest2(ok1); }, 70);
  }

  /** 构造中局：从开局用简单档走 ticks 拍（不做洪水填充，极快） */
  private ltCraft(seed: number, ticks: number): LtState {
    const rng: LtRng = new LtRng(seed);
    const st: LtState = ltInitRound(4, 0);
    for (let k = 0; k < ticks; k++) {
      for (let p = 0; p < 4; p++) {
        if (st.alive[p] === 1) { st.hd[p] = ltChooseDir(st, p, 0, rng); }
      }
      ltStep(st);
    }
    return st;
  }

  /** 对给定局面检查当前 AI 选择：不得掉头；存在安全候选时不得选不安全格 */
  private ltAuditState(st: LtState, level: number, rng: LtRng): number {
    let bad: number = 0;
    for (let p = 0; p < 4; p++) {
      if (st.alive[p] !== 1) { continue; }
      const d: number = st.hd[p];
      const cands: number[] = [d, (d + 1) % 4, (d + 3) % 4];
      let safeCount: number = 0;
      for (let i = 0; i < 3; i++) {
        const r: number = st.hr[p] + LT_DR[cands[i]];
        const c: number = st.hc[p] + LT_DC[cands[i]];
        if (r >= 0 && r < LT_N && c >= 0 && c < LT_N && st.grid[r * LT_N + c] === 0) { safeCount++; }
      }
      const chosen: number = ltChooseDir(st, p, level, rng);
      if (chosen === (d + 2) % 4) { bad++; }
      const cr: number = st.hr[p] + LT_DR[chosen];
      const cc: number = st.hc[p] + LT_DC[chosen];
      const okCell: boolean = cr >= 0 && cr < LT_N && cc >= 0 && cc < LT_N && st.grid[cr * LT_N + cc] === 0;
      if (safeCount > 0 && !okCell) { bad++; }
    }
    return bad;
  }

  private runSelfTest2(prev: boolean): void {
    // t7b: 短审计（普通 2 人，最多 36 拍）+ t8a: 简单×简单整场可复现（无洪水填充）
    // 设备端每段异步回调都必须远小于 6s（THREAD_BLOCK_6S 看门狗）：普通/困难洪水填充在模拟器上约 1.2ms/次，
    // 所以整场模拟只放 3 人简单(121 拍)、4 人简单(252 拍)、普通对简单 2 人(187 拍，约 560 次填充)；困难档由 t7a 构造局面审计覆盖。
    const au: LtAudit = ltAuditSim(11, 2, [1, 1], 36);
    const m1: LtSim = ltSimMatch(20261230, 2, [0, 0]);
    const m2: LtSim = ltSimMatch(20261230, 2, [0, 0]);
    const t7b: boolean = au.violations === 0 && au.ticks > 0;
    const t8a: boolean = m1.ok && m1.winner >= 0 && m1.rounds >= LT_TARGET && ltSame(m1, m2);
    console.info('LTTEST part2 t7b=' + String(t7b) + ' t8a=' + String(t8a) + ' ms=' + String(Date.now() - this.testStart));
    setTimeout(() => { this.runSelfTest3(prev && t7b && t8a, m1); }, 70);
  }

  private runSelfTest3(prev: boolean, m1: LtSim): void {
    const m3: LtSim = ltSimMatch(7, 3, [0, 0, 0]);
    console.info('LTTEST part3 m3=' + String(m3.ok) + ' ms=' + String(Date.now() - this.testStart));
    setTimeout(() => { this.runSelfTest4(prev && m3.ok && m3.winner >= 0, m1, m3); }, 70);
  }

  private runSelfTest4(prev: boolean, m1: LtSim, m3: LtSim): void {
    const m4: LtSim = ltSimMatch(9, 4, [0, 0, 0, 0]);
    console.info('LTTEST part4 m4=' + String(m4.ok) + ' ms=' + String(Date.now() - this.testStart));
    setTimeout(() => { this.runSelfTest5(prev && m4.ok && m4.winner >= 0, m1, m3, m4); }, 70);
  }

  private runSelfTest5(prev: boolean, m1: LtSim, m3: LtSim, m4: LtSim): void {
    const m5: LtSim = ltSimMatch(13, 2, [1, 0]);
    const t8: boolean = prev && m5.ok && m5.winner >= 0;
    const all: boolean = t8;
    const sims: string = 'w=' + String(m1.winner) + '#' + String(m1.rounds) + 'r/' + String(m1.ticks) + 't;'
      + 'w=' + String(m3.winner) + '#' + String(m3.rounds) + 'r/' + String(m3.ticks) + 't;'
      + 'w=' + String(m4.winner) + '#' + String(m4.rounds) + 'r/' + String(m4.ticks) + 't;'
      + 'w=' + String(m5.winner) + '#' + String(m5.rounds) + 'r/' + String(m5.ticks) + 't';
    console.info('LTTEST self=' + (all ? 'PASS' : 'FAIL') + ' t1..t7=' + String(prev) + ' t8=' + String(t8) + ' ms=' + String(Date.now() - this.testStart) + ' sims=' + sims);
    this.testing = false;
  }

  @Builder
  padBtn(label: string, dir: number) {
    Button(label)
      .fontSize(20).fontWeight(FontWeight.Bold).fontColor(this.skInk())
      .backgroundColor(this.theme.surfaceAlt)
      .width(60).height(44).padding(0)
      .enabled(this.canPlay())
      .onClick(() => { this.setDir(dir); })
  }

  build() {
    Stack() {
      Scroll() {
        Column({ space: Space.xs }) {
          Row({ space: Space.xs }) {
            Image($r('app.media.gico_light_trails')).width(24).height(24).objectFit(ImageFit.Contain).borderRadius(6)
            Text(TG('光墙竞速')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(1)
            Text(TG2('第 {0} 局', String(this.roundNo))).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
          }
          .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)

          Text(TG('留下光墙，围出地盘，活到最后！')).fontSize(FontSize.sm).fontColor(this.accentInk()).textAlign(TextAlign.Center).width('100%').maxLines(2)

          Row({ space: Space.xs }) {
            ForEach(this.range(this.nPlayers), (p: number) => {
              Text('● ' + (p === 0 ? TG('你') : (this.nPlayers === 2 ? TG('电脑') : TG('电脑') + ' ' + String(p))) + ' ' + String(this.pts[p]))
                .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(LT_COLORS[p]).layoutWeight(1).textAlign(TextAlign.Center).maxLines(1)
            }, (p: number) => 'pl' + String(p) + '_' + String(this.ver))
          }
          .width('100%')

          Text(this.statusTxt).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.accentInk()).textAlign(TextAlign.Center).maxLines(1).width('100%')
          Text(this.msgTxt).fontSize(FontSize.sm).fontColor(this.skInk()).maxLines(2).textAlign(TextAlign.Center).width('100%')

          Canvas(this.ctx)
            .onReady(() => {
              this.canvasReady = true;
              this.drawField();
            })
            .onAreaChange((oldArea: Area, newArea: Area) => {
              this.drawField();
            })
            .width(Math.min(Bp.width - 2 * Space.lg, Math.max(200, Bp.height - 530)))
            .aspectRatio(1)
            .direction(Direction.Ltr)
            .backgroundColor('#070B18')
            .borderRadius(12)
            .clip(true)

          Column({ space: 6 }) {
            Row() {
              this.padBtn('↑', 0)
            }.width('100%').justifyContent(FlexAlign.Center)
            Row({ space: 6 }) {
              this.padBtn('←', 3)
              this.padBtn('↓', 2)
              this.padBtn('→', 1)
            }.width('100%').justifyContent(FlexAlign.Center)
          }
          .width('100%')
          .direction(Direction.Ltr)

          Row({ space: 6 }) {
            ForEach(this.range(3), (k: number) => {
              Button(TG2('{0} 人', String(k + 2)))
                .fontSize(FontSize.xs).fontWeight(FontWeight.Bold).height(30).padding({ left: 8, right: 8 })
                .backgroundColor(this.nPlayers === k + 2 ? Palette.violet : this.theme.surfaceAlt)
                .fontColor(this.nPlayers === k + 2 ? '#FFFFFF' : this.skInk())
                .onClick(() => { Haptics.tap(); this.setPlayers(k + 2); })
            }, (k: number) => 'np' + String(k) + '_' + String(this.nPlayers) + '_' + String(this.ver))
          }
          .width('100%').justifyContent(FlexAlign.Center)

          Row({ space: Space.xs }) {
            Button(TG('重开')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).backgroundColor(this.theme.surfaceAlt).fontColor(this.skInk()).height(38).layoutWeight(1)
              .onClick(() => { Haptics.tap(); this.serial += 1; this.reset(); })
            Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor('#FFFFFF').backgroundColor(Palette.violet).height(38).layoutWeight(1)
              .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
          }
          .width('100%')

          if (this.showHelp) {
            Text(TG('规则：21×21 场地。你和 1–3 台电脑各控制一个光点，每个节拍自动前进一格，身后留下永久光墙。用方向键转向（上/下/左/右），不能原地掉头；撞到边界、撞到任何光墙（包括自己的）或与其他光点迎头相撞都会出局，光墙留在场上。最后活下来的人赢下本局得 1 分；同一节拍全部相撞则本局重赛。先赢 3 局者赢得比赛；节拍会越来越快，把对手围进你的光墙里吧！'))
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(14)
          }
        }
        .width('100%')
        .constraintSize({ maxWidth: 430 })
        .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.lg })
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
}
