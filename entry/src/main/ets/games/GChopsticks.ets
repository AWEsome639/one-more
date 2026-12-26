/**
 * 手指游戏 / Chopsticks（#427，数学·博弈 / 组合博弈）
 *
 * 规则（2 人，双方各两只手，按从小到大排列 a≤b；每只手的值 0..4，0 为死手）：
 *   · 初始双方都是 (1,1)，玩家先手。
 *   · 攻击：用自己一只活手 x 碰对手一只活手 y，被碰的手变成 y+x；若 y+x ≥ 5 立即变成 0（死手）。
 *     自己的手不变；死手不能攻击、不能被打。
 *   · 分牌：当自己的两只手都活着（都 ≥1）时，可把两手指头总数 S=a+b 重新分成 (x, S−x)
 *     （1≤x≤floor(S/2)，两只都 1..4；结果与当前 (a,b) 相同不算一手）。
 *     死手不能靠分牌复活（只有两只都活着才能分牌）。
 *   · 使对手两只手都变成 0 的一手立即获胜：等价于下一状态（对手视角，当前手两数都为 0）为必败。
 *   · 重复局面边界：同一局面（同一方走、四手数字相同）在本局第三次出现时立即判和（双方不得分胜负，本局得 20 分）。
 * 求解（精确、可复算）：
 *   · 合法状态 = (我方两手 a≤b, 对方两手 c≤d)，值 0..4 → 15×15 = 225 个。
 *   · 结局表 outcome[state] ∈ {+1 必胜(W), -1 必败(L), 0 和(D)}：
 *       基础：当前方两手 (0,0) → L；对方两手 (0,0) 且当前方未死 → W。
 *       不动点传播：若存在一手到 L → W；若所有合法手都到 W（且至少有合法手）→ L；最后仍未定的为 D。
 *       实测（本轮 Python 不动点/队列双算 + ArkTS 自测）：225 状态 W=160、L=65、D=0（没有理论上的和棋状态）；
 *       初始 1111 为 L（先手面对完全最优对手必败）；但普通/简单 AI 可以被玩家以困难策略击败。
 *   · 困难档/提示：选下一局面 outcome=-1 的走法（必留必败位）；没有则选排序最靠前的走法（次序 = 攻击按 a*10+b、分牌按 100+a 升序）。
 *   · 普通档（贪心）：击杀优先——最大化对手死手数，再最小化对手剩余手数值总和（即优先打掉更大价值的手）；并列按次序最靠前。
 *       （注意：评估的是 next 状态的前两位 n0,n1 = 对手被攻击后的两手；不是后两位。）
 *   · 简单档：所有合法走法中等概率随机。
 *   · 公平性：完全信息（双方手指数公开），aiChooseIndex(tier, state) 只读公开状态；easy 用 Math.random 选合法下标。
 * 提示：困难档最优手 + 走后对手局面 L/W 的讲解（L → 走后对手面对必败局面…；W → 当前局面对手有必胜应对…）；每用一次 −1，用尽复用旧文案。
 * 计分：胜 100；负 20；重复三次判和 20（不算胜，solved=false）。
 * 日志：CHOP_START diff hints；CHOP_MOVE who=player move=<label> state=<4位> moves=n；CHOP_AI tier=<d> move=<label> state=<4位> moves=n；
 *       CHOP_HINT move=<label> afterOutcome=<L|W> hintsLeft=n；CHOP_END solved=<true|false> score=<n> diff=<d> moves=<n> winner=<player|ai|draw> hintsUsed=<n>。
 * 自测：CHOPSTEST t1..t8（见 runSelfTest；夹具已先用独立 Python 不动点/队列双算交叉验证）。
 * 说明：本游戏为 2 人对弈（经典 Chopsticks）；未接 LAN（LAN 仍 53 款）。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { ProgressStore } from '../core/ProgressStore';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

interface ChopMove {
  kind: number; // 0 = 攻击 a→b（a=我的手值，b=对手手值）；1 = 分牌 ⇄ a+b（a≤b 为新两手值）
  a: number;
  b: number;
  next: number; // 走后局面的状态码（下一方视角：千/百位=下一方两手，十/个位=对方两手）
}

@Component
export struct GChopsticks {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private stateCode: number = 1111;
  @State private turn: number = 0;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private over: boolean = false;
  @State private moves: number = 0;
  @State private msg: string = '';
  @State private tickN: number = 0;
  /** RC716：仅展示状态。默认收起底部超长规则，点“怎么玩”按需展开；不参与 AI、计分、日志或存档。 */
  @State private showHelp: boolean = false;

  private diff: number = 2;
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiSeq: number = 0;
  private seen: number[] = [];
  private outcomes: number[] = [];
  private built: boolean = false;

  aboutToAppear(): void {
    console.info('LANGBG game=chopsticks lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    // RC716：首次进入先自动展开完整规则并立即持久记为已读；以后进入自动只留紧凑页与“怎么玩”按钮。
    // 不要求先通关：打开过第一次就会收起；按钮随时可重新展开，手动收起/展开不会再次自动弹出。
    const introSeen: boolean = ProgressStore.introSeen('chopsticks');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('chopsticks');
    console.info('RULESINTRO game=chopsticks plays=' + String(ProgressStore.playsOf('chopsticks')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 基础工具 ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }
  private scoreFor(solved: boolean): number { return solved ? 100 : 20; }
  private pairIndices(): number[][] {
    const ps: number[][] = [];
    for (let a = 0; a < 5; a++) {
      for (let b = a; b < 5; b++) { ps.push([a, b]); }
    }
    return ps;
  }
  private idxOf(a: number, b: number, c: number, d: number): number { return ((a * 5 + b) * 5 + c) * 5 + d; }
  private codeText(code: number): string {
    return String(Math.floor(code / 1000) % 10) + String(Math.floor(code / 100) % 10) + String(Math.floor(code / 10) % 10) + String(code % 10);
  }
  private moveLabel(m: ChopMove): string {
    if (m.kind === 0) { return String(m.a) + '→' + String(m.b); }
    return '⇄' + String(m.a) + '+' + String(m.b);
  }
  private ownDead(code: number): boolean { return (Math.floor(code / 1000) % 10) === 0 && (Math.floor(code / 100) % 10) === 0; }
  private thirdAppearance(arr: number[], key: number): boolean {
    let c = 0;
    for (let i = 0; i < arr.length; i++) { if (arr[i] === key) { c += 1; } }
    return c >= 2;
  }

  // ───────── 走法生成 ─────────

  /** 从 state（当前方视角）生成全部合法走法；次序：攻击（手值升序）→ 分牌（x 升序），即 key 升序 */
  private generateMoves(state: number): ChopMove[] {
    const a: number = Math.floor(state / 1000) % 10;
    const b: number = Math.floor(state / 100) % 10;
    const c: number = Math.floor(state / 10) % 10;
    const d: number = state % 10;
    const my: number[] = [a, b];
    const opp: number[] = [c, d];
    const out: ChopMove[] = [];
    for (let si = 0; si < 2; si++) {
      const x: number = my[si];
      if (x === 0) { continue; }
      if (si === 1 && my[0] === x) { continue; }
      for (let ti = 0; ti < 2; ti++) {
        const y: number = opp[ti];
        if (y === 0) { continue; }
        if (ti === 1 && opp[0] === y) { continue; }
        let ny: number = y + x;
        if (ny >= 5) { ny = 0; }
        const other: number = opp[1 - ti];
        let lo: number = ny; let hi: number = other;
        if (lo > hi) { lo = other; hi = ny; }
        const next: number = lo * 1000 + hi * 100 + a * 10 + b;
        out.push({ kind: 0, a: x, b: y, next: next });
      }
    }
    if (a > 0 && b > 0) {
      const total: number = a + b;
      const half: number = Math.floor(total / 2);
      for (let x = 1; x <= half; x++) {
        const y: number = total - x;
        if (y <= 4 && !(x === a && y === b)) {
          const next: number = c * 1000 + d * 100 + x * 10 + y;
          out.push({ kind: 1, a: x, b: y, next: next });
        }
      }
    }
    return out;
  }

  // ───────── 精确 W/L 结局表（不动点） ─────────

  private outcomeRaw(code: number, table: number[]): number {
    const a: number = Math.floor(code / 1000) % 10;
    const b: number = Math.floor(code / 100) % 10;
    const c: number = Math.floor(code / 10) % 10;
    const d: number = code % 10;
    return table[this.idxOf(a, b, c, d)];
  }

  private ensureOutcomes(): void {
    if (this.built) { return; }
    const out: number[] = [];
    for (let i = 0; i < 625; i++) { out.push(0); }
    const ps: number[][] = this.pairIndices();
    for (let i = 0; i < ps.length; i++) {
      for (let j = 0; j < ps.length; j++) {
        const a: number = ps[i][0]; const b: number = ps[i][1]; const c: number = ps[j][0]; const d: number = ps[j][1];
        if (a === 0 && b === 0) { out[this.idxOf(a, b, c, d)] = -1; }
        else if (c === 0 && d === 0) { out[this.idxOf(a, b, c, d)] = 1; }
      }
    }
    for (let it = 0; it < 400; it++) {
      let ch: boolean = false;
      for (let i = 0; i < ps.length; i++) {
        for (let j = 0; j < ps.length; j++) {
          const a: number = ps[i][0]; const b: number = ps[i][1]; const c: number = ps[j][0]; const d: number = ps[j][1];
          const idx: number = this.idxOf(a, b, c, d);
          if (out[idx] !== 0) { continue; }
          const ms: ChopMove[] = this.generateMoves(a * 1000 + b * 100 + c * 10 + d);
          if (ms.length === 0) { continue; }
          let hasL: boolean = false;
          let allW: boolean = true;
          for (let k = 0; k < ms.length; k++) {
            const o: number = this.outcomeRaw(ms[k].next, out);
            if (o === -1) { hasL = true; }
            if (o !== 1) { allW = false; }
          }
          if (hasL) { out[idx] = 1; ch = true; }
          else if (allW) { out[idx] = -1; ch = true; }
        }
      }
      if (!ch) { break; }
    }
    this.outcomes = out;
    this.built = true;
  }

  private outcomeOf(code: number): number {
    this.ensureOutcomes();
    return this.outcomeRaw(code, this.outcomes);
  }

  // ───────── 三档 AI（返回走法下标；-1 表示无合法走法） ─────────

  private hardIndex(state: number): number {
    const ms: ChopMove[] = this.generateMoves(state);
    if (ms.length === 0) { return -1; }
    let best: number = 0; let bestRank: number = 9;
    for (let k = 0; k < ms.length; k++) {
      const o: number = this.outcomeOf(ms[k].next);
      const rank: number = o === -1 ? 0 : 1;
      if (rank < bestRank) { bestRank = rank; best = k; if (rank === 0) { break; } }
    }
    return best;
  }

  private normalIndex(state: number): number {
    const ms: ChopMove[] = this.generateMoves(state);
    if (ms.length === 0) { return -1; }
    let best: number = 0; let bestDead: number = -1; let bestOppSum: number = 99;
    for (let k = 0; k < ms.length; k++) {
      const nx: number = ms[k].next;
      const n0: number = Math.floor(nx / 1000) % 10;
      const n1: number = Math.floor(nx / 100) % 10;
      const dead: number = (n0 === 0 ? 1 : 0) + (n1 === 0 ? 1 : 0);
      const oppSum: number = n0 + n1;
      if (dead > bestDead || (dead === bestDead && oppSum < bestOppSum)) { bestDead = dead; bestOppSum = oppSum; best = k; }
    }
    return best;
  }

  private easyIndex(state: number): number {
    const ms: ChopMove[] = this.generateMoves(state);
    if (ms.length === 0) { return -1; }
    let idx: number = Math.floor(Math.random() * ms.length);
    if (idx < 0) { idx = 0; }
    if (idx >= ms.length) { idx = ms.length - 1; }
    return idx;
  }

  private aiChooseIndex(tier: number, state: number): number {
    if (tier <= 0) { return this.easyIndex(state); }
    if (tier === 1) { return this.normalIndex(state); }
    return this.hardIndex(state);
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.aiSeq += 1;
    this.diff = GameDiff.of('chopsticks');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.stateCode = 1111;
    this.turn = 0;
    this.over = false;
    this.moves = 0;
    this.seen = [1111 * 2 + 0];
    this.msg = TG('每人两只手，初始都是 1。轮流出手：攻击对手一只手（相加 ≥5 就死掉），或给自己分牌。两只手都死掉就输！');
    this.startedAt = Date.now();
    this.tickN += 1;
    console.info('CHOP_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax));
  }

  private onPlayerMove(m: ChopMove): void {
    if (this.over || this.turn !== 0) { return; }
    Haptics.tap();
    this.aiSeq += 1;
    const lab: string = this.moveLabel(m);
    this.moves += 1;
    console.info('CHOP_MOVE who=player move=' + lab + ' state=' + this.codeText(m.next) + ' moves=' + String(this.moves));
    this.applyMove(m.next, true, lab);
  }

  private applyMove(next: number, byPlayer: boolean, lab: string): void {
    this.stateCode = next;
    if (this.ownDead(next)) { this.finishHand(byPlayer); return; }
    const newTurn: number = 1 - this.turn;
    const key: number = next * 2 + newTurn;
    this.turn = newTurn;
    if (this.thirdAppearance(this.seen, key)) {
      this.seen.push(key);
      this.finishDraw();
      return;
    }
    this.seen.push(key);
    if (byPlayer) {
      this.msg = TG2('你出了 {0}，电脑想一想……', lab);
      this.tickN += 1;
      this.scheduleAi(700);
    } else {
      this.msg = TG2('电脑出了 {0}。轮到你。', lab);
      this.tickN += 1;
    }
  }

  private scheduleAi(delay: number): void {
    const tk: number = this.aiSeq + 1;
    this.aiSeq = tk;
    setTimeout(() => {
      if (tk === this.aiSeq && !this.over && !this.testing && this.turn === 1) { this.aiAct(); }
    }, delay);
  }

  private aiAct(): void {
    if (this.over || this.turn !== 1) { return; }
    const ms: ChopMove[] = this.generateMoves(this.stateCode);
    if (ms.length === 0) { return; }
    const idx: number = this.aiChooseIndex(this.diff, this.stateCode);
    if (idx < 0 || idx >= ms.length) { return; }
    const m: ChopMove = ms[idx];
    const lab: string = this.moveLabel(m);
    this.moves += 1;
    console.info('CHOP_AI tier=' + String(this.diff) + ' move=' + lab + ' state=' + this.codeText(m.next) + ' moves=' + String(this.moves));
    this.applyMove(m.next, false, lab);
  }

  private finishHand(playerWon: boolean): void {
    this.aiSeq += 1;
    this.over = true;
    this.turn = playerWon ? 1 : 0;
    const score: number = this.scoreFor(playerWon);
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    if (playerWon) { this.msg = TG('你打掉了对手两只手，赢了！🎉'); }
    else { this.msg = TG('你的两只手都死了，电脑赢了，再来一局试试？'); }
    this.tickN += 1;
    console.info('CHOP_END solved=' + String(playerWon) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' moves=' + String(this.moves) + ' winner=' + (playerWon ? 'player' : 'ai') + ' hintsUsed=' + String(hintsUsed));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'chopsticks', solved: playerWon, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private finishDraw(): void {
    this.aiSeq += 1;
    this.over = true;
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    this.msg = TG('三次重复局面，本局判和。再来一局试试？');
    this.tickN += 1;
    console.info('CHOP_END solved=false score=20 diff=' + String(this.diff) + ' moves=' + String(this.moves) + ' winner=draw hintsUsed=' + String(hintsUsed));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'chopsticks', solved: false, score: this.scoreFor(false), durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN += 1;
      return;
    }
    const ms: ChopMove[] = this.generateMoves(this.stateCode);
    if (ms.length === 0) { return; }
    let idx: number = this.hardIndex(this.stateCode);
    if (idx < 0) { idx = 0; }
    const m: ChopMove = ms[idx];
    Haptics.tap();
    this.hintsLeft -= 1;
    const o: number = this.outcomeOf(m.next);
    let tail: string = '';
    if (o === -1) { tail = TG('走后对手面对必败局面，你只要保持最优就能赢！'); }
    else { tail = TG('当前局面对手有必胜应对，这是最顽强的一手，尽力而为！'); }
    this.msg = TG2('提示：{0}。', this.moveLabel(m)) + ' ' + tail;
    this.tickN += 1;
    console.info('CHOP_HINT move=' + this.moveLabel(m) + ' afterOutcome=' + (o === -1 ? 'L' : 'W') + ' hintsLeft=' + String(this.hintsLeft));
  }

  // ───────── 自测 ─────────

  private playOut(pHard: boolean, aHard: boolean): string {
    let s: number = 1111; let turn: number = 0; let winner: string = ''; const moves: string[] = []; const states: string[] = [];
    for (let k = 0; k < 200; k++) {
      if (this.ownDead(s)) { winner = turn === 0 ? 'A' : 'P'; break; }
      if ((Math.floor(s / 10) % 10) === 0 && (s % 10) === 0) { winner = turn === 0 ? 'P' : 'A'; break; }
      const ms: ChopMove[] = this.generateMoves(s);
      if (ms.length === 0) { break; }
      let idx: number = -1;
      if (turn === 0) { idx = pHard ? this.hardIndex(s) : this.normalIndex(s); }
      else { idx = aHard ? this.hardIndex(s) : this.normalIndex(s); }
      if (idx < 0 || idx >= ms.length) { break; }
      const m: ChopMove = ms[idx];
      moves.push(this.moveLabel(m));
      states.push(this.codeText(m.next));
      s = m.next; turn = 1 - turn;
    }
    return String(moves.length) + '|' + moves.join(',') + '|' + states.join(',') + '|' + winner;
  }

  private runSelfTest(): void {
    this.testing = true;
    this.ensureOutcomes();
    // t1 档位/计分
    const t1: boolean = this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1 && this.scoreFor(true) === 100 && this.scoreFor(false) === 20;
    // t2 结局表：225 状态 W160 / L65 / D0；初始及夹具
    const ps: number[][] = this.pairIndices();
    let wCnt: number = 0; let lCnt: number = 0; let dCnt: number = 0;
    for (let i = 0; i < ps.length; i++) {
      for (let j = 0; j < ps.length; j++) {
        const o: number = this.outcomeOf(ps[i][0] * 1000 + ps[i][1] * 100 + ps[j][0] * 10 + ps[j][1]);
        if (o === 1) { wCnt += 1; } else if (o === -1) { lCnt += 1; } else { dCnt += 1; }
      }
    }
    const t2: boolean = ps.length === 15 && wCnt === 160 && lCnt === 65 && dCnt === 0
      && this.outcomeOf(1111) === -1 && this.outcomeOf(1211) === 1 && this.outcomeOf(1212) === -1
      && this.outcomeOf(2211) === -1 && this.outcomeOf(2412) === 1 && this.outcomeOf(1233) === -1
      && this.outcomeOf(2222) === 1 && this.outcomeOf(2422) === -1 && this.outcomeOf(1322) === 1
      && this.outcomeOf(1413) === 1 && this.outcomeOf(1113) === 1 && this.outcomeOf(4) === -1 && this.outcomeOf(11) === -1 && this.outcomeOf(400) === 1;
    // t3 走法生成夹具
    const m1111: ChopMove[] = this.generateMoves(1111);
    const m1211: ChopMove[] = this.generateMoves(1211);
    const m2211: ChopMove[] = this.generateMoves(2211);
    const m2412: ChopMove[] = this.generateMoves(2412);
    const m2222: ChopMove[] = this.generateMoves(2222);
    const m1322: ChopMove[] = this.generateMoves(1322);
    const m1413: ChopMove[] = this.generateMoves(1413);
    const m104: ChopMove[] = this.generateMoves(104);
    const t3: boolean = m1111.length === 1 && m1211.length === 2 && m2211.length === 2 && m2412.length === 5
      && m2222.length === 2 && m1322.length === 3 && m1413.length === 5
      && this.moveLabel(m1111[0]) === '1→1' && m1111[0].next === 1211
      && this.moveLabel(m1211[0]) === '1→1' && m1211[0].next === 1212 && this.moveLabel(m1211[1]) === '2→1' && m1211[1].next === 1312
      && this.moveLabel(m2211[0]) === '2→1' && m2211[0].next === 1322 && this.moveLabel(m2211[1]) === '⇄1+3' && m2211[1].next === 1113 && m2211[1].kind === 1
      && this.moveLabel(m2412[4]) === '⇄3+3' && m2412[4].next === 1233
      && this.moveLabel(m2222[0]) === '2→2' && m2222[0].next === 2422 && this.moveLabel(m2222[1]) === '⇄1+3' && m2222[1].next === 2213
      && m104.length === 1 && this.moveLabel(m104[0]) === '1→4' && m104[0].next === 1 && this.moveLabel(m1413[3]) === '4→3' && m1413[3].next === 114;
    // t4 困难档夹具
    const t4: boolean = this.hardIndex(1111) === 0 && this.hardIndex(1211) === 0 && this.hardIndex(2211) === 0
      && this.hardIndex(2412) === 4 && this.hardIndex(2222) === 0 && this.hardIndex(1322) === 1 && this.hardIndex(1413) === 3
      && this.moveLabel(m2412[this.hardIndex(2412)]) === '⇄3+3' && m2412[this.hardIndex(2412)].next === 1233
      && this.moveLabel(m2222[this.hardIndex(2222)]) === '2→2' && m2222[this.hardIndex(2222)].next === 2422
      && this.moveLabel(m1413[this.hardIndex(1413)]) === '4→3' && m1413[this.hardIndex(1413)].next === 114
      && this.hardIndex(4) === -1 && this.hardIndex(11) === -1;
    // t5 普通/简单档夹具
    const m1214: ChopMove[] = this.generateMoves(1214);
    const m2213: ChopMove[] = this.generateMoves(2213);
    const t5: boolean = this.normalIndex(1111) === 0 && this.normalIndex(1211) === 0
      && this.moveLabel(m2211[this.normalIndex(2211)]) === '⇄1+3' && m2211[this.normalIndex(2211)].next === 1113
      && this.moveLabel(m2412[this.normalIndex(2412)]) === '4→2' && m2412[this.normalIndex(2412)].next === 124
      && this.moveLabel(m2222[this.normalIndex(2222)]) === '⇄1+3' && m2222[this.normalIndex(2222)].next === 2213
      && this.moveLabel(m1322[this.normalIndex(1322)]) === '3→2' && this.moveLabel(m1413[this.normalIndex(1413)]) === '4→3'
      && this.moveLabel(m1214[this.normalIndex(1214)]) === '1→4' && m1214[this.normalIndex(1214)].next === 112
      && this.moveLabel(m2213[this.normalIndex(2213)]) === '2→3' && m2213[this.normalIndex(2213)].next === 122
      && this.aiChooseIndex(2, 2412) === 4 && this.aiChooseIndex(1, 2412) === 3;
    let easyOk: boolean = true;
    const easyStates: number[] = [1111, 2412, 1413, 2222];
    for (let s = 0; s < easyStates.length; s++) {
      const ms: ChopMove[] = this.generateMoves(easyStates[s]);
      for (let it = 0; it < 30; it++) {
        const idx: number = this.easyIndex(easyStates[s]);
        if (idx < 0 || idx >= ms.length) { easyOk = false; }
      }
    }
    // t6 重复判和助手与边界
    const t6: boolean = easyOk && this.thirdAppearance([2, 3, 2], 2) && !this.thirdAppearance([2, 3, 2], 3)
      && !this.thirdAppearance([], 7) && this.thirdAppearance([5, 5], 5) && !this.thirdAppearance([5], 5)
      && this.ownDead(4) && this.ownDead(11) && !this.ownDead(104) && !this.ownDead(1111);
    // t7 全局最优性自洽：遍历全部 225 状态
    let globalOk: boolean = true;
    const ps2: number[][] = this.pairIndices();
    for (let i = 0; i < ps2.length; i++) {
      for (let j = 0; j < ps2.length; j++) {
        const code: number = ps2[i][0] * 1000 + ps2[i][1] * 100 + ps2[j][0] * 10 + ps2[j][1];
        const o: number = this.outcomeOf(code);
        const ms: ChopMove[] = this.generateMoves(code);
        const hi: number = this.hardIndex(code);
        const ni: number = this.normalIndex(code);
        if (o === 1) {
          // W 基态：对手两只手都已死（0,0）。此时本局已结束；若自己两手都活且能分牌仍有合法走法，否则没有合法走法（hi=-1），不能按「普通 W 状态必有走法」要求。
          if (ps2[j][0] === 0 && ps2[j][1] === 0) {
            if (ms.length > 0) {
              if (hi < 0 || hi >= ms.length || this.outcomeOf(ms[hi].next) !== -1) { globalOk = false; }
            } else if (hi !== -1) { globalOk = false; }
          } else if (ms.length === 0 || hi < 0 || hi >= ms.length || this.outcomeOf(ms[hi].next) !== -1) { globalOk = false; }
        } else if (o === -1) {
          if (ps2[i][0] === 0 && ps2[i][1] === 0) {
            if (ms.length !== 0 || hi !== -1) { globalOk = false; }
          } else {
            if (ms.length === 0 || hi < 0 || hi >= ms.length || this.outcomeOf(ms[hi].next) !== 1) { globalOk = false; }
            for (let k = 0; k < ms.length; k++) { if (this.outcomeOf(ms[k].next) !== 1) { globalOk = false; } }
          }
        } else { globalOk = false; }
        if (ms.length > 0) {
          if (ni < 0 || ni >= ms.length) { globalOk = false; }
          for (let k = 0; k < ms.length; k++) {
            const nx: number = ms[k].next;
            const na: number = Math.floor(nx / 1000) % 10; const nb: number = Math.floor(nx / 100) % 10;
            const nc: number = Math.floor(nx / 10) % 10; const nd: number = nx % 10;
            if (na > nb || nb > 4 || nc > nd || nd > 4 || nx === code) { globalOk = false; }
            if (ms[k].kind === 0) { if (ms[k].a < 1 || ms[k].a > 4 || ms[k].b < 1 || ms[k].b > 4) { globalOk = false; } }
            else { if (ms[k].a < 1 || ms[k].b < ms[k].a || ms[k].b > 4) { globalOk = false; } }
          }
        }
      }
    }
    const t7: boolean = globalOk;
    // t8 确定性对局夹具（Python 同式预计算）
    const hh: string = this.playOut(true, true);
    const hn: string = this.playOut(true, false);
    const nh: string = this.playOut(false, true);
    const nn: string = this.playOut(false, false);
    const t8: boolean = hh === '8|1→1,1→1,1→1,2→1,2→2,4→2,3→2,4→3|1211,1212,2212,2322,2423,0324,0403,0004|A'
      && hn === '9|1→1,1→1,1→1,⇄1+3,2→3,1→1,2→1,3→2,2→3|1211,1212,2212,1213,0112,2201,0322,0203,0002|P'
      && nh === '8|1→1,1→1,1→1,2→1,3→2,2→3,2→2,4→2|1211,1212,2212,2322,0223,0202,0402,0004|A'
      && nn === '13|1→1,1→1,1→1,⇄1+3,2→3,1→1,⇄1+3,1→1,⇄1+4,1→4,1→1,2→1,3→2|1211,1212,2212,1213,0112,2201,0113,2301,0114,0101,0201,0302,0003|P';
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('CHOPSTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  private d0(): number { return Math.floor(this.stateCode / 1000) % 10; }
  private d1(): number { return Math.floor(this.stateCode / 100) % 10; }
  private d2(): number { return Math.floor(this.stateCode / 10) % 10; }
  private d3(): number { return this.stateCode % 10; }
  private aiLow(): number { return this.turn === 0 ? this.d2() : this.d0(); }
  private aiHigh(): number { return this.turn === 0 ? this.d3() : this.d1(); }
  private myLow(): number { return this.turn === 0 ? this.d0() : this.d2(); }
  private myHigh(): number { return this.turn === 0 ? this.d1() : this.d3(); }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC752：语言文化背景推广批次2——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC745：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC718：已读后的紧凑态把留白留给原创琥珀×紫罗兰“手偶伙伴”插画；纯装饰、无文字/交互/判定。
      // 首次展开规则或手动点开时隐藏插画，避免和原文争空间。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.chopsticks_buddies_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Column() {
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('手指游戏')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG2('已走 {0} 手', this.moves)).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(this.over ? TG('本局结束') : (this.turn === 0 ? TG('你的回合') : TG('电脑回合'))).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        // RC716：移除与“提示 (n)”按钮重复的小字；把位置让给复用的全18语“怎么玩”按钮（▾收起/▴展开）。
        Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(32).padding({ left: 10, right: 10 })
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
      }
      .width('100%')

      Row({ space: Space.md }) {
        Text(TG('电脑')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.inkSoft).width(84).textAlign(TextAlign.Center)
        Text(String(this.aiLow())).fontSize(30).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
          .fontColor(this.aiLow() > 0 ? '#3A2A00' : this.theme.inkFaint)
          .backgroundColor(this.aiLow() > 0 ? Palette.amber : this.theme.surfaceAlt)
          .width(64).height(64).borderRadius(32)
        Text(String(this.aiHigh())).fontSize(30).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
          .fontColor(this.aiHigh() > 0 ? '#3A2A00' : this.theme.inkFaint)
          .backgroundColor(this.aiHigh() > 0 ? Palette.amber : this.theme.surfaceAlt)
          .width(64).height(64).borderRadius(32)
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Text('VS').fontSize(FontSize.micro).fontWeight(FontWeight.Bold).fontColor(this.theme.inkFaint)

      Row({ space: Space.md }) {
        Text(TG('你')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.inkSoft).width(84).textAlign(TextAlign.Center)
        Text(String(this.myLow())).fontSize(30).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
          .fontColor(this.myLow() > 0 ? '#FFFFFF' : this.theme.inkFaint)
          .backgroundColor(this.myLow() > 0 ? Palette.violet : this.theme.surfaceAlt)
          .width(64).height(64).borderRadius(32)
        Text(String(this.myHigh())).fontSize(30).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
          .fontColor(this.myHigh() > 0 ? '#FFFFFF' : this.theme.inkFaint)
          .backgroundColor(this.myHigh() > 0 ? Palette.violet : this.theme.surfaceAlt)
          .width(64).height(64).borderRadius(32)
      }
      .width('100%').justifyContent(FlexAlign.Center)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(5)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      if (!this.over && this.turn === 0) {
        Text(TG('你的出手（A→B 攻击；⇄x+y 分牌）：')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center)
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
          ForEach(this.generateMoves(this.stateCode), (m: ChopMove) => {
            Button(this.moveLabel(m)).fontSize(14).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              .backgroundColor(Palette.violet).height(40).width('23%').margin({ bottom: 4 }).padding({ left: 0, right: 0 })
              .onClick(() => { this.onPlayerMove(m); })
          }, (m: ChopMove) => 'mv' + String(m.kind) + '_' + String(m.a) + '_' + String(m.b) + '_' + String(this.stateCode) + '_' + String(this.tickN))
        }
        .width('100%')
      }

      Row({ space: Space.xs }) {
        Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .padding({ left: 2, right: 2 })
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .enabled(!this.over && this.turn === 0)
          .onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')


      
      if (this.showHelp) {
        Text(TG('规则：双方各有两只手，初始每只都是 1（每只 1–4，0 为死手）。轮流出手：① 攻击——用自己一只活手碰对手一只活手，被碰的手加上你的手指数，达到 5 或更多立即变成 0（死手不能再攻击、不能被打，也不能靠分牌复活）；② 分牌——两只手都活着时，可把两手指头总数重新分成两只都至少 1、至多 4 的组合（如 2+2→1+3、2+3→1+4），结果不变不算一手。使对手两只手都死的一手立即获胜。困难电脑与提示用 225 个合法局面的精确胜负逆推（160 胜 / 65 负 / 无理论和棋）：把必败位留给对手最优。同一局面（同一方走、四手相同）第三次出现判和。胜 100 分，负或和 20 分。'))
          .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(14)
      }
    }
      .width('100%')
      .constraintSize({ maxWidth: 420 })
      .padding({ left: Space.md, right: Space.md, top: Space.sm })
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    }
    .width('100%').height('100%')
  }
}
