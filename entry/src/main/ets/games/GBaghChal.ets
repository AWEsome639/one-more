/**
 * RC566: 把 RC557 原创全龄复古街坊茶餐厅「茶餐厅·伙记手记」diner 宇宙跨到第三款风格游戏 Bagh-Chal 虎羊棋：新题「茶餐厅·虎纹挞棋」；四只焦糖虎纹蛋挞守茶桌、瓷青云朵羊客来叹茶；仅diner展示层暖奶黄/烤棕/番茄焦糖/瓷青配色、徽章、圆角与选中环，不改四虎/羊群规则、AI、计分、提示次数/why数值或BAGH日志。
 * RC564: 把 RC562 原创全龄「潮汐手记·灯塔守夜」tide 宇宙跨到第三款风格游戏 Bagh-Chal 虎羊棋：新题「潮汐手记·藤桥灯语」；展示层配色/琥珀虎灯/海盐羊客/徽章/圆角仅tide分支；不改四虎/羊群规则、AI、计分、线索、why数值或BAGH日志。
 * #438 虎羊棋 Bagh-Chal（尼泊尔传统虎羊棋）
 * 5×5 共 25 个点：横竖线 + 两条大对角线 + 经四条边中点的菱形线（与 GamesCrafters 棋盘 SVG 一致）。
 * 玩家执 4 只猛虎（占四角），AI 执 20 只羊并先手：羊未布完时每回合放 1 只羊，放完后沿线走 1 格。
 * 猛虎每回合走 1 格，或沿直线跳过相邻 1 只羊落到其后空格并吃掉它（每步至多 1 只，不能跳虎、不能连跳）。
 * 吃满 5 只羊虎胜；4 虎全无合法步羊胜；轮到羊无步可走判虎胜；同一局面（含轮次与待布羊数）三次重现或连续 100 步无吃子判和。
 * 规则/搜索/提示/日志/自测均为原创原生实现；AI 只读取公开盘面与合法走法，不作弊。
 */
import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Skin } from '../core/Skin';
import { Haptics } from '../core/Haptics';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';
import { GameStyle, StyleSceneArt } from '../core/GameStyle';
import { BaghStyle } from '../core/BaghStyle';

const BC_N: number = 25;
const BC_GOAT: number = 1;
const BC_TIGER: number = 2;
const BC_TARGET: number = 5;
const BC_W: number = 256;
const BC_M: number = 26;
const BC_S: number = 51;
const BC_HIT: number = 25;
const BC_INF: number = 1000000000;

// 邻接表（已由 SVG 棋盘路径 `M5,5h40v40h-40zM5,5l40,40M45,5l-40,40M15,5v40M25,5v40M35,5v40M5,15h40M5,25h40M5,35h40M25,5l20,20l-20,20l-20,-20l20,-20` 验证；总边数 56）
const BC_ADJ_RAW: string[] = [
  '1,5,6', '0,2,6', '1,3,7,8,6', '2,4,8', '3,9,8',
  '0,6,10', '1,5,7,11,0,12,10,2', '2,6,8,12', '3,7,9,13,4,12,2,14', '4,8,14',
  '5,11,15,16,6', '6,10,12,16', '7,11,13,17,6,18,8,16', '8,12,14,18', '9,13,19,8,18',
  '10,16,20', '11,15,17,21,12,20,22,10', '12,16,18,22', '13,17,19,23,12,24,14,22', '14,18,24',
  '15,21,16', '16,20,22', '17,21,23,18,16', '18,22,24', '19,23,18'
];
const BC_CENTER: number[] = [12, 6, 8, 16, 18];

function bcAdj(): number[][] {
  const out: number[][] = [];
  for (let i = 0; i < BC_N; i++) {
    const arr: number[] = [];
    const parts: string[] = BC_ADJ_RAW[i].split(',');
    for (let k = 0; k < parts.length; k++) { arr.push(Number(parts[k])); }
    out.push(arr);
  }
  return out;
}
const BC_ADJ: number[][] = bcAdj();

/** 走法：kind 0=羊布放(place)，1=走一步(step)，2=猛虎跳吃(jump)；over 为被跳过的羊位（仅 jump 有效） */
interface BcMove { kind: number; from: number; to: number; over: number; }
interface BcPos { b: number[]; g: number; }
interface BcPick { move: BcMove; value: number; nodes: number; }
interface BcCtx { nodes: number; }

function bcNone(): BcMove { return { kind: -1, from: -1, to: -1, over: -1 }; }
function bcMove(kind: number, from: number, to: number, over: number): BcMove { return { kind: kind, from: from, to: to, over: over }; }
function bcKindName(kind: number): string { return kind === 0 ? 'place' : (kind === 1 ? 'step' : 'jump'); }

/** 排序键：jump 优先(0)，step(1)，place(2)；同类按 from、to 升序（与参考引擎一致） */
function bcRank(m: BcMove): number {
  const kr: number = m.kind === 2 ? 0 : (m.kind === 1 ? 1 : 2);
  return kr * 100000 + (m.from + 1) * 1000 + m.to * 10 + (m.over + 1);
}
function bcOrder(ms: BcMove[]): BcMove[] {
  const out: BcMove[] = [];
  for (let i = 0; i < ms.length; i++) {
    const m: BcMove = ms[i];
    let j: number = out.length;
    const key: number = bcRank(m);
    while (j > 0 && bcRank(out[j - 1]) > key) { j -= 1; }
    out.splice(j, 0, m);
  }
  return out;
}
function bcHasMove(ms: BcMove[], kind: number, from: number, to: number, over: number): boolean {
  for (let i = 0; i < ms.length; i++) {
    const m: BcMove = ms[i];
    if (m.kind === kind && m.from === from && m.to === to && m.over === over) { return true; }
  }
  return false;
}
function bcEmptyBoard(): number[] {
  const b: number[] = [];
  for (let i = 0; i < BC_N; i++) { b.push(0); }
  return b;
}
function bcInitBoard(): number[] {
  const b: number[] = [];
  for (let i = 0; i < BC_N; i++) { b.push(i === 0 || i === 4 || i === 20 || i === 24 ? BC_TIGER : 0); }
  return b;
}
function bcAllGoats(): number[] {
  const b: number[] = [];
  for (let i = 0; i < BC_N; i++) { b.push(BC_GOAT); }
  return b;
}
function bcCountGoats(b: number[]): number {
  let n: number = 0;
  for (let i = 0; i < BC_N; i++) { if (b[i] === BC_GOAT) { n += 1; } }
  return n;
}
function bcCountTigers(b: number[]): number {
  let n: number = 0;
  for (let i = 0; i < BC_N; i++) { if (b[i] === BC_TIGER) { n += 1; } }
  return n;
}
function bcCaptured(b: number[], gtp: number): number { return 20 - gtp - bcCountGoats(b); }

/** 猛虎全部合法走法：走相邻空格 + 直线跳过相邻的一只羊落到其后空格（不能跳虎、不能连跳，每步一吃） */
function bcTigerMoves(b: number[]): BcMove[] {
  const jumps: BcMove[] = [];
  const steps: BcMove[] = [];
  for (let frm = 0; frm < BC_N; frm++) {
    if (b[frm] !== BC_TIGER) { continue; }
    const adj: number[] = BC_ADJ[frm];
    for (let k = 0; k < adj.length; k++) {
      const nb: number = adj[k];
      if (b[nb] === 0) { steps.push(bcMove(1, frm, nb, -1)); }
      else if (b[nb] === BC_GOAT) {
        const r1: number = Math.floor(frm / 5);
        const c1: number = frm % 5;
        const r2: number = Math.floor(nb / 5);
        const c2: number = nb % 5;
        const r3: number = r2 + (r2 - r1);
        const c3: number = c2 + (c2 - c1);
        if (r3 >= 0 && r3 < 5 && c3 >= 0 && c3 < 5) {
          const to: number = r3 * 5 + c3;
          if (b[to] === 0 && BC_ADJ[nb].indexOf(to) >= 0) { jumps.push(bcMove(2, frm, to, nb)); }
        }
      }
    }
  }
  return bcOrder(jumps.concat(steps));
}

/** 羊群全部合法走法：未布完时只能放到任意空点；全部布完后每次走一只羊到相邻空点 */
function bcGoatMoves(b: number[], gtp: number): BcMove[] {
  const out: BcMove[] = [];
  if (gtp > 0) {
    for (let i = 0; i < BC_N; i++) { if (b[i] === 0) { out.push(bcMove(0, -1, i, -1)); } }
    return out;
  }
  for (let frm = 0; frm < BC_N; frm++) {
    if (b[frm] !== BC_GOAT) { continue; }
    const adj: number[] = BC_ADJ[frm];
    for (let k = 0; k < adj.length; k++) {
      if (b[adj[k]] === 0) { out.push(bcMove(1, frm, adj[k], -1)); }
    }
  }
  return bcOrder(out);
}

function bcApply(b: number[], gtp: number, m: BcMove): BcPos {
  const nb: number[] = b.slice();
  let ng: number = gtp;
  if (m.kind === 0) { nb[m.to] = BC_GOAT; ng -= 1; }
  else if (m.kind === 1) { const piece: number = nb[m.from]; nb[m.from] = 0; nb[m.to] = piece; }
  else if (m.kind === 2) { nb[m.from] = 0; nb[m.over] = 0; nb[m.to] = BC_TIGER; }
  return { b: nb, g: ng };
}

/** 静态评估（猛虎视角）：吃子数、即时跳吃机会、机动性、中心控制 */
function bcEval(b: number[], gtp: number, tm: BcMove[]): number {
  const cap: number = bcCaptured(b, gtp);
  let jumps: number = 0;
  for (let i = 0; i < tm.length; i++) { if (tm[i].kind === 2) { jumps += 1; } }
  let centers: number = 0;
  for (let i = 0; i < BC_CENTER.length; i++) { if (b[BC_CENTER[i]] === BC_TIGER) { centers += 1; } }
  return cap * 400 + jumps * 180 + tm.length * 22 + centers * 6;
}

/** 在羊方候选很多时按“落子后的静态评估”升序保留 top lim（羊方取最小） */
function bcTrimGoat(b: number[], gtp: number, gm: BcMove[], lim: number): BcMove[] {
  const used: boolean[] = [];
  for (let i = 0; i < gm.length; i++) { used.push(false); }
  const chosen: BcMove[] = [];
  for (let k = 0; k < lim; k++) {
    let bi: number = -1;
    let bs: number = 0;
    let bf: number = 0;
    let bt: number = 0;
    for (let i = 0; i < gm.length; i++) {
      if (used[i]) { continue; }
      const pos: BcPos = bcApply(b, gtp, gm[i]);
      const sc: number = bcEval(pos.b, pos.g, bcTigerMoves(pos.b));
      const fm: number = gm[i].from;
      const to: number = gm[i].to;
      if (bi < 0 || sc < bs || (sc === bs && (fm < bf || (fm === bf && to < bt)))) { bi = i; bs = sc; bf = fm; bt = to; }
    }
    if (bi < 0) { break; }
    used[bi] = true;
    chosen.push(gm[bi]);
  }
  return chosen;
}

/** αβ 搜索：turn 0=羊方最小化，1=猛虎方最大化；返回猛虎视角分值 */
function bcSearch(b: number[], gtp: number, turn: number, depth: number, alphaIn: number, betaIn: number, ctx: BcCtx): number {
  ctx.nodes += 1;
  const cap: number = bcCaptured(b, gtp);
  if (cap >= BC_TARGET) { return 500000 + depth * 10; }
  const tm: BcMove[] = bcTigerMoves(b);
  if (tm.length === 0) { return -500000 - depth; }
  if (depth <= 0) { return bcEval(b, gtp, tm); }
  let alpha: number = alphaIn;
  let beta: number = betaIn;
  if (turn === 0) {
    const gm: BcMove[] = bcGoatMoves(b, gtp);
    if (gm.length === 0) { return 500000 + depth; }
    let cand: BcMove[] = gm;
    const lim: number = depth >= 4 ? 10 : (depth <= 2 ? gm.length : 6);
    if (gm.length > lim) { cand = bcTrimGoat(b, gtp, gm, lim); }
    let best: number = BC_INF;
    for (let i = 0; i < cand.length; i++) {
      const pos: BcPos = bcApply(b, gtp, cand[i]);
      const v: number = bcSearch(pos.b, pos.g, 1, depth - 1, alpha, beta, ctx);
      if (v < best) { best = v; }
      if (best < beta) { beta = best; }
      if (beta <= alpha) { break; }
    }
    return best;
  }
  let moves: BcMove[] = tm;
  if (depth >= 4 && moves.length > 12) { moves = moves.slice(0, 12); }
  let best: number = -BC_INF;
  for (let i = 0; i < moves.length; i++) {
    const pos: BcPos = bcApply(b, gtp, moves[i]);
    const v: number = bcSearch(pos.b, pos.g, 0, depth - 1, alpha, beta, ctx);
    if (v > best) { best = v; }
    if (best > alpha) { alpha = best; }
    if (alpha >= beta) { break; }
  }
  return best;
}

/** 羊群 AI 选步：depth 1=简单、2=普通、4=困难；只从合法走法中选，最小化猛虎评估 */
function bcPickGoat(b: number[], gtp: number, depth: number): BcPick {
  const gm: BcMove[] = bcGoatMoves(b, gtp);
  if (gm.length === 0) { return { move: bcNone(), value: 500000, nodes: 0 }; }
  const ctx: BcCtx = { nodes: 0 };
  const alpha: number = -BC_INF;
  const beta: number = BC_INF;
  let bestv: number = BC_INF;
  let best: BcMove = bcNone();
  let cand: BcMove[] = gm;
  if (depth >= 4 && gm.length > 10) { cand = bcTrimGoat(b, gtp, gm, 10); }
  for (let i = 0; i < cand.length; i++) {
    const pos: BcPos = bcApply(b, gtp, cand[i]);
    let v: number = 0;
    if (depth <= 1) { v = bcSearch(pos.b, pos.g, 1, 0, alpha, beta, ctx); }
    else { v = bcSearch(pos.b, pos.g, 1, depth - 1, alpha, beta, ctx); }
    if (v < bestv) { bestv = v; best = cand[i]; }
  }
  return { move: best, value: bestv, nodes: ctx.nodes };
}

/** 猛虎提示/棋力选步：depth 2 或 4；只从合法走法中选，最大化猛虎评估 */
function bcPickTiger(b: number[], gtp: number, depth: number): BcPick {
  const tm: BcMove[] = bcTigerMoves(b);
  if (tm.length === 0) { return { move: bcNone(), value: -500000, nodes: 0 }; }
  const ctx: BcCtx = { nodes: 0 };
  let alpha: number = -BC_INF;
  const beta: number = BC_INF;
  let bestv: number = -BC_INF;
  let best: BcMove = bcNone();
  for (let i = 0; i < tm.length; i++) {
    const pos: BcPos = bcApply(b, gtp, tm[i]);
    let v: number = 0;
    if (depth <= 1) { v = bcSearch(pos.b, pos.g, 0, 0, alpha, beta, ctx); }
    else { v = bcSearch(pos.b, pos.g, 0, depth - 1, alpha, beta, ctx); }
    if (v > bestv) { bestv = v; best = tm[i]; }
    if (bestv > alpha) { alpha = bestv; }
  }
  return { move: best, value: bestv, nodes: ctx.nodes };
}

@Component
export struct GBaghChal {
  @StorageProp('lang') langCode: string = 'zh';
  @StorageProp('skin') private skinRev: string = 'classic';
  @StorageProp('style_bagh_chal') private styleRaw: string = 'standard';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = bcInitBoard();
  @State private gtp: number = 20;
  @State private turn: number = 0;
  @State private selected: number = -1;
  @State private hintFrom: number = -1;
  @State private hintTo: number = -1;
  @State private hintEat: number = -1;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private over: boolean = false;
  @State private outcome: number = 0;
  // ★ RC538 风格包：界面文案只存「语义 key + 占位参数」，build 时按当前包实时渲染；
  //   切换风格包后当前消息/理由立即换语气，不残留旧包文字；玩法/AI/计分/日志完全不依赖风格。
  @State private msgKey: string = 'msg_start';
  @State private msgA: number = -1;
  @State private msgB: number = -1;
  @State private whyKey: string = '';
  @State private whyA: number = -1;
  @State private whyB: number = -1;
  @State private pickerOpen: boolean = false;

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
  private aiDepth(): number { return this.diff <= 0 ? 1 : (this.diff === 1 ? 2 : 4); }
  private hintDepth(): number { return this.diff >= 2 ? 4 : 2; }
  private scoreNow(): number { return Math.max(20, 100 - 5 * (this.hintsMax - this.hintsLeft)); }
  private scoreFor(outcome: number, hintsUsed: number): number {
    const base: number = outcome === 1 ? 100 : (outcome === 0 ? 40 : 20);
    return Math.max(20, base - 5 * hintsUsed);
  }
  private capturedNow(): number { return bcCaptured(this.board, this.gtp); }

  // ───────── 皮肤取色 ─────────

  private skInk(): string { if (this.pack() === 'origami') { return this.cardsDark() ? '#FBF1DB' : '#14213D'; } if (this.pack() === 'jungle') { return this.cardsDark() ? '#F8FBEA' : '#1C2B1E'; } if (this.pack() === 'tide') { return this.cardsDark() ? '#F8FBEA' : '#1C2B1E'; } if (this.pack() === 'diner') { return this.cardsDark() ? '#FFF3D0' : '#2B1B12'; } return Skin.inkColor(this.theme.ink); }
  private skSoft(): string { if (this.pack() === 'origami') { return this.cardsDark() ? '#C9D4E2' : '#4F5D73'; } if (this.pack() === 'jungle') { return this.cardsDark() ? '#D9E9D0' : '#3F5647'; } if (this.pack() === 'tide') { return this.cardsDark() ? '#D9E9D0' : '#3F5647'; } if (this.pack() === 'diner') { return this.cardsDark() ? '#E8D5B5' : '#6B4F3A'; } return Skin.inkSoftColor(this.theme.inkSoft); }
  private skSurface(): string { if (this.pack() === 'origami') { return Skin.isDarkBg(Skin.surfaceBg(this.theme.surface)) ? '#14213D' : '#FBF1DB'; } return Skin.surfaceBg(this.theme.surface); }
  private skPanel(): string { if (this.pack() === 'origami') { return this.cardsDark() ? '#172A46' : '#FDE3C8'; } if (this.pack() === 'jungle') { return this.cardsDark() ? '#13271F' : '#F8F3D4'; } if (this.pack() === 'tide') { return this.cardsDark() ? '#0D2530' : '#E4F5F2'; } if (this.pack() === 'diner') { return this.cardsDark() ? '#2A1C16' : '#FFF3D0'; } return Skin.altBg(this.theme.surfaceAlt); }
  private cardsDark(): boolean { return Skin.isDarkBg(this.skSurface()); }
  private skAccent(): string { return Skin.def().id === Skin.CLASSIC ? Palette.violet : this.skSoft(); }
  private tigerColor(): string { if (this.pack() === 'origami') { return '#C4453A'; } if (this.pack() === 'jungle') { return this.cardsDark() ? '#FFB54D' : '#AE4817'; } if (this.pack() === 'tide') { return this.cardsDark() ? '#FF9F7A' : '#A63C2B'; } if (this.pack() === 'diner') { return this.cardsDark() ? '#FFB45C' : '#B84A19'; } return this.cardsDark() ? '#FFC866' : '#B45309'; }
  private tigerInner(): string { if (this.pack() === 'origami') { return '#FFF9EC'; } if (this.pack() === 'jungle') { return this.cardsDark() ? '#3A2412' : '#FFF3C4'; } if (this.pack() === 'tide') { return this.cardsDark() ? '#3A1E1A' : '#FFF2D9'; } if (this.pack() === 'diner') { return this.cardsDark() ? '#4A2A18' : '#FFF0C8'; } return this.cardsDark() ? '#3A281A' : '#FFF7E6'; }
  private goatColor(): string { if (this.pack() === 'origami') { return '#1F4E79'; } if (this.pack() === 'jungle') { return this.cardsDark() ? '#D9E9D0' : '#2F6B55'; } if (this.pack() === 'tide') { return this.cardsDark() ? '#8FE3D2' : '#0B687A'; } if (this.pack() === 'diner') { return this.cardsDark() ? '#5FD3C2' : '#0F766E'; } return this.cardsDark() ? '#E2E8F0' : '#475569'; }
  private hiSky(): string { if (this.pack() === 'origami') { return '#5B63C4'; } return this.cardsDark() ? '#7DD3FC' : Palette.sky; }
  private hiEmerald(): string { if (this.pack() === 'origami') { return '#0D7E70'; } return this.cardsDark() ? '#4FD1C5' : Palette.emerald; }
  private hiRose(): string { if (this.pack() === 'origami') { return '#CE7A18'; } return this.cardsDark() ? '#FB9AB5' : Palette.rose; }
  private hiAmber(): string { if (this.pack() === 'origami') { return '#14213D'; } if (this.pack() === 'diner') { return this.cardsDark() ? '#FFF3D0' : '#2B1B12'; } return this.cardsDark() ? '#FFC866' : Palette.amber; }

  // ───────── 风格包（仅展示层；RC538 竖切片）─────────

  private pack(): string { return GameStyle.normalize('bagh_chal', this.styleRaw); }
  private say(key: string): void { this.msgKey = key; this.msgA = -1; this.msgB = -1; }
  private setWhy(key: string, a: number, b: number): void { this.whyKey = key; this.whyA = a; this.whyB = b; }
  private clearWhy(): void { this.whyKey = ''; this.whyA = -1; this.whyB = -1; }
  private msgText(): string {
    if (this.msgA < 0) { return BaghStyle.tpl(this.pack(), this.msgKey); }
    return BaghStyle.line(this.pack(), this.msgKey, this.msgA, this.msgB);
  }
  private whyText(): string {
    if (this.whyKey.length === 0) { return ''; }
    return BaghStyle.line(this.pack(), this.whyKey, this.whyA, this.whyB);
  }
  private chooseStyle(pid: string): void {
    if (pid !== this.pack()) { Haptics.tap(); }
    GameStyle.set('bagh_chal', pid);
    this.pickerOpen = false;
    this.drawBoard();
  }

  // ───────── 生命周期 / 回合 ─────────

  private reset(): void {
    this.diff = this.testing ? 1 : GameDiff.of('bagh_chal');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.board = bcInitBoard();
    this.gtp = 20;
    this.turn = 0;
    this.selected = -1;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.hintEat = -1;
    this.over = false;
    this.outcome = 0;
    this.say('msg_start');
    this.clearWhy();
    this.movesPlayed = 0;
    this.posSeen = [];
    this.noCap = 0;
    this.startedAt = Date.now();
    this.seq += 1;
    this.drawBoard();
    if (!this.testing) {
      console.info('BAGH_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' goatsToPlace=' + String(this.gtp) + ' turn=goats');
      this.scheduleAi();
    }
  }

  private scheduleAi(): void {
    const s: number = this.seq;
    setTimeout(() => { this.aiTurn(s); }, 420);
  }

  private aiTurn(s: number): void {
    if (s !== this.seq || this.testing || this.over || this.turn !== 0) { return; }
    const t0: number = Date.now();
    const depth: number = this.aiDepth();
    const p: BcPick = bcPickGoat(this.board, this.gtp, depth);
    if (p.move.kind < 0) { this.finish(1, 'goats_stuck'); return; }
    const pos: BcPos = bcApply(this.board, this.gtp, p.move);
    this.board = pos.b;
    this.gtp = pos.g;
    this.movesPlayed += 1;
    this.noCap += 1;
    this.turn = 1;
    if (!this.testing) {
      console.info('BAGH_AI who=goat kind=' + bcKindName(p.move.kind) + ' from=' + String(p.move.from) + ' to=' + String(p.move.to) + ' nodes=' + String(p.nodes) + ' ms=' + String(Date.now() - t0) + ' depth=' + String(depth));
      console.info('BAGH_MOVE who=goat kind=' + bcKindName(p.move.kind) + ' from=' + String(p.move.from) + ' to=' + String(p.move.to) + ' over=-1 captured=' + String(this.capturedNow()) + ' goatsToPlace=' + String(this.gtp) + ' turn=tiger');
    }
    const tm: BcMove[] = bcTigerMoves(this.board);
    if (tm.length === 0) { this.finish(-1, 'tigers_blocked'); return; }
    if (this.recordDraw()) { return; }
    this.selected = -1;
    this.say('msg_your_turn');
    this.drawBoard();
  }

  /** 记录当前局面（含轮次与待布羊数）；三次重现或连续 100 步无吃子 → 和棋 */
  private recordDraw(): boolean {
    const key: string = this.board.join('') + '|' + String(this.gtp) + '|' + String(this.turn);
    let c: number = 1;
    for (let i = 0; i < this.posSeen.length; i++) { if (this.posSeen[i] === key) { c += 1; } }
    this.posSeen.push(key);
    if (c >= 3) { this.finish(0, 'repeat'); return true; }
    if (this.noCap >= 100) { this.finish(0, 'nocap'); return true; }
    return false;
  }

  private finish(outcome: number, reason: string): void {
    if (this.over) { return; }
    this.over = true;
    this.outcome = outcome;
    this.selected = -1;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.hintEat = -1;
    this.clearWhy();
    this.seq += 1;
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const sc: number = this.scoreFor(outcome, hintsUsed);
    if (outcome === 1) { this.say(reason === 'goats_stuck' ? 'msg_win_stuck' : 'msg_win5'); }
    else if (outcome === 0) { this.say(reason === 'nocap' ? 'msg_draw_nocap' : 'msg_draw_rep'); }
    else { this.say('msg_lose'); }
    if (!this.testing) {
      console.info('BAGH_END outcome=' + (outcome === 1 ? 'win' : (outcome === 0 ? 'draw' : 'lose')) + ' reason=' + reason + ' score=' + String(sc) + ' captured=' + String(this.capturedNow()) + ' goatsToPlace=' + String(this.gtp) + ' hintsUsed=' + String(hintsUsed) + ' moves=' + String(this.movesPlayed) + ' noCap=' + String(this.noCap));
      Haptics.tap();
      LanRace.noteDone();
      const r: GameResult = { gameId: 'bagh_chal', solved: outcome === 1, score: sc, durationMs: Date.now() - this.startedAt };
      this.onFinish(r);
    }
    this.drawBoard();
  }

  // ───────── 交互 ─────────

  private onPoint(idx: number): void {
    if (this.over || this.testing || this.turn !== 1 || idx < 0 || idx >= BC_N) { return; }
    if (this.board[idx] === BC_TIGER) {
      this.selected = this.selected === idx ? -1 : idx;
      this.clearWhy();
      this.say(this.selected >= 0 ? 'msg_selected' : 'msg_start');
      this.drawBoard();
      return;
    }
    if (this.selected < 0) { this.say('msg_pick_first'); this.drawBoard(); return; }
    const tm: BcMove[] = bcTigerMoves(this.board);
    let found: BcMove = bcNone();
    for (let i = 0; i < tm.length; i++) {
      const m: BcMove = tm[i];
      if (m.from === this.selected && m.to === idx) {
        if (m.kind === 2 || found.kind < 0) { found = m; }
      }
    }
    if (found.kind < 0) { this.say('msg_bad_move'); this.drawBoard(); return; }
    const wasCap: boolean = found.kind === 2;
    const pos: BcPos = bcApply(this.board, this.gtp, found);
    this.board = pos.b;
    this.gtp = pos.g;
    this.turn = 0;
    this.selected = -1;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.hintEat = -1;
    this.clearWhy();
    this.movesPlayed += 1;
    this.noCap = wasCap ? 0 : this.noCap + 1;
    this.say(wasCap ? 'msg_jump' : 'msg_step');
    if (!this.testing) {
      Haptics.tap();
      console.info('BAGH_MOVE who=tiger kind=' + bcKindName(found.kind) + ' from=' + String(found.from) + ' to=' + String(found.to) + ' over=' + String(found.over) + ' captured=' + String(this.capturedNow()) + ' goatsToPlace=' + String(this.gtp) + ' turn=goats');
    }
    if (this.capturedNow() >= BC_TARGET) { this.finish(1, 'five'); return; }
    if (bcGoatMoves(this.board, this.gtp).length === 0) { this.finish(1, 'goats_stuck'); return; }
    if (this.recordDraw()) { return; }
    this.seq += 1;
    this.drawBoard();
    if (!this.testing) { this.scheduleAi(); }
  }

  private hint(): void {
    if (this.over || this.testing || this.turn !== 1) { return; }
    if (this.hintsLeft <= 0) { this.say('msg_no_hints'); this.drawBoard(); return; }
    const t0: number = Date.now();
    const depth: number = this.hintDepth();
    const p: BcPick = bcPickTiger(this.board, this.gtp, depth);
    if (p.move.kind < 0) { return; }
    this.hintsLeft -= 1;
    this.selected = -1;
    this.hintFrom = p.move.from;
    this.hintTo = p.move.to;
    this.hintEat = p.move.kind === 2 ? p.move.over : -1;
    const pos: BcPos = bcApply(this.board, this.gtp, p.move);
    const gAfter: number = bcCountGoats(pos.b);
    const mob: number = bcTigerMoves(pos.b).length;
    if (p.move.kind === 2) {
      this.say('msg_hint_jump');
      this.setWhy('why_jump', gAfter, mob);
    } else {
      this.say('msg_hint_step');
      this.setWhy('why_step', mob, 0);
    }
    if (!this.testing) {
      Haptics.tap();
      console.info('BAGH_HINT kind=' + bcKindName(p.move.kind) + ' from=' + String(p.move.from) + ' to=' + String(p.move.to) + ' over=' + String(p.move.over) + ' hintsLeft=' + String(this.hintsLeft) + ' capturedAfter=' + String(bcCaptured(pos.b, pos.g)) + ' goatsOnBoardAfter=' + String(gAfter) + ' mobilityAfter=' + String(mob) + ' nodes=' + String(p.nodes) + ' ms=' + String(Date.now() - t0) + ' score=' + String(this.scoreNow()));
    }
    this.drawBoard();
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 邻接：角3、边中5、内四点8、中心8、普通边点3；总边数 56
    let degSum: number = 0;
    for (let i = 0; i < BC_N; i++) { degSum += BC_ADJ[i].length; }
    const t1: boolean = BC_ADJ[0].length === 3 && BC_ADJ[2].length === 5 && BC_ADJ[6].length === 8 && BC_ADJ[12].length === 8 && BC_ADJ[1].length === 3 && degSum === 112;
    // t2 初始局面与羊先手布放阶段
    const init: number[] = bcInitBoard();
    const gm0: BcMove[] = bcGoatMoves(init, 20);
    let allPlace: boolean = true;
    for (let i = 0; i < gm0.length; i++) { if (gm0[i].kind !== 0) { allPlace = false; } }
    const t2: boolean = init[0] === BC_TIGER && init[4] === BC_TIGER && init[20] === BC_TIGER && init[24] === BC_TIGER && bcCountTigers(init) === 4 && bcCountGoats(init) === 0 && bcCaptured(init, 20) === 0 && gm0.length === 21 && allPlace && bcTigerMoves(init).length === 12;
    // t3 直线跳吃识别：虎(0,0) 跳过羊(1,0) 落 (2,0)
    const b3: number[] = bcInitBoard();
    b3[5] = BC_GOAT;
    const tm3: BcMove[] = bcTigerMoves(b3);
    const t3: boolean = bcHasMove(tm3, 2, 0, 10, 5) && bcGoatMoves(b3, 19).length === 20;
    // t4 跳吃合法性/落子/菱形线：不能跳虎；跳后移除羊且吃子数 +1；菱形线 (0,2)->跳过(1,3)->(2,4)
    const b4a: number[] = bcInitBoard();
    b4a[5] = BC_TIGER;
    const noTigerJump: boolean = !bcHasMove(bcTigerMoves(b4a), 2, 0, 10, 5);
    const p4: BcPos = bcApply(b3, 19, bcMove(2, 0, 10, 5));
    const applyOk: boolean = bcCaptured(p4.b, p4.g) === 1 && p4.b[5] === 0 && p4.b[10] === BC_TIGER && p4.b[0] === 0 && p4.g === 19;
    const b4c: number[] = bcEmptyBoard();
    b4c[2] = BC_TIGER;
    b4c[8] = BC_GOAT;
    const diamondOk: boolean = bcHasMove(bcTigerMoves(b4c), 2, 2, 14, 8);
    const t4: boolean = noTigerJump && applyOk && diamondOk;
    // t5 羊阶段：未布完只能放空点；布完只能走一步；所有相邻点被占时无步可走
    const b5: number[] = bcAllGoats();
    b5[1] = 0;
    b5[0] = BC_TIGER;
    b5[2] = BC_TIGER;
    b5[6] = BC_TIGER;
    b5[24] = BC_TIGER;
    const gm5: BcMove[] = bcGoatMoves(b5, 0);
    const allStep: boolean = bcHasMove(bcGoatMoves(b5.slice(), 1), 0, -1, 1, -1);
    const t5: boolean = gm5.length === 0 && allStep && bcTigerMoves(b5).length > 0 && bcCaptured(b5, 0) === 0;
    // t6 四虎被围死：羊占住四角虎的全部邻点及跳跃落点后，猛虎无任何合法步
    const b6: number[] = bcInitBoard();
    const block: number[] = [1, 2, 5, 6, 10, 12, 3, 8, 9, 14, 15, 16, 21, 22, 18, 19, 23];
    for (let i = 0; i < block.length; i++) { b6[block[i]] = BC_GOAT; }
    const t6: boolean = bcTigerMoves(b6).length === 0 && bcCountGoats(b6) === 17 && bcCaptured(b6, 3) === 0;
    // t7 计分：胜100/和40/负20，每用一次提示 -5，下限 20
    const t7: boolean = this.scoreFor(1, 0) === 100 && this.scoreFor(0, 0) === 40 && this.scoreFor(-1, 0) === 20 && this.scoreFor(1, 2) === 90 && this.scoreFor(1, 20) === 20;
    // t8 AI 冒烟：普通羊 AI 首步合法且为布放；得到新局面后普通提示为合法猛虎走法
    const p8: BcPick = bcPickGoat(init, 20, 2);
    const pos8: BcPos = bcApply(init, 20, p8.move);
    const h8: BcPick = bcPickTiger(pos8.b, pos8.g, 2);
    const h8ok: boolean = h8.move.kind >= 0 && bcHasMove(bcTigerMoves(pos8.b), h8.move.kind, h8.move.from, h8.move.to, h8.move.over);
    const t8: boolean = p8.move.kind === 0 && p8.move.to >= 0 && p8.move.to < BC_N && pos8.b[p8.move.to] === BC_GOAT && pos8.g === 19 && p8.nodes > 0 && h8ok && h8.nodes > 0;
    const ok: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    this.testing = false;
    console.info('BAGHCHALTEST ' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(Date.now() - t0) + ' nodes=' + String(p8.nodes + h8.nodes));
    this.reset();
  }

  // ───────── 绘制 ─────────

  private cx(c: number): number { return BC_M + c * BC_S; }
  private cy(r: number): number { return BC_M + r * BC_S; }

  private drawRing(ctx: CanvasRenderingContext2D, x: number, y: number, rad: number, color: string, lw: number): void {
    ctx.beginPath();
    ctx.arc(x, y, rad, 0, Math.PI * 2);
    ctx.lineWidth = lw;
    ctx.strokeStyle = color;
    ctx.stroke();
  }

  private drawBoard(): void {
    if (!this.ready) { return; }
    const ctx: CanvasRenderingContext2D = this.ctx;
    ctx.clearRect(0, 0, BC_W, BC_W);
    // 圆角棋盘衬底（皮肤 altBg）
    const rad: number = 16;
    ctx.beginPath();
    ctx.moveTo(rad, 0);
    ctx.lineTo(BC_W - rad, 0);
    ctx.arc(BC_W - rad, rad, rad, -Math.PI / 2, 0);
    ctx.lineTo(BC_W, BC_W - rad);
    ctx.arc(BC_W - rad, BC_W - rad, rad, 0, Math.PI / 2);
    ctx.lineTo(rad, BC_W);
    ctx.arc(rad, BC_W - rad, rad, Math.PI / 2, Math.PI);
    ctx.lineTo(0, rad);
    ctx.arc(rad, rad, rad, Math.PI, Math.PI * 1.5);
    ctx.closePath();
    ctx.fillStyle = this.pack() === 'origami' ? '#FFF9EC' : this.skPanel();
    ctx.fill();
    // 棋盘连线：全部横竖线 + 全部非同行同列的邻接边（两条大对角线与菱形边）；使用可读的皮肤次墨色
    ctx.strokeStyle = this.pack() === 'origami' ? '#70829B' : this.skSoft();
    ctx.lineWidth = 1.3;
    for (let r = 0; r < 5; r++) {
      ctx.beginPath();
      ctx.moveTo(this.cx(0), this.cy(r));
      ctx.lineTo(this.cx(4), this.cy(r));
      ctx.stroke();
    }
    for (let c = 0; c < 5; c++) {
      ctx.beginPath();
      ctx.moveTo(this.cx(c), this.cy(0));
      ctx.lineTo(this.cx(c), this.cy(4));
      ctx.stroke();
    }
    for (let i = 0; i < BC_N; i++) {
      for (let k = 0; k < BC_ADJ[i].length; k++) {
        const j: number = BC_ADJ[i][k];
        if (j <= i) { continue; }
        const ri: number = Math.floor(i / 5);
        const ci: number = i % 5;
        const rj: number = Math.floor(j / 5);
        const cj: number = j % 5;
        if (ri === rj || ci === cj) { continue; }
        ctx.beginPath();
        ctx.moveTo(this.cx(ci), this.cy(ri));
        ctx.lineTo(this.cx(cj), this.cy(rj));
        ctx.stroke();
      }
    }
    // 空点小圆
    for (let i = 0; i < BC_N; i++) {
      const x: number = this.cx(i % 5);
      const y: number = this.cy(Math.floor(i / 5));
      ctx.beginPath();
      ctx.arc(x, y, 5, 0, Math.PI * 2);
      ctx.fillStyle = this.pack() === 'origami' ? '#FDE3C8' : this.skSurface();
      ctx.fill();
      ctx.lineWidth = this.pack() === 'origami' ? 1.6 : 1.2;
      ctx.strokeStyle = this.pack() === 'origami' ? '#4F5D73' : this.skSoft();
      ctx.stroke();
    }
    // 选中猛虎时的合法落点圈：蓝=可走一步，绿=可跳吃，红=将被吃掉的羊
    if (this.selected >= 0 && this.turn === 1 && !this.over) {
      const tm: BcMove[] = bcTigerMoves(this.board);
      for (let i = 0; i < tm.length; i++) {
        const m: BcMove = tm[i];
        if (m.from !== this.selected) { continue; }
        if (m.kind === 1) { this.drawRing(ctx, this.cx(m.to % 5), this.cy(Math.floor(m.to / 5)), 23, this.hiSky(), 2.4); }
        else if (m.kind === 2) {
          this.drawRing(ctx, this.cx(m.to % 5), this.cy(Math.floor(m.to / 5)), 23, this.hiEmerald(), 2.8);
          this.drawRing(ctx, this.cx(m.over % 5), this.cy(Math.floor(m.over / 5)), 16, this.hiRose(), 2.2);
        }
      }
    }
    // 提示圈：起点天蓝、落点绿、被吃羊玫红
    if (this.hintFrom >= 0) { this.drawRing(ctx, this.cx(this.hintFrom % 5), this.cy(Math.floor(this.hintFrom / 5)), 23, this.hiSky(), 3.2); }
    if (this.hintTo >= 0) { this.drawRing(ctx, this.cx(this.hintTo % 5), this.cy(Math.floor(this.hintTo / 5)), 23, this.hiEmerald(), 3.2); }
    if (this.hintEat >= 0) { this.drawRing(ctx, this.cx(this.hintEat % 5), this.cy(Math.floor(this.hintEat / 5)), 15, this.hiRose(), 2.8); }
    // 棋子：羊=小冷色珠；虎=大琥珀圆环（外圈虎色、内盘米白/深褐、中心虎色点）
    for (let i = 0; i < BC_N; i++) {
      const v: number = this.board[i];
      if (v === 0) { continue; }
      const x: number = this.cx(i % 5);
      const y: number = this.cy(Math.floor(i / 5));
      if (v === BC_GOAT) {
        ctx.beginPath();
        ctx.arc(x, y, 9.5, 0, Math.PI * 2);
        ctx.fillStyle = this.goatColor();
        ctx.fill();
        ctx.beginPath();
        ctx.arc(x - 2.6, y - 2.6, 2.4, 0, Math.PI * 2);
        ctx.fillStyle = this.pack() === 'origami' ? '#FFF9EC' : (this.cardsDark() ? '#475569' : '#F8FAFC');
        ctx.fill();
      } else if (v === BC_TIGER) {
        ctx.beginPath();
        ctx.arc(x, y, 17, 0, Math.PI * 2);
        ctx.fillStyle = this.tigerColor();
        ctx.fill();
        ctx.beginPath();
        ctx.arc(x, y, 8, 0, Math.PI * 2);
        ctx.fillStyle = this.tigerInner();
        ctx.fill();
        ctx.beginPath();
        ctx.arc(x, y, 3.5, 0, Math.PI * 2);
        ctx.fillStyle = this.tigerColor();
        ctx.fill();
      }
    }
    if (this.selected >= 0 && this.board[this.selected] === BC_TIGER) {
      this.drawRing(ctx, this.cx(this.selected % 5), this.cy(Math.floor(this.selected / 5)), 23, this.hiAmber(), 3.2);
    }
  }

  // ───────── UI 辅助 ─────────

  private statusText(): string {
    if (this.over) { return BaghStyle.tpl(this.pack(), 'status_over'); }
    if (this.turn === 0) { return BaghStyle.tpl(this.pack(), 'status_ai'); }
    return BaghStyle.tpl(this.pack(), 'status_your');
  }

  // ───────── 风格包视觉参数（只影响展示；颜色随深浅/皮肤可读）─────────

  private isStd(): boolean { return this.pack() === 'standard'; }
  private accentFor(p: string): string {
    if (p === 'origami') { return this.cardsDark() ? '#FF8A75' : '#1F4E79'; }
    if (p === 'brat') { return this.cardsDark() ? '#F9A8D4' : '#BE185D'; }
    if (p === 'nonsense') { return this.cardsDark() ? '#C7D2FE' : '#3730A3'; }
    if (p === 'chibi') { return this.cardsDark() ? '#5EEAD4' : '#0F766E'; }
    if (p === 'chuuni') { return this.cardsDark() ? '#FCA5A5' : '#B91C1C'; }
    if (p === 'jianghu') { return this.cardsDark() ? '#FCD34D' : '#92400E'; }
    if (p === 'cyber') { return this.cardsDark() ? '#38BDF8' : '#0369A1'; }
    if (p === 'maid') { return this.cardsDark() ? '#A3E635' : '#3F6212'; }
    if (p === 'buzz') { return this.cardsDark() ? '#F0ABFC' : '#A21CAF'; }
    if (p === 'bulletin') { return this.cardsDark() ? '#FDA4AF' : '#9F1239'; }
    if (p === 'jungle') { return this.cardsDark() ? '#D9E86B' : '#176B4D'; }
    if (p === 'tide') { return this.cardsDark() ? '#FFD27A' : '#0B5F73'; }
    if (p === 'diner') { return this.cardsDark() ? '#FFD166' : '#8A4B2A'; }
    // 标准包在 classic 皮肤下用同属紫色的可读变体：浅底 #6D28D9（对比 6.62–7.10）、深底 #C4B5FD（7.92–11.38）；
    // 旧 Palette.violet #8558EC 在 #F8FAFC 仅 4.36、深底仅 ~3.9，低于正文 AA 4.5。其他皮肤仍沿用 skAccent()（skSoft）。
    if (Skin.def().id === Skin.CLASSIC) { return this.cardsDark() ? '#C4B5FD' : '#6D28D9'; }
    return this.skAccent();
  }
  private styAccent(): string { return this.accentFor(this.pack()); }
  private badgeOf(pid: string): Resource {
    if (pid === 'brat') { return $r('app.media.sbagh_brat'); }
    if (pid === 'nonsense') { return $r('app.media.sbagh_nonsense'); }
    if (pid === 'chibi') { return $r('app.media.sbagh_chibi'); }
    if (pid === 'chuuni') { return $r('app.media.sbagh_chuuni'); }
    if (pid === 'jianghu') { return $r('app.media.sbagh_jianghu'); }
    if (pid === 'cyber') { return $r('app.media.sbagh_cyber'); }
    if (pid === 'maid') { return $r('app.media.sbagh_maid'); }
    if (pid === 'buzz') { return $r('app.media.sbagh_buzz'); }
    if (pid === 'bulletin') { return $r('app.media.sbagh_bulletin'); }
    if (pid === 'jungle') { return $r('app.media.sbagh_jungle'); }
    if (pid === 'tide') { return $r('app.media.sbagh_tide'); }
    if (pid === 'diner') { return $r('app.media.sbagh_diner'); }
    if (pid === 'origami') { return $r('app.media.sbagh_origami'); }
    return $r('app.media.sbagh_standard');
  }
  private gapSize(): number { const p: string = this.pack(); return p === 'nonsense' ? 3 : (p === 'chuuni' || p === 'jianghu' || p === 'cyber' || p === 'maid' || p === 'buzz' || p === 'bulletin' ? 4 : 5); }
  private titleSize(): number { const p: string = this.pack(); if (p === 'origami') { return FontSize.md; } return p === 'nonsense' ? FontSize.sm : (p === 'chuuni' || p === 'jianghu' || p === 'cyber' || p === 'maid' || p === 'buzz' || p === 'bulletin' ? FontSize.md : FontSize.lg); }
  private titleItalic(): boolean { const p: string = this.pack(); return p === 'brat' || p === 'nonsense' || p === 'chuuni' || p === 'cyber'; }
  private titleSpacing(): number { const p: string = this.pack(); return p === 'nonsense' ? 0.3 : (p === 'chibi' ? 0.8 : (p === 'chuuni' ? 1.0 : (p === 'jianghu' ? 1.6 : (p === 'cyber' ? 1.8 : (p === 'maid' ? 0.4 : (p === 'buzz' ? 0.6 : (p === 'bulletin' ? 1.0 : (p === 'jungle' || p === 'tide' ? 0.8 : (p === 'diner' || p === 'origami' ? 0.8 : 0))))))))); }
  private titleLines(): number { const p: string = this.pack(); if (p === 'origami') { return 1; } return p === 'nonsense' ? 4 : (p === 'standard' ? 1 : ((p === 'cyber' || p === 'maid' || p === 'buzz' || p === 'bulletin') ? 3 : 2)); }
  private tagSize(): number { const p: string = this.pack(); return p === 'nonsense' ? FontSize.xxs : (p === 'chuuni' || p === 'jianghu' || p === 'cyber' || p === 'maid' || p === 'buzz' || p === 'bulletin' ? FontSize.xs : FontSize.sm); }
  private tagLines(): number { const p: string = this.pack(); return p === 'nonsense' ? 5 : (p === 'standard' ? 2 : ((p === 'cyber' || p === 'maid' || p === 'buzz' || p === 'bulletin') ? 4 : 3)); }
  private pillSize(): number { return this.pack() === 'nonsense' ? FontSize.xxs : FontSize.xs; }
  private pillPadV(): number { return this.pack() === 'nonsense' ? 4 : 6; }
  private pillPadH(): number { return this.pack() === 'nonsense' ? 10 : 12; }
  private pillMarV(): number { return this.pack() === 'nonsense' ? 1 : 2; }
  private pillRadius(): number { const p: string = this.pack(); return p === 'brat' ? 18 : (p === 'nonsense' ? 5 : (p === 'chibi' ? 16 : (p === 'chuuni' ? 8 : (p === 'jianghu' ? 3 : (p === 'cyber' ? 2 : (p === 'maid' ? 14 : (p === 'buzz' ? 6 : (p === 'bulletin' ? 4 : (p === 'jungle' || p === 'tide' ? 20 : (p === 'diner' ? 18 : (p === 'origami' ? 6 : 10))))))))))); }
  private pillBorder(): string { return this.isStd() ? Skin.def().line : this.styAccent(); }
  private pillBorderW(): number {
    const p: string = this.pack();
    if (this.isStd()) { return 1; }
    if (p === 'origami') { return 1.8; }
    if (p === 'jungle' || p === 'tide' || p === 'diner') { return 2.0; }
    if (p === 'chuuni') { return 1.8; }
    if (p === 'jianghu') { return 1.2; }
    if (p === 'cyber') { return 1.6; }
    if (p === 'maid') { return 1.3; }
    if (p === 'buzz' || p === 'bulletin') { return 1.5; }
    return 1.4;
  }
  private pillBg(): string { const p: string = this.pack(); return p === 'nonsense' || p === 'jianghu' || p === 'cyber' || p === 'buzz' || p === 'bulletin' || p === 'jungle' || p === 'tide' || p === 'diner' || p === 'origami' ? this.skPanel() : this.skSurface(); }
  private pillWeight(): FontWeight { const p: string = this.pack(); return p === 'nonsense' || p === 'jianghu' ? FontWeight.Normal : FontWeight.Bold; }
  private pillLines(): number { const p: string = this.pack(); return p === 'nonsense' ? 4 : (p === 'standard' ? 1 : ((p === 'cyber' || p === 'maid' || p === 'buzz' || p === 'bulletin') ? 3 : 2)); }
  private statusLines(): number { return this.isStd() ? 1 : 2; }
  private statusSize(): number { const p: string = this.pack(); return p === 'nonsense' || p === 'chuuni' || p === 'jianghu' || p === 'cyber' || p === 'maid' || p === 'buzz' || p === 'bulletin' ? FontSize.xs : FontSize.sm; }
  private hintSize(): number { return this.pack() === 'nonsense' ? FontSize.xxs : FontSize.xs; }
  private msgSize(): number { const p: string = this.pack(); return p === 'nonsense' ? FontSize.xxs : (p === 'chuuni' || p === 'jianghu' || p === 'cyber' || p === 'maid' || p === 'buzz' || p === 'bulletin' ? FontSize.xs : FontSize.sm); }
  private msgLines(): number { const p: string = this.pack(); return p === 'nonsense' ? 5 : (p === 'standard' ? 3 : ((p === 'cyber' || p === 'maid' || p === 'buzz' || p === 'bulletin') ? 5 : 4)); }
  private whyLines(): number { const p: string = this.pack(); return p === 'nonsense' || p === 'cyber' || p === 'maid' || p === 'buzz' || p === 'bulletin' ? 5 : (p === 'standard' ? 3 : 4); }
  private btnHeight(): number { const p: string = this.pack(); return p === 'nonsense' ? 34 : (p === 'chuuni' || p === 'jianghu' || p === 'cyber' || p === 'maid' || p === 'buzz' || p === 'bulletin' ? 36 : 38); }
  private btnRadius(): number { const p: string = this.pack(); return p === 'nonsense' ? 5 : (p === 'chuuni' ? 8 : (p === 'jianghu' ? 3 : (p === 'cyber' ? 2 : (p === 'maid' ? 14 : (p === 'buzz' ? 6 : (p === 'bulletin' ? 4 : (p === 'jungle' || p === 'tide' ? 20 : (p === 'diner' ? 14 : (p === 'origami' ? 6 : 19))))))))); }
  private btnBorderW(): number { return this.isStd() ? 0 : 1; }
  private btnBorder(): string { return this.isStd() ? this.skSurface() : this.styAccent(); }
  private msgStyleItalic(): boolean { const p: string = this.pack(); return p === 'nonsense' || p === 'chuuni'; }

  build() {
    Stack() {
      Scroll() {
        Column() {
          Column({ space: this.gapSize() }) {
          Row({ space: Space.xs }) {
            Image(this.badgeOf(this.pack())).width(22).height(22).objectFit(ImageFit.Contain).borderRadius(6)
            Text(BaghStyle.tpl(this.pack(), 'title')).fontSize(this.titleSize()).fontWeight(FontWeight.Bold)
              .fontStyle(this.titleItalic() ? FontStyle.Italic : FontStyle.Normal).letterSpacing(this.titleSpacing())
              .fontColor(this.pack() === 'origami' ? this.styAccent() : this.skInk()).textAlign(TextAlign.Center).maxLines(this.titleLines()).constraintSize({ maxWidth: '92%' })
          }
          .width('100%').justifyContent(FlexAlign.Center).alignItems(VerticalAlign.Center)
          Text(BaghStyle.tpl(this.pack(), 'tagline')).fontSize(this.tagSize())
            .fontStyle(this.pack() === 'nonsense' ? FontStyle.Italic : FontStyle.Normal)
            .fontColor(this.styAccent()).textAlign(TextAlign.Center).width('100%').maxLines(this.tagLines())

          Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
            Text(BaghStyle.line(this.pack(), 'pill_cap', this.capturedNow(), BC_TARGET))
              .fontSize(this.pillSize()).fontWeight(this.pillWeight()).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(this.pillLines()).constraintSize({ maxWidth: '100%' }).padding({ top: this.pillPadV(), bottom: this.pillPadV(), left: this.pillPadH(), right: this.pillPadH() }).margin({ left: 3, right: 3, top: this.pillMarV(), bottom: this.pillMarV() }).backgroundColor(this.pillBg()).border({ width: this.pillBorderW(), color: this.pillBorder() }).borderRadius(this.pillRadius())
            Text(BaghStyle.line(this.pack(), 'pill_score', this.scoreNow()))
              .fontSize(this.pillSize()).fontWeight(this.pillWeight()).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(this.pillLines()).constraintSize({ maxWidth: '100%' }).padding({ top: this.pillPadV(), bottom: this.pillPadV(), left: this.pillPadH(), right: this.pillPadH() }).margin({ left: 3, right: 3, top: this.pillMarV(), bottom: this.pillMarV() }).backgroundColor(this.pillBg()).border({ width: this.pillBorderW(), color: this.pillBorder() }).borderRadius(this.pillRadius())
            Text(BaghStyle.line(this.pack(), 'pill_goat', this.gtp))
              .fontSize(this.pillSize()).fontWeight(this.pillWeight()).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(this.pillLines()).constraintSize({ maxWidth: '100%' }).padding({ top: this.pillPadV(), bottom: this.pillPadV(), left: this.pillPadH(), right: this.pillPadH() }).margin({ left: 3, right: 3, top: this.pillMarV(), bottom: this.pillMarV() }).backgroundColor(this.pillBg()).border({ width: this.pillBorderW(), color: this.pillBorder() }).borderRadius(this.pillRadius())
          }
          .width('100%')

          if (this.isStd()) {
            Row({ space: Space.xs }) {
              Text(this.statusText())
                .fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1).maxLines(1)
              Text(BaghStyle.hintIcon(this.pack()) + ' ' + BaghStyle.line(this.pack(), 'hint_left', this.hintsLeft, this.hintsMax)).fontSize(FontSize.xs).fontColor(this.skSoft()).maxLines(1)
            }
            .width('100%')
          } else {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Center, alignItems: ItemAlign.Center }) {
              Text(this.statusText())
                .fontSize(this.statusSize()).fontWeight(FontWeight.Bold).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(this.statusLines()).constraintSize({ maxWidth: '100%' }).margin({ left: 6, right: 6 })
              Text(BaghStyle.hintIcon(this.pack()) + ' ' + BaghStyle.line(this.pack(), 'hint_left', this.hintsLeft, this.hintsMax)).fontSize(this.hintSize()).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(2).constraintSize({ maxWidth: '100%' }).margin({ left: 6, right: 6 })
            }
            .width('100%')
          }

          Canvas(this.ctx)
            .width(BC_W)
            .height(BC_W)
            .onReady(() => { this.ready = true; this.drawBoard(); })
            .onTouch((e: TouchEvent) => {
              if (e.type !== TouchType.Down || this.over || this.testing || this.turn !== 1) { return; }
              const x: number = e.touches[0].x;
              const y: number = e.touches[0].y;
              const c: number = Math.round((x - BC_M) / BC_S);
              const r: number = Math.round((y - BC_M) / BC_S);
              if (c < 0 || c > 4 || r < 0 || r > 4) { return; }
              if (Math.abs(x - this.cx(c)) > BC_HIT || Math.abs(y - this.cy(r)) > BC_HIT) { return; }
              this.onPoint(r * 5 + c);
            })

          Text(this.msgText())
            .fontSize(this.msgSize()).fontWeight(FontWeight.Bold).fontStyle(this.msgStyleItalic() ? FontStyle.Italic : FontStyle.Normal).fontColor(this.skInk()).textAlign(TextAlign.Center).maxLines(this.msgLines()).width('100%')
          if (this.whyKey.length > 0) {
            Text(this.whyText()).fontSize(FontSize.xs).fontColor(this.skSoft()).textAlign(TextAlign.Center).maxLines(this.whyLines()).width('100%')
          }

          Row({ space: Space.xs }) {
            Button(BaghStyle.tpl(this.pack(), 'btn_hint')).fontSize(FontSize.xs).fontColor(this.skInk()).backgroundColor(this.pack() === 'jungle' || this.pack() === 'tide' || this.pack() === 'diner' || this.pack() === 'origami' ? this.skPanel() : this.skSurface()).borderRadius(this.btnRadius()).border({ width: this.btnBorderW(), color: this.btnBorder() }).height(this.btnHeight()).padding({ left: 2, right: 2 }).layoutWeight(1)
              .enabled(this.hintUsable()).opacity(this.hintUsable() ? 1 : 0.45).onClick(() => { this.hint(); })
            Button(BaghStyle.tpl(this.pack(), 'btn_restart')).fontSize(FontSize.xs).fontColor(this.skInk()).backgroundColor(this.pack() === 'jungle' || this.pack() === 'tide' || this.pack() === 'diner' || this.pack() === 'origami' ? this.skPanel() : this.skSurface()).borderRadius(this.btnRadius()).border({ width: this.btnBorderW(), color: this.btnBorder() }).height(this.btnHeight()).padding({ left: 2, right: 2 }).layoutWeight(1)
              .onClick(() => { this.restartNow(); })
          }
          .width('100%')

          // 风格包入口（随时可换；只改展示层，不重置棋局）
          Row({ space: 4 }) {
            Text(BaghStyle.pickerTitle() + ' · ' + BaghStyle.packName(this.pack()) + ' ▾')
              .fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(2).textAlign(TextAlign.Center)
          }
          .padding({ left: 10, right: 10, top: 4, bottom: 4 }).margin({ top: 2 })
          .backgroundColor(this.skPanel()).borderRadius(this.pack() === 'jungle' || this.pack() === 'tide' ? 20 : (this.pack() === 'origami' ? 6 : (this.pack() === 'diner' ? 18 : 12)))
          .onClick(() => { this.pickerOpen = true; })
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

      if (this.pickerOpen) {
        Column() {
          Column({ space: 6 }) {
            Row({ space: 6 }) {
              Text(BaghStyle.pickerTitle()).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.skInk()).layoutWeight(1)
              Button('✕').fontSize(FontSize.xs).fontColor(this.skInk()).backgroundColor(this.skPanel()).width(32).height(32).padding(0).borderRadius(16)
                .onClick(() => { this.pickerOpen = false; })
            }
            .width('100%').alignItems(VerticalAlign.Center)
            Text(BaghStyle.pickerDesc()).fontSize(FontSize.xxs).fontColor(this.skSoft()).maxLines(4).width('100%')
            // RC694：风格选择器身份预览——展示当前风格的豆包原创1024场景主插画，保留下方原徽章/文案列表。
            Image(StyleSceneArt.of(this.pack()))
              .width('100%').aspectRatio(1).constraintSize({ maxWidth: 260, maxHeight: 260 })
              .objectFit(ImageFit.Contain).borderRadius(14)
              .backgroundColor(this.skSurface())
              .border({ width: 1, color: Skin.def().line })
              .accessibilityText(BaghStyle.packName(this.pack()))
            Scroll() {
              Column({ space: 6 }) {
                ForEach(BaghStyle.IDS, (pid: string) => {
                  Row({ space: 8 }) {
                    Image(this.badgeOf(pid)).width(32).height(32).objectFit(ImageFit.Contain).borderRadius(8)
                    Column({ space: 2 }) {
                      Text(BaghStyle.packName(pid)).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.skInk()).maxLines(2).width('100%')
        Text(BaghStyle.packDesc(pid)).fontSize(FontSize.xxs).fontColor(this.skSoft()).width('100%')
                    }
                    .layoutWeight(1).alignItems(HorizontalAlign.Start)
                    Text(this.pack() === pid ? '✓' : '').fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.accentFor(pid)).width(20).textAlign(TextAlign.End)
                  }
                  .width('100%').padding({ left: 9, right: 9, top: 6, bottom: 6 }).borderRadius(11)
                  .backgroundColor(this.pack() === pid ? this.skPanel() : this.skSurface())
                  .border({ width: 1, color: this.pack() === pid ? this.accentFor(pid) : Skin.def().line })
                  .onClick(() => { this.chooseStyle(pid); })
                }, (pid: string) => pid)
              }
              .width('100%')
            }
            .width('100%')
            .constraintSize({ maxHeight: 260 })
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
          }
          .width('90%').constraintSize({ maxWidth: 380 }).padding(12)
          .backgroundColor(this.skSurface()).borderRadius(18).border({ width: 1, color: Skin.def().line })
        }
        .width('100%').height('100%').justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
        .backgroundColor('#99000000')
        .onClick(() => { this.pickerOpen = false; })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(this.pack() === 'origami' ? this.skSurface() : '#00000000')
    .alignContent(Alignment.Center)
  }

  private hintUsable(): boolean { return !this.over && !this.testing && this.turn === 1 && this.hintsLeft > 0; }

  private restartNow(): void {
    Haptics.tap();
    this.seq += 1;
    this.reset();
  }
}
